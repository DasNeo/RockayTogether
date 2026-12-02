# Test 002-J2 results — Paperdoll backlink unavailable

- Date / revision: 2026-11-27, `0.0.2-poc02.15`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for class and field qualification. Partial for crew IDs.**
- Evidence: `.local/evidence/002-paperdoll-subclass-2026-11-27-UE4SS.log`,
  39,909 bytes, SHA256 `B6496188C572CABDAF2F7B07D0CBEFB88769413C3D478E79B409C1F5AD3D83CB`.
- Prerequisites and steps: [002-J2 procedure](002-paperdoll-subclass.md).

| Capture | Cached slots | Selection | Preparation stage | Batch |
|---|---|---|---:|---:|
| Preparation | `224, 3, 255, 255` | true | 27 ms | 1,070 ms |
| Full map | `255, 255, 255, 255` | false | 17 ms | 1,061 ms |
| Preparation | `224, 3, 255, 255` | true | 17 ms | 1,062 ms |

All six stages completed. The same-world paperdoll actors qualified against the
declaring base. Reflection identified `Menu Slot` as an `ObjectProperty` and
`CurrentHeisterData` as a `StructProperty`. The backlink was absent or invalid
for both filled slots in both preparation captures. The probe stopped each ID
branch before reading the struct. There were no candidate ID rows, busy
requests or diagnostic errors.

All 13 save paths remained present. Six hashes changed across the current and
previous account, career and quickplay files, the same count and families
observed in the [disabled control](../experiments/001-disabled-save-control-results.md).

[002-K](002-display-crew-mission-tile.md) checks the direct owned widget
reference and the selected mission's tile fields in one launch.
