# Test 002-S results — Offline campaign and crew cross-check

- Date / revision: 2026-11-27, `0.0.2-poc02.16`. No Git metadata.
- Environment: Steam 25106786. Local standard-library Python read verified backup
  copies while the game was closed.
- Actual result: **Pass for the observed save format and profile-local
  campaign counter across the tested samples.** Full lifecycle and
  automatic resume authority remain unverified.
- Evidence: `.local/evidence/002-saved-evidence-2026-11-27.json` contains the
  bounded comparison results. No private save values were written to the report.

The 13 current save files had the `GVAS` header with version integers 2 and
522 and a `SaveDataCompressedBuffer` byte array. In the observed envelope,
the array's first int32 is the uncompressed byte count. The remaining bytes
form one zlib stream. Its content is a length-prefixed UTF-8 JSON string with
a terminating NUL. The reader checks metadata, byte lengths, stream end,
output bounds and JSON shape. It writes no save data.

## Campaign identity

The prior Day 5 career from the [terminal heist test](../experiments/001-heist-loss-results.md)
had attempt count **5**. All eight Day 1 copies, from the first PoC02 day and
balance backup through the latest closed-game backup, had attempt count **6**.
The value comes from `AccountSlot.sav`, at
`statistic.singleplayer[Statistics.Singleplayer.Completion.Attempts.Roguelite.Normal]`
using the serialized gameplay tag key. Both runs have active mode
`MainMenu.PlotlineSelection.Roguelite.Default` and stored difficulty `UD_Easy`.
The counter tag's `Normal` suffix stays literal. Its relation to stored
difficulty is unverified.

The career save's `metaPersistentId` changed between the backups bracketing
[002-H](002-career-revisit-results.md), although the attempt counter and
career slot matched. These results support a candidate scoped to this host
profile, career slot, tested campaign mode and attempt counter. Handling other
profiles, resets, and account/career saves from different points in time
requires further evidence. The collector uses no account identifier and
does not authorize any resume or save operation.

## Crew and mission inputs

`crewManagerData.genericCrewHeisters` contains Ace as
`Char_Gen_M_Gangster` with `genericUniqId=2` in all eight Day 1 copies.
The older campaign assigned value 2 to a hitman archetype. This independently
corroborates the [slot move](002-display-crew-slot-move-results.md) and
establishes the need for campaign scope.

Both exact Downtown Center mission definitions are present in the Day 1
save. Their saved `parameters` maps are empty. The saved Strip Mall tile
and scalars match the two [002-K live snapshots](002-display-crew-mission-tile-results.md)
using the local SDK enum declarations.

| Saved job | Tile | Scenario difficulty | Selected loot |
|---|---|---|---|
| Strip Mall | `MetaMenu.CityMap.Tile9` | `SD_LightForce` | `None` |
| Gas Station | `MetaMenu.CityMap.Tile18` | `SD_MediumForce` | `Loot.Item.Luxury.Luxuries` |

The cooked and previously observed Gas Station lobby counterpart supports
the saved loot tag. The cooked pair shares FPS class, scenario, stealth
mode and supported loot. Its bonus objective presets differ.
[002-L](002-gas-station-descriptor-results.md) verified the live Gas Station
preparation against the saved row.
[Cooked and lobby evidence](../experiments/001-gas-station-lobby-results.md).

## Reproduction

From the repository root run
`python -B .local/source-review/002-saved-evidence.py`. It reads the local
backup sets listed in that file with `002-save-envelope.py`. The envelope
reader is limited to the observed build layout. Raw backups and tools
for this dataset stay in `.local/`.
