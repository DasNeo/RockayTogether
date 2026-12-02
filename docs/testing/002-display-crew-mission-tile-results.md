# Test 002-K results — Repeatable crew display IDs and mission tile

- Date / revision: 2026-11-27, `0.0.2-poc02.16`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for the Strip Mall tile and same-slot display IDs.**
  Ace's reported move to slot 3 was unverified in the log.
- Evidence: `.local/evidence/002-display-crew-mission-tile-2026-11-27-UE4SS.log`,
  74,389 bytes, SHA256 `87B175275F5091C4712138547DD4A5E98E453346D15ACAA7C381246E20D2B7F8`.
  The local snapshot export is `.local/evidence/002-display-crew-mission-tile-2026-11-27-snapshots.json`.
- Prerequisites and steps: [002-K procedure](002-display-crew-mission-tile.md).

| Batch | Selection reads | Slots | Evidence | Elapsed |
|---|---|---|---|---:|
| 1 | True, true | `224, 3, 255, 255` | Baker displays `-1`, Ace displays `2` in slot 2 | 5,170 ms |
| 2 | False, false | All `255` | Full map control, no candidate or mission rows | 5,168 ms |
| 3 | True, true | `224, 3, 255, 255` | Same two candidate values in slots 1 and 2 | 5,158 ms |
| 4 | True, false | All `255` | Mixed capture, no mission or crew candidate row | 5,174 ms |

Both selected snapshots returned the same mission descriptor and tile
`MetaMenu.CityMap.Tile9`, with position `-1` and random-event flag `false`.
Both display candidates reported `backlink=unavailable`. The values support
repeatability on the same preparation slots within one process. The meaning
of Baker's `-1`, roster uniqueness and final assignment remain unverified.

The maintainer reported that the final capture used slot 3 for Ace. The log's
first selection check was true, then the same job's flag was false 3 seconds
later. The delayed crew sample found four empty slots. The cause of the
change is unknown. The exporter labels this batch `MIXED_SELECTION` and
suppresses the assembled snapshot.

All four batches and 24 stages completed. The selected mission stages took
41 and 33 ms. The live campaign samples all returned day 1, balance 135000,
roster length 5 and on-job length 0. There were no busy requests or diagnostic
errors. All 13 save paths remained present. Six hashes changed across the
account, career and quickplay families, matching the family counts of the
[disabled control](../experiments/001-disabled-save-control-results.md).

An offline cooked-row check resolved the exact campaign definition and its
Downtown Center quickplay counterpart to the same FPS class and scenario.
Campaign stealth is `NotAvailable` and quickplay stealth is `Supported`.
The Downtown Canal row shares both class and scenario and changes the backdrop.
[Cooked row review](../experiments/001-mission-table-source-review.md#strip-mall-downtown-center).

[002-K2](002-display-crew-slot-move.md) uses the shorter F7 path with two
captures in one preparation to isolate slot movement.
