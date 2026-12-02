# Test 002-A — Campaign day and balance

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.1`. No Git metadata.
- Environment: Steam build 25106786, UE4SS-CB 3.0.1 Patch 4/d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for day/balance reads.** [002-A results](002-day-balance-results.md).
- Prerequisites: use an existing disposable Baker's Battle campaign. Keep the
  verified closed-game backup at `.local/backups/pre-poc02-day-balance-2026-11-27/CrimeBoss/`.
  It contains 126 files, including 13 `.sav` files. Source and copy hashes match.
  Let Steam finish syncing before launch. Stop if Steam presents a Cloud conflict.

## Steps

1. Launch through Steam. At the fresh main menu, press **Ctrl+Alt+F8** once.
   Keep the menu open until `BATCH_END`, or wait 15 seconds if you are not
   watching the log. This is the negative control.
2. Continue the disposable Baker's Battle campaign. Let the city map settle.
   Record its displayed day and cash balance, including the label and any
   abbreviation. If you can see an exact amount in the normal UI, record it too.
3. Press **Ctrl+Alt+F8** once on the city map. Keep the same map open for
   15 seconds. Verify the UI still shows the same day and cash balance, then
   press **Ctrl+Alt+F8** again. Hold the map for another 15 seconds. Skip these
   captures if no disposable campaign is available.
4. Exit normally. Report the displayed day and balance and any hitch, error,
   crash or unexpected progression. Preserve `UE4SS.log` before relaunching.
   The agent can collect it in place. Keep the raw log and saves local.

Do not advance the day, spend money, select a mission, or press Ctrl+Alt+F9
during this test. Stop on a crash, diagnostic error, hitch longer than one
second, unexpected progression or missing `BATCH_END` after 15 seconds. Preserve
the log and backup on failure. Follow the [rollback instructions](../installation.md)
if you need to restore the prior probe. Save restoration is outside this test.

## Expected evidence

- `BOOT version=0.0.2-poc02.1` and three batches, each with six stages.
- Main menu `CAMPAIGN_END status=NO_CAMPAIGN` or `OTHER_CONTEXT`, with no
  `CAMPAIGN_VALUE` or `CAMPAIGN_JSON` in that batch.
- On the city map, both owner pointers and scalar fields qualify. Each map
  batch emits `CAMPAIGN_END status=OBSERVED` and one `CAMPAIGN_JSON` line.
  Example shape: `CAMPAIGN_JSON {"schema":1,"day":3,"balance":12500}`.
  Compare both rows to each other and to the UI. If the UI only displays a
  rounded amount, record exact balance comparison as unverified.
- `PARTIAL` means a missing field/component or a soft limit. Retain it as evidence
  and report where it stopped. `BATCH_END status=COMPLETE` only confirms the batch
  attempted all stages. It does not certify a valid snapshot.

The log is `CrimeBoss\Binaries\Win64\UE4SS.log` under the Steam game folder.
For the configured installation, this command shows the relevant lines after exit.

```powershell
$gameLog = 'C:\Program Files (x86)\Steam\steamapps\common\CrimeBossRockayCity\CrimeBoss\Binaries\Win64\UE4SS.log'
Select-String -LiteralPath $gameLog -Pattern '\[RTPOC01\].*(BOOT|CAMPAIGN_|BATCH_END)'
```

Follow-up: compare log values to the reported UI and compare save fingerprints
with the backup. A hash difference alone cannot identify a gameplay change.
If the guard blocks the read, inspect its exact reason before proposing another capture.
