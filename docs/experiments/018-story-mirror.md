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
