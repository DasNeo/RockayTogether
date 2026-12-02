# Test 002-D results — Character tags empty during preparation

- Date / revision: 2026-11-27, `0.0.2-poc02.7`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for reading the mapped tag.** Neither filled slot
  supplied an identity tag. No confirmed map return was sampled.
- Evidence: `.local/evidence/002-slot-tags-2026-11-27-UE4SS.log`,
  45,682 bytes, SHA256 `5969470AB6601EDBA35EAB67BDABB149AC7D8A4CB124A0048113B9BF3295D46F`.
  The live and preserved hashes matched with the game closed.

Both six-stage batches completed with no diagnostic or framework errors.
The first read cached IDs `224, 3, 255, 255`. Both populated widgets resolved
valid `MenuSlot` actors in the game state's world. `SelectedCharTag` qualified
as `StructProperty` and its `TagName` returned `None` in both slots. The
second read `255, 255, 255, 255` and skipped character tag checks. The stages
took 16 and 15 ms. Both batches showed the mission selected. The planned
third capture is absent from the log and cancellation remains unverified.

All 13 `.sav` paths remained present. Six hashes changed in the same account,
career and quickplay paths as the [disabled control](../experiments/001-disabled-save-control-results.md).
Hash changes leave save semantics and attribution open.

The SDK declares `CharData` and `SelectedCharData` on the now-observed menu
slot actor. The alternate probe reads the linked character's declared
`m_CharacterInfo.UniqGenericId` after comparing its `ID` with the slot cache.
[002-E procedure](002-character-ids.md).
