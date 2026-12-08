# 018 — Do story plotlines mirror with the swap?

2026-12-08. Solo, one PC. Timebox 2 hours. Issue #2 (A3), last open point. Branch
`feature/2-story-mirror` (from `main`, RockayLiveSync 0.5.1-story).

## Question

009 mirrors a whole career in place, and the event manager `Load` (Ctrl+Shift+F8) runs without
error. Does it really replace the running story graphs and plotlines, or do the old career's
graphs keep running?

**Pass:** after F12 + F8 and a quit, the career the game writes back has the swapped career's
story state (`eventManagerData`), not the old one's, and nothing hangs.

## How we can tell

The save keeps story state in `eventManagerData`: every graph with its status and current node
ids, plus timer nodes, loop counters and `executingPlotlines`. The campaign writes the career from
its live state on EndPlay, so a quit after the mirror shows what the live event manager holds.
The two test careers differ clearly:

| | Hielo day 5 (live) | Gas Station day 1 (swap) |
|---|---|---|
| `executingPlotlines` | The Hidden Vault | none |
| Graphs only in this career | `SG_thv_TheHiddenVault_Flow` [4] | `SG_ItalianGang` [4,6,9] |
| Same graph, other nodes | 7 graphs, e.g. `SG_PrimaryGoal` [6,3,7,12,9], `SG_piano_Piano_Flow` [22] | [6,3,7,8,9], [6] |
| `eventTime` | DayMiddle | DayStart |
| Timer nodes | Piano 22, Lambo 18 | ItalianGang 9 |

0.5.1-story also logs the live event manager's story properties (names, counts, and the keys of
graph and plotline containers) before and after the F8 `Load`, so the log shows whether F12
alone already changes them.

## Setup

- Backup of the whole save root, hash-verified: `.local/backups/pre-018-story-2026-12-08/`.
  The installed RockayLiveSync (0.7.2-probe) is kept there too.
- Live career slot: `.local/saves/weaken1-hielo-day5.sav`.
- Mod folder: `edited.sav` = `.local/saves/gas-station-day1.sav`, `edited.txt` army 30/30.

## Steps (maintainer)

1. Start the game, Continue (Hielo, day 5), wait on the city map.
2. Ctrl+Shift+F12. Wait until the map shows day 1 and the Gas Station jobs.
3. Ctrl+Shift+F8. Note anything that pops up (phone call, cutscene, message) or a hang.
4. Wait about 10 s, then quit to the main menu and to the desktop.

I then decode the slot, compare it with both careers, and restore the backup.

## Round 1 (0.5.1-story, 21:16): FAIL

F12 then F8 ran without errors, nothing hung, and the map showed Gas Station. But the career the
game wrote on quit held **Hielo's story state**, with everything else from Gas Station:

- `defaultGraphValues` had 30 entries: Hielo's 15 graphs twice. No `SG_ItalianGang`, The Hidden
  Vault still at node 4, `SG_PrimaryGoal` and 6 more graphs on Hielo's nodes.
- `executingPlotlines` (The Hidden Vault), `eventTime`, timer and loop nodes, finished graphs and
  economy variables: all Hielo's. Graph variables were a merge of both.
- `statisticsManagerData` was Hielo's too: F12 never reloads the statistics manager.
- The rest matched Gas Station (black market and crew differ only in re-rolled weapon prices).

The log explains it. The live event manager's `Graphs` array went from 15 to 30 on F8, so its
`Load` adds graphs and keeps the old ones. And F8 loaded Hielo's graphs again, so by then the
cached career already held the old story state (something during F12 saved the live event
manager back into it). Its TMap properties (`ExecutingPlotlines`, timers) can't be read from
UE4SS (`unreadable`).

## Round 2 (0.5.2-story)

- F12 deletes every old graph from the pool first: `DeleteGraphFromPool(graph asset)`, as the
  goal manager does; if graphs are left, it empties `Graphs`. It logs a graph's properties.
- Right after the swap and cache clear it loads the event manager first, as the game does
  (it initialises the event manager just after the day manager).
- It loads the statistics manager too. F8 only logs the story state.

Steps: as round 1, but F8 is only a log, so: Continue, F12, wait for day 1, F8, wait 10 s, quit.

### Round 2 result (0.5.2-story, 21:21): story PASS, goals FAIL

`DeleteGraphFromPool` was never called: a live `META_Graph` exposes only a `Details` struct, no
asset reference. Emptying `Graphs` worked (15 → 0), and the event manager `Load` then gave 15
fresh graphs and switched the time of day to day start.

