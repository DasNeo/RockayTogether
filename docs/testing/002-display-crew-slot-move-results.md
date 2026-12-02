# Test 002-K2 results — Ace's display ID across slots

- Date / revision: 2026-11-27, `0.0.2-poc02.16`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for Ace across slots 2 and 3.** Both batches sampled
  the same current job with selection true.
- Evidence: `.local/evidence/002-display-crew-slot-move-2026-11-27-UE4SS.log`,
  34,394 bytes, SHA256 `531E5F865CA4B6FCDFC26F766030466BAF11E335C1E9CA8D4F58EB4444FB5B3D`.
  The [snapshot exporter](../development.md#export-local-campaign-snapshots)
  produced two F7 snapshots in the same local evidence directory.
- Prerequisites and steps: [002-K2 procedure](002-display-crew-slot-move.md).

| Capture | Cached slots | Ace's `UniqGenericId` | Preparation stage | Batch |
|---|---|---:|---:|---:|
| Ace in slot 2 | `255, 3, 255, 255` | 2 | 24 ms | 1,061 ms |
| Ace in slot 3 | `255, 255, 3, 255` | 2 | 16 ms | 1,062 ms |

Slot 1 was empty in both captures. Each candidate used
`CurrentHeisterData` with `backlink=unavailable`. All four stages completed
with no diagnostic error or busy request. All 13 save paths remained present.
Six hashes changed in the current and previous account, career and quickplay
families, the same family counts as the
[disabled control](../experiments/001-disabled-save-control-results.md).

Eight saved copies of this campaign also associate ID 2 with Ace. The prior
campaign used ID 2 for a different archetype. Crew identity needs campaign
scope. Multiplayer assignment remains open. [Saved campaign evidence](002-saved-campaign-results.md).
