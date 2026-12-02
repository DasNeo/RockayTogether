# Test 002-K — Display crew IDs and selected mission tile

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.16`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for tile and same-slot display IDs.** The reported
  slot move was unverified. [002-K results](002-display-crew-mission-tile-results.md).
- Prerequisites: continue the same disposable Baker's Battle campaign. The
  verified backup `.local/backups/pre-poc02-display-crew-mission-tile-2026-11-27/CrimeBoss/`
  contains 135 files, including 13 `.sav` files. Let Steam finish syncing and
  stop on a Cloud conflict.

## Three captures in one launch

1. Open **Strip Mall Robbery** preparation with **Baker** in slot 1 and
   **Ace** in slot 2. Leave the other slots empty. Press **Ctrl+Alt+F8**
   once and wait **7 seconds** in preparation, or until `BATCH_END`.
2. Back out to the full city map. Press **Ctrl+Alt+F8** once and wait again.
3. Reopen the same preparation. Keep Baker in slot 1. Put the same Ace in
   slot 3 if the UI allows it, leaving slot 2 empty. If needed, repeat the
   original lineup and report which slots you used. Press **Ctrl+Alt+F8** once
   and wait again. Exit normally and keep `UE4SS.log`.

Keep F7 and F9 untouched. Do not launch a mission, advance the day or edit saves.
Stop on a crash, diagnostic error, hitch over one second, unexpected
progression or no batch end within 15 seconds. [Script rollback](../installation.md).

## Expected evidence

- One boot and three complete six-stage batches. Filled preparations
  should produce one `MISSION_JSON` and one `MISSION_TILE_JSON` each.
  The tile row includes the same definition path, tile tag or JSON `null`,
  numeric position and random-event flag. The map control should emit neither
  row. Record the district if it is visible in the UI.
- Filled preparation slots may log `PREP_CHARACTER` with a candidate
  `generic_id` and `backlink=unavailable` or `backlink=matched`. The widget
  reference, class, same world, distinct paperdoll and matching character enum
  must qualify first. The map should have no candidate rows.
- Compare the two selected mission tile records and Ace's candidate ID. A
  matching ID supports repeatability for those picks and the tested slot
  placement. Save persistence, uniqueness among generic heisters, and the
  final launch assignment remain open.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
[Prior backlink result](002-paperdoll-subclass-results.md).
