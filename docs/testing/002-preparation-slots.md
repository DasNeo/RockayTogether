# Test 002-C4 — Owned preparation slot cache

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.6`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB 3.0.1 Patch 4/d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for slot reads.** Cancellation remains unverified.
  [002-C4 results](002-owned-selection-results.md).
  [002-C3](002-widget-metaclass-results.md) verified the menu class. The
  active-screen pointer yielded no valid value. This run uses its owned
  heister selection widget.
- Prerequisites: use the disposable Baker's Battle campaign. The verified
  closed-game backup at `.local/backups/pre-poc02-owned-selection-2026-11-27/CrimeBoss/`
  holds 131 files, including 13 `.sav` files. Let Steam finish syncing. Stop on
  a Cloud conflict.

## Steps

1. Launch through Steam and continue the disposable campaign to the city map.
   Press **Ctrl+Alt+F8** once and hold the map for 15 seconds.
2. Open Strip Mall Robbery preparation again if available. Otherwise use another
   ordinary money-making heist. Record the mission title and the initial slot
   contents. Press **Ctrl+Alt+F8** once and hold preparation for 15 seconds.
   Skip the preparation captures if no ordinary heist is available.
3. If all slots start empty, select Baker in slot 1 and Ace in slot 2 through
   the normal preparation UI. Leave slots 3 and 4 empty. If either heister is
   unavailable, record the heisters you can select and their slot positions.
   Press **Ctrl+Alt+F8** once and hold preparation for 15 seconds. If the
   initial capture already showed selected heisters, skip this extra capture.
4. Back out to the city map. If step 2 ran, press **Ctrl+Alt+F8** once and hold
   the map for 15 seconds. Exit normally and keep `UE4SS.log` before relaunching.
   Report the slots and any error, hitch or unexpected progression. The agent
   can collect the log in place.

Keep Ctrl+Alt+F9 untouched. Do not start a mission, hire crew, advance the day
or spend money. Stop on a crash, diagnostic error, hitch longer than
one second, unexpected progression or no `BATCH_END` after 15 seconds.
See [script rollback](../installation.md) if needed.

## Expected evidence

- `BOOT version=0.0.2-poc02.6` and six stages per completed batch. The last
  stage is `preparation_slots`. It samples the menu's owned selection widget.
- City map captures may return `PREP_SLOT` values from a hidden widget. Keep
  those rows for comparison with the selection flag and preparation samples.
- Each qualifying capture emits up to four `PREP_SLOT` rows with the position
  and raw cached character value. Compare the empty and filled captures with the
  reported slot order. The local enum labels Baker as `224` and unknown as
  `255`. Ace and empty-slot behavior require live comparison. The probe
  records raw cache values without assigning character names or a count.
- A missing field, widget or limit can return `PARTIAL`. A guard mismatch or
  binding failure ends the batch with `ERROR`. Record the exact reason.

The log is `CrimeBoss\Binaries\Win64\UE4SS.log` under the Steam game folder.
