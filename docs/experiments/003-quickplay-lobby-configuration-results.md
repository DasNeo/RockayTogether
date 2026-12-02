# Test 003-B1 results — Native quickplay lobby configuration

- Collected 2026-11-28, `0.0.3-poc03.4`. No Git metadata.
- Game and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b, Lua 5.4.
- Environment: one local player, one private Shops lobby. The maintainer
  reported Strip Mall Robbery. The mission was left at the lobby.
- Result: **Pass for configuration and function metadata.** The exact Gas
  Station live comparison remains open.
- Reproduction: [003-B1 procedure](POC-03.md#003-b1--native-quickplay-lobby-configuration).
- Evidence: `.local/evidence/003-native-quickplay-configuration-2026-11-28-UE4SS.log`,
  29,002 bytes, SHA256
  `3B8AF0B3EC0AF472D861FEAB24F3F85FF62A1393BA4EFE84CC45F64676E3EC8D`.
  Two shared reads and the preserved copy matched.

The paired stages completed in 1,101 ms reported. The configuration stage
qualified the manager in 31 ms and observed the definition
`BP_Quick_mm_ROB_Multistore_DowntownCanal_1_MissionID_C`. Scenario difficulty
was 2, user difficulty 1 and lobby visibility 2. The SDK names these
`SD_MediumForce`, `UD_Easy` and `Private`. No diagnostic or framework
error markers or script-hook registrations appeared.

The cooked Downtown Canal row shares the FPS class with Gas Station and
has a different scenario. Compared with the campaign Strip Mall Downtown
Center row, it shares the Strip Mall scenario but has `CanalMiddle` instead
of `AllRandom` backdrop and `Supported` instead of `NotAvailable` stealth.
This reinforces the exact-definition requirement before comparing generated
fields. [Existing cooked row comparison](001-mission-table-source-review.md#strip-mall-downtown-center)

## Function metadata and cooked cross-check

All five functions resolved to the exact quickplay manager Blueprint
declaring class in 49 ms. The local offline check located one Zlib-compressed
cooked manager package, validated its export bundles and read the selected
UFunction trailers. All five raw flags agree with runtime:

| Function | Raw flags |
|---|---|
| `SetCurrentJob` | `0x0C420800` |
| `SetCurrentJobDifficulty` | `0x0C020000` |
| `SetMissionConfiguration` | `0x0C020000` |
| `SetCurrentMissionUserData` | `0x0C820000` |
| `DEBUG_SetCusomMissionData` | `0x0C820000` |

Reproduce with `python -B .local/source-review/003-quickplay-exports.py "<GAME>"`
from the workspace root. The check prints flags, serialized sizes and
parameter directions. It validates the serialized property and script
boundaries, then skips the Blueprint instructions. It writes no packages.
Live call order and effects remain open.
[UE4 export bundles](https://github.com/FabianFG/CUE4Parse/blob/master/CUE4Parse/UE4/Assets/IoPackage.cs),
[UFunction serialization](https://github.com/FabianFG/CUE4Parse/blob/master/CUE4Parse/UE4/Objects/UObject/UFunction.cs)

All thirteen `.sav` paths remained. Four hashes changed in the current
and previous account and quickplay files. The career files matched the
backup. These are byte comparisons.

F9 remains a read-only diagnostic on the installed revision. The later
[003-B2 control](003-native-two-player-control-results.md) supplied live
Gas Station lobby settings and a native two-player win. Safe mutation,
generated loot and campaign-derived completion remain open.
