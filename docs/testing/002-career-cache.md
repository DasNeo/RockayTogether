# Test 002-F — Career cache presence and slot match

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.10`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for career cache qualification.** The main-menu
  control returned no campaign. [002-F results](002-career-cache-results.md).
- Prerequisites: disposable Baker's Battle campaign. The verified backup
  `.local/backups/pre-poc02-career-cache-2026-11-27/CrimeBoss/` contains
  136 files and 13 `.sav` files. Let Steam finish syncing. Stop on a Cloud conflict.

## Two captures in one launch

1. At the fresh main menu, press **Ctrl+Alt+F8** once. Stay on the menu until
   `BATCH_END` or wait **7 seconds** without a live log.
2. Continue the disposable campaign to the full city map. Press
   **Ctrl+Alt+F8** once and hold that screen for the same wait. Exit normally.
   Keep `UE4SS.log` and report which screens were captured and any issues.

Keep Ctrl+Alt+F7 and Ctrl+Alt+F9 untouched for this test. Do not open mission
preparation, advance the day, spend money or alter saves. Stop on a crash,
diagnostic error, hitch longer than one second, unexpected progression or
missing `BATCH_END` after 15 seconds. See [script rollback](../installation.md).

## Expected evidence

- `BOOT version=0.0.2-poc02.10` and six stages per completed F8 batch. Stage four
  is `career_cache`. The fresh menu should report `CAREER_END status=NO_CAMPAIGN`
  and no `CAREER_JSON` row. The map tests the world and save manager ownership path.
- When both the manager and cached save qualify, expect `CAREER_JSON` with
  `filled`, `configured_slot_present`, `cached_slot_present`, `slot_match` and
  `persistent_id_present`. A missing cache, mismatched owner or limit is an
  explicit result. This run emits only boolean values for private fields.
- Presence and equality within one capture do not establish a stable campaign
  ID, persistence or freshness. Record the status before considering a follow-up.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
