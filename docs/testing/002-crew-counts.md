# Test 002-B — Owned campaign crew counts

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.2`. No Git metadata.
- Environment: Steam build 25106786, UE4SS-CB 3.0.1 Patch 4/d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for lengths.** `HeistersOnJob` differed from the
  displayed preparation picks. [002-B results](002-crew-counts-results.md).
- Prerequisites: reuse the disposable Baker's Battle campaign if available.
  The closed-game backup at `.local/backups/pre-poc02-crew-counts-2026-11-27/CrimeBoss/`
  has 127 files, including 13 `.sav` files. The copy and source hashes match.
  Let Steam finish syncing. Stop if there is a Cloud conflict.

## Steps

1. Launch through Steam and continue the disposable campaign. Let the city map
   settle. Record the displayed Day, Cash, Team and Army values. Press
   **Ctrl+Alt+F8** once and keep the map open for 15 seconds.
2. If a standard money-making heist is available, open its preparation screen
   through the normal UI. Record the mission title and any displayed selected
   crew count. Leave the crew as offered. Press **Ctrl+Alt+F8** once and hold
   the screen for 15 seconds. Skip this step if no suitable mission is available.
3. Back out and exit normally. Report the UI values, which states you captured,
   and any hitch, error or unexpected progression. Keep `UE4SS.log` available
   before relaunching. The agent can collect it in place.

Keep Ctrl+Alt+F9 untouched. Do not start the mission, change the crew, advance
the day or spend money. Stop on a crash, diagnostic error, hitch longer than
one second, unexpected progression or no `BATCH_END` after 15 seconds. Preserve
the log and backup and use [script rollback](../installation.md) if necessary.

## Expected evidence

- `BOOT version=0.0.2-poc02.2` and six attempted stages in each completed batch.
- `CREW_END status=OBSERVED` and one `CREW_COUNT` row each for `CrewHeisters`
  and `HeistersOnJob` if both arrays qualify. Compare the lengths with the
  reported Team and preparation state. Zero is a valid observed length. UI
  equivalence remains an empirical question.
- `CAMPAIGN_JSON` continues to report day and balance. The existing mission
  identity stage may identify the preparation's selected definition. Each stage
  has its own capture window.
- `PARTIAL` records missing metadata, a missing component or a budget limit.
  `ERROR` ends the batch. Collect the precise cause before changing the probe.

The log is `CrimeBoss\Binaries\Win64\UE4SS.log` under the Steam game folder.
The [002-A report](002-day-balance-results.md) has the prior UI and save baseline.
Only lengths are sampled. Character IDs, equipment, Team capacity and Army
ownership require separate evidence.
