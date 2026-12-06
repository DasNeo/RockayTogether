# 009 — Mirror every campaign manager in place

2026-12-03. Solo, one PC. Timebox 2 hours. Issue #2 (A3).

## Question

006's clean reload (F11) mirrors cash and jobs from a swapped career without a level reload.
Does the same work for the other managers: crew, day, army, heat, tiles, stash, and later goals
and story state?

**Pass:** for each changed area we know whether it shows the swapped value on the map
(at once, after opening its screen, or not at all), and which manager `Load` calls error.

## Setup

- Backup of the whole save root, hash-verified (149 files):
  `.local/backups/pre-009-mirror-2026-12-03/`.
- Live career: `.local/saves/weaken1-hielo-day5.sav` (day 5, 343,499 cash).
- `edited.sav` in the mod folder (source `.local/mirror-2026-12-03/`): the same career with
  - cash 1,234,567 (control, shown to work in 006);
  - day 6;
  - army 150 (available 96);
  - heat state Low (was VeryHigh);
  - Mozart removed from the crew;
  - Tile 2 owned by Baker (was Cagnali);
  - stash gold 999,999.
- RockayLiveSync 0.4.0:
  - Ctrl+Shift+F12 does F11 plus `Load(LoadFromSaveFile)` on the blackmarket, crew, daily,
    player, goal, random event, city map, war, heat, boss level and stash managers. Then it fires
    every UI event whose name ends in `Updated` or `Changed`, and logs the full list of UI
    event functions.
  - Ctrl+Shift+F8 loads the event manager (story graphs) alone, kept apart in case it hangs.

## Steps (maintainer)

1. Start the game, Continue, wait on the city map.
2. Press Ctrl+Shift+F12. Check the map: cash, day, army, heat, Tile 2's colour.
3. Open the crew screen (is Mozart gone?) and the stash (is gold 999,999?).
4. Press Ctrl+Shift+F8 and say whether anything changes or hangs.
5. Quit to desktop. I restore the backup.

## Round 1 (0.4.0, 18:05 local)

- Every manager `Load` ran without error except the goal manager's (as in 006).
- **Shown at once:**
  - cash 1,234,567;
  - day 6;
  - Mozart gone from the crew;
  - Tile 2 (South Edgewood) blue for Baker;
  - stash precious metals $840k, which is (999,999 gold + 121,136 silver) × 0.75 market value.
- **Not shown:** heat (five boxes, though the data went from state 5 to 2) and army (77).
  14 UI events errored, including `PlayerHeatStateChanged`, `PlayersArmyAmountUpdated` and
  `Event Territory Gang Changed`, because they take parameters and were called without any.
- **Every turf-war icon doubled.** The duplicates stayed after switching screens.
- F8 (event manager `Load`) ran without errors and showed no change. That's expected: the test
  save has the same story state.

## Round 2 (0.4.1, 18:12): find the duplicate icons

The Milton Rey icon count went 1 → 2 (full run), stayed at 2 without the city map `Load`, then
rose to 3 without the war `Load` and 4 without `RefreshAllTiles`.

**So the city map `Load` adds them.** The export shows why: it calls `MapTile::SetMissions` with
every mission on each tile. The job `Load` had already created fresh turf-war objects, while the
old ones in `TurfWarsOnMap` were never removed.

Reading UFunction parameters with `ForEachProperty` returned nothing, and every `Load` showed
up as `Load()`. The ModKit export gave the screen paths instead:
- `BP_CityMap.UpdateHeatAndInvestigation()` redraws heat from the heat manager.
- The top bar listens to `PlayersArmyAmountUpdated(InAllSoldiersAmount, InAvailableSoldiersAmount)`.

## Round 3 (0.4.2, 18:16): PASS

