# Test 003-A5 results — Gas Station campaign standalone mode

- Collected 2026-11-28, `0.0.3-poc03.3`. No Git metadata.
- Game and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b, Lua 5.4.
- Environment: one player, fresh disposable Baker’s Battle career.
- Result: **Pass for the campaign mode sample.** Gas Station launched
  through the ordinary campaign UI and returned `IsStandalone=true`.
- Reproduction: [003-A4 campaign follow-up](POC-03.md#campaign-standalone-sample).
- Evidence: `.local/evidence/003-gas-station-standalone-2026-11-28-UE4SS.log`,
  38,077 bytes, SHA256
  `A8BF7D320EFB297BD5F75FB61AD78B233DCCE092A32730A63EFDCC7624CFE20B`.
  Two shared reads and the preserved copy matched.

The F8 preparation batch completed in 5,244 ms and selected
`BP_mm_ROB_GasStation_DowntownCenter_MissionID_C`. Compared with 002-L,
this career selected tile `MetaMenu.CityMap.Tile1`, scenario difficulty 1
and `Loot.Item.Electronic`. User difficulty was 0, both enemy tiers were
128, wanted stars were 0 and the intel multiplier was 1. The maintainer
reported Baker in slot 1 and Cracker in slot 2. The cached enum values
were 224 and 64. Both displayed generic IDs were `-1` with unavailable
backlinks. Slots 3 and 4 were empty.

F9 qualified the `HubGenerator_Root` gameplay world. It reported no valid
driver and returned standalone true in 14 ms. No diagnostic error markers,
framework error markers or script-hook registrations appeared. The 003-A4
private Robbery control returned false with an EOS driver. The exact
campaign mission outcome and opening objectives were unavailable. The
closed post-run copy contained a filled Day 1 career with end pending false.
[Private control](003-standalone-world-results.md)

## Offline counterpart comparison

The exact campaign ID again resolves to the same cooked FPS class and
scenario as the previously observed private Gas Station lobby. Both cooked
rows support `Loot.Item.Electronic`. Their bonus-objective presets differ.
The selected tile, difficulty and loot differ from the earlier campaign
sample despite the same definition ID. The mapping requires the live
descriptor for each attempt. [002-L](../testing/002-gas-station-descriptor-results.md)

The tested campaign launch creates a standalone world. Direct campaign
hosting remains blocked on finding a verified native session-start path
that preserves the campaign context. The next read-only experiment
qualifies the native lobby configuration and candidate function metadata.
[003-B1](POC-03.md#003-b1--native-quickplay-lobby-configuration)
