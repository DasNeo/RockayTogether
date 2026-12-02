# Test 002-K2 — Ace across preparation slots

- Date / revision: prepared 2026-11-27, existing `0.0.2-poc02.16`.
  No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass.** Ace's display ID matched across slots 2 and 3.
  [002-K2 results](002-display-crew-slot-move-results.md).
- Prerequisites: use the same disposable Baker's Battle campaign. The verified
  pre-002-K2 backup is in `.local/backups/pre-poc02-display-crew-slot-move-2026-11-27/CrimeBoss/`
  and contains 136 files, including 13 `.sav` files.
  Let Steam finish syncing. Stop on a Cloud conflict.

## Two captures in the same preparation

1. Open **Strip Mall Robbery** preparation. Put **Baker in slot 1** and
   **Ace in slot 2**. Press **Ctrl+Alt+F7** once and wait **3 seconds**.
2. Move the same **Ace to slot 3**. Leave slot 2 empty. Stay in preparation.
   Press **Ctrl+Alt+F7** once and wait **3 seconds** before backing out or exiting.
   If the UI repacks slots, report the lineup it shows. Exit normally and keep
   `UE4SS.log`.

Keep F8 and F9 untouched. Do not start the mission, advance the day or edit saves.
Stop on a crash, diagnostic error, hitch over one second, unexpected progression
or no `BATCH_END` within 15 seconds. [Script rollback](../installation.md).

## Expected evidence

Both batches finish with selection true. The first yields `224, 3, 255, 255`
and a slot-2 candidate for Ace. The second should yield `224, 255, 3, 255` and
a slot-3 candidate. Compare both IDs. A completed comparison gates only
repeatability across slots in this preparation UI. Roster uniqueness and
persistence remain open.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
[Prior mixed capture](002-display-crew-mission-tile-results.md).
