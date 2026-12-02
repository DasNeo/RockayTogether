# 004 — Story missions: results

Probe `RockayStoryProbe` 0.1.2–0.1.7 and RockayBridge 0.9.5, 2026-12-01, disposable Baker's Battle run.
Raw dump is kept local (`Mods/RockayStoryProbe/story_dump.txt`).

## Part 1 — same system? Yes (runtime, Ctrl+Alt+F7)

- The campaign mission database (`META_MissionsDatabase`, a game-instance subsystem) lists
  484 FPS mission IDs by subtype: MoneyMaking 262, **Story 140**, BigHeist 21,
  Survival 5, Character 30, WarehouseAttack 4, Weaken 22, HordeMode 0.
- Every Story row builds (`GetMissionObject`) into a `META_StoryMission` with
  `type=FPSMission`, an FPS level class (`GetFPSMissionID`) and a scenario tag, the same
  shape as a money job. Part 3 confirms this with a live story job.
- Story mission ID prefixes show the families: `intro_`, `guide_`, `story_`, `ul_`,
  `coc_` (Khan), `cup_` (Gold Cup), `dds_`, `ftd_`, `MTR_` (Money Train), `thv_`
  (Hidden Vault), `hie_`, `cag_`, `rvg_`, `fan_`, `snatch_`, `event_`, `rand_event_`.
- Crew size differs: intro missions are 1 or 2 heisters (`Washed Ashore`, `Party`,
  `Meet Touchdown`, `Candy Stash`); most others are 4. Debrief type varies
  (0 standard, 1 short, 3 none).
- Quickplay's database (`QuickMissionsDatabase`) has 85 IDs: 81 money jobs, one Story
  (`BP_Special_Tutorial`) and three HordeMode. Quickplay mission objects are also
  `META_StoryMission`/`META_MoneyMaking`.
- Day 1 map: Gas Station, Snatch Hielo's Goods, Cost-Effective; only active goal is the
  primary `BP_Default_PrimaryGoalID_C` "Take over Rockay City". No story job yet.

## Part 2 — quickplay twins by level + scenario

Matched each campaign non-money mission to quickplay rows with the same FPS level class
and scenario tag ("exact"), or same level but another scenario ("level only").

| Subtype | Exact | Level only | None |
|---|---|---|---|
| Story | 47 | 52 | 41 |
| BigHeist | 21 | 0 | 0 |
| Weaken | 18 | 4 | 0 |
| WarehouseAttack | 2 | 0 | 2 |
| Character | 0 | 0 | 30 |
| Survival | 0 | 0 | 5 |

- **Exact (47 story):** mostly guide/trade/army missions that reuse money-job scenarios
  (`Cocaine for Guns`, `Armored Raid`, `Repaid with Interest`, the Money Train trucks,
  Hielo's vans), plus named story heists that quickplay also ships:
  `Free Graves`, `Rendezvous`, `Payback`, `Mic Drop` (Kill Hielo), `Art of the Heist`,
  `Afterburner`, `Skyhaul`. These can use the existing RockayBridge flow unchanged,
  apart from adding the IDs to the job map.
- **Level only (52):** story chains with their own scenario on a shared level
  (New Blood `ArtOfHeistingChain`, Pain and Gain, Import/Export, Gold Cup recon,
  Whitey disc meetings, `Candy Stash`, `Hit on Hielo` `NormalHit`). Quickplay can load the
  level but not the story scenario. Part 3 shows quickplay can run the campaign
  ID itself, so these do not need a twin.
- **None (41):** story-only levels: intro (`Washed Ashore`, `Party`, FTUE bank),
  Khan's birthday yacht, Gold Cup golf/crypt, stealth recon missions, `Dream`,
  `Headquarters Raid`, `Crash` events, defense and rescue missions.
- All 21 big heists have exact quickplay twins.

## Part 3 — launch and bridge a live story job: PASS (solo)

Disposable run, day 2. Story job on the map: **Security Inspection**
(`BP_cup_DepotRecon1-ControlRoom_MissionID_C`), goal `BP_cup_KingsRightHand_GoalID_C`
"King's Right Hand" (Story, InPool). Level `BP_GoldCupMissionObject_C`, scenario
`Mission.BigHeist.GoldCup.ReconTheHand`, `MaxCrewSize = 1`. Quickplay has the Gold Cup
level only with the FrontGate / Gliders / Basement scenarios (no exact twin).

- **Live job = same system.** F7 in its preparation: it is `jm.CurrentJob`, listed by
  `GetAllJobs` as `META_StoryMission`, and `GetGoalRelatedToMission` returns its story goal.
- **Ctrl+Alt+H** refuses cleanly (`HOST_ABORT no quickplay version`), as designed.
- **Lobby with the campaign ID itself.** F11 on the Play hub:
  `BP_Quick_JobManagerComponent.DEBUG_CreateMission(<campaign story class>)` returns a
  `META_StoryMission` with the story level and scenario; `SetMissionConfiguration` +
  `SetCurrentJob` + `Open Multiplayer LobbyWithMission` open an Invite Only lobby showing
  "Security Inspection". No quickplay twin needed.
- **Crew limit follows the mission.** Invites and bots are unavailable in that lobby
  because the mission's `MaxCrewSize` is 1. 1–2-heister story missions (intro, recon,
  stealth) cannot be co-op as they are.
