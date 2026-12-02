# Test 003-A2 results — Campaign launch metadata

- Date / revision: 2026-11-27, `0.0.3-poc03.1`. No Git metadata.
- Game / framework: Steam 25106786, UE4SS-CB 3.0.1 Patch 4 d935b5b, Lua 5.4.
- Environment: one local player, backed-up disposable campaign.
- Actual result: **Pass for metadata in both requested UI states.**
- Reproduction: [003-A2](POC-03.md#003-a2--campaign-launch-metadata).
- Evidence: `.local/evidence/003-campaign-launch-metadata-2026-11-27-UE4SS.log`,
  27,322 bytes, SHA256
  `6604AA5E85A7F8261AD301557AD52CB24A786364EC46AC93D1DD5D0E2C3F72B3`.
  Two shared reads and the preserved copy matched.

The main-menu and heist preparation batches returned the same five exact
functions, declaring owners and raw flags in 11 and 23 reported ms. Both
batches completed. The maintainer reported completion. The mission name and
hitch assessment were unavailable. The log contained zero diagnostic errors,
framework error markers or script-hook registrations.

| Function | Declaring class | Raw flags |
|---|---|---|
| `StartMission` | `UMG_MetaMenu_HeisterSelection_C` (`WidgetBlueprintGeneratedClass`) | `0x0C000000` |
| `StartMission` | `/Script/BF_FrameworkBase.IGS_GameInstanceFramework` | `0x04022401` |
| `IsStandalone`, `IsServer`, `IsDedicatedServer` | `/Script/Engine.KismetSystemLibrary` | `0x14022401` each |

This establishes loaded metadata. The campaign call path, runtime parameter
marshaling and world mode remain open. The next probe reads the active
world's driver evidence through guarded properties without calling these
functions or installing hooks. [003-A3](POC-03.md#003-a3--active-world-network-evidence)
