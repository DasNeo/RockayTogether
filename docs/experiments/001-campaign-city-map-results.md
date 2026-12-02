# Test 001-C results — Existing disposable campaign city map

- Date / revision: 2026-11-26; 0.0.1-poc01.5; Steam 25106786;
  UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Preconditions: maintainer confirmed an existing disposable campaign; game closed
  for refreshed 101-file hash-verified backup. No new/overwritten slot requested.
- Steps: normal UI continue disposable campaign, reach city map, five spaced key
  presses while state stays unchanged. Maintainer reports "map done" and requests
  replacing repeated manual presses with a single trigger. Game subsequently closed.
- Expected result: complete configured target cycle and campaign/lobby comparison.
- Actual result: **Pass for configured candidate cycle**, not full POC acceptance.
  First cycle covers indices 1–9 exactly once across scans 1–3, all found, zero
  errors/missing classes/absent results/default hints. Scans 4–5 repeat indices 1–6
  of cycle 2. No separate hitch measurement supplied.
- Evidence: `.local/evidence/001-campaign-map-2026-11-26-UE4SS.log`, 32,142 bytes,
  SHA256 `D38E6C43735E10651BDA0B90D6C69E0FB4BFA37DA57B2F14DF3FBFD7FBFF20A1`.
  Raw first-cycle timestamps 13:58:52, 13:59:06, 13:59:19; timezone not established.
- Reported first-cycle window durations: 57, 53, 31 ms (os.clock, not CPU profiling).
- Follow-up: single-trigger .6 orchestration at maintainer request; menu smoke test
  only. Existing city-map evidence is retained; no repeated map batch is required.

## Campaign/lobby comparison

| Query | Private-lobby context | Campaign city-map context |
|---|---|---|
| GameModeBase | BP_GameMode_Menu_C / MultiplayerMenu | BP_MetaGameMode_C / MetaMenu |
| GameStateBase | BP_GameState_QuickplayMenu_C | BP_GameState_MetaMenu_C |
| PlayerController | BP_MenuController_C in MultiplayerMenu | Same class in MetaMenu |
| Job manager | BP_Quick_JobManagerComponent_C under lobby game state | BP_JobManagerComponent_C under campaign game mode |
| Crew manager | BP_Quick_CrewManagerComponent_C under lobby game state | Same class under campaign MetaMenu game state |
| Base mission | META_StoryMission under QuickMissionsDatabase | META_Ambush under META_MissionsDatabase |
| Save/progression | Game-instance subsystem candidates | Same candidate classes/outer context |

Minimal new observed class paths:

```text
/Game/CrimeBossMeta/Core/MainMenu/BP_MetaGameMode.BP_MetaGameMode_C
/Game/00_Main/Core/GameModes/BP_GameState_MetaMenu.BP_GameState_MetaMenu_C
/Game/CrimeBossMeta/Core/MainMenu/Managers/BP_JobManagerComponent.BP_JobManagerComponent_C
/Script/Common_Data.META_Ambush
```

World-name context:
`/Game/00_Main/Maps/MetaGame/MetaMenu/MetaMenu.MetaMenu:PersistentLevel`.

These are candidate names/classes and outer contexts, not verified ownership rules.
Campaign job-manager context differs materially from the quickplay path. Crew class
name alone does not separate campaign and quickplay: a Quick-named component is
also present in campaign UI. Neither crew roster authority nor player mapping is proven.

First mission is database-owned in both contexts. A META_Ambush instance in the
campaign database is not proof of selected/available campaign mission identity or
safe GetFullInfo invocation. Later extraction must follow verified campaign manager
ownership/selection rather than blindly use global FindFirstOf on the mission base.
No field values, game UFunctions, launches, progression/result/save handlers invoked.

Campaign preparation, mission, results/return, save/reload/disabled regression and
remote-player evidence remain missing. Overall POC 01 stays PARTIAL; production HOLD.
