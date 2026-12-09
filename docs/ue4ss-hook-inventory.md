# UE4SS hook inventory: what a pure-ModKit version would need

Issue [#27](https://github.com/DasNeo/RockayTogether/issues/27).

2026-12-09. Answers one question: could Rockay Together leave UE4SS and ship as
ModKit paks only? It lists every hook and every game call the kept mods make today
(RockayBridge 0.18.9, RockayLiveSync 0.7.5-probe), and sorts each one into a
category. RockayStoryProbe and the Phase 0 probe are dev tools and are left out.

**Categories**

1. **Stock ModKit.** A mod Blueprint can do it with no base asset replaced.
2. **Replacement.** It needs a base Blueprint replaced. That only works with the
   patched `UE4Editor-IoStoreUtilities.dll` plus `RemapPluginContentToGame`.
3. **Native only.** Blueprints can't do it at all, so it needs UE4SS or an external
   process.
4. **Unverified.** It's a native C++ function. A mod Blueprint can call it only if
   it's flagged `BlueprintCallable`. The UE4SS header dump doesn't record that flag,
   so someone has to search for the node in the ModKit editor.

**Tags** are as in [modkit-campaign-coop.md](modkit-campaign-coop.md): **[V]** verified,
**[I]** inferred.

## Summary

- **[V]** Every Blueprint we hook or call exists in the ModKit
  (`D:\RCMD\CBModKit\CrimeBoss\Content`) as a full, uncooked asset, from 1 to 14 MB.
  So a Blueprint replacement is possible for each hook target.
- Only 3 to 4 Blueprints would need replacing: the quickplay game state, the heister
  selection screen, the multiplayer menu base, and maybe the game instance. Each
  replacement is a full fork that has to be redone after game updates.
- Most of the logic we call (job manager, city map, finance, UI events, menu game
  mode, game instance) is **Blueprint code**. A mod Blueprint can call it directly.
- **Input and output likely has a stock route.** Blueprints can't use arbitrary files
  or sockets, but they do have the save-game nodes: `SaveGameToSlot`,
  `LoadGameFromSlot` and `DoesSaveGameExist`. The mod defines a SaveGame Blueprint,
  for example `RT_Bridge`, with fields for a command, a counter and the data. The
  companion writes that slot, and a mod timer polls it about once a second. The mod
  replies by saving the slot, and the companion watches the folder. The save swap's
  file copy moves into the companion. **[I]**, untested. Open points:
  - Where does the game's own save system put a plain slot, and does it compress it?
    Careers get an extra zlib wrapper.
  - The GVAS header versions have to match the game. So the mod writes the slot
    once, and the companion only edits that file.
  - The companion writes to a temp file and renames it. The mod retries a slot that
    fails to load.
  - Steam Cloud may sync the save folder.
- **For live job data, use the session itself.** AdvancedSessions' extra session
  settings can carry small values (job ID, day, difficulty) from host to guest
  **[I]**. A replicated mod actor could carry more, but only while both players are
  connected **[I]**. Writing into the game's memory from the companion is ruled out:
  it's fragile, and it looks like cheat tooling.
- **[V]** 26 of the 28 native calls are Blueprint-callable (2026-12-09, Python probe;
  see below). Only `ShowMenuTransition` and `LoginUser` aren't exposed, and neither
  is essential.

## Hooks

| Hook (mod) | Purpose | Category | Pure-ModKit route |
|---|---|---|---|
| `BP_GameState_QuickplayMenu:PrepareDebriefData` and `:ProcessMissionResults` (Bridge) | Catch the quickplay result and carry it back to the campaign | 2 | Replace the game state; call our Blueprint at the end of both functions |
| `UMG_MetaMenu_HeisterSelection:UpdateMissionInfo` and `:Construct` (Bridge) | Capture the selected campaign job on the prep screen | 2, maybe 1 | Replace the widget, or read the selection from a mod widget in `OnBaseScreenInitialized` (Campaign) **[I]** |
| `UMG_MultiplayerMenuBase:OnContinueFromDebriefScreen` (Bridge, LiveSync) | Return host and guest from the debrief to the campaign | 2, maybe 1 | This is a mod-widget base screen (Multiplayer). A mod widget may be able to bind to the debrief's Continue event without a replacement **[I]** |
| `BP_MultiplayerGameInstance` `OnSuccess_*` / `OnFailure_*` (LiveSync, issue #5) | Get the session search result from `JoinServerByInviteCode` | 2, maybe 1 | Not needed if the mod uses the stock code-entry screen's own flow. Otherwise replace the game instance (the riskiest replacement) |
| `NotifyOnNewObject IGS_GameStateGame` (Bridge) | Run code at the start of a gameplay level | 1 | UGC events `OnLevelAddedToWorld` / `OnStartedPlayingMatch` **[V]** |
| `LoopAsync` polling: pawn death watch, pending capture, hook refresh (both) | Respawn and guard guests, apply the capture after load | 1 | Timers in a mod actor or widget. Spawn events come from UGC **[V]** |
| `RegisterKeyBind` (both) | Hotkeys | 1 | Buttons on a mod menu screen; the debug keys are dropped |

## Game calls

### Blueprint functions (category 1)

A mod Blueprint can call these once it has the object: through `GetAllActorsOfClass`,
the game mode's components, or the game instance.

- **`BP_JobManagerComponent`:** `AddJob`, `RemoveJob`, `SetCurrentJob`,
  `ProcessReturnedFromFpsData`, `PayMoneyForTurfWar`, `CalculateDifficultyForMission`,
  `CalculateHeatState`, `GetEnemyTier`, `GetFPS_DifficultyForMission`,
  `GetPrimaryEnemyVariationFromMission`, `PickSecondaryEnemyVariationForMission`,
  `DEBUG_CreateMission`. The `CurrentJob` property write is the same as
  `SetCurrentJob`.
- **`BP_quick_JobManagerComponent`:** `SetMissionConfiguration`.
- **`BP_CityMapComponent`:** `AddMissionEvent`, `JobAdded`, `RefreshAllTiles`,
  `HandleAllQueuedMapEvents`, `IsThereQueuedMapEvent`, `CheckIfAllMissionsAreSpawned`.
- **`BP_CityMap`:** `UpdateHeatAndInvestigation`.
- **`BP_FinanceManagerComponent`:** `ChangeBalance`, `MissionMoneyEarned`.
- **`BP_UIEventsManagerComponent` / `BPI_UIEventManager`:** `FinanceInfoUpdated`,
  `JobsUpdated`, `CrewUpdated`, `PlayersArmyAmountUpdated`, `RequestCityMapRefresh`.
- **`BP_EventManagerComponent`:** `DeleteGraphFromPool`.
- **Manager `Load(mode)` / `Initialize(mode)`:** used by the F12 mirror. These are
  overridden on the Blueprint manager components, so they're callable **[I]**.
- **`BP_GameMode_Menu`:** `SetMissionData`, `RequestMissionLobby`, `GetPlayerRespect`.
- **`BP_GameState_QuickplayMenu`:** `CreateBaseSession`.
- **`BP_MultiplayerGameInstance`:** `JoinServerByInviteCode`,
  `CheckMissionAndTryToJoin`, `NotifyPrivilegeCheckResult`.
- **`UMG_ChainDebrief`:** `OnContinue`.
- **`BP_ScriptManagerBase`:** `GetMissionResult`.

### Native functions

**[V]** Checked on 2026-12-09 by running a Python script in the headless ModKit editor
(`UE4Editor-Cmd.exe CrimeBoss.uproject -run=pythonscript`). Unreal's Python exposes
only Blueprint-callable functions. As a control, `AddModdedScreenToMenu`, which we know
isn't Blueprint-callable, came back as not exposed.

| Callable (category 1) | Owning class |
|---|---|
| `ClearCachedCareerSaveData`, `LoadCareer`, `SaveCareer` | `IGS_SaveManager` |
| `SetMetaData` | `IGS_MetaTransferHandler` |
| `GetOwningTile`, `GetScenario`, `GetLobbyVisibilityType`, `GetUserDifficulty` | `META_BaseMission` |
| `GetFPSMissionID`, `GetAllyVariation`, `GetMissionObjectiveMonetaryValue` | `META_BaseFPSMission` |
| `GetWarTile`, `GetPLayersSoldiersAmount`, `SetPLayersSoldiersAmount` | `META_TurfWar` |
| `GetFpsMissionsIdsWithSubType` | `META_MissionsDatabase`, `QuickMissionsDatabase` |
| `OverridePlayerInventory`, `GetPlayerLoadoutFromAICharacter` | `IGS_PaybackGameplayStatics` |
| `ForceSwapToPawn` | `PaybackPlayerSwapper` |
| `SwapToNextPlayer` | `PaybackGameModeBase` |
| `ServerSetScriptInvulnerable` | `IGS_ObjectStatus` |
| `DoesMultiplayerSessionExist` | `IGS_BadFlyGameplayStaticsFramework` |
| `InventoryToLoadout` | `IGS_PlayerMetaTransferComponent` |
| `IsThisScreenOnTop` | `IGS_Screen` |
| `OpenLevel`, `GetId`, `Activate`, and the Engine nodes | stock or several classes |

Not exposed: `ShowMenuTransition`, which is a cosmetic loading transition, and
`LoginUser` from AdvancedSessions. The plugin's async nodes may not show up in Python,
and we only call it for a probe. `AddModdedScreenToMenu` isn't exposed either, as
already known **[V]**.

### Property writes

`ScriptManagerInstance` (Bridge, turf wars) is a native property. It's still
unchecked (category 4): `get_editor_property` in the same probe would settle it. If it isn't writable, the turf-war
patch needs a replacement of the class that owns it.

## Input and output (category 3 under UE4SS-style file access, category 1 through a SaveGame slot)

| Use (mod) | What it does | Pure-ModKit route |
|---|---|---|
| Capture file (Bridge) | Carries the selected job across the level load to quickplay | Keep it in the game instance or mod object **[I]**: does the UGC mod object survive level loads? |
| `wanted.txt`, job map file (Bridge) | Configuration and job map from outside | Build it into the pak as a data table |
| `edited.sav` swap and copy (LiveSync) | Puts the host's career into the guest's save slot | The companion copies the file. The mod only clears the cache and reloads |
| `join-test.txt`, companion kv files (LiveSync) | The companion triggers a mirror or join | `RT_Bridge` SaveGame slot, polled by the mod; see the summary |
| `log.txt` (LiveSync) | Debug log | `PrintString` / `UE_LOG` |

## Dev-only tooling (dropped)

`StaticFindObject`, `FindAllOf`/`FindFirstOf` lookups, `ForEachFunction`-based probe
hooks, `LoadAsset` warm-ups and `ExecuteInGameThread`/`ExecuteWithDelay` exist only
because Lua runs outside the game's object graph. Blueprints have direct references,
`GetAllActorsOfClass` and delays.

## Next step if the move goes ahead

1. ~~Check the native functions~~: done on 2026-12-09, 26 of 28 are callable.
2. Test the SaveGame slot (about 30 minutes). A test mod saves `RT_Bridge` once.
   Note where it lands and its format. Edit the file from outside while the game
   runs, and check that the mod's polling timer reads the new value. If this fails
   and session settings can't carry what's needed, a pure-ModKit build isn't
   realistic.
3. Only then try a Blueprint replacement. Start with `BP_GameState_QuickplayMenu`:
   it's the smallest fork with the biggest gain, because it carries the result back.
