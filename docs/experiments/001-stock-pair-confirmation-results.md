# Test 001-N4 results — Campaign gas station and jewelry lobby

- Date / revision: collected 2026-11-27, `0.0.1-poc01.17`, no Git metadata.
- Actual result: **Both planned captures completed. Jewelry confirmation is partial.**
- Environment: Steam 25106786, UE4SS-CB d935b5b, UE4.27, Lua 5.4, one player.
- Setup: [001-N4 instructions](001-stock-pair-confirmation.md). Maintainer reported
  that jewelry was unavailable in the campaign and labeled the substitute as a
  gas station heist. The second capture was the jewelry lobby. No explicit hitch
  or progression assessment was supplied. The process was closed at collection.
- Evidence: `.local/evidence/001-stock-pair-confirmation-2026-11-27-UE4SS.log`,
  46,544 bytes, SHA256 `42FA94E4474D26BAF1A319E3F8E0B72582377FC3A3C1EA3DCCCDAC76A655F52B`.
  Live log and preserved copy hashes agreed before and after copying.

## Runtime reads

| Batch | State | Definition class | Reported duration |
|---|---|---|---:|
| 1 | Campaign gas station preparation | `BP_mm_ROB_GasStation_DowntownCenter_MissionID_C` | 5,231 ms |
| 2 | Jewelry lobby | `BP_Quick_mm_Jewelry_Default_Beach_1_MissionID_C` | 5,200 ms |

Each six-stage batch finished once with zero diagnostic errors and no
framework Error/Fatal entries. World-context stages reported 65/66 ms,
above their soft 50 ms budget after both configured queries. Batch 1 read
`bIsSelected=true` and the guarded `m_MoneyMakingMissionSave.MissionID`.
Batch 2 read `QPLobbyMissionInfo.MissionID`. Its full path matches the planned
jewelry quickplay definition exactly. The quickplay `FPSMission ID` is still
null/invalid at the lobby sample. The campaign jewelry ID was unexercised.
No F9 arm or launch window appears in the log.

## Offline comparison

The campaign gas station path joins exactly to stock row `GasStation-Center_Any`.
Its quickplay counterpart is `mm_ROB_GasStation_DowntownCenter`. Aggregate and
leaf rows agree on the two definitions. They share `BP_RobberyStoreMissionObject_C`,
`Mission.SmallHit.Robbery.Cheap_GasStation`, morning lighting, `AllRandom`
backdrop, the same three supported loot tags and empty serialized parameters.
Bonus-objective presets differ by mode. The stock quickplay definition has
not been observed at runtime. [Offline method and paths](001-mission-table-source-review.md).

## Save-file comparison

Thirteen `.sav` paths exist before and after the run, seven byte-identical and
six with different SHA256 hashes. The changed paths are the current and previous
copies of the account, career and quickplay saves. The byte counts are 8,707 to
8,707 for account, 12,655 to 12,646 for career, and 26,729 to 26,259 for quickplay.
No `.sav` was added or removed. The comparison does not identify semantic
changes, establish cause, or show progression. The backed-up files were preserved
and no restore was attempted. The later [POC-disabled control](001-disabled-save-control-results.md)
reproduced changes to the same six paths.

Fourteen source/install hashes matched the deployment manifest. The Lua 5.4
suite passed all 314 mocks again. POC 01 remains PARTIAL and feasibility HOLD.
