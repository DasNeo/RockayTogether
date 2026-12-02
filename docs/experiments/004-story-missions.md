# 004 — Story missions in the co-op flow

Started 2026-12-01. Timebox: 2 hours of game time, one solo session.

## Question

Do Baker's Battle story missions use the same job and mission system as
regular jobs, and can one be opened in an Invite Only quickplay lobby the way
RockayBridge does for money jobs (Ctrl+Alt+H)?

## What the SDK headers already say (offline, no game run)

From the UE4SS header dump in `CrimeBoss/Binaries/Win64/CXXHeaderDump`:

- Story mission IDs (`BP_story_*_MissionID_C`, e.g. `BP_story_NewBlood01_ATG_MissionID_C`,
  `BP_story_DigTunnel_MissionID_C`) derive from the same `UMETA_MissionID` base as the
  money-job IDs (`BP_mm_*`).
- The mission object is `UMETA_StoryMission : UMETA_BaseFPSMission`, a sibling of
  `UMETA_MoneyMaking`. It has the same getters RockayBridge uses
  (`GetId`, `GetFPSMissionID`, `GetScenario`, `GetMissionSubtype`), and its save struct
  `FMETA_StoryMissionSave` carries the same money fields as a money job.
- `EMETA_FPSMissionSubtype` has `Story = 1` (money jobs are 0, big heists 2), and both
  `META_MissionsDatabase` and `QuickMissionsDatabase` expose
  `GetFpsMissionsIdsWithSubType`. Quickplay's own lobby mission was already seen as a
  `META_StoryMission` (WinterOps-Boat, 001-N1), so quickplay knows the class.
- There is one campaign job manager (`BP_JobManagerComponent`) for all job types. Story
  jobs enter it through `AddJob(job, goalID)`; `GetGoalRelatedToMission` maps a job back
  to its goal. The return path is the same `ProcessReturnedFromFpsData` RockayBridge calls.
- Story progression lives outside the job: `BP_GoalManagerComponent` listens to
  `OnJobCompleted` and `OnCutsceneFinished`, goals (`BP_story_*_GoalID_C`,
  `EMETA_GoalType.Story = 1`) own lists of mission IDs, and story graphs
  (`UMETA_BaseStoryGraphManager`) drive cutscenes (`FMETA_CutsceneUIData.GraphRef`).
- Not every story step is a level. `EMETA_JobType` also has `StoryTrade` and
  `Cinematic` (cutscene-only jobs, `UMETA_Cinematic`, `DoCinematicMission`), which have
  no FPS level and cannot be played in a lobby.
- The job manager has `SetUsingTemporaryCrewAfterFPS(EMETA_UsingCrewInGraph)`: a story
  graph can hand the player a temporary crew for a mission.

So the expectation is: story FPS missions are ordinary jobs to the job manager, and
the open questions are (1) whether quickplay has a level for them and (2) whether
applying a result through the bridge also advances the story.

## Probe

New throwaway mod `mvp/RockayStoryProbe` 0.1.0. RockayBridge is unchanged and keeps
its keys (Ctrl+Alt+H, F5, F6).

- **Ctrl+Alt+F7** (campaign, city map or a job's preparation): writes
  `Mods/RockayStoryProbe/story_dump.txt` with the current job, every job on the map
  (story ones flagged `STORY` with their goal), the active goals and their mission IDs,
  every campaign non-money mission ID resolved to level + scenario, and every quickplay
  mission resolved the same way. It then matches story jobs to quickplay by level +
  scenario and saves the pick to `candidate.txt`. It also adds log-only hooks on the
  goal manager (`OnJobCompleted`, `OnCutsceneFinished`, ...) and job manager, which
  print `[RSP] EVENT ...` lines to `UE4SS.log`.
- **Ctrl+Alt+F11** (multiplayer menu, Play hub): opens an Invite Only lobby for the
  picked story job. It tries an exact quickplay twin, then the campaign story ID
  itself, then a level-only twin, and logs each try to `lobby_log.txt`. On success
  it writes RockayBridge's `wanted.txt` so a win is captured and applied to the story
  job by the existing bridge.

## Test (solo, about 30–45 minutes)

0. Back up `%USERPROFILE%\Saved Games\CrimeBoss` to
   `.local/backups/pre-story-004-2026-12-01/`. Use a disposable Baker's Battle run.
1. Continue the campaign until a story job is on the city map (it comes
   from the story goal Baker is working on; if none is up, press F7 on the city map
   anyway and the dump lists the active goals and their missions). Open the story job's preparation screen and press
   **Ctrl+Alt+F7**. Wait for `F7 dump written` in the UE4SS console (a few seconds).
2. Still in preparation, press **Ctrl+Alt+H** once. Expected today: nothing happens and
   the log says `HOST_ABORT no quickplay version of BP_story_...`. Note it if it differs.
3. Quit to the main menu, press Play, and wait on the Play hub. Press **Ctrl+Alt+F11**.
   Note whether a lobby opens, which map it shows, and the `F11 RESULT` line.
4. If a lobby opened: start it solo and play it to the end if it loads. Note what
   level and objectives you get. At the debrief RockayBridge logs `CAPTURED`.
5. Continue the campaign, open the same story job's preparation. RockayBridge should
   apply the result (`APPLY_BEGIN`). Note whether a debrief, a cutscene, a goal
   update or the next story job appears, and look for `[RSP] EVENT` lines.
6. Press **Ctrl+Alt+F7** again on the city map, then send me
   `Mods/RockayStoryProbe/story_dump.txt`, `lobby_log.txt` and `UE4SS.log`
   (I can also pull them from the game folder myself).

Stop after step 3 if no lobby opens; that is already the answer for that mission.

## Pass / decide

- **Same system:** the story job appears in `GetAllJobs` with an `obj=META_StoryMission`
  row and a story goal, and `CurrentJob` is set in its preparation.
- **Launchable:** F11 opens a lobby on the story mission's level (exact twin, or the
  campaign ID constructed by quickplay).
- **Bridgeable:** after a win, applying it to the story job completes the job and the
  goal manager reacts (`EVENT OnJobCompleted`, story moves on).

Results go in `004-story-missions-results.md`.
