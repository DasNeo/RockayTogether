# 006 — Does the campaign map refresh live?

2026-12-02. Solo, one PC. Timebox 2 hours of game time.

## Question

How seamless can a guest's mirror of the host's campaign be? If the host's
state (cash, jobs, story) can be pushed into a running campaign map without a
level reload, the guest never sees a loading screen between jobs. If not, the
smallest seam is a reload of `MetaMenu`.

**Pass:** for each change below we know whether the city map UI updates live,
updates after a nudge (UI events), or only after a reload.

## Setup

- Backup of the whole save root, hash-verified (152 files):
  `.local/backups/pre-live-map-2026-12-02/`. Career at that point: day 2,
  cash 169,140, four money jobs, eight turf wars, no story job.
- Mod `mvp/RockayLiveSync` 0.1.0 (Ctrl+Shift+F1..F9), log in
  `<WIN64>\Mods\RockayLiveSync\log.txt`.
- `edited.sav` (in the mod folder; source `.local/live-map-2026-12-02/`): the
  same career with cash 7,777,777 and Car Dealer removed.

## What the ModKit graphs predict

- Cash: `ChangeBalance` → `SetBalance` → `OnBalanceChanged` +
  `UIEvents.FinanceInfoUpdated`. A raw `Balance` write fires nothing.
- Jobs: `AddJob` fires `JobAdded` + `JobsUpdated`; `RemoveJob` fires
  `OnJobsUpdated` + `OnJobRemoved`.
- Job result: `ProcessReturnedFromFpsData` runs on the map level; story
  graphs listen to `JobCompleted`.
- Whole-save reload: each manager's `Load(LoadFromSaveFile)` reads
  `IGS_SaveManager.LoadCareer` (cached; `ClearCachedCareerSaveData` drops the
  cache) and overwrites its variables **without** firing UI events.

## Steps (maintainer)

Continue the campaign, wait on the city map, then press in order, looking at
cash, job markers and the job list after each: F1, F2, F3, F4, F5, F6, F9, F7,
F8 (all with Ctrl+Shift). Quit to desktop, restore the backup.

## Round 1 (0.1.0, 18:51–18:57 local)

Log values (mod log) and what the maintainer saw:

| Key | Data | Screen |
|---|---|---|
| F2 ChangeBalance +100k | 169,140 → 269,140 | cash updates at once |
| F3 raw Balance +50k | → 319,140 | nothing |
| F4 UI events | — | the 50k appears |
| F5 RemoveJob (Armored Van) | 4 → 3 jobs | marker disappears at once |
| F6 AddJob (same object) | 3 → 4 jobs, AddJob=true | nothing |
| F9 ProcessReturnedFromFpsData (Police Raid) | job gone, cash −2,700 | marker stays (probably) |
| F7 swap + ClearCachedCareerSaveData + finance/job `Load(0)` | cash 7,777,777, jobs = edited set | cash updates, markers do not |
| F8 swap + `Initialize Components` | — | game hangs (killed) |

`EMETA_ManagersStartUpMode`: LoadFromSaveFile=0, InitFromDebugData=1, InitAsUsual=2.
Saves restored from the backup afterwards; every backed-up file matches its hash.

**Why markers lag** (exported `BP_CityMapComponent`, `BP_CityMap`,
`BP_RefreshCityMap`): `JobAdded` only queues a `META_MissionMapEvent`
(`AddMissionEvent`); the icons are drawn when `HandleAllQueuedMapEvents` runs
(day start, map screen). `CheckIfAllMissionsAreSpawned` lists jobs without a
tile icon; `RefreshAllTiles` calls `BP_UIMapTile.RefreshTile` on every tile; the
story action `BP_RefreshCityMap` calls `UIEvents.RequestCityMapRefresh`.
`HandleAllQueuedMapEvents` ends with `BP_MetaGameMode.Save` when forced.

## Round 2 (0.2.0, Ctrl+Shift+F10 map redraw)

F10: `RequestCityMapRefresh`, `RefreshAllTiles`, `AddMissionEvent` for each job
without an icon, `HandleAllQueuedMapEvents`. Sequence: F5 F6 F10, F9 F10, F7 F10.

- F5 F6 F10: the re-added job's marker comes back (queue had the `JobAdded` event).
- F9 F10: the completed job's marker goes away.
- F7 F10: no change; Car Dealer stays, Police Raid does not return. The
  missing-icon check returned 0 every time (the out-parameter read probably
  fails), and `Load` swaps `JobsOnMap` without any remove/add event.

## Round 3 (0.3.0, Ctrl+Shift+F11 clean reload): PASS

F11: `RemoveJob` on every job (markers clear live), swap `edited.sav`,
`ClearCachedCareerSaveData`, finance and job `Load(0)`, then the city map
component's own `JobAdded(job)` for each loaded job, UI events,
`HandleAllQueuedMapEvents`, `RefreshAllTiles` after 3 s.
Log: 169,140 / 4 jobs → 7,777,777 / Armored Van, Police Raid, Gangster Robbery.
Maintainer: "worked" (cash, Car Dealer gone, the three jobs back as new).
`BP_GoalManagerComponent:Load` errored (no story goal on this map, not needed
here). Saves restored afterwards.

## Answer

| Change | Live? | How |
|---|---|---|
| Cash | yes | `ChangeBalance`, or a raw write plus `FinanceInfoUpdated` |
| Job removed | yes | `RemoveJob` |
| Job added | yes | `AddJob`, then `HandleAllQueuedMapEvents` (or let the map play its queue) |
| Job result (win) | yes | `ProcessReturnedFromFpsData` on the map, then the queue; story graphs listen to the same `JobCompleted` (story advance seen in 004 without a reload) |
| Whole career from a swapped save | yes, for finance and jobs | clean reload (F11) |
| Whole career via `Initialize Components` | no | hangs the game |

No `MetaMenu` reload is needed to mirror cash, the job list and job results.
The guest's map can follow the host's in place: either replay changes through
the manager functions, or receive the host's career file and run the F11
reload. **The smallest unavoidable seam is the heist level itself** (the
loading screen into and out of the FPS mission), which every player gets anyway.

Not covered yet, and the next things that could still force a reload: day
change (`StartDay`/`EndDay`), crew roster, tile owners and turf wars, heat,
goals and story-graph state (`GoalManager:Load` failed here), and cutscenes
queued by the story graph. Each needs the same treatment: its manager's `Load`
plus the UI event the map listens to.

## Next step

(Done in [009](009-full-mirror.md): the F12 full mirror covers the other managers and goals.)

Extend F11 to the other managers one at a time with a save that differs in
that area (crew first, then tiles/turf, then day), and find the goal manager's
real load entry point. Then try it with a guest: host sends the career file,
guest presses F11.
