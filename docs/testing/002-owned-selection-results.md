# Test 002-C4 results — Owned preparation slot cache

- Date / revision: 2026-11-27, `0.0.2-poc02.6`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for reading and distinguishing filled and empty cache
  values.** The post-cancellation comparison remains unverified.
- Evidence: `.local/evidence/002-owned-selection-2026-11-27-UE4SS.log`,
  55,742 bytes, SHA256 `8E0F484E0AD31DFE842A237AAD651B8B92CAEDE78B2CC687FCB6BE48A6872B76`.
  The live and preserved hashes matched with the game closed.

All three six-stage batches completed without diagnostic or framework errors.
The preparation stages took 15, 13 and 13 ms and emitted twelve slot rows.
Each resolved the exact menu-owned selection widget and qualified all four slot
widgets. The three independent captures were:

| Batch | Selected job flag | Cached IDs in slot order |
|---|---|---|
| 1 | `false` | `255, 255, 255, 255` |
| 2 | `true` | `224, 3, 255, 255` |
| 3 | `true` | `255, 255, 255, 255` |

The filled values align with the earlier reported Baker and Ace comparison.
The SDK labels `224` as `Char_Boss_Baker`, `3` as `Char_Gen_M_Gangster`, and
`255` as `Char_Unknown`. Here the visible empty slots correspond to `255`.
The generic value cannot distinguish individual gangsters. The last batch
still showed the job selected. No fourth batch was present, so this run leaves
the cache behavior after a confirmed return to the map unverified.

All 13 `.sav` paths remained present. Six hashes changed in the account,
career and quickplay paths also seen in the
[disabled control](../experiments/001-disabled-save-control-results.md).
Save semantics and attribution remain open.

Follow-up: sample the menu-slot character tag alongside the known cache and
confirm the map after cancellation. [002-D results](002-slot-tags-results.md).