Changes in 0.4.2:
- F12 removes every turf war (`RemoveJob`, as the game's `DestroyTurfOnTile` does) before the swap.
- After the loads it calls `UpdateHeatAndInvestigation`, and `PlayersArmyAmountUpdated(150, 96)`
  with counts from `edited.txt`.

Log: 8 turf wars removed, 8 back after the load, army counts sent. The maintainer: "worked".
Heat and army updated, icons are single, and a second F12 doesn't double them. The second press
removed 7 of 8 turf wars and still left 0, so one is probably listed twice; not visible.

The goal manager `Load` still errors, even without an argument. Saves restored from the backup
afterwards; all hashes match.

## Result

| Area | Live? | How |
|---|---|---|
| Cash, jobs | yes | 006 |
| Day | yes | daily manager `Load` |
| Crew | yes | crew manager `Load` |
| Stash | yes | stash manager `Load` |
| Tile owners | yes | city map + war `Load`, after removing turf wars |
| Turf wars | yes | remove all first, then reload |
| Heat | yes | heat `Load` + `BP_CityMap.UpdateHeatAndInvestigation()` |
| Army | yes | player `Load` + `PlayersArmyAmountUpdated(all, available)` |
| Black market, random events, boss level | `Load` ok, not checked on screen | |
| Goals | **no** | `BP_GoalManagerComponent:Load` errors |
| Story graphs | `Load` ok, unverified | event manager `Load` (F8) |

Everything a guest sees on the map mirrors without a level reload, except goals and story state.
The army counts must come from the host. Reading them from the player manager is still open
(`Army` read back as an object).

## Next step

(Done in rounds 4–5 below; what is still open is under "Result, updated".)

Goals and story state: find why the goal manager `Load` errors (likely a parameter or return
value UE4SS can't handle; the ModKit export of `BP_GoalManagerComponent.Load` shows it), and
test with a save whose story state differs.

## Round 4 (0.4.3): goals

**Why the goal reload failed:** `BP_GoalManagerComponent.Load(StartUpMode)` returns
`HiddenGoalsData`, a TMap from the save, which UE4SS cannot take. The game itself calls it through
the custom event `Initialize(StartUpMode)`, which runs `Load` and then
`PrepareHiddenGoals(HiddenGoalsData)` and returns nothing. 0.4.3 calls `Initialize(0)` instead.

**Test:** the live career is Hielo day 5, and the swap target is the whole `gas-station-day1`
career, as a guest would receive a different career. The two differ in:

| | Hielo (live) | Gas Station (swap) |
|---|---|---|
| Primary goal progress | task 2 = 1, task 3 = 22 | task 2 = 0, task 3 = 2 |
| Finished / seen goals | 3 / 28 | 0 / 0 |
| Running plotline | The Hidden Vault flow | none |
| Day, cash | 5, 343,499 | 1, 135,000 |
| Crew | Runway, Cracker, Mozart, Silver, Baker | Ropes |
| Baker tiles | 22 | 2 |
| Army, heat | 77, VeryHigh | 30 (sidecar), VeryLow |

### Round 4 result (0.4.3, 18:21)

- The goal reload now runs without error (`Initialize`).
- **The primary goal is listed twice, once with the old progress (22) and once with the new.**
  `Initialize` appends the loaded goals to `CurrentGoals` and never clears the old ones.
- The Goals screen offers to set another goal. The Gas Station career doesn't
  offer that on day 1, so it came from the duplicate goal.
- Crew: Baker, Cracker, Ropes, Slash, Smokey. The Gas Station save has Ropes (unique) and
  Slash and Smokey (generic), and Cracker among the unlocked characters. A fresh campaign also shows Baker,
  Cracker and three random recruits, so the default crew is not all in `uniqueCrewHeisters`;
  the mirrored crew is plausible.
- Everything else matched the Gas Station career: day 1, 135,000 cash, its four jobs, 3 turf
  wars, heat state 1.

## Round 5 (0.4.4): clear the old goals first

F12 now, before the swap:
1. resets each old goal's story graph with `Remove And Reset GoalGraphBy Goal Ref`, which deletes
   it from the event manager's graph pool;
2. empties `CurrentGoals`;
3. then runs `Initialize`.

Result (18:26): the maintainer reported "worked": the primary goal is listed once, with the Gas
Station progress. Log: `goals cleared 1 -> 0`, then 1 goal after `Initialize`. F8 (event
manager `Load`) afterwards ran without error. The Hidden Vault plotline was running in the Hielo
career and not in Gas Station; nothing visible broke, but whether its graph stopped is not
checked. Saves restored from the backup; all hashes match.

## Result, updated

Goals now mirror too: reset the old goal graphs, empty `CurrentGoals`, then
`BP_GoalManagerComponent.Initialize(0)`. A whole different career swaps in without a level
reload, with one goal and the right map, crew, cash, day, heat and army.

Still open for #2:
- **Story graphs and plotlines:** the event manager `Load` runs, but nobody has checked that a
  running plotline stops or starts with the swap. That needs a save pair where a story step is
  visibly different, such as an active story job.
- **Army counts** come from a sidecar file; they have to come from the host.
- Black market, random events and boss level reload without errors but weren't checked on screen.
