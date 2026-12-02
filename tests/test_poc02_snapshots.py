import unittest

from tools.export_poc02_snapshots import (
    BOOT, BOOT_POC03, BOOT_POC03_CONTEXT, BOOT_POC03_QUICKPLAY, BOOT_POC03_STANDALONE, BOOT_POC03_WORLD,
    FOCUSED, FULL, PREFIX, export,
)


JOB = "OWNED_JOB path=MockJob /Mock/A actual_class=Class /Mock/Job"
FLAGS = {
    value: f"OWNED_SELECTION value={str(value).lower()} semantics=unverified" for value in (True, False)
}


def batch(mode, early=True, late=True, slot=2):
    slots = [
        f"PREP_SLOT slot={index} cached_character_id={3 if index == slot else 255}"
        for index in range(1, 5)
    ]
    if slot is not None:
        slots.append(
            f"PREP_CHARACTER slot={slot} source=CurrentHeisterData character_id=3 generic_id=2 backlink=unavailable"
        )
    rows = {
        "campaign_state": ['CAMPAIGN_JSON {"schema":1,"day":1,"balance":5}'],
        "owned_state": [JOB, FLAGS[early]],
        "crew_counts": ["CREW_COUNT field=CrewHeisters value=5", "CREW_COUNT field=HeistersOnJob value=0"],
        "career_cache": ['CAREER_JSON {"schema":1,"filled":true,"configured_slot_present":true,'
                         '"cached_slot_present":true,"slot_match":true,"persistent_id_present":true}'],
        "mission_identity": [JOB, FLAGS[late]],
        "preparation_slots": slots,
    }
    if late:
        rows["mission_identity"] += [
            'MISSION_JSON {"schema":1,"definition_path":"/Mock/Job","scenario_difficulty":1,"user_difficulty":0,'
            '"gangster_tier":128,"swat_tier":128,"wanted_stars":0,"intel_multiplier":1,"selected_loot_tag":null}',
            'MISSION_TILE_JSON {"schema":1,"definition_path":"/Mock/Job","tile_tag":"Tile.A",'
            '"tile_position_index":-1,"is_random_event":false}',
        ]
    log = [BOOT, f"BATCH_BEGIN batch=1 stages={len(mode)} delay_ms=1000"]
    for index, name in enumerate(mode, start=1):
        log.append(f"BATCH_STAGE_BEGIN batch=1 stage={index} name={name}")
        log.extend(rows[name])
        log.append(f"BATCH_STAGE_END batch=1 stage={index} name={name}")
    log.append("BATCH_END batch=1 status=COMPLETE detail=mock reported_elapsed_ms=5000.0")
    return [PREFIX + row for row in log]


class SnapshotExportTest(unittest.TestCase):
    def test_poc03_metadata_does_not_enter_campaign_batch_sequence(self):
        prior = batch(FULL)
        for boot, label in [
            (BOOT_POC03, "LAUNCH_REQUEST"),
            (BOOT_POC03_WORLD, "WORLD_NETWORK_REQUEST"),
            (BOOT_POC03_STANDALONE, "WORLD_NETWORK_REQUEST"),
            (BOOT_POC03_QUICKPLAY, "QUICKPLAY_REQUEST"),
            (BOOT_POC03_CONTEXT, "QUICKPLAY_REQUEST"),
        ]:
            with self.subTest(boot=boot):
                current = [
                    PREFIX + boot,
                    PREFIX + f"{label} BATCH_BEGIN batch=1 stages=1 delay_ms=1000",
                    PREFIX + f"{label} BATCH_END batch=1 status=COMPLETE reported_elapsed_ms=3.0",
                ]
                self.assertEqual(export(current + prior[1:]), export(prior))

    def test_complete_snapshot_joins_mission_and_tile(self):
        result = export(batch(FULL))["batches"][0]
        self.assertEqual(result["status"], "SELECTED")
        self.assertEqual(result["snapshot"]["mission"]["tile_tag"], "Tile.A")
        self.assertEqual(result["snapshot"]["preparation_slots"][1]["display_generic_id"], 2)

    def test_unselected_snapshot_omits_mission(self):
        result = export(batch(FULL, early=False, late=False, slot=None))["batches"][0]
        self.assertEqual(result["status"], "UNSELECTED")
        self.assertNotIn("mission", result["snapshot"])

    def test_selection_change_rejects_window(self):
        result = export(batch(FULL, early=True, late=False, slot=None))["batches"][0]
        self.assertEqual(result["status"], "MIXED_SELECTION")
        self.assertNotIn("snapshot", result)

    def test_job_change_rejects_window(self):
        log = batch(FULL)
        later = len(log) - 1 - log[::-1].index(PREFIX + JOB)
        log[later] = log[later].replace("/Mock/A", "/Mock/B")
        result = export(log)["batches"][0]
        self.assertEqual(result["status"], "MIXED_JOB")
        self.assertNotIn("snapshot", result)

    def test_incomplete_stage_data_omits_snapshot(self):
        log = [row for row in batch(FULL) if "MISSION_TILE_JSON" not in row]
        result = export(log)["batches"][0]
        self.assertEqual(result["status"], "INCOMPLETE")
        self.assertNotIn("snapshot", result)

    def test_focus_reports_only_available_state(self):
        result = export(batch(FOCUSED, slot=3))["batches"][0]
        self.assertEqual(result["status"], "FOCUSED")
        self.assertEqual(result["snapshot"]["preparation_slots"][2]["display_generic_id"], 2)
        self.assertNotIn("mission", result["snapshot"])

    def test_focus_rejects_filled_slots_with_no_selection(self):
        result = export(batch(FOCUSED, early=False, slot=3))["batches"][0]
        self.assertEqual(result["status"], "MIXED_SELECTION")
        self.assertNotIn("snapshot", result)


if __name__ == "__main__":
    unittest.main()