The quit save had Gas Station's story state: Italian Gang running, no Hidden Vault, Gas Station
plotlines, time, timers, finished graphs and graph variables, and the statistics now mirror too.
**Except the goals:** the maintainer saw the main goal at 1/22 and two new goals on offer (Key
without a lock, Luxury Horsepower). The save confirms it: `goalManagerData` held Hielo's goal
progress (1 and 22) and seen goals (The Hidden Vault, The Lambo), and `SG_PrimaryGoal` and its
loop counter were on Hielo's nodes. So the goal manager read Hielo's goal data: the career was
saved from live state again after the swap, before the goal manager loaded.

## Round 3 (0.5.3-story)

Before every manager `Load`, F12 checks whether the slot file still equals the swapped career
(logs `slot rewritten before <manager>` and re-installs it if not) and clears the save cache
again. Same steps as round 2.

### Round 3 result (0.5.3-story, 21:26): goals FAIL again

The maintainer saw the same: main goal 1/22, the two Hielo goals selectable. The log shows the
slot was **never** rewritten during F12, and the career was re-read fresh before the goal manager
`Initialize`. So the old goal progress does not come from the save or its cache; it comes from
live state. The only order change against round 1 (whose goals came out as Gas Station's) is that
the graph pool is emptied and the event manager loaded before the goals. Likely the goal manager
re-attaches to the old live primary-goal graph, which emptying `Graphs` does not destroy.

## Round 4 (0.5.4-story)

F12 initialises the goals right after the swap, before the event manager `Load`. It logs the
graph pool by asset name (through the graph's `Details` struct) and the goal manager's properties
before, after the goal `Initialize`, after the event `Load` and at the end. Same steps.

### Round 4 result (0.5.4-story, 21:29): story PASS, main goal PASS, goals on offer FAIL

The maintainer: the main goal now shows Gas Station's progress, but the two goals are still
on offer. The log explains both:

- A graph's `Details` struct holds `GraphManager`, `Status` and `CurrentNodeIds`, which names the
  graphs. Before the swap the pool held Hielo's 15 graphs (The Hidden Vault among them); after the
  goal `Initialize` it was empty, after the event manager `Load` it held Gas Station's 15
  (Italian Gang, no Hidden Vault).
- The goal `Initialize` reset `CurrentGoals`, `GoalsPools`, `SeenGoals` (28 → 0) and
  `FinishedGoals` (3 → 0), but **not `CurrentChooseGoalPool`**, the goals on offer: it still held
  Hielo's The Hidden Vault "Find the Disc" and The Lambo goals.

The quit save matches Gas Station in the whole `eventManagerData` (15 graphs, same nodes,
plotlines, timers, loop counters, variables) and in statistics. In `goalManagerData` the two
offered goals were added to `seenGoals` (they were shown), and primary task 3 reads 0 where Gas
Station has 2 (as in round 1). War manager, crew, stash and black market differ from the file
only as in round 1 (re-rolled prices, array indices).

## Round 5 (0.5.5-story, 21:34): PASS

F12 also empties `CurrentChooseGoalPool` (2 → 0 in the log). The maintainer: no goals on offer,
main goal right. The quit save's whole `eventManagerData` is byte-for-byte Gas Station's;
`goalManagerData` differs only in primary task 3 (0, Gas Station 2, as in round 1). War
manager, crew, stash and black market differ as in round 1 (re-rolled prices, array indices).
`DeleteGraphFromPool` errors when called from Lua with the graph's asset; emptying `Graphs`
does the job. Saves and the installed RockayLiveSync 0.7.2-probe restored from the backup;
all hashes match.

## Result

**Story graphs and plotlines mirror in place.** A running plotline stops (The Hidden Vault) and
another starts (Italian Gang) with the swap. F12 has to, in this order:
1. reset the old goal graphs and empty `CurrentGoals` and `CurrentChooseGoalPool`;
2. empty the event manager's `Graphs`;
3. swap the file and clear the save cache;
4. `BP_GoalManagerComponent.Initialize(0)`, **before** the event manager (the other way round,
   the main goal keeps the old progress);
5. event manager `Load(0)`, then the other managers, including the statistics manager.

Re-reading the career before every `Load` (0.5.3) turned out unnecessary (the slot was never
rewritten) but is harmless.

## Next step

Port these steps into the guest mirror on the current RockayLiveSync line (0.6.x/0.7.x, branches
`feature/12-guest-return` and `feature/5-direct-join`). Still open: army counts from the host;
primary task 3 reads 0 instead of 2 after a mirror; whether the old graphs, dropped from `Graphs`
but not destroyed, still react to job results (check on a guest's first job after a mirror).
