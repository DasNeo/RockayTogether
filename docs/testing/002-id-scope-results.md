# Test 002-G results — Career ID differs from other caches

- Date / revision: 2026-11-27, `0.0.2-poc02.11`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for the cross-cache comparison.** Both populated
  comparison IDs differed from the career ID.
- Evidence: `.local/evidence/002-id-scope-2026-11-27-UE4SS.log`, 34,771 bytes,
  SHA256 `F4FC6B3FFD1C130238107CC8E77E8BE306B6012DB995E74D3FFDB1667F20E56D`.

The single six-stage batch completed in 5,187 ms. The career stage took 18 ms
and reported a filled cache, matching slot names, and a populated ID. Both
account and quickplay pointers and their mapped structs qualified. The stage
logged `DIFFERENT` for both. No raw ID, busy request, or diagnostic or
framework error marker appeared.

All 13 `.sav` paths remained present. Six hashes changed in the same account,
career and quickplay paths as the [disabled control](../experiments/001-disabled-save-control-results.md).
File semantics and attribution remain open.

The comparison establishes different values for these save families in this
sample. Scope across separate campaigns remains open. A later menu return and
Continue produced a different career ID within one process. [002-H results](002-career-revisit-results.md).
