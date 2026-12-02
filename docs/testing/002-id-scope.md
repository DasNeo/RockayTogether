# Test 002-G — Career ID scope comparison

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.11`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass.** The career ID differed from the account and quickplay
  IDs in the sampled caches. [002-G results](002-id-scope-results.md).
- Prerequisites: a disposable Baker's Battle campaign. The verified backup
  `.local/backups/pre-poc02-id-scope-2026-11-27/CrimeBoss/` contains 137 files,
  including 13 `.sav` files. Let Steam finish syncing. Stop on a Cloud conflict.

## One capture on the city map

Launch through Steam and continue the disposable campaign. On the full city
map, press **Ctrl+Alt+F8** once. Stay on the map until `BATCH_END` or wait
**7 seconds** when the log is out of view. Exit normally and keep `UE4SS.log`.

Keep Ctrl+Alt+F7 and Ctrl+Alt+F9 untouched. Do not start a mission, change the
campaign or enter multiplayer. Stop on a crash, diagnostic error, hitch over
one second, unexpected progression or no `BATCH_END` after 15 seconds.
[Script rollback](../installation.md).

## Expected evidence

- `BOOT version=0.0.2-poc02.11`, one six-stage F8 batch and `CAREER_JSON`.
- The stage checks the account and quickplay cache independently if the career
  ID is present. Each `CAREER_ID_COMPARE` reports `MATCH`, `DIFFERENT` or
  `UNAVAILABLE` with a reason. The log holds no raw slot names or IDs.
- A `MATCH` establishes that the sampled caches share that value. `DIFFERENT`
  establishes a difference in this sample. Uniqueness across campaigns and
  persistence across reload remain separate questions.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
[Prior cache qualification](002-career-cache-results.md).
