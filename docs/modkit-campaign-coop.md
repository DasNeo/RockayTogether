# ModKit research: campaign co-op

2026-12-01/02. Answers [modkit-campaign-coop-prompt.md](modkit-campaign-coop-prompt.md)
plus the coordinator's extra asks: Host/Join buttons in the main menu, reloading the
campaign from a swapped save, and making the campaign read-only for a guest.
ModKit: `D:\RCMD\CBModKit` (UE 4.27 editor project, uncooked Blueprints and maps,
editor DLLs with reflection metadata, no C++ source). Nothing in the ModKit was changed.

**Tags.** **[V]** verified in a ModKit Blueprint graph, data table, story graph or
reflected class. **[W]** official ModKit wiki only. **[I]** inferred, not checked.
Paths: `BP_MetaGameMode` = `/Game/CrimeBossMeta/Core/MainMenu/BP_MetaGameMode`,
job manager = `.../Managers/BP_JobManagerComponent`, story graphs =
`/Game/CrimeBossMeta/Resources/Graphs/**/SG*`, mission table =
`/Game/CrimeBossMeta/Resources/MetaMissions/DT_MetaMissionsDatabase`.

## Summary for the MVP

1. **Host/Join buttons** fit the official mod-widget system: a ModKit UGC mod can put
   its own screen into the main menu, campaign or multiplayer base screen and add a
   navbar tab for it. That mod is a separate ModKit pak, not UE4SS Lua.
2. **Reloading a swapped save works through the normal Continue path.** The campaign
   level reads the career file from disk on every load. Clear the save manager's
   cache, then open `MetaMenu` with `?resume_career=1`.
3. **The campaign writes the career on load, not only on exit.** `BP_MetaGameMode`
   saves right after its managers initialise, after every processed FPS result, and
   on EndPlay. A read-only guest therefore needs the swap-and-restore approach (or a
   hook on `IGS_SaveManager.SaveCareer`); there is no "read-only" flag.
4. **Story progress is driven by job callbacks in the story graphs.** A
   `BP_JobResultCallbackByID` node waits for a job class and branches on the result
   (Success / Fail / Ignored / Custom / Escaped). RockayBridge's success payload
   takes the success edge. **But 50 story-graph checks read FPS out-parameters**
   (`MissionData.*` tags), which a hand-built payload does not carry; see Q10.
5. **Bridged heisters are ignored.** The campaign matches FPS heisters to its own crew
   by character ID. Quickplay heisters do not match, so nobody dies, gets injured or
   gains XP from a bridged job.

## Extra asks

### Host/Join buttons in the main menu

- **[V]** The UGC mod object `IGS_UGCModBase` (plugin CrimeBossUGC) has
  `ModWidgets: Array<FIGS_ModWidgetData>`. Each entry has `WidgetClass` (allowed:
  `IGS_ModHUDWidget`, `IGS_ModMenuScreen`), `WidgetType` (`EIGS_ModWidgetType`:
  HUD, MainMenu, Campaign, Multiplayer), and slot `Padding`, `HorizontalAlignment`
  and `VerticalAlignment`.
- **[V]** Each base screen declares its `ModWidgetType` on `IGS_BaseMenuWidget`:
  `UMG_MainMenuBase` = MainMenu, `UMG_MetaMenuBase` = Campaign,
  `UMG_MultiplayerMenuBase` = Multiplayer. Native
  `IGS_BaseMenuWidget::AddModdedScreenToMenu(IGS_ModMenuScreen*)` adds the screen.
  It is not Blueprint-callable.
- **[V]** UGC events: `OnModInitialized`, `OnBaseScreenInitialized(CommonUserWidget)`,
  `OnModdedWidgetAdded(CommonUserWidget, OverlaySlot)`, `OnHUDCreated`,
  `OnStartedPlayingMatch`, `OnLevelAddedToWorld`, spawn events, settings events.
- **[W]** A mod menu screen goes into the base screen's widget switcher, keyed by its
  Screen Tag. The wiki example adds a navbar tab in `OnBaseScreenInitialized`:
  create a tab widget, add it to the navbar's horizontal box, call `AddTabReference`,
  then `Select Tab` on click. No API adds a button to an existing screen.
