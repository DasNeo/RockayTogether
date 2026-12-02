"""Export diagnostic snapshots from one supported local UE4SS process log."""

import argparse
import json
import math
import re
from pathlib import Path


PREFIX = "[Lua] [RTPOC01] "
FULL = ("campaign_state", "owned_state", "crew_counts", "career_cache", "mission_identity", "preparation_slots")
FOCUSED = ("preparation_slots", "owned_state")
BOOT = "BOOT version=0.0.2-poc02.16 mode=batch lua=Lua 5.4"
BOOT_POC03 = "BOOT version=0.0.3-poc03.1 mode=batch lua=Lua 5.4"
BOOT_POC03_WORLD = "BOOT version=0.0.3-poc03.2 mode=batch lua=Lua 5.4"
BOOT_POC03_STANDALONE = "BOOT version=0.0.3-poc03.3 mode=batch lua=Lua 5.4"
BOOT_POC03_QUICKPLAY = "BOOT version=0.0.3-poc03.4 mode=batch lua=Lua 5.4"
BOOT_POC03_CONTEXT = "BOOT version=0.0.3-poc03.5 mode=batch lua=Lua 5.4"
SUPPORTED_BOOTS = (BOOT, BOOT_POC03, BOOT_POC03_WORLD, BOOT_POC03_STANDALONE, BOOT_POC03_QUICKPLAY, BOOT_POC03_CONTEXT)


def one(rows, pattern, field):
    matches = [match for row in rows if (match := re.fullmatch(pattern, row))]
    if len(matches) != 1:
        raise ValueError(f"expected one {field} record")
    return matches[0]


def selection(rows):
    return one(rows, r"OWNED_SELECTION value=(true|false) semantics=unverified", "selection")[1] == "true"


def row_json(rows, label, fields):
    value = json.loads(one(rows, re.escape(label) + r" (\{.*\})", label)[1])
    if type(value.get("schema")) is not int or value["schema"] != 1 or any(
        key not in value or type(value[key]) not in types
        or (type(value[key]) is float and not math.isfinite(value[key]))
        for key, types in fields.items()
    ):
        raise ValueError(f"invalid {label} schema")
    return {key: value[key] for key in fields}


def preparation(rows):
    slots = {}
    for row in rows:
        match = re.fullmatch(r"PREP_SLOT slot=([1-4]) cached_character_id=(\d{1,3})", row)
        if match is None:
            continue
        number, character_id = map(int, match.groups())
        if number in slots or character_id > 255:
            raise ValueError("duplicate slot or invalid character enum")
        slots[number] = {"slot": number, "character_id": character_id, "display_generic_id": None}
    if sorted(slots) != [1, 2, 3, 4]:
        raise ValueError("expected four slot records")
    for row in rows:
        match = re.fullmatch(
            r"PREP_CHARACTER slot=([1-4]) source=CurrentHeisterData character_id=(\d{1,3}) "
            r"generic_id=(-?\d{1,10}) backlink=(matched|unavailable)", row
        )
        if match is None:
            continue
        number, character_id, generic_id = map(int, match.groups()[:3])
        slot = slots[number]
        if (character_id == 255 or character_id != slot["character_id"] or slot["display_generic_id"] is not None
                or not -2147483648 <= generic_id <= 2147483647):
            raise ValueError("invalid or conflicting display crew candidate")
        slot.update(display_generic_id=generic_id, backlink=match[4])
    return [slots[number] for number in range(1, 5)]


