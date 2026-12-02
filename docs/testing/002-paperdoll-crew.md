# Test 002-J — Crew IDs from preparation paperdolls

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.14`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Partial.** Map control passed. Preparation stopped at the
  campaign subclass. [002-J results](002-paperdoll-crew-results.md).
- Prerequisites: continue the disposable Baker's Battle campaign. The verified
  backup `.local/backups/pre-poc02-paperdoll-crew-2026-11-27/CrimeBoss/`
  contains 133 files, including 13 `.sav` files. Let Steam finish syncing.
  Stop on a Cloud conflict.

## Three focused captures in one launch

1. Open **Strip Mall Robbery** preparation. Select Baker in slot 1 and Ace in
   slot 2. Leave slots 3 and 4 empty. Press **Ctrl+Alt+F7** once and wait
   **3 seconds** in preparation, or until `BATCH_END`.
2. Back out to the full city map. Press **Ctrl+Alt+F7** once and wait again.
3. Open that preparation again. Select the same Baker and Ace, then press
   **Ctrl+Alt+F7** once and wait again. Exit normally and keep `UE4SS.log`.

Use the same mission throughout and leave crew assignments at the stated
positions in both preparation samples. If the mission or heister is unavailable,
report the substitution or stop if a comparable pair is unavailable. Keep F8
and F9 untouched. Do not start a mission, advance the day or change saves.
Stop on a crash, diagnostic error, hitch over one second, unexpected
progression or no batch end within 15 seconds. [Script rollback](../installation.md).

## Expected evidence

- `BOOT version=0.0.2-poc02.14` and three two-stage batches. The two preparation
  captures should report `224, 3, 255, 255` and `OWNED_SELECTION value=true`.
  The map should report all empty slots and `OWNED_SELECTION value=false`.
- The candidate log is `PREP_CHARACTER` with `source=CurrentHeisterData`.
  It requires the paperdoll and menu-slot actor to belong to the campaign
  world, a matching backlink and a matching cached enum. A missing link or
  mismatched value produces an explicit absence reason for the slot.
- Compare Ace's numeric generic ID across both preparation captures. An equal
  value supports repeatability in this UI path. Uniqueness between generic
  heisters, persistence across game restarts, and launch assignment remain open.
  The empty map control should produce zero paperdoll candidate rows.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
The prior actor-pointer checks are in [002-I results](002-mission-descriptor-results.md).