- **[V]** No stock asset uses `IGS_ModMenuScreen` (binary search of Content).
- **[V]** Stock buttons do this: Multiplayer opens `MultiplayerMenu` with `?listen`
  (quick join adds `?quickjoin`), and Continue opens `MetaMenu` with
  `?resume_career=1`. New career opens `MetaMenu` with `?newcareer=1`; Story Mode adds
  `?storymode=1`.
- **[I]** Recommended: a "Rockay Together" tab on the main-menu navbar opens a mod
  screen with Host and Join. The buttons talk to the companion through a file or
  local socket that the UE4SS side or the companion watches. A Blueprint mod cannot
  open sockets without native help, so the exchange is likely a file
  (`Saved/ModSettings/*.json` is already written by the mod-settings system **[W]**).
- **[I]** Cheaper alternative for the MVP: keep the UE4SS hotkeys and add the
  ModKit menu later. A ModKit mod also flags the game as modded
  (`MainMenu.ModdedGameInfo` **[V]**).

### Reloading the campaign from a swapped save

- **[V]** `BP_MetaGameMode.ReceiveBeginPlay` → `PrepareGameByLvlOptions` →
  `Initialize Components`. `GetManagersStartUpMode` returns `LoadFromSaveFile` when
  `IGS_SaveManager.HasNormalCareerSaveValidData(isStoryMode)`, otherwise
  `InitAsUsual` (new career). Every manager component then runs
  `Initialize(StartUpMode)`.
- **[V]** The Continue button (`UMG_MainMenu_TitleScreen`) runs
  `ClearCachedCareerSaveData` → `HasNormalCareerSaveValidData` → `LoadCareer` → an
  entitlement check (see below) → `MetaTransferHandler.ClearAll`,
  `SetCareerDebugData`, `SetDebugMode(false)`, `DestroySession` →
  `OpenLevel("MetaMenu", "?resume_career=1")`.
- **[V]** `IGS_SaveManager` keeps a cached career object (`CachedCareerSave`).
  `ClearCachedCareerSaveData` drops it, and `LoadCareer(isStoryMode)` re-reads it.
  `ForceLoadCareer(slotName, isStoryMode)` loads a named slot, and
  `GetAllCareerSaveFiles` lists the slots. The debug "load save" widget
  (`UMG_DebugCampaign_LoadWidget`) uses these.
- **[I]** To reload after swapping the file, call `ClearCachedCareerSaveData`, then
  open `MetaMenu?resume_career=1` (or do it from the main menu with Continue). From
  inside the campaign, first leave to the main menu. EndPlay saves the old state
  over the swapped file (see below), so swap only after the campaign level has
  unloaded.
- **[V]** Continue compares the career's `StartingEntitlementTags` with the
  player's owned DLC. If the save has DLC the guest lacks, a warning modal
  (`CampaignContinueWarning`) appears first. A guest without the host's DLC gets a
  modal, not a block; what happens to the DLC jobs is untested (the job manager has
  `Check and Remove Un Entitlement Jobs` **[V]**, which may delete them).

### Read-only campaign for a guest

- **[V]** Career writes in `BP_MetaGameMode`:
  - `Initialize Components`: always `SaveCareer` once all managers have loaded.
  - `Save` (called on `ReceiveEndPlay` and after `ProcessReturnedFromFpsData`):
    `SaveAccount`, then `SaveCareer` only if `CanCareerBeSavedOnEndPlay` is true.
    `SetCanCareerBeSavedOnEndPlay(true)` runs on `StartDay`.
  - Also `SaveChallengeRewardGenerated`, `SaveMultiplayerMoneyGenerated`,
    `CompleteCareer` (deletes the career).
- **[V]** `SaveCareer` asks each manager for its data via
  `IGS_SaveManager.OnCareerSaveDataRequested`, then writes the slot.
- **[I]** There is no read-only mode. Options, cheapest first:
  1. **Swap and restore (current plan).** The guest plays a copy; the companion
     restores the guest's own folder afterwards. Writes go to the copy and do no harm.
  2. Hook `IGS_SaveManager:SaveCareer` from UE4SS. It is a native UFUNCTION, so a
     hook can observe the call, but UE4SS-CB cannot skip the original. Making it a
     no-op needs a different approach.
  3. In the guest's mod, call `SetCanCareerBeSavedOnEndPlay(false)` after load. That
     only stops the EndPlay save, not the load-time and post-mission saves.
