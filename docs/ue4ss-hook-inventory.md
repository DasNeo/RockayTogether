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
- **The blocker is input and output, not hooks.** Blueprints have no file or socket
  access ([modkit-campaign-coop.md](modkit-campaign-coop.md)). Today the companion
  talks to the mods through files that Lua reads and writes. The guest save swap also
  copies files from Lua. A pure-ModKit build needs a new channel. Options:
  - Move all file work into the companion.
  - Signal through `Saved/ModSettings/*.json`. Whether the game re-reads it at
    runtime is **[I]** and untested.
  - Keep a tiny UE4SS or native helper just for input and output.
- About 25 native calls are **unverified**. One check in the ModKit editor settles
  them all.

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

### Native functions (category 4, needs one editor check)

| Module | Functions |
|---|---|
| Common_Save | `ClearCachedCareerSaveData`, `LoadCareer`, `SetMetaData` |
| Common_Data | `GetOwningTile`, `GetWarTile`, `GetScenario`, `GetUserDifficulty`, `GetAllyVariation`, `GetFPSMissionID`, `GetFpsMissionsIdsWithSubType`, `GetLobbyVisibilityType`, `GetMissionObjectiveMonetaryValue`, `GetPLayersSoldiersAmount`, `SetPLayersSoldiersAmount` |
| Payback | `OverridePlayerInventory`, `ForceSwapToPawn`, `SwapToNextPlayer`, `GetPlayerLoadoutFromAICharacter` |
| BF_FrameworkBase / BF_FrameworkGame | `ServerSetScriptInvulnerable`, `DoesMultiplayerSessionExist`, `GetId`, `InventoryToLoadout` |
| CrimeBossMeta / BF_Loading / IGS_UIFramework | `ShowMenuTransition`, `OpenLevel`, `IsThisScreenOnTop` |
| BF_AI | `Activate` |
| AdvancedSessions | `LoginUser` (Blueprint plugin, very likely callable) |
| Engine | `SetGamePaused`, `ResetIgnoreMoveInput`, `IsLocalController` (stock Blueprint nodes) |

The only native function already known **not** to be callable is
`IGS_BaseMenuWidget::AddModdedScreenToMenu` **[V]**. We don't use it.

### Property writes

`ScriptManagerInstance` (Bridge, turf wars) is a native property. Like the native
functions, it needs the editor check (category 4). If it isn't writable, the turf-war
patch needs a replacement of the class that owns it.

## Input and output (category 3)

| Use (mod) | What it does | Pure-ModKit route |
|---|---|---|
| Capture file (Bridge) | Carries the selected job across the level load to quickplay | Keep it in the game instance or mod object **[I]**: does the UGC mod object survive level loads? |
| `wanted.txt`, job map file (Bridge) | Configuration and job map from outside | Build it into the pak as a data table |
| `edited.sav` swap and copy (LiveSync) | Puts the host's career into the guest's save slot | The companion copies the file. The mod only clears the cache and reloads |
| `join-test.txt`, companion kv files (LiveSync) | The companion triggers a mirror or join | **Needs a new channel**: see the summary |
| `log.txt` (LiveSync) | Debug log | `PrintString` / `UE_LOG` |

## Dev-only tooling (dropped)

`StaticFindObject`, `FindAllOf`/`FindFirstOf` lookups, `ForEachFunction`-based probe
hooks, `LoadAsset` warm-ups and `ExecuteInGameThread`/`ExecuteWithDelay` exist only
because Lua runs outside the game's object graph. Blueprints have direct references,
`GetAllActorsOfClass` and delays.

## Next step if the move goes ahead

1. In the ModKit editor, check that the category-4 functions show up as Blueprint
   nodes. This takes about 30 minutes and turns the unverified rows into 1 or 3.
2. Test the input/output channel: can a mod Blueprint notice a change the companion
   makes while the game runs, through `Saved/ModSettings` or another file the game
   reads? If not, a pure-ModKit build is not realistic, and the replacement patch
   doesn't change that.
3. Only then try a Blueprint replacement. Start with `BP_GameState_QuickplayMenu`:
   it's the smallest fork with the biggest gain, because it carries the result back.
