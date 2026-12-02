# Test 002-E2 results — Focused preparation and map return

- Date / revision: 2026-11-27, `0.0.2-poc02.9`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for F7, filled cache and cancellation comparison.**
  Character data pointers were unavailable in both filled slots.
- Evidence: `.local/evidence/002-focused-character-ids-2026-11-27-UE4SS.log`,
  34,016 bytes, SHA256 `B63E275048741A1178D6883BAEF3ACA47045EE3ADBCA9A39858B60EBF57673E7`.
  The live and preserved hashes matched with the game closed.

`FOCUSED_READY` appeared once. Both two-stage batches completed with no
busy requests or diagnostic or framework errors. Preparation completed in
1,062 ms, with `OWNED_SELECTION=true` and cache `224, 3, 255, 255`.
The return capture completed in 1,069 ms, with selection `false` and cache
`255, 255, 255, 255`. The slot stages took 16 and 17 ms. This confirms the
selection and cache reset in the configured cancellation sequence. It does
not establish whether the same result holds for other mission types.

Both `CharData` and `SelectedCharData` qualified as `ObjectProperty` on the
two filled slot actors. All four values were absent or invalid. The class
metadata also exposed `m_CharacterInfo`, but the probe never reached a live
character or generic ID. The result rules out those actor pointers in the
sampled preparation state. Stable crew instance IDs remain open.

All 13 `.sav` paths remained present. Six hashes changed in the same account,
career and quickplay paths as the [disabled control](../experiments/001-disabled-save-control-results.md).
The save content, semantics and attribution remain unverified.

Follow-up: [002-F](002-career-cache-results.md) observed a filled cache, matching
slot and populated ID without logging private values.