- **[I]** Guest actions on the map (start a job, buy, end the day) change the guest's
  copy only. The host's campaign stays authoritative; block those actions in the UI
  or ignore them.

## Story mission questions

Numbers from `DT_MetaMissionsDatabase` (255 Story rows: 142 with an FPS level, 113
without, i.e. trades, cinematics and meta-only steps) **[V]**. This matches the runtime
count in experiment 004.

### Levels and scenarios

**Q1. Level, scenario and quickplay twin.** **[V]** Of the 142 FPS story missions,
47 have an exact quickplay twin (same level class and scenario tag), 54 share only
the level, and 41 use a level quickplay never lists. Quickplay's table has one
Story row (`x_Tutorial`). The 41 without a quickplay level: intro beach and party,
FTUE banks, defence and free-team-member missions, Khan's yacht, Gold Cup golf
ambush and cemetery, stealth recons (FindDDS, Whitey, snooping, MTR bomb, StealC4),
HQ Raid, Robot Wasteland (`BP_Dream_`), Lambo, the Crash events and the restaurant
party. The full table is local in `.local/modkit-research/story_missions.tsv`.

**Q2. What the story scenario adds.** **[V]** A scenario is a script sublevel
chosen by the level's builder asset, e.g. `CUP_GoldCup/Script/CUP_Game_ReconTheHand.umap`
plus `DA_CUP_Game_ReconTheHand_LevelBuilder`, with its own Blueprints
(`Blueprints/Recon/BP_CUP_Recon_*`). The mission row only passes the level class
and `Scenario` tag (plus enemy, heat and stealth settings) via `FIGS_Meta2FPS_Data`.
**[I]** So objectives, scripted events and story NPCs live in the level, not in
the mission object. That is why quickplay's `DEBUG_CreateMission` with a campaign
ID already plays the story scenario.

**Q3. Story-only maps.** **[V]** The 41 levels above are normal `/Game/00_Main/Maps`
content (e.g. `MetaStoryScenarios/`, `BigHeists/CUP_GoldCup`). **[I]** They ship in
the base game's paks because the campaign loads them; quickplay can load them the
same way (experiment 004 loaded the Gold Cup recon scenario).

**Q4. Quickplay with a non-quickplay ID.** **[I]** Not checked in quickplay's
Blueprints. The likely failure is that quickplay looks up the mission class in
`DT_Quick_AllMissionsDatabase` for debrief and progression and finds no row, so
`MissionResult.MissionClassID` points at a class the quickplay save and UI do not
know. That would also explain the empty quickplay rewards. Open: export
`BP_GameState_QuickplayMenu`'s debrief functions (already exported, not yet read).

**Q4a. Player cap.** **[V]** The cap is `MaxCrewSize` on the mission row
(`FMETA_FPSMissionRowInfo`), alongside `MinCrewSize`. 26 FPS story missions have a
cap of 1, 7 have 2, and 109 have 4. Cap 1: intro beach 1–3, intro party, Khan
turncoat and birthday (loud, stealth, Jupiter kill), Gold Cup recons 1–3, police
station distraction and cemetery raid, the FindDDS family, Whitey observe and
snooping, MTR plant bomb, THV steal C4 day and night, Robot Wasteland, assassinate
banker, new Lambo, and the assassination random event. Cap 2: meet captain, candy
stash, candy dealers, lost candy, golf ambush, HQ raid great escape, and the
restaurant party. 11 are `StealthMode=Required`, mostly the same recon missions.
**[I]** The cap is a data value, but many of those levels are scripted around one
character (recon disguises, `CharactersRequiredButNotOwned` such as
`Char_PlayableEmployee` or `Char_Boss_Hand`). Raising it needs a level test.

### Cutscenes and dialogue

**Q5. Where cutscenes play.** **[V]** Story graphs play meta cutscenes on the city
map: 1,645 `BP_CutsceneCondition` nodes keyed by IDs from
`ST_MetaCutscenes` (e.g. `cup_CallToDragon`, `cup_GraveyardInvite`), plus 163
`BP_MovieCondition` and 34 `BP_PlayMetaDialogue` nodes. They sit before and after
job callbacks in the graph, not inside the FPS level. In-level sequences are
under each map's `Sequences/` folder (e.g. `CUP_GoldCup/Sequences`). A per-mission
list of cutscene IDs is not done yet.

