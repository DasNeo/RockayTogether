# Test 001-N5 results — Gas Station selected from Shops

- Date / revision: 2026-11-27, `0.0.1-poc01.17`, no Git metadata.
- Actual result: **Pass for exact counterpart identification and lobby capture.**
- Environment: Steam 25106786, UE4SS-CB d935b5b, UE4.27, Lua 5.4, solo.
- Setup: [001-N5](001-gas-station-lobby.md) with the 125-file backup. The
  maintainer confirmed that Shops selects a variant and reported Gas Station
  from this attempt. The procedure kept the test at the lobby.
- Evidence: `.local/evidence/001-shops-lobby-2026-11-27-UE4SS.log`, 34,255 bytes,
  SHA256 `97831F5838A612132C89AA033A5D9F626306AB48860F5DC93696C7BEE3CBB527`.
  Two shared reads, the preserved copy and the final readable live log matched.

One batch completed all six stage pairs in 5,258 ms. No diagnostic errors,
framework Error/Fatal entries or `SCRIPT_OBSERVER_ARMED` rows appear. The world
stage completed both configured queries and reported 73 ms against a soft
50 ms budget. Quickplay inspection reported 38 ms. The user supplied no explicit
hitch or progression comparison. The menu manager's `FPSMission ID` remains
null/invalid at the sampled lobby. The guarded `QPLobbyMissionInfo.MissionID`
matches the exact expected quickplay path in the procedure.

| Observed state | Stock definition row | Shared class and scenario |
|---|---|---|
| [001-N4 campaign preparation](001-stock-pair-confirmation-results.md) | `GasStation-Center_Any` | `BP_RobberyStoreMissionObject_C`, `Mission.SmallHit.Robbery.Cheap_GasStation` |
| 001-N5 private Shops lobby | `mm_ROB_GasStation_DowntownCenter` | Same cooked FPS class and scenario |

Each path resolves to its exact stock row. The definition classes are distinct.
The shared FPS class, scenario and selected data come from the cooked tables.
Mode-specific bonus-objective presets and live generation remain relevant to
later equivalence tests. [Stock evidence](001-mission-table-source-review.md).

Four `.sav` hashes changed compared with the pre-run backup. These are current
and previous account and quickplay paths already seen in the [disabled control](001-disabled-save-control-results.md).
The career save paths matched. All thirteen `.sav` paths remained present.
This comparison checks paths and bytes. Progression and save semantics require
separate evidence.
