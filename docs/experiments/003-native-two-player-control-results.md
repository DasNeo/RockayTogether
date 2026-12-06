# Test 003-B2 results — Two-player private Gas Station

- Collected 2026-11-30, `0.0.3-poc03.4`. No Git metadata.
- Host — Steam 25106786, UE4SS-CB Patch 4 d935b5b, Lua 5.4.
- Environment — Host and one invited human. Guest build and platform were
  not supplied.
- Result — **Pass for the native two-player control.** The maintainer
  reported a win. Both players returned to Missions without a lobby.
- Reproduction — [003-B2 procedure](003-native-two-player-control.md).
- Evidence — `.local/evidence/003-native-two-player-gas-station-2026-11-30-UE4SS.log`,
  28,614 bytes, SHA256
  `669166C8FB86086653089A46F59203D5987DDE8A2BC92B7E8DD4DA0396D45423`.
  Two shared reads and the preserved copy matched.

The host log qualified
`BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID_C`
and reported scenario difficulty 2, user difficulty 1 and visibility 2.
The SDK names these Medium Force, Easy and Private. Both stages completed
in 1,086 ms reported. The five metadata lookups took 35 ms and the lobby
sample took 28 ms. No diagnostic or framework error markers or hook
registrations appeared. Joining, gameplay, win and return are maintainer
observations. The host probe samples the lobby.

The maintainer reported the main objective “Rob the gas Station,” the
special objective “use at most 3 revives,” and an expected value of
33k–50k. The exact payout and post-mission session membership were
unavailable. The UI return establishes that neither player saw a lobby
after the win. Session retention and reinvite behavior remain open.

## Exact campaign counterpart

An offline comparison joined the exact observed lobby and campaign
definitions to the same FPS class and `Mission.SmallHit.Robbery.Cheap_GasStation`
scenario. The campaign's selected electronics loot is supported in both
cooked rows. The live quickplay loot selection was unobserved. The cooked
bonus-objective presets differ.
[003-A5 campaign sample](003-gas-station-standalone-results.md),
[cooked row sources](001-mission-table-source-review.md)

| Field | 003-A5 campaign Gas Station | 003-B2 private quickplay Gas Station |
|---|---|---|
| Scenario difficulty | 1, Light Force | 2, Medium Force |
| User difficulty | 0, Unknown | 1, Easy |
| Campaign-derived launch | Normal standalone campaign | Native Shops lobby |

All 13 host save paths remained. Current and previous account and
quickplay file hashes changed. Both career files matched the pre-run
backup. The comparison covers paths and bytes.

This establishes a two-player native control for the exact counterpart.
PoC03 still requires a private mission launched from the selected
campaign descriptor, with differences and outcome recorded.
[PoC03 gate](../archive/phase0-2026-11-30/POC_PLAN.md#poc-03--multiplayer-mission-launch)
