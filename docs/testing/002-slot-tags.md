# Test 002-D — Preparation slot character tags

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.7`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for tag read.** Both populated slots had empty tags.
  Map return remains unverified. [002-D results](002-slot-tags-results.md).
- Prerequisites: disposable Baker's Battle campaign. The verified closed-game
  backup at `.local/backups/pre-poc02-slot-tags-2026-11-27/CrimeBoss/` contains
  132 files and 13 `.sav` files. Let Steam finish syncing. Stop on a Cloud conflict.

## Steps

1. Open Strip Mall Robbery preparation if available. Otherwise use an ordinary
   money-making heist. Record its title and the initial slot contents. With
   preparation open, press **Ctrl+Alt+F8** once and wait 15 seconds.
2. Put Baker in slot 1 and Ace in slot 2 if available. Leave slots 3 and 4 empty.
   If either heister is unavailable, record the actual names and slot positions.
   Press **Ctrl+Alt+F8** once and wait 15 seconds in preparation.
3. Use Back until the city map is visibly open. Leave the filled slots as they
   were before backing out. On the map, press **Ctrl+Alt+F8** once and wait 15
   seconds. Exit normally. Report the three UI states and keep `UE4SS.log`
   before relaunching. The agent can collect it in place.

Use the normal selection UI. Keep Ctrl+Alt+F9 untouched. Do not hire, start the
mission, advance the day or spend money. Stop if a diagnostic error appears, the
game crashes, a hitch exceeds one second, progress changes unexpectedly or a
batch fails to end after 15 seconds. See [script rollback](../installation.md).

## Expected evidence

- `BOOT version=0.0.2-poc02.7`, three completed batches and four `PREP_SLOT`
  values per qualifying capture. The owned job flag should read `false` on
  the final map to support the cancellation comparison.
- For each non-`255` cache entry, `PREP_TAG` may report the mapped gameplay tag.
  `PREP_TAG_MISSING` or `PREP_TAGS_MISSING` records absence or an unmet guard.
  No character tag is assumed to identify an individual recruit without evidence.

The log is `CrimeBoss\Binaries\Win64\UE4SS.log` in the Steam game folder.
Compare against the [002-C4 cache results](002-owned-selection-results.md).