- **The story scenario plays from quickplay.** The Gold Cup level loaded with the recon
  scenario (`CUP_Root`), played to the end and returned to the multiplayer menu.
- **Crash, found and fixed.** RockayBridge's debrief capture crashed the game (UE4SS
  access violation at 0x18) when reading `BP_GameState_QuickplayMenu.MissionResult.MissionClassID`
  for this lobby. Isolated with a flushed per-step trace: quickplay's own debrief path
  (`GetDebriefDataFromFPS` → `Calculate Mission Score` → `Set Debrief Data` →
  `CheckMissionUnlocks` → `ProcessMissionResults` → `PrepareDebriefData`) completes with
  RockayBridge off; a field-by-field read stops at `MissionClassID`. All other result
  fields read fine. RockayBridge 0.9.5 skips that field for story lobbies (`story=1` in
  `wanted.txt`, written by the probe) and takes the ID from `wanted.txt`.
  Side lesson: never `RegisterHook` a function with a TMap parameter (UE4SS-CB:
  "MapProperty not supported", then crash), e.g. `GetMissionRating`.
- **Bridge applies and the story advances.** Win (forced with the probe's Ctrl+Alt+F10,
  `IGS_PaybackGameplayStatics.EndMission(pc, Res_Success)`; the cheat manager was absent)
  → `CAPTURED qp=BP_cup_DepotRecon1-ControlRoom_MissionID_C`. Back in the campaign,
  opening Security Inspection's preparation applied it:
  `ProcessReturnedFromFpsData` ran, cash 144,140 → 169,140, and the maintainer saw the
  story advance.

Caveats from this run:
- The forced win had no loot, so payout was 0 and RockayBridge credited the job's
  objective value (25,000) instead. For a recon mission that pays nothing normally, this
  is probably extra money. Story payouts need their own rule.
- `job_result=0` is read back after apply, as for money jobs; completion was judged by
  the maintainer's view of the campaign, not by a field.
- Not tested yet: a 4-heister story mission with a guest, a level-only story mission with
  a quickplay twin preferred, story missions with in-level out-parameters, cutscene and
  choice handling, a story failure.

## Answer

Story FPS missions use the same job, mission and return system as money jobs, and they
can be opened in an Invite Only quickplay lobby **with the campaign mission ID itself**,
which also covers the 93 story missions without an exact quickplay twin. The result
bridges back and advances the story. Limits: missions with a crew cap of 1–2 stay solo,
cutscene-only and trade story steps have no level, and per-mission story outcomes
(out-parameters, choices) are not carried yet. See
[modkit-campaign-coop-prompt.md](../modkit-campaign-coop-prompt.md) for what the ModKit
must settle.

## Next step

Same flow with a 4-heister story job and a guest (e.g. Hit on Hielo, Candy Stash,
New Blood): does the guest load the story scenario, and does the host's result still
advance the story? Then fold the F11 story path into Ctrl+Alt+H (fall back to the
campaign ID when no twin exists) and drop the `MissionClassID` read for all lobbies.
