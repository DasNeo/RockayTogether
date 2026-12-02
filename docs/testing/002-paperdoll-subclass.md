# Test 002-J2 — Campaign paperdoll subclass retest

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.15`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Partial.** Class and reflected fields qualified.
  The backlink was unavailable. [002-J2 results](002-paperdoll-subclass-results.md).
- Prerequisites: use the same disposable Baker's Battle campaign. The verified
  backup `.local/backups/pre-poc02-paperdoll-subclass-2026-11-27/CrimeBoss/`
  contains 134 files, including 13 `.sav` files. Let Steam finish syncing.
  Stop on a Cloud conflict.

## Three captures in one launch

1. Open **Strip Mall Robbery** preparation. Select **Baker** in slot 1 and
   **Ace** in slot 2. Leave slots 3 and 4 empty. Press **Ctrl+Alt+F7** once and
   stay in preparation for **3 seconds**, or until `BATCH_END`.
2. Back out to the full city map. Press **Ctrl+Alt+F7** once and wait again.
3. Reopen the same preparation with the same picks. Press **Ctrl+Alt+F7** once
   and wait again. Exit normally and preserve `UE4SS.log`.

Keep F8 and F9 untouched. Do not launch a mission, advance the day or edit saves.
Stop on a crash, diagnostic error, hitch over one second, unexpected progression
or no `BATCH_END` within 15 seconds. [Script rollback](../installation.md).

## Expected evidence

- One `0.0.2-poc02.15` boot and three complete two-stage batches. Both
  filled captures should report slots `224, 3, 255, 255` and selection true.
  The map should report empty slots and selection false.
- The campaign actor qualifies against its exact declaring base. A complete
  candidate emits `PREP_CHARACTER` with `source=CurrentHeisterData`. Absent
  or mismatched data produces a reason. The map should have zero candidates.
- Compare Ace's candidate value across the two preparations. This tests
  repeatability within this UI path. Persistence and launch assignment are open.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
[Prior class-guard result](002-paperdoll-crew-results.md).
