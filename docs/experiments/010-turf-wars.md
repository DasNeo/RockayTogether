# 010 — Turf wars through the bridge

2026-12-03. Solo, host only. Timebox 2 hours. Issue #8 (D1).

## Question

Can a campaign turf war be played from a quickplay lobby and its result applied to the
campaign, so the tile changes hands as after a normal turf war?

**Pass:**
- the lobby opens with the turf war's level;
- the mission plays to a win;
- after Continue the host is back on the map, and the tile belongs to Baker;
- the turf-war marker is gone.

## What the data says

- The campaign has 17 turf-war mission IDs (`MetaMissions/MissionsID/TurfWar/`): attack neutral
  territory, rival attack and defence per district (CEN, CAN, BEA, H1S, H2S, HIG), and the
  last-tile attack per gang.
- Quickplay has no turf wars, so there's no twin. They go the same way story jobs did in 004:
  the lobby is opened with the campaign mission ID itself (RockayStoryProbe F11).
- Turf wars are not in `JobsOnMap` but in `TurfWarsOnMap`. They aren't saved: the city map
  rebuilds them per tile on every load (`Spawn Correct TWMission On Tile`), and several tiles
  can have the same mission ID.

## Change

- **RockayStoryProbe 0.1.9:** F7 records the current job's tile (`GetOwningTile`) in
  `candidate.txt`, and F11 passes it to the bridge's `wanted.txt` as `tile=`.
- **RockayBridge 0.13.0:** to find the campaign job after the return, the bridge also searches
  `TurfWarsOnMap` and prefers the job on the wanted tile. The log line is
  `MAP_JOB <id> in <list> tile=<tile> wanted=<tile>`.

## Steps (maintainer)

Career: `.local/saves/weaken1-hielo-day5.sav` (backup `.local/backups/pre-010-turfwar-2026-12-03/`).

1. Continue, and open a turf war's preparation on the map. Note the district.
2. Press Ctrl+Alt+F7 and wait a few seconds for the dump.
3. Quit to the title screen, press Play, then Ctrl+Alt+F11. An Invite Only lobby should open.
4. Start, win (Ctrl+Alt+F10 for an instant win), and press Continue on the debrief.
5. Back on the map, check the district's owner and the turf-war marker.

## Round 1 (0.13.0 / 0.1.9, 17:46–17:49 UTC): apply PASS, mission empty

Rival attack on Rockay Port (`TerritoryRivalAttack_Prototype_H2S`, Tile 22, ICE).

- F11 created the lobby from the campaign ID: `META_TurfWar`, level
  `BP_WarzoneAttackMissionObject`, scenario `WarzoneAttack.Prototype`.
- **The mission had no enemies and no allies.** Quickplay's debrief showed a 600k win.
- The bridge captured payout 0, returned on Continue and found the job:
  `MAP_JOB … in TurfWarsOnMap tile=Tile22 wanted=Tile22`. The apply ran with 0 money.
  Cash stayed 343,499, and **the tile changed to Baker**.

**Why it was empty:** before launch, the campaign job manager's `SetupFPSDataWarzone` sends the
numbers with the static `IGS_MetaTransferHandler.SetMetaData`:
- `ApplyPlayerSoldierAmount` sends `MetaData.SmallHit.WZA.Heisters.Amount`, from
  `META_TurfWar.GetPLayersSoldiersAmount`;
- `ApplyEnemyStrength` sends `…Enemy.Amount`, `…Enemy.SpawnAmount` and
  `…Heisters.SpawnAmount`, from `BP_CityMapComponent.GetAiArmySizeOnTile`.

The `WZD` tags are for defence. Quickplay's own `GetMetaMissionFPSData` sets none of these.

## Round 2 (RockayStoryProbe 0.2.0): send the warzone numbers

- **F7** calls the campaign job manager's `ApplyPlayerSoldierAmount` and `ApplyEnemyStrength` for
  the open turf war, catches the values with a hook on `SetMetaData`, and writes them to
  `candidate.txt` as `turf_meta`.
- **F11** sends them again with `SetMetaData` before the lobby opens.
- The log lines are `TW … captured=…` (F7) and `TW SetMetaData <tag>=<n> ok=` (F11).

Result: **the game hung** on quitting to the title screen after F7. UE4SS registered a native
hook for the static `SetMetaData`, then logged "no function map entry" for the next Blueprint call
(`ApplyPlayerSoldierAmount`). F7 never finished. Native hooks on these static functions are out.

## Round 3 (RockayStoryProbe 0.2.1): read the numbers directly

No hook. F7 reads, for the open turf war:
- `GetPLayersSoldiersAmount()`;
- the war tile's gang (`BP_CityMapComponent.GetEnemyGangFromTurfMission`);
- `GetAiArmySizeOnTile(tile, gang)`: army size and how many of each side spawn at once.

The out parameters are read through a table, and F11 sends the values as before. The log lines
are `TW enemy gang …`, `TW army …` and `TW … meta=…`.

Result (18:01–18:03): no enemies, and the tile changed to Baker again.
- Both city-map calls failed in UE4SS: `GetEnemyGangFromTurfMission` and `GetAiArmySizeOnTile`,
  which have several out parameters.
- `GetPLayersSoldiersAmount` read 0. Soldiers are probably only assigned later in the
  preparation.
- So F11 sent only `WZA.Heisters.Amount = 0`.

## Round 4 (RockayStoryProbe 0.2.2): fixed numbers

Second attempt without new information on the real values, so the question changes: do these
values reach the level at all? F7 fills the missing values with fixed numbers:
- `Heisters.Amount` 20 and `Heisters.SpawnAmount` 6 (your soldiers);
- `Enemy.Amount` 30 and `Enemy.SpawnAmount` 8.

If enemies spawn, the transfer works and only the real values are missing. If not, quickplay
drops or resets them, and turf wars need another route.

Result (18:05): **no enemies**, although all four values were sent with `ok=true` before the lobby
opened. Saves restored from the backup afterwards; all hashes match.

## Result

| Part | Works? |
|---|---|
| Lobby from the turf war's campaign ID | yes, with the warzone level and scenario |
| Win → back to the campaign → apply | yes: the job is found in `TurfWarsOnMap` on the right tile, and the tile goes to Baker |
| Money | 0 credited; a turf war pays through the tile, not cash (unchecked against a normal turf war) |
| A playable fight | **no**: no enemies or allies, even with fixed numbers |

Sending the warzone numbers at F11 doesn't reach the level. Possible reasons, untested:
- quickplay clears the meta data map between the lobby and the level;
- the level also needs what the campaign puts into the transfer structs (enemy gang variation
  and AI tiers in `Meta2FPS`, the warzone loadout in the shared data), which quickplay's
  `GetMetaMissionFPSData` fills from the mission row instead.

Both are deeper than this timebox, after two attempts that gave no new information on the
values themselves.

## Next step

Needs the maintainer's call:
- **Play turf wars solo for the MVP.** The host plays them in the campaign as usual, and the guest
  only sees the result through the mirror (#2).
- **Keep digging.** Set the values later, when the warzone level loads in quickplay, and fill the
  enemy gang and tiers in the transfer structs. That's at least one more experiment.