def assemble(stages):
    selected = selection(stages["owned_state"])
    focused = "mission_identity" not in stages
    identity = stages.get("mission_identity", [])
    if not focused and selection(identity) != selected:
        return {"status": "MIXED_SELECTION", "detail": "selection changed between the job reads"}
    if not focused:
        job = r"OWNED_JOB path=(.+) actual_class=(.+)"
        if one(stages["owned_state"], job, "owned job").groups() != one(identity, job, "identity job").groups():
            return {"status": "MIXED_JOB", "detail": "current job changed between the job reads"}
    crew = preparation(stages["preparation_slots"])
    if not selected and any(slot["character_id"] != 255 for slot in crew):
        return {"status": "MIXED_SELECTION", "detail": "filled slots with no selected job"}
    snapshot = {"selection": selected, "preparation_slots": crew}
    if focused:
        return {"status": "FOCUSED", "snapshot": snapshot}

    snapshot["campaign"] = row_json(stages["campaign_state"], "CAMPAIGN_JSON", {"day": (int,), "balance": (int,)})
    counts = stages["crew_counts"]
    snapshot["campaign"].update(
        roster_count=int(one(counts, r"CREW_COUNT field=CrewHeisters value=(\d+)", "roster count")[1]),
        on_job_count=int(one(counts, r"CREW_COUNT field=HeistersOnJob value=(\d+)", "on-job count")[1]),
    )
    snapshot["career"] = row_json(
        stages["career_cache"], "CAREER_JSON",
        {key: (bool,) for key in ("filled", "configured_slot_present", "cached_slot_present", "slot_match", "persistent_id_present")},
    )
    if selected:
        mission = row_json(
            identity, "MISSION_JSON",
            {"definition_path": (str,), "scenario_difficulty": (int,), "user_difficulty": (int,),
             "gangster_tier": (int,), "swat_tier": (int,), "wanted_stars": (int,),
             "intel_multiplier": (int, float), "selected_loot_tag": (str, type(None))},
        )
        tile = row_json(
            identity, "MISSION_TILE_JSON",
            {"definition_path": (str,), "tile_tag": (str, type(None)), "tile_position_index": (int,), "is_random_event": (bool,)},
        )
        if tile.pop("definition_path") != mission["definition_path"]:
            raise ValueError("mission and tile definitions differ")
        snapshot["mission"] = dict(mission, **tile)
    elif any(row.startswith(("MISSION_JSON ", "MISSION_TILE_JSON ")) for row in identity):
        return {"status": "MIXED_SELECTION", "detail": "mission data with no selected job"}
    return {"status": "SELECTED" if selected else "UNSELECTED", "snapshot": snapshot}


def export(lines):
    """Accept one supported boot and return campaign batches in log order."""
    booted = False
    batches = []
    current = None
    for line in lines:
        _, marker, row = line.rstrip("\r\n").partition(PREFIX)
        if not marker:
            continue
        if row.startswith("BOOT "):
            if booted or row not in SUPPORTED_BOOTS:
                raise ValueError("expected one supported probe boot")
            booted = True
        elif row.startswith("BATCH_BEGIN "):
            if not booted or current is not None:
                raise ValueError("unexpected batch start")
            match = one([row], r"BATCH_BEGIN batch=(\d+) stages=([26]) delay_ms=1000", "batch start")
            token, mode = int(match[1]), FULL if match[2] == "6" else FOCUSED
            if token != len(batches) + 1:
                raise ValueError("unexpected batch sequence")
            current = {}
            active = None
        elif current is not None:
            if row.startswith("BATCH_STAGE_BEGIN "):
                if active is not None or len(current) == len(mode):
                    raise ValueError("unexpected stage start")
                active = mode[len(current)]
                stage_index = len(current) + 1
                if row != f"BATCH_STAGE_BEGIN batch={token} stage={stage_index} name={active}":
                    raise ValueError("unexpected stage name or sequence")
                current[active] = []
            elif row.startswith("BATCH_STAGE_END "):
                if active is None or row != f"BATCH_STAGE_END batch={token} stage={stage_index} name={active}":
                    raise ValueError("unexpected stage end")
                active = None
            elif row.startswith("BATCH_END "):
                match = one([row], rf"BATCH_END batch={token} status=(COMPLETE|ERROR) .* reported_elapsed_ms=(\d+\.\d+)", "batch end")
                result = {"batch": token, "elapsed_ms": float(match[2])}
                if match[1] == "ERROR" or active is not None or len(current) != len(mode):
                    result.update(status="INCOMPLETE", detail="batch failed or stages are missing")
                else:
                    try:
                        result.update(assemble(current))
                    except ValueError as error:
                        result.update(status="INCOMPLETE", detail=str(error))
                batches.append(result)
                current = None
            elif active is not None:
                current[active].append(row)
    if not booted:
        raise ValueError("supported probe boot missing")
    if current is not None:
        batches.append({"batch": token, "status": "INCOMPLETE", "detail": "batch end missing"})
    return {"schema": 1, "scope": "window_samples", "batches": batches}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    args = parser.parse_args()
    try:
        with args.log.open(encoding="utf-8-sig", errors="replace") as lines:
            result = export(lines)
    except (OSError, ValueError) as error:
        parser.exit(1, f"{error}\n")
    print(json.dumps(result, indent=2, allow_nan=False))


if __name__ == "__main__":
    main()
