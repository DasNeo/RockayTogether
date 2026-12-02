# Test 002-H — Career ID across a menu revisit

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.12`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for the comparison.** The ID differed after Continue.
  [002-H results](002-career-revisit-results.md).
- Prerequisites: use the same disposable Baker's Battle campaign throughout.
  The verified backup `.local/backups/pre-poc02-career-revisit-2026-11-27/CrimeBoss/`
  contains 131 files, including 13 `.sav` files. Let Steam finish syncing.
  Stop on a Cloud conflict.

## Three captures in one game process

1. Continue the disposable campaign. Press **Ctrl+Alt+F8** on the full city map.
   Wait for `BATCH_END` or wait **7 seconds** before leaving the map.
2. Use the normal option to return to the main menu while the game stays open.
   At the main menu, press **Ctrl+Alt+F8** and wait the same amount. If the UI
   only offers a full exit, stop and report that constraint.
3. Choose **Continue** for the same campaign. Once the full city map is visible,
   press **Ctrl+Alt+F8** again and wait. Exit normally. Keep `UE4SS.log` and
   report the captured states and any issues.

Keep Ctrl+Alt+F7 and Ctrl+Alt+F9 untouched. Use Continue throughout. Do not
start a mission, start a new campaign, advance the day, or alter saves. Stop
on a crash, diagnostic error, hitch over one second, unexpected progression
or no `BATCH_END` after 15 seconds. [Script rollback](../installation.md).

## Expected evidence

- `BOOT version=0.0.2-poc02.12` once and three complete six-stage batches.
- `CAREER_REVISIT status=BASELINE` on the first map, then `GAP_OBSERVED` with
  `CAREER_END status=NO_CAMPAIGN` at the main menu. The last map emits `MATCH`
  or `DIFFERENT` if the cache is filled, its slot matches and the ID is present.
- The pending comparison holds one ID string in Lua process memory. It drops
  the reference on comparison or disqualifying result. The stage logs only
  status and does not serialize the baseline.
- A match supports stability across that menu sequence. Full restart
  persistence, cache freshness and distinct-campaign uniqueness require
  separate evidence.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
[Prior cross-cache results](002-id-scope-results.md).