**Q6. In-level story dialogue.** **[I]** Driven by the scenario sublevel (Q2).
Not traced.

**Q7. Cutscene choices.** **[V]** `IGS_MetaCutsceneSubsystem` has option and result
delegates (`OptionIndex`, `DefaultOption`, `TimeToSelect`, `IGS_MetaCutsceneResults`).
These run on the meta side, so co-op does not skip them: the host plays them on
their own campaign. **[I]** The default edge comes from `DefaultOption` when time runs out.

**Q8. Cinematic and StoryTrade jobs.** **[V]** `DoCinematicMission` sets the result
and fires `JobCompleted` without any FPS data, and `Do Trade` runs
`Trigger Story Trade Mission` on the meta side. `ProcessReturnedFromFpsData` skips
both types. The host can play them alone between co-op jobs.

### Story triggers and progression

**Q9. What advances a story goal.** **[V]** `ProcessReturnedFromFpsData` →
`ApplyMissionResultOverride` → `SetMissionResult` (from
`FPS2Meta_Data.MissionResult`) → heisters, loot, heat, stars → `JobCompleted`
delegate → `Save`. Story graphs listen through `BP_JobResultCallbackByID` nodes
(992 across all graphs). Each names a job class and maps results to next nodes,
e.g. Cemetery Raid: Success → 24, Fail/Ignored/Custom/Escaped → 45.
`BP_GoalManagerComponent.OnJobCompleted` only refreshes the goal list. Of the
callbacks, 942 send Fail somewhere other than Success; 50 treat both the same (e.g.
Security Inspection, the Crash events). So the only field the success edge needs is
`MissionResult = Success`.

**Q10. Out-parameters.** **[V]** Graphs read FPS-side mission data with
`BP_CheckMissionOutParameter` (140 nodes), `BP_SetGraphVariableByOutParameter`, and
`BP_AddJobParameterByOutParameter`. On the FPS side they are written with
`IGS_MetaTransferHandler.SetMissionData(tag, int)`, read with `GetMissionData`.
Story jobs that are checked:

| Job | Out-parameter |
|---|---|
| `cup_DepotRecon1-ControlRoom` | `CUP.LevelSeed` (stored for later Gold Cup jobs) |
| `cup_GoldCup-Gate/Glider/Basement` | `CUP.DragonBetrayal` |
| `99p_99Problems` | `99P.ArmyCleared`, `BitchKilled`, `FoundGold`, `RobotsCleared` |
| `cag_CagnaliFortress` | `CAG.CagnaliFortress.AssemblyLineSolved`, `CagnaliKilled`, `RobotsDestroyed` |
| `cag_RobotWasteland` | `CAG.RobotWasteland.Kills` |
| `coc_CokeOrCaviar` | `COC.FoundZangLetter` |
| `coc_KhanBirthdayLoud/Stealth`, `coc_Turncoat`, `99p_KillEngineer`, `snatch_AssassinateBanker`, `guide_LoansharkAssassination`, `guide_InvestigationKillWitness_Highway`, Weaken1–3 assassinations | `SmallHit.ASI.TargetDead` (Turncoat also `TurncoatCashTaken`) |
| `dds_DragonDogs` | `DDS.DogsSecured` |
| `hie_CarStealer` | `SmallHit.CAR.ToriniStolen` |
| `ops_ColdStrike-Boat/Vista` | `OPS.BombExploded`, `BombSecured` |
| `thv_TheHiddenVault1/2_*` | `THV.GoldenBoxTaken` |

The mission table's `MissionDataToOverrideResult` is empty for every story row, so
no story job overrides its result from these values. **[I]** For a bridged job, the
host must call `SetMissionData` for these tags before `ProcessReturnedFromFpsData`,
using what the quickplay run produced (if the quickplay level writes the same tags)
or sensible defaults (`TargetDead = 1` on success).

