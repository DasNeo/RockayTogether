# Test 002-A results — Campaign day and balance

- Date / revision: 2026-11-27, `0.0.2-poc02.1`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB 3.0.1 Patch 4/d935b5b, Lua 5.4, one local player.
- Setup: the [002-A procedure](002-day-balance.md) and its verified backup.
- Actual result: **Pass for the main-menu control and repeat day/balance reads.**
- Evidence: `.local/evidence/002-day-balance-2026-11-27-UE4SS.log`,
  55,810 bytes, SHA256 `559302FCBDD59D4E986DC4B0E02EB3E9355785C2B11D22A765E6DE9C89511169`.
  Live and copied hashes matched before and after collection with the game closed.

## Runtime and UI

All 18 stage pairs and three batches completed. No diagnostic failure, `Error`
or `Fatal` marker appeared. The main menu returned `NO_CAMPAIGN` in 19 ms and
emitted no campaign values. Both map samples passed owner, component, ancestry
and field guards and returned the same JSON after 14 and 15 ms.

```json
{"schema":1,"day":1,"balance":135000}
```

The maintainer reported Day 1, Cash 135k, Team 5/5 and Army 30/30 with no visible
change. The day matches exactly. The raw balance matches the displayed precision.
The UI's exact rounding or formatting rule and the Team and Army data sources
remain open. The maintainer supplied no separate hitch measurement.

## Save comparison

All 13 `.sav` paths remained present. Seven had identical hashes. The current
and previous account, career and quickplay files changed, the same six paths
seen in the [disabled-probe control](../experiments/001-disabled-save-control-results.md).
The before/after sizes were 8,706/8,705, 12,661/12,648, and 26,232/26,230 bytes for
the three families, respectively. These are file-level observations. Save
semantics and attribution remain unverified. The backups remain available.

Follow-up: [002-B](002-crew-counts.md) qualifies the owned crew component and
compares the reported lengths with the normal UI.
