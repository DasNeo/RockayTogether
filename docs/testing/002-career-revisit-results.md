# Test 002-H results — Career ID changed after Continue

- Date / revision: 2026-11-27, `0.0.2-poc02.12`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for the comparison.** The ID differed within the same
  process after returning to the menu and choosing Continue.
- Evidence: `.local/evidence/002-career-revisit-2026-11-27-UE4SS.log`, 49,538
  bytes, SHA256 `D007AABFF313C092BE6FDDC6115715610885EE2BC74377B7472152D9EE2210A7`.
- Prerequisites, steps and backup: [002-H procedure](002-career-revisit.md).

| Capture | Campaign observation | Career comparison | Career stage | Batch |
|---|---|---|---:|---:|
| City map | Day 1, balance 135000 | `BASELINE` | 23 ms | 5,142 ms |
| Main menu | `NO_CAMPAIGN` | `GAP_OBSERVED` | 18 ms | 5,174 ms |
| City map after Continue | Day 1, balance 135000 | `DIFFERENT` | 18 ms | 5,144 ms |

The two map samples both reported a filled career cache, matching slot names
and a populated ID. Account and quickplay IDs differed from the career ID in each
sample. Both map samples had the same Strip Mall Downtown Center candidate and
an unselected job flag. One boot and all 18 stages were logged. No busy request
or diagnostic or framework error appeared. The probe emitted only comparison
status and presence flags for private IDs.

All 13 `.sav` paths remained present. The same six current and previous account,
career and quickplay paths changed as in the [disabled control](../experiments/001-disabled-save-control-results.md).
The current career file grew by 11 bytes. Cache freshness, file semantics and
the cause of the ID change remain open.

Exclude the cached `MetaPersistentId` as a stable campaign key across Continue.
[002-I](002-mission-descriptor.md) continues with the selected mission fields.
