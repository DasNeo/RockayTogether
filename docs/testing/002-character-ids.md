# Test 002-E2 — Focused character IDs and return to map

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.9`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for focused capture and map return.** Character data
  pointers were absent in both occupied slots.
  [002-E2 results](002-focused-character-ids-results.md).
- Prerequisites: use a disposable Baker's Battle campaign. The verified backup
  at `.local/backups/pre-poc02-focused-character-ids-2026-11-27/CrimeBoss/` has 135 files,
  including 13 `.sav` files. Let Steam finish syncing. Stop on a Cloud conflict.

## Two captures in one launch

1. Open Strip Mall Robbery preparation or another ordinary money-making heist.
   Put Baker and Ace in slots 1 and 2 if available. Leave 3 and 4 empty. Record
   the mission and names. If either heister is unavailable, record the actual
   slot order. Once the names are visible, press **Ctrl+Alt+F7** once. Hold
   the screen until `BATCH_END` or wait **3 seconds** when the log is not visible.
2. Back out with the picked heisters still in their slots. Wait until the full
   campaign city map is visible. Press **Ctrl+Alt+F7** once, hold the map until
   `BATCH_END` or wait **3 seconds**, then exit normally. Report which screens
   you captured and keep `UE4SS.log` before relaunching.

Keep Ctrl+Alt+F9 untouched. Do not hire crew, start the mission, advance the
day or spend cash. Stop if a diagnostic error appears, the game crashes,
a hitch exceeds one second, progression changes unexpectedly or a batch
fails to end in 15 seconds. See [script rollback](../installation.md).

## Expected evidence

- `BOOT version=0.0.2-poc02.9`, `FOCUSED_READY` and two two-stage batches. The
  first stage reads slots, then a one-second delay precedes the selected-job
  flag. The map sample should report `OWNED_SELECTION value=false`. Keep slot
  rows if cache IDs persist.
- If `FOCUSED_DISABLED` appears instead of `FOCUSED_READY`, preserve the log
  and report the message before repeating the test.
- `PREP_CHARACTER` rows give the source, cached enum and matching generic ID
  for any link that qualifies. `PREP_CHARACTER_MISSING` and
  `PREP_CHARACTERS_MISSING` describe absent data or an unmet guard.
- A generic ID here is only a value read. Its persistence, uniqueness and
  suitability for a campaign crew key need separate evidence.

Log: `CrimeBoss\Binaries\Win64\UE4SS.log` under the Steam game folder. The
agent can collect it locally. [Prior tag results](002-slot-tags-results.md).

To monitor captures live, run this in PowerShell after the game starts and
keep the game focused when pressing the key. `BUSY` means the keypress
was rejected. After the pending batch ends, make one fresh capture in the
intended state. Stop the monitor with Ctrl+C.

```powershell
$gameLog = 'C:\Program Files (x86)\Steam\steamapps\common\CrimeBossRockayCity\CrimeBoss\Binaries\Win64\UE4SS.log'
Get-Content -LiteralPath $gameLog -Tail 8 -Wait |
    Select-String '\[RTPOC01\] (FOCUSED_|BATCH_BEGIN|BATCH_END|BUSY|PREP_SLOT|PREP_CHARACTER)'
```
