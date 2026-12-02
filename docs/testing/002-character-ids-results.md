# Test 002-E results — Empty samples and busy requests

- Date / revision: 2026-11-27, `0.0.2-poc02.8`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Partial.** The one completed batch read four empty cache
  slots and did not enter the character data branch. A second request arrived
  while the batch was running. No return-to-map sample was recorded.
- Evidence: `.local/evidence/002-character-ids-2026-11-27-UE4SS.log`,
  34,158 bytes, SHA256 `B73CF70D1120E0E49F8E810EA202933B4382EC5F979DA679DF6C15E589D45EFE`.
  The live and preserved hashes matched with the game closed.

The batch started at raw log time `14:03:01`. `BUSY batch pending` appeared at
`14:03:04`, before the slot stage and batch end at `14:03:06`. The batch took
5,250 ms. All six stages completed. No probe or framework error marker
appeared. `OWNED_SELECTION` was `true`. The preparation stage read four
`255` values and emitted no character data rows. The busy message records
a rejected keypress. The log does not establish which UI action happened next.

All 13 `.sav` paths remained present. Six hashes changed in the account,
career and quickplay paths also seen in the
[disabled control](../experiments/001-disabled-save-control-results.md).
File semantics and attribution remain open.

## Second attempt

The .8 retest preserved a 34,159-byte log in
`.local/evidence/002-character-ids-retest-2026-11-27-UE4SS.log`, SHA256
`CC5E1D3529DFBB430C7BB346CDD25698E869EB21D66AE1B392AA9AED90DC023D`.
All six stages completed in 5,206 ms. The second keypress arrived in the last
second and was rejected while busy. The slot stage read four `255` values.
The selection flag was true, and no diagnostic or framework error appeared.
The log only establishes that the slots were empty when stage six read them.
Both expected capture states remain unverified. The same six save paths changed.

`0.0.2-poc02.9` adds a focused key. It reads slots in stage one and the selected
job flag after a one-second delay. [002-E2 results](002-focused-character-ids-results.md).
