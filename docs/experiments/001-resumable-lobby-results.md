# Test 001-I3 results — Full private-lobby target cycle

- Date / revision: 2026-11-26; POC 0.0.1-poc01.5; Steam 25106786;
  UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment: native private-lobby UI reported by maintainer, solo, POC only.
- Preconditions: .5 installed with game closed; no budget increase, mission launch,
  public matchmaking or campaign mutation. Existing private local save backup.
- Steps: recreate private lobby, press CTRL+ALT+F8 five times with ten-second waits,
  keep UI unchanged, report done. Maintainer subsequently confirms game closed.
- Expected result: target cursor progresses to all nine classes over bounded pages.
- Actual result: **Pass for full configured name-query cycle**. Cycle 1 covered
  indices 1–9 exactly once in four captures; all nine first candidates found, zero
  errors/missing classes/absent results/default-name hints. Fifth press started cycle 2
  and repeated indices 1–2. Overall POC 01 remains PARTIAL.
- Evidence: `.local/evidence/001-resumable-lobby-2026-11-26-UE4SS.log`, 30,320 bytes,
  SHA256 `F9BEC0E4C99BEF20E4B13D460BE033CD3525200AFD35B28420BF5DFE36D19FE4`.
  Raw timestamps below; timezone not established. No separate hitch report supplied.
- Follow-up: same probe, fresh process/cursor, existing disposable campaign city map.
  Campaign selection is maintainer-confirmed disposable; do not create/overwrite a slot.

| Scan | Cycle / target indices | Found | Errors | Reported clock ms | Completion |
|---|---|---:|---:|---:|---|
| 1, 13:51:22 | 1 / 1–2 | 2 | 0 | 57 | next 3, budget |
| 2, 13:51:35 | 1 / 3–4 | 2 | 0 | 56 | next 5, budget |
| 3, 13:51:47–48 | 1 / 5–6 | 2 | 0 | 54 | next 7, budget |
| 4, 13:52:00 | 1 / 7–9 | 3 | 0 | 39 | complete_cycle=true, next 1 |
| 5, 13:52:12 | 2 / 1–2 | 2 | 0 | 53 | next 3, budget |

The cycle spans several timestamps; it is not an atomic state snapshot. Historical
cpu_ms labels mean os.clock deltas, not CPU profiling. Per-query values are roughly
25–30 ms for the first seven targets and 5–6 ms for save/progression managers in this
run. The soft limit cannot preempt a native query; no hard deadline is claimed.

## Candidate inventory and contexts

| Query | Returned class | Name/outer context |
|---|---|---|
| IGS_GameInstanceFramework | BP_MultiplayerGameInstance_C | Engine/Transient.GameEngine |
| GameModeBase | BP_GameMode_Menu_C | MultiplayerMenu.PersistentLevel |
| GameStateBase | BP_GameState_QuickplayMenu_C | MultiplayerMenu.PersistentLevel |
| PlayerController | BP_MenuController_C | MultiplayerMenu.PersistentLevel |
| IGS_JobManagerBaseComponent | BP_Quick_JobManagerComponent_C | QuickplayMenu game-state JobManager |
| IGS_CrewManagerBaseComponent | BP_Quick_CrewManagerComponent_C | QuickplayMenu game-state CrewManager |
| META_BaseMission | META_StoryMission | Game-instance QuickMissionsDatabase |
| IGS_SaveManager | IGS_SaveManager | Game-instance child |
| IGS_ProgressionManager | IGS_ProgressionManager | Game-instance child |

New minimal returned class paths:

```text
/Game/00_Main/Core/GameModes/BP_GameState_QuickplayMenu.BP_GameState_QuickplayMenu_C
/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C
/Game/00_Main/Core/MainMenu/Managers/BP_Quick_CrewManagerComponent.BP_Quick_CrewManagerComponent_C
/Script/Common_Data.META_StoryMission
/Script/Common_Save.IGS_SaveManager
/Script/BF_FrameworkBase.IGS_ProgressionManager
```

Interpretation and limits:

- Job/crew candidates are quickplay-specific in the reported lobby UI. They are
  not demonstrated campaign managers. Names/outer paths are context clues, not
  validated logical ownership or authority.
- The first base-mission candidate is a META_StoryMission under QuickMissionsDatabase.
  Neither its class name nor base type makes it the selected campaign mission.
  Global first-instance lookup can select a database/template object unrelated to
  the active campaign. Any later field extraction needs verified campaign ownership.
- The same full game-instance name string appears in .4 and .5 runs despite a
  maintainer-confirmed process restart. This is direct negative evidence against
  using full UObject names as persistent identity or proof of object survival.
- No field values, game UFunctions, session flags, network roles or save/result
  handlers were accessed. Remote joining and campaign-derived hosting remain untested.

## Refreshed save backup

With the game closed, a new backup was taken at
`.local/backups/pre-campaign-002-2026-11-26/CrimeBoss/` from the full observed
Saved Games/CrimeBoss tree. It contains 101 files / 735,334 bytes, including 13 .sav
files. Source inventories before/after copy and all copied hashes match. Source
unchanged during copy. Prior backup retained; no binary save content parsed/modified.
Restoration, slot mapping and Cloud conflict handling remain untested. The maintainer
confirms an existing disposable campaign is available for read-only city-map capture.
