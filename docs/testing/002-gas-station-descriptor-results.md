# Test 002-L results — Gas Station live, saved and lobby comparison

- Date / revision: 2026-11-27, `0.0.2-poc02.16`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for the live/saved descriptor and exact lobby join.**
- Evidence: `.local/evidence/002-gas-station-descriptor-2026-11-27-UE4SS.log`,
  35,757 bytes, SHA256 `4F6DA73BF8A08FAF9090C5B8D3A083BB5F8635CDF3538725026E0284B703F1C2`.
  The snapshot and joined evidence JSON stay in `.local/evidence/`.
- Prerequisites and steps: [002-L procedure](002-gas-station-descriptor.md).

One six-stage batch completed in 5,162 ms. Both job reads agreed on the same
selected job. The identity stage took 34 ms. Day 1, balance 135000, roster
length 5 and on-job length 0 matched the baseline. The preparation sample
had four empty slots and no display crew IDs. The separate
[Strip Mall snapshots](002-display-crew-mission-tile-results.md) and
[Ace slot move](002-display-crew-slot-move-results.md) supply the crew evidence.

| Field | Live | Saved |
|---|---|---|
| Definition | `BP_mm_ROB_GasStation_DowntownCenter_MissionID_C` | Same exact class |
| Tile | `MetaMenu.CityMap.Tile18`, index `-1`, random flag `false` | Same |
| Scenario difficulty | `2` | `SD_MediumForce` |
| User difficulty | `0` | `UD_Unknown` |
| Gangster and SWAT tiers | `128` each | `AT_Unknown` each |
| Wanted stars and intel multiplier | `0` and `1` | Same |
| Selected loot | `Loot.Item.Luxury.Luxuries` | Same |

The saved parameter map was empty. The live probe read the fields above;
the parameter map evidence comes from the [closed save](002-saved-campaign-results.md).
The local SDK enum declarations establish the numeric-to-name comparisons.
The exact previously observed private-lobby counterpart is
`BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID_C`. Both cooked
definitions resolve to `BP_RobberyStoreMissionObject_C` and
`Mission.SmallHit.Robbery.Cheap_GasStation`. They share subtype, lighting,
backdrop, tile environment, objective-completion flag, stealth mode and
supported loot. The selected loot tag is present in both cooked rows.
Bonus objective presets differ.
[001-N5 lobby evidence](../experiments/001-gas-station-lobby-results.md).

The log had no diagnostic error or busy request. All 13 save paths remained
present. Six hashes changed in the current and previous account, career and
quickplay families, the same family counts as the
[disabled control](../experiments/001-disabled-save-control-results.md).

The build-specific join can be reproduced from the repository root with
`python -B .local/source-review/002-gas-station-join.py "<GAME>"`.
It reads the preserved live export, saved evidence, lobby log and cooked
rows. Joined output is in `.local/evidence/002-gas-station-handoff-2026-11-27.json`.
This is the data handoff for [POC 02 acceptance](../experiments/POC-02.md#acceptance).
