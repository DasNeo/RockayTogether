# ModKit research prompt — campaign co-op

Use this prompt once the official Crime Boss ModKit is installed. It lists the
questions runtime inspection (UE4SS Lua) cannot settle. Answer each from the ModKit's
Blueprints, data tables and maps, and say where in the ModKit the answer came from.

## Context

Rockay Together lets a host play Baker's Battle campaign jobs with friends. The
working MVP (RockayBridge) does this without changing the campaign: from a campaign
job's preparation, Ctrl+Alt+H opens the job's stock quickplay twin in an Invite Only
lobby; the win is captured at the quickplay debrief and applied to the campaign job
through `BP_JobManagerComponent.ProcessReturnedFromFpsData` plus
`BP_FinanceManagerComponent.MissionMoneyEarned`. Campaign missions themselves run
standalone (no network driver), so friends cannot join them directly. See
`docs/DECISION.md` and `docs/experiments/004-story-missions.md`.

## Story missions

Runtime findings (experiment 004, see `docs/experiments/004-story-missions-results.md`):
story mission IDs (`BP_story_*`, `BP_cup_*`, `BP_guide_*`, ... `_MissionID_C`) share the
`UMETA_MissionID` base with money jobs; the mission object is `UMETA_StoryMission`
(a `UMETA_BaseFPSMission`); live story jobs sit in the same campaign job manager as
`CurrentJob`, tied to a story goal (`GetGoalRelatedToMission`). The campaign table has
140 Story-subtype missions: 47 have an exact quickplay twin (level + scenario), 52 share
only the level, 41 use story-only levels. Quickplay's
`BP_Quick_JobManagerComponent.DEBUG_CreateMission(<campaign story class>)` builds the
real story mission, opens an Invite Only lobby for it and plays the story scenario
(tested: Gold Cup "Security Inspection"). Reading `MissionResult.MissionClassID` on the
quickplay debrief then crashes UE4SS (access violation), so it is skipped. Applying the
win with `ProcessReturnedFromFpsData` on the campaign story job advanced the story. The
lobby's player cap follows the mission's `MaxCrewSize` (1 for that recon mission).

### Levels and scenarios

1. For each `BP_story_*_MissionID_C` row in `DT_MetaMissionsDatabase`, which FPS level
   (`FPSMissionInfo.FPSMissionID`) and scenario tag does it use, and does any row in
   `DT_Quick_AllMissionsDatabase` use the same level and scenario? List the story
   missions with no quickplay twin.
2. For story missions whose level exists in quickplay only with a different scenario:
   what does the story scenario add (objectives, spawned characters, scripted events,
   map variant, forced loot)? Is the scenario data in the level, the mission object
   (`UIGS_StoryMissionObject`) or the tags passed through `FIGS_Meta2FPS_Data`?
3. Which story missions use story-only maps or sublevels that quickplay never loads?
   Are those maps cooked into a pak a quickplay session can load?
4. A quickplay lobby does host a campaign story ID (`DEBUG_CreateMission` with a
   campaign class) and plays it. What does quickplay do differently for an ID that is not
   in `DT_Quick_AllMissionsDatabase`: which lookups fail (`GetQuickMissionDataBP`,
   `GetQuickPlayMissionFPSData` vs `GetMetaMissionFPSData`), why is
   `FIGS_MissionResult.MissionClassID` unreadable afterwards, and which rewards,
   progression or quickplay-save entries come out wrong or empty?
4a. Where is a mission's player cap set (`FMETA_FPSMissionRowInfo.MaxCrewSize`, lobby
   settings, level)? For 1–2-heister story missions, is the cap a design limit of the level
   (scripted single-player sequences) or only a data value that could be raised?

### Cutscenes and dialogue

5. Where do story cutscenes play: in the meta game (city map) before or after the job,
   inside the FPS level, or both? List the cutscene IDs tied to each story mission and
   which side (meta or FPS) triggers them.
6. Which in-level dialogue and voice lines are story-specific (Baker, partners,
   bosses), and what triggers them: level script, mission object, scenario tag or
   meta parameters passed in `FIGS_Meta2FPS_Data` / `FIGS_SharedMetaTransfer_Data`?
7. Do cutscene choices (`UMG_CutsceneChoices`, `FMETA_CutsceneUIData.ResultEdgeMap`,
   `FIGS_MetaCutsceneResults`) branch the story graph? If co-op skips a choice
   cutscene, what default edge does the graph take?
8. Do `Cinematic` and `StoryTrade` jobs (`UMETA_Cinematic`, `DoCinematicMission`,
   `Trigger Story Trade Mission`) need anything from an FPS result, or can the host
   play them alone in the campaign between co-op missions?

### Story triggers and progression

9. What exactly advances a story goal after a story job: `JobCompleted` →
   `BP_GoalManagerComponent.OnJobCompleted`, a story graph node waiting on the job
   result, `OnCutsceneFinished`, or out-parameters read back from the FPS side
   (`GetMissionOutParameter`, `MissionDataToOverrideResult`)? Which FPS-side data must
   a bridged result contain for the graph to take the success edge?
10. Which story missions set out-parameters or result overrides from inside the level
    (e.g. "boss killed", "informer alive", like `BP_story_PayInformerKhanAlive_MissionID_C`),
    and what do they map to in `FIGS_FPS2Meta_Data`? A hand-built success payload would
    miss these.
11. What do story graphs do with crew: temporary crew (`EMETA_UsingCrewInGraph`),
    required characters (`CharactersRequired`, `ForceCharacter`), Baker himself
    (`bDownedCharctersSurvive`)? What happens to the campaign if the bridged result
    reports the wrong heisters?
12. Which story jobs can fail or expire, and what do failure edges do (goal failed,
    campaign end, Baker death)? Is a quickplay loss safe to bridge?
12a. What does each story mission pay in the campaign (objective value, loot share,
    `ReservedMissionRewardInfo`, `IsThereNoReward`)? The bridge currently credits the
    quickplay payout, or the job's objective value when the payout is 0; which story
    missions should credit nothing?
13. Does the primary goal / plotline selection (`UMETA_PlotlineSelection`,
    `UMG_PlotlineSelection`) change which story missions appear, and are any of them
    gated by DLC entitlement tags that a guest might not own?

### More than one player

14. Do story levels and their scenarios support more than one human player at all:
    player starts, spawn points, scripted sequences that assume one player
    (interactions only the host can do, cameras, forced first-person scenes)?
15. In stock quickplay, which story-style missions (e.g. the Operations / WinterOps
    family that quickplay already marks as `META_StoryMission`) are multiplayer-
    enabled, and what makes them so (level settings, lobby settings in
    `DA_MultiplayerMissionsSettings`, network replication on the mission actors)?
16. Do story-specific actors and scripts replicate? If a guest triggers a story event
    (dialogue, objective step, cutscene trigger volume), does the host see it?
17. How do in-level cutscenes behave in a network session: played on all clients,
    host only, or skipped? Is there a skip vote?
18. What is the minimum change that would make a campaign story mission run as a
    listen server (network driver, game mode, `IsStandalone` checks) instead of
    standalone, and which campaign systems would break?
