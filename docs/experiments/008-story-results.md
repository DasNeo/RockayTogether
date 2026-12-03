# 008 — Correct story-mission results

2026-12-02. Solo, host only. Timebox 2 hours of game time. Issue #1 (C1, C2).

## Question

Does a bridged story job take the same story branch as a played campaign job,
and does a zero-pay story job credit nothing?

**Pass:**
- **C1:** before the apply, the log shows `SET_MD` lines with `ok=true` for each out-parameter of a story job that the story graphs check, and the story advances along its success branch (e.g. a `TargetDead` assassination counts as done).
- **C2:** applying a zero-pay story job (`IgnoreLootAndWeapons`) leaves cash unchanged apart from the game's own deductions.

## What the ModKit export says

- Story graphs read FPS results with `BP_CheckMissionOutParameter`. Most checks are `> 0`, some `>= 1`, `== 1` or `!= 0`. An unset tag reads as 0, so without the bridge setting it, checks like `TargetDead > 0` take the failure branch.
- `IGS_MetaTransferHandler.SetMissionData(WorldContext, tag, int)` is **static** (module `Common_Save`). That is likely why 007's instance call to the also-static `ClearAll` errored.
- `GetMissionData` returns a TMap, which UE4SS cannot read (TMap parameters crashed the probe in 004). So the bridge cannot read what the quickplay level wrote, and sets defaults instead.
- 26 story rows use `ReturnedDataProcessingMode=IgnoreLootAndWeapons`: the intro jobs, `guide_StrengthenArmy2-*`, `cup_StealExplosives-*`, the `rvg_khan_*` and `rvg_hielo_*` rival hits, and `cag_RobotWasteland`.

## Change (RockayBridge 0.12.0)

- New `Scripts/storyparams.lua`, with two tables:
  - The out-parameter defaults per story job: objective tags = 1 on success, e.g. `TargetDead`, `ToriniStolen`, `DogsSecured`, the 99 Problems and Cagnali objectives, `BombSecured` and the four `99OfficersDead`. `CUP.LevelSeed` = 1.
  - The 26 zero-pay jobs.
- **Choice tags are left at 0:** `DragonBetrayal`, `FoundZangLetter`, `GoldenBoxTaken`, `TurncoatCashTaken`, `BombExploded`. That's the same as today.
- `apply` calls `SetMissionData` for the job's tags just before `ProcessReturnedFromFpsData`.
- For a zero-pay job, `apply` credits 0 and no longer falls back to the objective value.

## Steps (maintainer)

Test career: `.local/saves/weaken1-hielo-day5.sav` (from the backup `pre-campaign-001`: day 5,
343,499 cash), with the story job `Weaken1_Hielo_Assassination`. Its graph checks
`TargetDead >= 1`. The job has a quickplay twin (`ASI_GangsterVIP_IndustrialHighway`), so the
normal flow works:

1. Swap in the test career (game closed).
2. Continue, open the Hielo assassination's preparation, press Ctrl+Alt+H, win and press
   Continue on the debrief.
3. Expected log lines: `SET_MD MissionData.SmallHit.ASI.TargetDead=1 ok=true`, then
   `APPLY_END ok=true`.
4. ~~Check the story goal.~~ The maintainer found no goal for it: in this career the job is a
   turf-war weaken mission (`turfActionAfterSuccess=NeutralizeTurf`, owner goal none), and the
   graph that checks `TargetDead` (`SG_guide_Weaken1-Hielo_Goal`) is not running. What the test
   can show instead:
   - the `SetMissionData` call works (`SET_MD … ok=true`);
   - the value reaches the campaign: each finished mission in the save has a
     `missionOutParameters` map, which should hold `TargetDead = 1` after the apply (check by
     decoding the career);
   - the rival tile is neutralized and `finishedWeakenMissions` goes up.

C2 (zero-pay) has no test career yet. The rival hits `rvg_hielo_*` and `rvg_khan_*` appear later in
the campaign.

## Round 1 (0.12.0, 20:02–20:08 local): C1 mechanism PASS

`Weaken1_Hielo_Assassination` hosted with Ctrl+Alt+H, quickplay twin
`ASI_GangsterVIP_IndustrialHighway`, instant win, Continue.

- Log: `SET_MD MissionData.SmallHit.ASI.TargetDead=1 ok=true`, the payout captured as 65,000,
  `APPLY_END ok=true`. Cash went from 343,499 to 371,099: +65,000, minus this job's own
  37,400 mission expenses.
- The rival tile was neutralized, and `finishedWeakenMissions` went from 0 to 1.
- **The value reaches the campaign.** The job manager's `finishedMissions` entry for the job has
  `missionOutParameters = { SmallHit.ASI.TargetDead: 1, BonusObjectiveSuccess: 1 }`.
  The ModKit export shows how it gets there:
  - The job manager fills that map from `GetMissionData()` when it stores a finished job.
  - `GetMissionOutParameter`, the story checks' read path, reads it back from `FinishedJobs`.
- `BonusObjectiveSuccess` was not set by the bridge. It is probably left over in the transfer
  handler (a game-instance subsystem) from the quickplay run, since the return no longer calls
  `ClearAll`. So the quickplay level may write some tags itself.
- The statistics manager's copy of the finished mission has an empty `missionOutParameters`;
  it is filled elsewhere and not read by the story checks.
- **Campaign result screen:** it showed only "mission success", without the money breakdown
  the Gas Station runs had. Not yet explained. The screen is built by `Create Mission Result
  Struct` on `BP_GameState_MetaMenu` from the game state's own `FPS_ToMetaData` and the transfer
  handler. Possible causes are a different screen for turf/weaken jobs, or the bridge not
  filling that struct. Check with a money job on 0.12.0.
- No story branch could be observed: in this career the guided Weaken Hielo goal, which
  checks `TargetDead`, is not running.

## Round 2 (0.12.0, 20:16–20:18 local): result screen check

Gas Station on the same build, instant win: no `SET_MD` (no out-parameters for money jobs),
objective value 23,000 credited, 135,000 → 156,200, the same as on 0.11.x.

The campaign's result screen showed the cash deduction (the job's expenses) but not the cash
earned. The maintainer corrected an earlier "worked fine". That matches 007 round 2 (−1,800 shown)
and how the bridge pays: it passes the return handler a result without loot, then credits the
payout separately with `MissionMoneyEarned`. The screen, built in `Create Mission Result Struct`
from the loot maps (`CollectedObjectiveLoot`, `CollectedBonusLoot`), therefore only sees
"0 loot − expenses". The cash itself is right.

Round 1's screen (only "mission success") fits the same picture: for the Hielo job there was
nothing but expenses to show, and as a turf-war weaken job it may also use a shorter screen.
Neither is caused by 0.12.0.

Showing the earnings would mean passing the payout as loot (a TMap in the FPS2Meta struct),
which UE4SS may not support. That's left for the payout work in #7.

## Result

C1 works mechanically: the set value lands where the story checks read it. A visible story
branch is not checked yet, and C2 (zero-pay) is untested for lack of a career with one of those
jobs.