**Q11. Crew in story jobs.** **[V]** `FPS Apply Heisters Info From FPSfor Meta
Heisters` matches each FPS heister to `HeistersOnJob` by character ID
(`AreGraphCharactersIDsEqual`) and only then applies state, promotion and weapon
stats. Unmatched FPS heisters are skipped. Required characters are in the row
(`CharactersRequired`: Baker in candy stash, candy dealers, under siege, golf
ambush, cemetery raid, great escape; Jupiter and Smoke in lost candy; Jupiter in
JupKillKhan). Graphs can force a crew (`BP_ForceJobWithOwnedCrew`, Baker in HQ
Raid). `bDownedCharctersSurvive` is true only for `coc_CaviarDefense`. **[I]** A
bridged result with quickplay heisters leaves the campaign crew untouched: Baker
cannot die, but nobody gains XP or loses health either.

**Q12. Failure.** **[V]** Fail edges usually lead to an `META_EndNode_SG` with
`Result=Failed` (goal failed) or to retry branches. `BP_EndCampaign` appears only in
the intro (`BossDeadIntro`, `BossDeadFTUE`), HQ Raid, and the story-mode finale
(`EliminatedAllRivalBosses`). `BP_KillHeister` appears in the Crash random event,
the Hidden Vault flow and the Loanshark goal. **[I]** Bridging a quickplay loss as
Fail is safe outside the intro and HQ Raid, where a failure can end the campaign.

**Q12a. Story pay.** **[V]** 26 story rows use
`ReturnedDataProcessingMode=IgnoreLootAndWeapons`: intro beach 1–3, party,
FTUE 1–3, under siege; seven `guide_StrengthenArmy2-*`; two
`cup_StealExplosives-*`; the `rvg_khan_*` and `rvg_hielo_*` rival hits; and
`cag_RobotWasteland`. Only two rows reserve a reward (`fan_ArtGallery`: 100%
objective, `fan_NightAirfield`: 100% bonus). All others use `AcceptLoot`.
**[I]** RockayBridge should credit nothing for the 26, and should not substitute
the objective value when the mode ignores loot.

**Q13. Plotlines and DLC.** **[V]** Graphs gate content with `BP_UserIsEntitledTo`:
`Entitlement.Season01.GoldCup` (Gold Cup activator and flow, gang cleanup) and
`Entitlement.Season01.CagnalisOrder` (Cagnali flow). The Continue entitlement
check above also applies. **[I]** A guest without these DLCs would see a warning on
the swapped career and may lose DLC jobs on their copy. The host's campaign is
unaffected.

### More than one player

**Q14–Q17.** Not verified. Checking player starts, replication flags of scenario
actors and in-level sequence handling needs the level sublevels (`.umap`) opened in
the editor. **[V]** One data point: the Meta→FPS struct has
`ExpectedPlayerCount`, `MpLobbyType` and `LobbyVisibility` fields
(`FIGS_Meta2FPS_Data`, `FIGS_SharedMetaTransfer_Data`). The FPS side is built for
lobbies whether the mission came from the campaign or quickplay. **[V]** No
`DA_MultiplayerMissionsSettings` entry makes a mission multiplayer-capable; it only
holds menu categories.

**Q18. Campaign as listen server.** **[V]** The campaign opens `MetaMenu` without
`?listen`, while the multiplayer menu uses `?listen`. None of the exported
campaign Blueprints checks `IsStandalone` or the net mode. Job launch is native
(`IGS_JobManagerBaseComponent.StartCurrentJob`). **[I]** Opening `MetaMenu` with
`?listen` might be the minimal change, but the meta managers are not replicated
(their state lives in the host's components). A guest would join an empty map, not
the host's campaign. The RockayBridge quickplay route stays the practical one.

## Open items

- Q4 (quickplay debrief with a campaign ID), Q6, and Q14–Q17 need the quickplay
  debrief graphs read and the story sublevels opened in the editor.
- A per-mission cutscene list (Q5) can come from the graph scan in
  `.local/modkit-research/graph_scan.txt`.
- Not tested in game: a Continue reload after a swap, and the out-parameter calls.

## Method

Read-only: a headless editor commandlet (`UE4Editor-Cmd -run=pythonscript`) ran an
export server that wrote T3D exports, class docs and data-table columns, and a
summariser turned graphs into readable flow. Scripts, raw exports and tables stay
local in `.local/modkit-research/` (see `server.py`, `t3dsum.py`,
`scan_graphs.py`, `analyze_missions.py`). Startup takes about a minute once the
DDC is warm (about 20 minutes the first time).
