# Test 002-L — Gas Station live and saved descriptor

- Date / revision: prepared 2026-11-27, existing `0.0.2-poc02.16`.
  No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass.** [002-L results](002-gas-station-descriptor-results.md).
  The verified backup is
  `.local/backups/pre-poc02-gas-station-descriptor-2026-11-27/CrimeBoss/`
  with 137 files, including 13 `.sav` files.
- Prerequisites: continue the same disposable Baker's Battle campaign.
  Let Steam finish syncing. Stop on a Cloud conflict.

## One capture

1. Open **Gas Station Robbery** preparation. Select Baker and Ace if available.
   If Gas Station is unavailable, report that and leave the campaign as is.
2. Press **Ctrl+Alt+F8** once and stay in preparation for **7 seconds** or
   until `BATCH_END`. Do not launch. Exit normally and keep `UE4SS.log`.

Keep F7 and F9 untouched. Stop on a crash, error, hitch over one second,
unexpected progression or no batch end within 15 seconds.
[Script rollback](../installation.md).

## Expected evidence

The full batch should identify `BP_mm_ROB_GasStation_DowntownCenter_MissionID_C`,
tile `MetaMenu.CityMap.Tile18`, scenario difficulty `2`, user difficulty
`0`, both AI tiers `128`, wanted stars `0`, intel multiplier `1` and
`Loot.Item.Luxury.Luxuries`. Record which crew slots were filled. Combine
the live descriptor with the saved and cooked rows by exact definition.
The previously captured lobby counterpart supplies its exact quickplay
definition. Launch authority and mode-specific objectives remain open.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
[Saved baseline](002-saved-campaign-results.md).
