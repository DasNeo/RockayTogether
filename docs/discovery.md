# Discovery evidence ledger

### Native heist preparation and result processing — 003-B3 offline

- Status — Observed in cooked Blueprint and local SDK declarations.
- Environment — Steam 25106786, UE4SS-CB d935b5b SDK. The
  `BP_JobManagerComponent.hpp` and `Common_Save.hpp` hashes match the 001-S manifest.
- Sources and reproduction — [003-B3 offline decoder commands](experiments/003-campaign-quickplay-round-trip.md#offline-result-transport-check--2026-11-30).
- `UBP_JobManagerComponent_C::SetupFPSHeist` takes an FPS mission class,
  `FIGS_Meta2FPS_Data&`, `FIGS_SharedMetaTransfer_Data&` and a success
  boolean reference. `TryingToStartFPS` contains the setup, native data
  transfer, last preparation and framework launch sequence.
- `UBP_JobManagerComponent_C::ProcessReturnedFromFpsData` takes const
  references to `FIGS_SharedMetaTransfer_Data` and `FIGS_FPS2Meta_Data`.
  The body reads `CurrentJob` and transfer mission data and contains calls
  for crew, earnings, career save and transfer cleanup. The game-instance
  subsystem `UIGS_MetaTransferHandler` declares both transfer structs as
  properties. The quickplay menu graph tests for FPS data, reads shared
  data and has a cleanup call.
- Limits and next experiment — Runtime owner, thread and lifetime remain
  unverified for the result path. After 003-B3, use one private solo
  result to test host data availability at the debrief and after return.

### Gas Station campaign launch observation — 003-A1

- Status: Observed. Normal Gas Station gameplay and zero watched callbacks.
  Three quickplay manager hook removal requests failed after campaign travel.
- Game build and framework version: Steam 25106786, UE4SS-CB Patch 4 d935b5b,
  Lua 5.4, installed `0.0.2-poc02.16`.
- Source: [003-A1 results](experiments/003-campaign-launch-results.md),
  [001-L5 private launch](experiments/001-priority-capture-results.md) and
  [002-L Gas Station pair](testing/002-gas-station-descriptor-results.md).
- Symbols: the existing GameInstance `HostFromLobby` and `ServerTravelToMap`
  Blueprint helpers plus the quickplay manager's `LogStartQuickplayMission`,
  `LogStartFPSMission` and `StartMission`. The exact declaring paths and
  SDK-derived signature context are recorded in [001-L3](experiments/001-script-observer.md).
- Ownership and lifetime: callbacks discard borrowed arguments. Deferred reads
  reacquire qualified roots. Detach is requested outside the callback.
- Evidence and limits: preparation matched 002-L. The opening objective was
  “Go to the Truck.” The framework launch calls and network authority remain
  open. F9 is metadata-only in the next revision.
  [003-A2](experiments/POC-03.md#003-a2--campaign-launch-metadata)

### Campaign launch and network-role metadata — 003-A2

- Status: Observed at the main menu and campaign preparation.
- Game build and framework version: Steam 25106786, UE4SS-CB Patch 4 d935b5b,
  Lua 5.4, `0.0.3-poc03.1`.
- Source: [003-A2 results](experiments/003-campaign-launch-metadata-results.md).
- Symbols: exact preparation widget `StartMission` with
  `WidgetBlueprintGeneratedClass` owner and raw flags `0x0C000000`.
  Framework `StartMission` reports `0x04022401`. On
  `/Script/Engine.KismetSystemLibrary`, `IsStandalone`, `IsServer` and
  `IsDedicatedServer` each report `0x14022401`.
- Ownership and lifetime: the F9 request checks loaded UFunction wrappers
  and their declaring owners on the queued game-thread callback. It releases
  the wrappers when the capture returns.
- Observation and limits: five matching targets, 11 and 23 ms, zero errors.
  Signatures remain SDK-derived. World context and roles remain open.

### GameEngine, World and NetDriver ownership — 003-A3

- Status: Observed in three runtime states.
  [003-A3 results](experiments/003-active-world-network-results.md)
- Build and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b, Lua 5.4,
  installed `0.0.3-poc03.2`.
- Source: the preserved `Engine.hpp` from [001-S](experiments/001-sdk-results.md)
  and the previously observed game-instance outer in
  [001-L5](experiments/001-priority-capture-results.md).
- Symbols: `UGameEngine.GameInstance`, `UWorld.OwningGameInstance`,
  `UWorld.NetDriver`, `UNetDriver.World`, `UNetDriver.ServerConnection`.
- Ownership, thread and lifetime: F9 queues a bounded game-thread read.
  Reflected object properties and current ownership qualify each read.
  Wrapper references stay within the callback.
- Observation: `MainMenu` and campaign Robbery's `HubGenerator_Root`
  qualified in 7 and 6 ms. Both returned `driver=null_or_invalid`. Private
  quickplay Robbery returned `NetDriverEOS`, with a matching world backlink and
  `server_connection=null_or_invalid`, in 8 ms.
- Limits and next check: the same world path occurs in both modes. No valid
  server connection was available to exercise its ancestry guard. Exact mode
  and remote joining remain open. The 003-A3 disposable career ended.
  [003-A4](experiments/POC-03.md#003-a4--standalone-world-check) starts with
  a standalone query at the main menu.

### HostFromLobby server settings declaration

- Status: Observed SDK declaration. Runtime arguments and semantics are unknown.
- Build and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b.
- Source: `ServerSettings.hpp` and `BP_MultiplayerGameInstance.hpp` matched
  the preserved [001-S SDK manifest](experiments/001-sdk-results.md).
- Symbols: `BP_MultiplayerGameInstance_C.HostFromLobby` accepts an
  `APlayerController*`, `FServerSettings` and `FString` option string.
  The struct declares map name, connection count, server name, public flag
  and an options string. It has no dedicated campaign descriptor field.
  The same Blueprint declares a `Server Settings` member of that type.
- Ownership and lifetime: the actual call site, argument direction, encoding,
  thread, session readiness and lifetime remain unknown. The options strings
  are opaque at this stage.
- Observation and limits: the function delivered zero callbacks in both
  [001-L5 quickplay](experiments/001-priority-capture-results.md) and
  [003-A1 campaign](experiments/003-campaign-launch-results.md). The declarations
  give no safe route for enabling EOS on a campaign world. Keep references
  local and use built-in UI flows until the launch contract is established.
  The member is a candidate for a bounded ownership and presence comparison.
  Its strings must stay private. Start with whether values are populated and
  whether the lobby and gameplay samples agree.
- Pinned `StructProperty:GetStruct()` constructs a wrapper with a null data
  pointer in the reference source. Use it for metadata only. A future value
  read requires the separate live member wrapper and its object/property
  mapping checks. Installed behavior for this member remains untested.
  [Pinned struct property source](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaXStructProperty.cpp#L48-L56)

### KismetSystemLibrary.IsStandalone — 003-A4

- Status: Observed true at the main menu and false during solo private
  quickplay gameplay. [003-A4 results](experiments/003-standalone-world-results.md)
- Game build and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b,
  Lua 5.4, `0.0.3-poc03.3`.
- Symbol: `/Script/Engine.KismetSystemLibrary:IsStandalone`. SDK declares
  `bool IsStandalone(const UObject* WorldContextObject)`. Runtime matched
  the guarded wrapper, class and flags. The call returned Lua booleans.
- Ownership and lifetime: the existing Kismet class default object serves
  as caller. A separate, qualified game instance supplies world context.
  The queued game-thread callback keeps no wrappers after the call.
- Campaign follow-up: [003-A5](experiments/003-gas-station-standalone-results.md)
  returned true in Gas Station gameplay. The specific quickplay network
  role, host launch path and remote joining remain open.

### Quickplay selection and lobby configuration — 003-B1

- Status: Observed in a private Strip Mall Downtown Canal lobby. The
  five runtime flag values match the cooked Blueprint exports.
  [003-B1 results](experiments/003-quickplay-lobby-configuration-results.md)
- Build and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b, Lua 5.4.
- Source: `BP_quick_JobManagerComponent.hpp`, `Common_Data.hpp`,
  `Common_Save.hpp` and `PaybackDefinitions_enums.hpp` from the local
  SDK. [001-S](experiments/001-sdk-results.md)
- Symbols: the quickplay manager declares `SetCurrentJob(UMETA_BaseMission*)`
  returning bool, `SetCurrentJobDifficulty(EIGS_ScenarioDifficulty)`,
  and two configuration functions taking a mission object, user difficulty
  and visibility. The SDK-spelled `DEBUG_SetCusomMissionData` takes
  `FIGS_Meta2FPS_Data` and an FPS mission class. The transfer struct declares
  scenario, difficulty, startup sources, and campaign type among its fields.
  Its debug consumer and side effects remain unknown.
- Ownership and lifetime: the probe checks exact declaring classes and
  reads only metadata and the mapped live lobby enums, on a queued game
  callback. It reads no function arguments and invokes none of these game
  functions.
- Limits: exact runtime role, mutating calls and marshalling remain
  unverified. The three enum values alone leave generated loot and bonus
  objective parity open.

### Cooked quickplay parameter directions — 003-B2 follow-up

- Status: Observed in five bounded cooked UFunction exports.
- Build and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b.
- Source: selected exports of `BP_quick_JobManagerComponent`. Their
  function flags agree with the [003-B1 runtime capture](experiments/003-quickplay-lobby-configuration-results.md).
  Reproduce through `python -B .local/source-review/003-quickplay-exports.py "<GAME>"`.
- Signature details: `SetCurrentJob` takes an object input and returns
  a boolean. `SetCurrentJobDifficulty` takes one enum input.
  `SetMissionConfiguration` lists mission, user difficulty and visibility
  inputs in that order. `SetCurrentMissionUserData` lists user difficulty,
  visibility and mission inputs in that order. `DEBUG_SetCusomMissionData`
  lists struct then class inputs. The recorded inputs have neither const
  nor reference flags.
- Limits: decoding established serialized parameter order and direction.
  It skipped Blueprint instructions after verifying their byte span.
  Live call order, host authority, object acquisition and mutation effects
  remain unverified.
  [Field layout](https://github.com/FabianFG/CUE4Parse/blob/master/CUE4Parse/UE4/Objects/UObject/UnrealType.cs)

### Native two-player Gas Station — 003-B2

- Status: Observed native join, win and return in a private lobby with
  two humans. [003-B2 results](experiments/003-native-two-player-control-results.md)
- Build and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b, Lua 5.4.
- Evidence: the host captured the exact Gas Station quickplay definition.
  The maintainer reported the win and that both players landed on Missions
  without a lobby.
- Limits: after-mission party membership and reuse are unverified. The
  stock lobby had different live difficulty values from the campaign
  sample. No launch or result integration occurred through the mod.

### Cached career save identity candidates

- Status: Verified cache path, slot equality and populated ID. The account
  and quickplay IDs differed from the career value in 002-G. Refuted as a
  stable campaign key across the 002-H Continue path.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b.
- Source: `Common_Save.hpp` and [001-C](experiments/001-campaign-city-map-results.md).
  The raw 001-C log observed `/Script/Common_Save.IGS_SaveManager` below the
  candidate game instance.
- Symbols: `UIGS_SaveManager.CareerSlotName` is `FString`.
  `CachedCareerSave` points to `UIGS_PaybackSaveGameCareer`, which declares
  `SaveData_Career`. `FIGS_SaveData_Career` declares `SaveSlot`, `bIsFilled`
  and `CampaignVersion`. Its base `FIGS_SaveData_Base` declares `MetaPersistentId`.
- Parameters, ownership, thread and lifetime: stage four compares the manager
  outer to the campaign world's `OwningGameInstance`. It checks the cached
  class and `SaveData_Career` mapping. Revision .12 held one ID string in
  process memory for the revisit and logged only comparison outcomes. The
  current batch uses callback-local comparisons.
  [Pinned FString property read](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUObject.cpp#L998-L1010).
- Limits and next experiment: account and quickplay data share the same base.
  The ID field may be profile-scoped. [002-F](testing/002-career-cache-results.md)
  verified the qualified cache and the fresh-menu control. .11 adds
  `CachedAccountSave.SaveData_Account.MetaPersistentId` and
  `CachedQuickplaySave.SaveData_Quickplay.MetaPersistentId` to the same read-only
  callback, with exact reflected mappings and private equality reports.
  [002-G](testing/002-id-scope-results.md) observed both differences.
  [002-H](testing/002-career-revisit-results.md) recorded a different ID after
  Continue with the same day, balance and cache qualification.
  [002-S](testing/002-saved-campaign-results.md) reproduced the change in the
  bracketing save copies. The reason for the change remains open.

### Saved profile-local campaign attempt counter — 002-S

- Status: Verified within the inspected history. Identity use is proposed
  within that host profile and campaign mode.
- Game build and framework version: Steam 25106786, backups read offline.
- Source and path: the observed `GVAS` `SaveDataCompressedBuffer` in
  `AccountSlot.sav` contains UTF-8 JSON. Its `statistic.singleplayer` map
  includes `Statistics.Singleplayer.Completion.Attempts.Roguelite.Normal`.
- Ownership and lifetime: same-profile account and career copies were paired
  from closed-game backups. Copies sampled across eight current Day 1 sessions
  had value 6. The older Day 5 campaign had value 5. The current count stayed
  constant across the documented Continue despite a different career ID.
- Reproduction and limits: [002-S evidence and commands](testing/002-saved-campaign-results.md).
  No proof of counter semantics through reset, recovery, other modes or
  mismatched saves. The tag suffix and the stored `UD_Easy` difficulty
  are independent observed values.

### Selected ordinary mission parameters — 002-I

- Status: Verified for Strip Mall and Gas Station on the tested build.
  The Strip Mall cancellation control suppressed the descriptor.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b.
- Source and symbols: `Common_Data.hpp` declares
  `UMETA_MoneyMaking.m_MoneyMakingMissionSave`. `FMETA_MoneyMakingMissionSave`
  inherits `MissionID` and float `CurrentIntelMultiplier` from
  `FMETA_BaseMissionSave`. The derived struct declares `Difficulty`,
  `UserDifficulty`, `GangsterTier` and `SWATTier` as byte-backed enums,
  `WantedStars` as `int32` and `SelectedLoot` as `FGameplayTag` with `TagName`.
  [Pinned struct field lookup](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUScriptStruct.cpp#L146-L165),
  [mapped nested struct pusher](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUObject.cpp#L603-L608),
  [enum pusher](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUObject.cpp#L863-L890).
- Ownership, thread and lifetime: one scheduled callback checks the current job
  and its reflected selection bool. It reads mapped save fields only while the
  job is valid and the callback is within its soft deadline. Only a complete
  descriptor is serialized.
- Observation and limits: [002-I](testing/002-mission-descriptor-results.md)
  recorded one JSON row during preparation and suppressed it on the returned
  map. [002-K](testing/002-display-crew-mission-tile-results.md) verified the
  Strip Mall tile fields. [002-L](testing/002-gas-station-descriptor-results.md)
  matched Gas Station's live values to the saved row using the local SDK
  enum declarations. The saved parameter map is empty for both jobs.
  Live map access and launch behavior remain open.

### Selected mission tile — 002-K

- Status: Verified for selected Strip Mall and Gas Station, with an unselected control.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b.
- Source and symbols: `Common_Data.hpp` declares
  `FMETA_BaseMissionSave.MissionOnTileInfo`. The nested struct declares
  `OwningTileTag` as a gameplay tag, `TilePositionIndex` as int32 and
  `IsRandomEvent` as bool.
- Ownership, thread and lifetime: the selected MoneyMaking callback checks
  the mapped tile struct and nested tag against their declared fields. After
  the existing descriptor, it emits a separate JSON row with the exact
  definition path and all three qualified values. Wrappers remain local.
- Observation and limits: [002-K](testing/002-display-crew-mission-tile-results.md)
  returned `MetaMenu.CityMap.Tile9`, index `-1` and random-event flag `false`
  twice. [002-L](testing/002-gas-station-descriptor-results.md) returned
  `MetaMenu.CityMap.Tile18` and matched the saved tile fields.
  The map control produced no tile row. Lifetime across days, the meaning of
  the index and uniqueness among similar jobs remain unknown.

### Linked paperdoll heister data — 002-J

- Status: Verified same-world actor, base ancestry and mapped display ID
  reads. The backlink was unavailable.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b.
- Source and symbols: `UMG_PlayerSlotWidget.hpp` declares `PaperdollSlot`.
  `BP_MenuPaperdollSlot.hpp` declares `Menu Slot` as a `BP_MenuSlot_C` pointer
  and `CurrentHeisterData` as `FCommonHeisterData`. The cooked package under
  `/Game/00_Main/Blueprints/PaperDolls/` exports `BP_MenuPaperdollSlot_C` with
  the Engine Blueprint metaclass. The filled [002-J](testing/002-paperdoll-crew-results.md)
  actor was `BP_MetaMenuPaperdollSlot_C` in the same directory. The SDK declares
  `BP_MenuPaperdollSlot_C` as its parent. `Common_Data.hpp` declares byte-backed
  `CharacterID` and int32 `UniqGenericId` on the struct.
- Ownership, thread and lifetime: the scheduled preparation callback uses
  the four owned widgets and samples populated slots only. The paperdoll and
  menu-slot actor must be valid and in the campaign world. Revision .16
  checks the exact declaring base, rejects aliases across populated widgets
  and rejects contradictory backlinks. A direct reference with an unavailable
  backlink can produce a candidate when the mapped enum matches the widget.
- Observation and limits: both filled [002-J2](testing/002-paperdoll-subclass-results.md)
  samples had unavailable backlinks before struct access.
  [002-K](testing/002-display-crew-mission-tile-results.md) observed Baker
  `-1` and Ace `2` in two filled samples on the same slots.
  [002-K2](testing/002-display-crew-slot-move-results.md) verified Ace's
  value across slots 2 and 3. The same value identifies Ace in eight saved
  copies of this run and a different archetype in the prior run. Launch
  assignment remains open. [002-S](testing/002-saved-campaign-results.md).

### Campaign number in analytics declarations

- Status: Proposed lead. The number's source and semantics are unknown.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b.
- Source and symbols: `BF_Analytics.hpp` declares int32
  `FIGS_AnalyticsCommonMetaAttributes.CampaignNum`. `CrimeBossMeta.hpp`
  declares `UIGS_MetaCommonUtilities.GetCommonAnalyticsAttributes(UObject*)`,
  returning that struct. `PaybackDefinitions.hpp` declares the statistics
  tags `CampaignAttempts` and `CampaignPlaythroughs`.
- Limits: field and function declarations establish neither a link to the
  counters nor read safety or stability across Continue. No read was attempted.

### Linked preparation character info — 002-E

- Status: Verified actor metadata in a filled sample. Both actor pointers
  were absent or invalid in both sampled slots. The character data and ID
  branches remain unexercised. 002-I reproduced both absent pointers and .14
  switched to the linked paperdoll route.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4.
- Source and symbols: `BP_MenuSlot.hpp` declares `CharData` and `SelectedCharData`
  as `UCharacterData_C*`. `UCharacterData.hpp` declares `CurrentSlot` and
  `MetaCharacter`. `Common_Data.hpp` declares `UMETA_Character.m_CharacterInfo`,
  including `ID` and `UniqGenericId` on `FMETA_CharacterInfo`.
- Ownership, thread and lifetime: one scheduled stage starts at validated UI
  widgets and same-world actors. It requires a matching slot backlink,
  `META_Character` ancestry and an exact mapped character info field. It logs
  the raw int32 only when the enum matches the cached widget ID.
- Observation and limits: [002-E2](testing/002-focused-character-ids-results.md)
  read the intended filled cache and confirmed a reset after cancellation.
  All four character data pointer reads returned absent or invalid values.
  Persistence, individual generic identities and final crew assignment remain open.

### Menu-slot character tag — 002-D

- Status: Verified wrapper, owner and same-world checks in one filled capture.
  Tag value was `None` for both populated slots.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4.
- Source and symbols: `UMG_PlayerSlotWidget.hpp` declares an object property
  candidate `MenuSlot` of type `ABP_MenuSlot_C*`. `BP_MenuSlot.hpp` declares
  `FGameplayTag SelectedCharTag`. `GameplayTags.hpp` declares `FName TagName`.
  The cooked path is `/Game/00_Main/Maps/Menu/BP_MenuSlot.BP_MenuSlot_C`.
- Parameters, ownership, thread and lifetime: the stage qualifies the actor
  class and matches its world to the game state. It checks the struct mapping
  and reads the nested name in the same scheduled callback. Only the bounded
  string is logged. No game UFunction is called.
- Observation and limitations: [002-D](testing/002-slot-tags-results.md) read
  empty tags for both filled slots. Both batches still showed selection true.
  [002-E](testing/002-character-ids.md) tests an alternate character data route.
  [Pinned world binding](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/include/LuaType/LuaUObject.hpp#L465-L469),
  [pinned mapped struct binding](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUScriptStruct.cpp#L146-L165).

### Preparation slot cache — 002-C through 002-C4

- Status: Verified owned pointer and cached IDs. `ActiveScreenWidget`
  yielded no valid value in four samples.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4.
- Source: local `BP_GameState_MetaMenu.hpp`, `UMG_MetaMenuBase.hpp`,
  `UMG_MetaMenu_HeisterSelection.hpp`, `UMG_PlayerSlotWidget.hpp` and cooked
  directory. 002-B observed the matching campaign game state in the same level.
- Symbols: `Meta Menu Base` points to the menu. `UMG_MetaMenuBase_C` declares
  both `ActiveScreenWidget` and `UMG_MetaMenu_HeisterSelection` as object pointers.
  `PlayerSlotWidget1` through `PlayerSlotWidget4` expose a declared
  `CachedCharacterID` enum on the exact slot class.
- Ownership, thread and lifetime: one scheduled stage checks the observed
  MetaMenu context, exact classes, field types and slot outer before a scalar
  read. Map and cancellation samples check for stale slot values. Wrappers remain local.
- Observation: `Meta Menu Base` qualified as `ObjectProperty` three times.
  The scan exhausted the field cap before it read the property. The .4 revision
  stops at the last required field with the same limits.
  [002-C results](testing/002-preparation-slots-results.md).
- Follow-up: .4 read the menu pointer and reached the class guard. Its log did
  not identify the runtime class. Cooked headers confirm the UMG metaclass for
  all three widget types. .5 checks those exact classes and reports any menu
  or slot mismatch with the actual class.
  [002-C2 results and cooked export check](testing/002-preparation-retest-results.md).
- Observation: .5 qualified the menu class in all four stages and got no valid
  active screen, including both preparation captures. .6 follows the dedicated
  owned widget. [002-C3 results](testing/002-widget-metaclass-results.md).
- Observation: .6 read `224, 3, 255, 255` during a filled capture and all `255`
  in two other captures. The third batch still showed selection true.
  [002-C4 results](testing/002-owned-selection-results.md).
- Limitations and reproduction: the selected-character map lacks a pinned
  upstream property handler. Cached enum values require a slot-by-slot UI
  comparison and provide no launch or identity authority.
  [002-D](testing/002-slot-tags.md).

### Owned campaign crew arrays — 002-B

- Status: Verified lengths under the qualified campaign owner in both states.
  `HeistersOnJob` was refuted as a count of the visible preparation picks.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4.
- Source: local `BP_MetaGameMode.hpp`, `BP_CrewManagerComponent.hpp`,
  `CrimeBossMeta.hpp`, and the cooked package directory. Both arrays appeared as
  `ArrayProperty` in [001 batch results](experiments/001-batched-runtime-results.md).
  The pinned upstream reference supplies the read-only length implementation.
  [Array binding](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaTArray.cpp#L77-L83).
- Symbols: `BP_MetaGameMode_C.BP_CrewManagerComponent` owns a candidate
  `BP_CrewManagerComponent_C` derived from `/Script/CrimeBossMeta.META_CrewManagerComponent`.
  The native class declares `CrewHeisters` and `HeistersOnJob` as `TArray<UMETA_Character*>`.
- Ownership, thread and lifetime: the separate scheduled stage reacquires the
  campaign root and validates exact class, outer, native ancestry and metadata.
  Each wrapper stays within its callback. `GetArrayNum()` returns an integer.
- Observation: both samples read `CrewHeisters=5` and `HeistersOnJob=0`.
  The UI reported Team 5/5 and two selected picks. The selected Strip Mall
  definition resolves offline to `Multistore-Center`.
  [002-B results](testing/002-crew-counts-results.md).
- Limitations: Team capacity remains unknown.
  `FMETA_PlayerInfo` declares `Army` and `AvailableArmy`, but the live owner and
  UI correspondence are unverified. Both remain outside this probe.

### Campaign day and balance — 002-A

- Status: Verified for two stable city-map samples and one menu control.
- Game build and framework version: Steam 25106786, UE4SS-CB 3.0.1 Patch 4/d935b5b, Lua 5.4.
- Source: local `BP_MetaGameMode.hpp`, `BP_DailyManagerComponent.hpp`,
  `BP_FinanceManagerComponent.hpp` and `CrimeBossMeta.hpp`. The
  [campaign city-map observation](experiments/001-campaign-city-map-results.md)
  identifies the candidate game mode. The matching upstream registry and pusher
  identify `IntProperty` and its signed 32-bit value contract.
  [Registry](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/UE4SSProgram.cpp#L850-L874),
  [integer pusher](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUObject.cpp#L437-L440).
- Symbol and type: `BP_MetaGameMode_C.BP_DailyManagerComponent` points to
  `BP_DailyManagerComponent_C.CurrentDay` (`int32`). Its
  `BP_FinanceManagerComponent` points to a `BP_FinanceManagerComponent_C` with
  inherited `/Script/CrimeBossMeta.META_FinancialManagerComponent.Balance` (`int32`).
- Ownership, thread and lifetime: the probe qualifies candidate class, exact
  MetaMenu path, reflected owner fields and component outers in the scheduled
  callback. Only numeric values enter the JSON row. Candidate qualification
  leaves active-world authority unverified.
- Observation and reproduction: the main menu produced no values. Two map
  snapshots returned day `1` and balance `135000`, matching Day 1 and Cash 135k
  to displayed precision. Six save paths changed as in the disabled control.
  Exact save semantics, day advancement and reload remain open.
  [002-A results](testing/002-day-balance-results.md).

### Gas Station selected in campaign and quickplay — 001-N4/N5
- Status: Observed on Steam 25106786 with UE4SS-CB d935b5b and .17.
- Source: [001-N5 results](experiments/001-gas-station-lobby-results.md), [Shops catalog](experiments/001-shops-availability.md).
- Symbol / behavior: campaign `m_MoneyMakingMissionSave.MissionID` and lobby `QPLobbyMissionInfo.MissionID` match their separate stock rows. Both rows resolve to `BP_RobberyStoreMissionObject_C` and `Mission.SmallHit.Robbery.Cheap_GasStation` offline.
- Parameters / return / ownership: guarded, callback-local reads from the owned job and qualified native menu manager. The maintainer observed random variant selection through Shops. No exact picker call was traced.
- Limitations and next experiment: differing objective presets, live parameters and campaign-derived launch remain open. [POC 02](experiments/POC-02.md) starts with daily and financial component fields.

### Selected gas station and jewelry definitions — 001-N4
- Status: Observed. Campaign gas station and quickplay jewelry definition IDs read in one process.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b, UE4.27, .17, Lua 5.4.
- Source: [001-N4 results](experiments/001-stock-pair-confirmation-results.md), collected 2026-11-27.
- Symbol / behavior: guarded `m_MoneyMakingMissionSave.MissionID` resolved the campaign gas station. `QPLobbyMissionInfo.MissionID` resolved the expected quickplay jewelry variant. Attached cooked rows resolve each exact ID and identify a distinct gas station quickplay counterpart.
- Ownership / thread / lifetime: campaign ID read from the owned job and lobby ID from the qualified menu job manager. Both sampled existing properties through scheduled stages. No callback arguments or retained wrappers.
- Observation / limitations: two complete batches and zero diagnostic errors. Campaign jewelry unavailable. Six `.sav` files changed hashes. Byte comparison does not establish semantics or attribution.
- Follow-up: [001-R1](experiments/001-disabled-save-control-results.md) reproduced changes to the same six paths with the probe disabled. Confirm the exact gas station quickplay ID with the probe reactivated in [001-N5](experiments/001-gas-station-lobby.md).

### Save writes with the POC disabled — 001-R1
- Status: Observed. One control run, no probe runtime markers.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b, .17 installed but disabled.
- Source: [001-R1 results](experiments/001-disabled-save-control-results.md), collected 2026-11-27.
- Behavior: the same six account, career and quickplay `.sav` paths changed SHA256 with the POC disabled. Thirteen paths remained present.
- Observation and limitations: controlled activation and verified before/after files. The live UI stages, semantics of file differences and progression were not independently recorded. Starts use consecutive disposable states without restoration.
- Follow-up: original activation restored and verified. Keep known save differences separate from progression or restore claims.

### Reserved quickplay StartMission window — 001-L5
- Status: Observed. The distinct launch window completed. FPS identity remains unknown.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b, UE4.27, .17, Lua 5.4.
- Source: [001-L5 results](experiments/001-priority-capture-results.md), collected 2026-11-27.
- Symbol / behavior: quickplay LogStartQuickplayMission yielded preparation window 1, LogStartFPSMission logged RESERVED, and quickplay StartMission was the source of launch window 2. Both guarded stage pairs completed in 40/15 ms per window.
- Ownership / thread / lifetime: fresh roots qualify under MultiplayerMenu GameState and GameEngine. No arguments were read. Queued ordering alone does not place the sample within the engine call or establish the OS thread.
- Observation / limitations: quickplay FPS field null/invalid and GameInstance NO_ID twice. WinterOps-Vista is the lobby definition ID. Five removal requests, zero errors, no late rows. No detach confirmation or save/hitch comparison.
- Next experiment: the separate mission table route below now provides a candidate for runtime ID confirmation. Repeat sampling of these fields needs new usage evidence.

### Common_Data developer settings and stock mission rows
- Status: Observed in SDK declarations and cooked tables. Live table selection and launch authority are unknown.
- Game build and framework version: SDK from Steam 25106786 and UE4SS-CB d935b5b. Reference review 2026-11-27.
- Source: [mission table source review](experiments/001-mission-table-source-review.md), local `Common_Data.hpp` and `Engine.hpp`.
- Fully qualified symbol and signature: `UIGS_Common_DataDevSettings_Missions` declares `MissionsDataTable`, `MetaMissionsDataTable` and `QuickMissionsDataTable` as `TSoftObjectPtr<UDataTable>`. `FMETA_MissionDatabase` declares a `UMETA_MissionID` subclass and nested `MissionInfo.FPSMissionInfo.FPSMissionID`, an `UIGS_BaseMissionObject` subclass.
- Parameters / return values / ownership / thread / lifetime: declarations only. Both game-instance database subsystem classes declare a mapping getter. Neither lookup ownership, invocation, nor managed row lifetime is verified.
- Observation / limitations: local tagged table exports resolve `RowStruct` and definition/FPS references. Police Raid has no same-class-and-scenario row in the quickplay aggregate. The jewelry pair shares the FPS class and selected fields but has mode-specific bonus-objective presets. Cooked superclass evidence supplies ancestry without a live class sample. The pinned upstream Lua property registry omits the soft object handler.
- Next experiment: [001-N4](experiments/001-stock-pair-confirmation.md), confirm both jewelry IDs on the normal UI. The static table provides no proof of live generated parameters or a safe launch API.

### Early state windows miss the StartMission boundary — 001-L4
- Status: Observed, two complete queued windows and five removal requests; descriptor incomplete.
- Game build and framework version: Steam 25106786 candidate; UE4SS-CB d935b5b / engine 4.27; .16 / Lua 5.4.
- Source: [001-L4 results](experiments/001-event-capture-results.md), captured 2026-11-27; final log/hash recorded there.
- Symbol / behavior: LogStartQuickplayMission and LogStartFPSMission each trigger queued state reads (38/22 ms). FPSMission ID null/invalid and GameInstance NO_ID twice. Lobby definition is WinterOps-Vista, not an FPS class or proven campaign mapping.
- Ownership / thread / lifetime: fresh queued roots qualify under the known MultiplayerMenu GameState / GameEngine guards; borrowed arguments remain unread. Queue delay rounds to 0 ms, not proof of inline execution or actual OS thread identity.
- Observation / limitations: three helpers deliver, but the third StartMission hits the two-window cap; its post-event state is NOT_EXERCISED. Cancel/removal IDs 5..1 return without errors; no future-detachment or no-hitch proof inferred.
- Next experiment: .17 reserves the launch slot, preserving two windows/shared 50 ms limits; 314 mocks/fourteen hashes pass. [001-L5](experiments/001-priority-capture.md) runtime NOT_RUN; no new reader/hook/argument access.

### Three quickplay callbacks delivered — 001-L3
- Status: Observed; one five-target experiment, gameplay/no problems maintainer-confirmed.
- Game build and framework version: Steam 25106786 candidate; UE4SS-CB d935b5b / engine 4.27; .15, Lua 5.4.
- Source: [001-L3 results](experiments/001-script-observer-results.md), 2026-11-26; complete local log/hash recorded there.
- Fully qualified symbol and signature: known BP_Quick_JobManagerComponent_C:LogStartQuickplayMission, :LogStartFPSMission and :StartMission each deliver once. Signatures remain SDK-derived; no arguments inspected. Both known GameInstance helper counters remain zero.
- Parameters / return values / ownership / thread / lifetime: callbacks ignore all borrowed data and return nil. Three deliveries share raw timestamp 22:47:22, not proof of stack nesting, causality or actual OS thread. Five framework removals return without errors, not future-detachment proof.
- Observation and reproduction: preflight flags 0x0C000000 for first three targets, 0x0C820000 for log helpers; script IDs 1..5, arm 24 ms. Five summaries match three call rows; no errors/truncation/late rows. Thirteen hashes matched at collection; no agent game launch/save restoration.
- Limitations, confidence and next experiment: new actual call-boundary evidence justifies queued state sampling, not direct UObject/argument access in callbacks. .16 [001-L4](experiments/001-event-capture.md) uses primitive signals, fresh queued roots, two coalesced windows and shared soft deadlines; 309 mocks/fourteen deployed hashes. Event-timed reads NOT_RUN; FPS mapping/authority unproven.

### Zero HostFromLobby callbacks during reported gameplay launch — 001-L2
- Status: Observed; registration/removal request demonstrated, callback delivery unexercised.
- Game build and framework version: Steam 25106786 candidate; UE4SS-CB d935b5b, engine 4.27; .14, Lua 5.4.
- Source: [001-L2 results](experiments/001-host-observer-results.md), 2026-11-26; local log/hash retained there. Maintainer confirms gameplay/no problems.
- Fully qualified symbol and signature: known BP_MultiplayerGameInstance_C:HostFromLobby; SDK void declaration unchanged. Framework reports script hook (1,1), then removal ID 1; no callback/arguments observed.
- Parameters / return values / ownership / thread / lifetime: no callback executed, so no actual callback-thread, wrapper-lifetime or marshaling proof. Observation interval is 45 raw-log seconds; no cap/truncation or late callback. Raw timezone unestablished.
- Observation and reproduction: .14 BOOT/READY, ARMED and DETACH_REQUESTED calls_logged=0; zero diagnostic/framework Error/Fatal entries. Loader resolves/enables ProcessLocalScriptFunction; settings enabled. Twelve source/install/manifest hashes still match; no restored saves or agent game launch.
- Limitations, confidence and next experiment: registration is not delivery; zero calls does not establish non-execution or failed framework interception. .15 prepares five fixed declared local helper candidates, not claimed positive controls. See [001-L3](experiments/001-script-observer.md): 284 mocks/thirteen deployed hashes; new dispatch NOT_RUN. No argument reads/native launch hooks.

### Count-only Blueprint observer and refined cleanup finding — .14
- Status: Proposed; matching reference-source review and 252 mocks complete; installed script hook NOT_RUN.
- Game build and framework version: Steam 25106786 / UE4SS-CB Patch 4 d935b5b / Lua 5.4 candidate; .14.
- Source: [001-L2](experiments/001-host-observer.md), 2026-11-26, with immutable source links; observed .13 symbol/owner/flags and local void SDK signature.
- Fully qualified symbol and signature: /Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C:HostFromLobby, void with PlayerController, FServerSettings and FString; raw flags 0x0C000000 observed in 001-L1. No normal call/arguments yet observed.
- Parameters / return values / ownership / thread / lifetime: callback ignores all parameters and returns nil; no UObject access or retained wrappers. Metadata/registration/removal use scheduled queue. Reviewed script dispatch/removal share a mutex; removal is outside callback with active guard. Only handles/counters persist; eight call rows plus one truncation row; no rearm.
- Observation and reproduction: native removal maps generic IDs to native IDs before detaching; the separate cleanup comparison can retain Lua references, so earlier concern did not prove failed detachment. New observer uses script path, not native launch hooks. Pinned low-level UEPseudo source URL returned 404; no full low-level audit claimed. Twelve .14 hashes verified; fresh stable backup/rollback retained; agent did not launch the game.
- Limitations, confidence and next experiment: framework still marshals parameters before Lua and may fail outside callback protection. A successful removal return is only DETACH_REQUESTED/confirmed=false. Installed compatibility remains unverified; source/mocks justify only 001-L2's narrow experiment. Native argument observer remains blocked; POC 01 PARTIAL / overall HOLD.

### Launch owners/raw flags observed in main menu — 001-L1
- Status: Observed, one capture; not verified hook support or call behavior.
- Game build and framework version: Steam 25106786 candidate; UE4SS-CB d935b5b, engine 4.27, .13, Lua 5.4.
- Source: [001-L1 results](experiments/001-launch-contract-results.md), 2026-11-26; local log/hash retained in report.
- Fully qualified symbol and signature: StartMission/StartMissionInternal under /Script/BF_FrameworkBase.IGS_GameInstanceFramework; GetFPSMissionInfoBP under /Script/Common_Data.META_MissionsDatabase; HostFromLobby under known /Game/00_Main/Core/BP_MultiplayerGameInstance class. Raw flags respectively 0x04022401, 0x08080C00, 0x04420401, 0x0C000000. Signatures remain SDK-derived, not runtime-inspected.
- Parameters / return values / ownership / thread / lifetime: exact declaring owner and UFunction guards pass within scheduled stage; GetFunctionFlags reads metadata in 3 ms. Hook API types report function, registered=false; no callback/argument storage accessed or retained.
- Observation and reproduction: six matched stages, zero diagnostic errors, batch 5,167 ms; MainMenu GameMode/GameState context takes 34 ms. Eleven source/install/manifest hashes match. Stable log snapshot preserved; no code change or mock rerun.
- Limitations, confidence and next experiment: no normal call, FPS mapping or hook cleanup exercised. No explicit hitch/save/normal-exit assessment supplied. Continue callback/thread/cleanup review offline; no repeat capture/restart. POC 01 PARTIAL / overall HOLD.

### Launch metadata and observation prerequisites — .13
- Status: Proposed; matching reference-source and SDK review completed; native reads NOT_RUN.
- Game build and framework version: Steam 25106786; UE4SS-CB Patch 4 / d935b5b; .13, Lua 5.4 candidate.
- Source: [001-L1](experiments/001-launch-contract.md), 2026-11-26, with immutable source links and local SDK declaration references.
- Fully qualified symbol and signature: four exact candidates in launch_contract.lua: IGS_GameInstanceFramework.StartMission/StartMissionInternal, META_MissionsDatabase.GetFPSMissionInfoBP and BP_MultiplayerGameInstance_C.HostFromLobby. Signatures remain SDK-derived; GetFunctionFlags is a framework metadata read, not a game UFunction call.
- Parameters / return values / ownership / thread / lifetime: four lookups, exact wrapper/declaring-owner checks, four raw unsigned 32-bit flag reads, soft 50 ms. All references stay in the scheduled stage; hook API types are strings only. No registration/parameter iteration/setter/game invocation. Final-read overruns remain PARTIAL.
- Observation and reproduction: 230 mock cases pass, including 33 new cases. Eleven source/install hashes match with game closed, binaries/settings/activation unchanged; .12 rollback/log and a fresh stable save backup retained. Agent did not launch the game. Next capture: one menu-only 001-L1 batch.
- Limitations, confidence and next experiment: reference registration branches on flags/function pointer, not path alone. Cleanup compares stored native IDs against generic IDs; safe cleanup and in-callback removal cannot be assumed. Actual calling thread and argument lifetime/marshaling are unverified in the CB fork. API presence/raw flags never clear observer=BLOCKED. POC 01 PARTIAL / overall HOLD.

### Owned menu descriptor absent in lobby and mission-info panel — 001-N3
- Status: Observed, one two-state session; no problems maintainer-reported.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .12, Lua 5.4.
- Source: [001-N3 results](experiments/001-menu-mission-descriptor-results.md), 2026-11-26; preserved local log/hash in report.
- Fully qualified symbol and signature: known BP_GameState_QuickplayMenu_C.MissionData reflects ObjectProperty; returned pointer has no valid object in either sample. UMissionData_C full class path/schema and downstream types/values remain NOT_EXERCISED.
- Parameters / return values / ownership / thread / lifetime: root candidate under MultiplayerMenu PersistentLevel; root read within scheduled game callback. No descriptor wrapper obtained/retained, no global fallback. Both MENU_END report NO_DATA in 13 ms.
- Observation and reproduction: native lobby then maintainer-confirmed mission-info panel. Two complete six-stage batches, 12 matched pairs, zero diagnostic errors; no problems reported. Native WinterOps-Boat definition ID repeats, job-manager FPS class still null. Ten source/install/manifest hashes match.
- Limitations, confidence and next experiment: null/invalid root does not disprove other usage/lifecycle or mapping feasibility. Three sampled cache routes now supply no FPS definition. Stop retrying them without new evidence; review normal launch-call observation and exact callback/signature/thread/lifetime/cleanup contracts offline before any observer implementation. No hooks/getters added; native C++ hooks deferred.

### Owned menu descriptor and wrapper conversions — .12 preparation
- Status: Proposed; SDK/reference source inspected, new native reads NOT_RUN.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .12, Lua 5.4.
- Source: local BP_GameState_QuickplayMenu/UMissionData/Common_Data/Common_Save declarations; matching reference sources linked in [001-N3](experiments/001-menu-mission-descriptor.md), 2026-11-26.
- Fully qualified symbol and signature: known menu GameState.MissionData points to UMissionData_C; its full class package path is UNKNOWN until runtime. Require that exact SDK FName, BlueprintGeneratedClass path shape and reflected MetaMission/ObjectProperty, Mission/StructProperty, `Meta 2FPS Data`/StructProperty. Mission.ID declares FPS base subclass; Mission.Map FName; transfer.MapName FString.
- Parameters / return values / ownership / thread / lifetime: follow owned pointer, log actual class/outer before values; no global first descriptor. Three static lookups, one state query, 64+16 field inspections/seven value reads, soft 50 ms. References/structs/text wrappers remain callback-local; only framework conversions allowed.
- Observation and reproduction: 197 mocks pass, including 40 new guards/failure cases and replacement six-stage entrypoint. d935b5b handlers return mapped struct/name/string wrappers; source GetStruct returns another local UScriptStruct wrapper, not a separately verified iterator path. Unknown nested name lookup can return nil, preserving .11 interpretation limits.
- Limitations, confidence and next experiment: runtime-discovered package plus typed root/schema qualifies a candidate, not independently allowlisted class authority. Source is a matching upstream reference, not proof of every CB fork binding. Collect private lobby/optional normal mission-info panel in 001-N3; no mission replay, getter, hook, offset or save mutation. Mapping call graph remains unknown.

### Native gameplay/failed return and empty GameInstance ID — 001-N2
- Status: Observed, one runtime session; mission failed/one human maintainer-confirmed.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .11, Lua 5.4.
- Source: [001-N2 results](experiments/001-instance-mission-context-results.md), 2026-11-26; preserved local log/hash in report.
- Fully qualified symbol and signature: BP_MultiplayerGameInstance_C.CurrentMission/StructProperty root reflected. SDK-generated nested key attempted, but no valid class in lobby, OPS_WinterOps/OPS_Persistent gameplay or post-failure MultiplayerMenu. Nested field existence/type and returned ancestry are not proven by null.
- Parameters / return values / ownership / thread / lifetime: GameEngine outer/mapped struct checks pass three times; references reacquired per scheduled callback, not retained. Same instance name string is not identity/lifetime/persistence proof. Gameplay GameMode/GameState are BP_GameMode_C/BP_GameState_C.
- Observation and reproduction: three complete six-stage batches, 18 stage pairs, zero diagnostic errors. Context stages 9/7/5 ms report NO_ID. Initial lobby definition ID WinterOps-Boat; gameplay native-menu first manager absent; return CurrentMission/lobby ID null, LastPlayedMission StoryMission populated, FPSMission ID null.
- Limitations, confidence and next experiment: normal failed native mission is not a diagnostic failure or campaign bridge. AI count/hitch/profile comparison not supplied. World-context 56/66/43 ms includes soft overruns. Review alternative MissionData/UMissionData path offline; preserve negative findings and do not repeat empty-field captures.

### GameInstance mission context and alternative descriptor owners — .11 preparation
- Status: Proposed; SDK declarations inspected offline, new reads NOT_RUN.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .11 source, Lua 5.4.
- Source: local BP_MultiplayerGameInstance.hpp, Struct_CurrentMission.hpp, UMissionData.hpp, Common_Data.hpp, Common_Save.hpp and prior .5 candidate log; [001-N2](experiments/001-instance-mission-context.md), 2026-11-26.
- Fully qualified symbol and signature: `/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C.CurrentMission` declares FStruct_CurrentMission; nested `MissionID_24_490C4A54431B1923E81C1E83DF62EE64` is generic UClass, not a declared FPS subclass. Menu GameState.MissionData/UMissionData.Mission.ID is an alternative, deferred pointer path.
- Parameters / return values / ownership / thread / lifetime: proposed callback-local GameEngine-owned candidate, reflected StructProperty and mapped struct checks; four exact class lookups, one first candidate, 32 metadata inspections/two value reads, soft 50 ms. No wrapper survives delay/travel.
- Observation and reproduction: 157 mocks pass, including 27 new cases and updated six-stage entrypoint. Native ancestry/generated key/GameEngine guard remain untested. MoneyMaking's save declaration has no direct FPSMissionInfo; row info does, so a save.FPSMissionInfo shortcut is unsupported.
- Limitations, confidence and next experiment: headers still expose no normal mapping call graph or getter contract. UClass may be FPS, campaign or another family; log rather than cast. Collect native lobby/gameplay/normal return in one private solo session if normal UI permits. No injected launch, progression handler or native hook.

### Native lobby definition ID and null FPS class — 001-N1 runtime
- Status: Observed, one two-state runtime session; no mission launch/bridge verified.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .10, Lua 5.4.
- Source: [001-N1 results](experiments/001-native-descriptor-results.md), 2026-11-26; preserved local log/hash in report.
- Fully qualified symbol and signature: exact BP_Quick_JobManagerComponent_C fields CurrentMission/ObjectProperty, LastPlayedMission/ObjectProperty, `FPSMission ID`/ClassProperty, QPLobbyMissionInfo/StructProperty. Lobby nested MissionID is BP_Quick_ops_WinterOps-Boat_MissionID_C; returned ancestry PaybackDefinitions.META_MissionID.
- Parameters / return values / ownership / thread / lifetime: borrowed manager under BP_GameState_QuickplayMenu_C; CurrentMission is META_StoryMission under QuickMissionsDatabase. LastPlayedMission and FPSMission ID log NATIVE_NULL. Mapped lobby struct/ID read through existing scheduled callback; no wrappers retained across stages.
- Observation and reproduction: maintainer completes campaign preparation/private lobby for same UI missions as before. All ten stage pairs complete without diagnostic errors; native stages 45 ms NO_MANAGER in campaign / 38 ms OBSERVED in lobby. Same campaign MoneyMaking ID, selected=true. Eight deployment hashes still match.
- Limitations, confidence and next experiment: null prelaunch FPS class does not prove permanent absence or impossible hosting. The two definition IDs differ; mapping/equivalence remains unknown. No invocation, peer/mission inspection or progression validation. Review startup/gameplay descriptor ownership offline; do not repeat these captures merely to retry null fields.

### Native quickplay owner and descriptor schema — 001-N1 preparation
- Status: Observed for prior lobby candidate names; Proposed for new guarded reads.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .10 source.
- Source: local .5 lobby log and SDK declaration export; [001-N1](experiments/001-native-descriptor.md), 2026-11-26.
- Fully qualified symbol and signature: BP_Quick_JobManagerComponent_C under `/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent`; candidate outer is BP_GameState_QuickplayMenu_C, not GameMode. Fields declared CurrentMission, LastPlayedMission, `FPSMission ID`, QPLobbyMissionInfo; nested MissionID uses PaybackDefinitions.META_MissionID.
- Parameters / return values / ownership / thread / lifetime: proposed callback-local reflection/field reads; exact names/types and owner ancestry gate values. Six lookups, one candidate, 32 property callbacks, five value reads maximum; soft 50 ms. No wrappers cross delays, no game UFunction invoked.
- Observation and reproduction: .5 log contains manager under GameState; .10 new schema/value boundaries NOT_RUN. 130 offline mocks pass, including 31 new cases; no native safety inferred.
- Limitations, confidence and next experiment: SDK GetFPSMissionInfoBP signature is a mapping lead only. Exported headers contain no call bodies/graphs; no safe getter contract or campaign/FPS equivalence established. Collect one two-state 001-N1 batch, retaining explicit null/missing/type/budget outcomes. No offsets or normalized field names.

### Ordinary-heist loss / terminal campaign context
- Status: Observed, one runtime lifecycle; campaign-end outcome maintainer-reported.
- Game build and framework version: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; .6 probe.
- Source: [001-M1 results](experiments/001-heist-loss-results.md), 2026-11-26; local preserved log hash recorded there.
- Fully qualified symbol and signature: META_BaseMission first-candidate query returns `/Script/Common_Data.META_TurfWar` under META_MissionsDatabase during ordinary-heist preparation. No game function invoked.
- Parameters / return values / ownership / thread / lifetime: name-only queries through existing scheduling; no retained wrappers or property values; native thread identity uninstrumented.
- Observation and reproduction: preparation/gameplay/results-campaign-end captures each complete nine queries, zero errors. Maintainer confirms loss, Baker death, campaign end, no map return or other problems.
- Limitations, confidence and next experiment: selected-heist mismatch demonstrates global first mission is unsuitable. Terminal screen has MetaMenu context, which cannot identify resumable city-map state. No death/result/save semantics verified. Review owned CurrentJob access offline; no replay/restore requested. New disposable data needed before another campaign probe.

### Solo turf-war lifecycle candidate contexts
- Status: Observed (one runtime lifecycle); query completion checked from preserved log.
- Game build and framework version: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; probe .6.
- Source: [001-T1 report](experiments/001-turfwar-lifecycle-results.md), 2026-11-26.
- Fully qualified symbol and signature: name-only candidates, no invoked game signature. Gameplay world `/Game/00_Main/Maps/HubGenerator/HubGenerator_Root.HubGenerator_Root:PersistentLevel`; game-mode class `/Game/00_Main/Core/GameModes/BP_GameMode.BP_GameMode_C`.
- Parameters / return values / ownership / thread / lifetime: nine fixed first-candidate queries per state; scheduled name reads only; no object references retained between windows. Actual native thread identity uninstrumented.
- Observation and reproduction: one key per preparation/gameplay/results/map-return state. All four cycles complete, zero errors; win/no hitches/unexpected changes reported. Gameplay job/crew/base-mission queries have no valid first result; candidates return in MetaMenu.
- Limitations and next experiment: first crew changes Quick-class game-state child to campaign-class game-mode child; database mission changes StoryMission to TurfWar. Neither identifies selected job. Ordinary-heist capture next; inspect owned CurrentJob only after validating reflection and access. No hosting/result/persistence claim.


Updated 2026-11-26. Runtime names, class metadata and local SDK declarations have
been observed; invocation, authoritative campaign extraction and multiplayer
behavior remain unverified. Entries below retain their dated historical scope.
Raw proprietary dumps, logs and saves are local-only and excluded from Git.

### UE4SS-CB distribution and installation layout
- Status: Observed (external distribution/archive, not game runtime).
- Game build and framework version: game unknown; page labels 3.0.1 Patch 4.
- Source: [ModWorkshop distribution](https://modworkshop.net/mod/47749), archive
  `README.md`, `Mods/mods.txt`, `UE4SS-settings.ini`, `Mods/Keybinds/Scripts/main.lua`;
  inspected 2026-11-25; hash in compatibility manifest.
- Fully qualified symbol and signature (if known): archive example calls
  `IsKeyBindRegistered(key, modifiers)`, `RegisterKeyBindAsync(key, modifiers, callback)`;
  POC's synchronous registration overload also exists in upstream v3.0.1 source.
- Parameters / return values / ownership / thread / lifetime: key enums/modifier
  table, callback; execution behavior on installed fork unverified.
- Observation and reproduction steps: download linked archive, list ZIP entries
  and read text entries without running binaries. Flat layout beside executable;
  utility mods enabled by default. Keep GUI off, disable bundled mods for baseline.
- Limitations, confidence and next experiment: exact archive contents observed;
  no executable installation or load tested. Session 001 establishes compatibility.

### Game-specific Blueprint startup / LoadMap lead
- Status: Unknown (external maintainer report; not locally verified).
- Game build and framework version: report does not identify current Steam build;
  distribution 3.0.1 Patch 4.
- Source: [distribution](https://modworkshop.net/mod/47749) and linked
  [upstream issue 319](https://github.com/UE4SS-RE/RE-UE4SS/issues/319) (issue not yet analyzed).
- Fully qualified symbol and signature (if known): `UEngine::LoadMap`; no game call
  signature verified. Distribution reports a changed BPModLoader startup hook.
- Parameters / return values / ownership / thread / lifetime: unknown for Crime Boss.
- Observation and reproduction steps: distribution describes hosted-map behavior;
  later trace native private hosting, do not use generic travel assumptions.
- Limitations, confidence and next experiment: this is a lead, not evidence of any
  Lua campaign launch path or replication capability.

### Runtime enumeration, scheduling and object-name reads
- Status: Proposed for game; Observed in upstream reference source/docs only.
- Game build and framework version: unknown game; upstream **v3.0.1**, not fork source.
- Source: [version-pinned LuaMod.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/v3.0.1/UE4SS/src/Mod/LuaMod.cpp),
  [ForEachUObject](https://docs.ue4ss.com/lua-api/global-functions/foreachuobject.html),
  [ExecuteInGameThread](https://docs.ue4ss.com/lua-api/global-functions/executeingamethread.html),
  [RegisterKeyBind](https://docs.ue4ss.com/lua-api/global-functions/registerkeybind.html),
  [UObject](https://docs.ue4ss.com/lua-api/classes/uobject.html), inspected 2026-11-25.
- Fully qualified symbol and signature (if known): upstream global
  `ForEachUObject(callback(object, chunk_index, object_index))`,
  `ExecuteInGameThread(callback)`, `RegisterKeyBind(key, modifiers, callback)`;
  `object:IsValid() -> boolean`, `object:GetFullName() -> string`.
- Parameters / return values / ownership / thread / lifetime: upstream 3.0.1 queues
  execution through ProcessEvent; callback objects borrowed for immediate read only.
  The enumerator unconditionally returns LoopAction::Continue after invoking Lua;
  returning true cannot stop it. No UObject retained by this POC.
- Observation and reproduction steps: source review; capability checks at load;
  CTRL+ALT+F8 requests opt-in scan; validity check precedes name read on queued callback.
- Limitations, confidence and next experiment: installed fork behavior, native
  thread safety and validity guarantees remain unverified. Lua pcall cannot protect
  against native crashes. CPU/read caps stop further reads, not traversal. Names
  include owning paths but do not establish signatures, call sites, ownership semantics
  or property availability. Current web docs identify themselves as upstream 4.0.0;
  only the overlapping older API is used. Run session 001 before property probes.

### Reflection tools supplied in CB archive
- Status: Observed (archive scripts only); Unknown in-game reliability.
- Game build and framework version: game unknown, CB 3.0.1 Patch 4 candidate.
- Source: archive `Mods/Keybinds/Scripts/main.lua`, `Mods/ConsoleCommandsMod/Scripts/dump_object.lua`,
  `UE4SS-settings.ini`; archive identity in compatibility manifest.
- Fully qualified symbol and signature (if known): keybind script calls
  `DumpAllObjects()` via CTRL+J and `GenerateSDK()` via CTRL+H;
  dump_object example uses `Class:ForEachProperty(callback)`.
- Parameters / return values / ownership / thread / lifetime: utility keybinds
  are asynchronous in supplied script; safe execution/cost on current game unknown.
- Observation and reproduction steps: inspect archive scripts; optional separate
  post-scan capture described in POC 01 instructions. No utility invoked here.
- Limitations, confidence and next experiment: unbounded local dump may stall;
  actual output location unknown. Keep both LoadAllAssetsBefore* flags at 0.
  Raw dumps are private. Review candidate symbols before targeted properties/call traces.

### Local environment / negative findings
- Status: Observed (filesystem search) / game absence confirmed by maintainer.
- Game build and framework version: unavailable.
- Source: 2026-11-25 workspace and default Steam-folder inspection, maintainer update.
- Fully qualified symbol and signature (if known): not applicable.
- Parameters / return values / ownership / thread / lifetime: no game access attempted.
- Observation and reproduction steps: initial workspace had only three specifications,
  no Git metadata/code/tool commands. Default Crime Boss folder contained a residual
  Saved directory, no matching executable/framework. No saves opened or changed.
- Limitations, confidence and next experiment: not a search of every disk; maintainer
  initially reported game uninstalled. This historical observation is superseded
  by the installation inspection below. Runtime POC remains NOT_RUN.

### Installed game baseline — filesystem inspection
- Status: Observed (filesystem and Steam manifest only).
- Game build and framework version: Steam appid 2933080, build 25106786; no framework installed.
- Source: 2026-11-25 local installation and matching appmanifest inspection; user supplied game root.
- Fully qualified symbol and signature (if known): not applicable; executable is
  `<GAME>/CrimeBoss/Binaries/Win64/CrimeBoss-Win64-Shipping.exe`.
- Parameters / return values / ownership / thread / lifetime: not applicable; no game launched.
- Observation and reproduction steps: enumerate executable/loader filenames;
  extract only appid/name/installdir/buildid from matching Steam manifest; hash executable.
  Exe size/hash recorded in compatibility.md. Version metadata blank. No existing
  UE4SS/dwmapi/xinput/mod activation files found; no CrimeBoss process running.
- Limitations, confidence and next experiment: installation presence does not prove
  successful vanilla startup or fork compatibility. Confirm vanilla main menu,
  then deploy loader alone and collect its initialization log. Game files unchanged.

### Vanilla menu confirmation and isolated loader deployment
- Status: Observed (maintainer report and deployment verification); loader behavior Unknown.
- Game build and framework version: Steam 25106786, UE4SS-CB 3.0.1 Patch 4 candidate.
- Source: 2026-11-25 maintainer confirmation of vanilla menu/exit; local staged-file
  and installed-file SHA256 comparisons. Hashes in compatibility.md.
- Fully qualified symbol and signature (if known): none; no game APIs invoked.
- Parameters / return values / ownership / thread / lifetime: not applicable.
- Observation and reproduction steps: require no running game and no destination
  conflicts; copy the inspected archive's flat layout with all bundled mods disabled;
  compare all 22 installed hashes and original game executable hash. All matched.
  No existing files overwritten; no game launch performed by the agent.
- Limitations, confidence and next experiment: installation is not runtime compatibility.
  POC Lua is not deployed. Next: normal Steam launch, remain at menu, exit, inspect
  loader banner/errors and identify actual log location before POC activation.

### Loader-only runtime startup on Steam build 25106786
- Status: Observed (single runtime log and maintainer menu/exit report).
- Game build and framework version: Steam 25106786; distribution label 3.0.1 Patch 4;
  runtime banner `v3.0.1 Beta #0`, Git `d935b5b`, Game__Shipping__Win64 (MSVC).
- Source: [test 001-L](experiments/001-loader-baseline.md), local log hash recorded there.
- Fully qualified symbol and signature (if known): none established. Loader reports
  detecting EngineVersion 4.27 and initializing its required engine reflection objects.
- Parameters / return values / ownership / thread / lifetime: game APIs still unknown.
- Observation and reproduction steps: normal Steam launch with bundled mods all
  disabled; menu and exit; read `<GAME>/CrimeBoss/Binaries/Win64/UE4SS.log`.
  Pattern scan succeeded, 23/23 required objects initialized, event loop reached.
  No standalone error/warning/failed/fatal/exception entries found. Raw log preserved
  locally before POC deployment; no raw offsets or personal paths copied into docs.
- Limitations, confidence and next experiment: one successful loader startup only;
  no evidence yet of Lua APIs or safe game-thread access. POC now installed as sole
  enabled mod, two source/installed Lua hashes match. Next: BOOT/READY and two manual
  menu scans. Stop on missing markers, errors, crash or hitch above one second.

### POC Lua startup and capability checks
- Status: Observed (one menu startup; no scan yet).
- Game build and framework version: Steam 25106786; UE4SS-CB 3.0.1 Beta #0
  d935b5b; POC 0.0.1-poc01; runtime reports Lua 5.4.
- Source: local UE4SS.log, 2026-11-25 raw timestamp 18:18:48;
  maintainer reports main menu reached. Sanitized startup excerpt preserved locally.
- Fully qualified symbol and signature (if known): capability checks found
  ForEachUObject, ExecuteInGameThread, RegisterKeyBind and IsKeyBindRegistered;
  module require and key registration completed without reported errors.
- Parameters / return values / ownership / thread / lifetime: registered Key.F8
  with CONTROL and ALT modifiers. Scheduling and enumeration behavior untested.
- Observation and reproduction steps: Steam launch with only POC enabled; BOOT
  reports Lua 5.4, READY and event loop follow. No DISABLED or standalone
  error/warning/failed/fatal/exception entries found.
- Limitations, confidence and next experiment: function presence is not proof
  of safe execution. Press CTRL+ALT+F8 once at stable menu; inspect BEGIN/END and
  timing before second scan or campaign navigation. No game files changed this turn.

### Main-menu enumeration and mission/crew/progression name candidates
- Status: Observed for game symbol names; repeated menu name-reading path demonstrated.
- Game build and framework version: Steam 25106786; UE4SS-CB 3.0.1 Beta #0
  d935b5b; Lua 5.4; POC 0.0.1-poc01.
- Source: [test 001-M](experiments/001-menu-scans.md), raw log timestamps
  18:21:29 and 18:22:18–18:22:19; sanitized exact paths retained in report.
- Fully qualified symbol and signature (if known): observed Function names include
  `/Script/Common_Data.META_BaseMission:GetId`, `:GetParameters`, `:GetMapSettings`,
  `:GetFullInfo`, `:GetMissionResult` (same owning path),
  `/Script/BF_FrameworkBase.IGS_ProgressionManager:ProcessMissionResult` and
  `/Script/CrimeBossMeta.IGS_CrewManagerBaseComponent:GetHeisterByID`.
  Signatures and callable ownership are unknown; none was invoked.
- Parameters / return values / ownership / thread / lifetime: unknown for game
  symbols. Diagnostic callback queued and completed twice; immediate validity/name
  reads succeeded. This does not independently verify native thread/lifetime safety.
- Observation and reproduction steps: two manual menu scans yielded identical 240
  emitted paths; zero errors/invalid objects among inspected entries. Native traversal
  visited 130524/130523 objects, inspected 29691/28267; 272/283 ms CPU total.
  Both hit soft CPU budget and all per-kind output quotas. Maintainer reports small
  hiccup, duration unmeasured. Raw evidence preserved locally before further tests.
- Limitations, confidence and next experiment: partial, order-biased coverage; missing
  symbols/instances cannot be inferred absent. Mission/crew names are leads, not
  campaign data access. ProgressionManager result function may concern ordinary
  profile/multiplayer progression. Close game and prepare targeted metadata inspection;
  verify signatures before any calls. Campaign/private-lobby/save tests remain pending.

### Targeted lookup and property metadata bindings
- Status: Proposed for installed fork; Observed in version-pinned upstream source
  and CB archive example. No targeted runtime result yet.
- Game build and framework version: target Steam 25106786, CB 3.0.1 Beta #0 d935b5b.
- Source: [targeted test/API references](experiments/001-targeted-metadata.md),
  reviewed 2026-11-25; archive dump_object.lua metadata example.
- Fully qualified symbol and signature: StaticFindObject(string path),
  UStruct:ForEachProperty(callback(property)), property:IsValid(),
  property:GetFName():ToString(), property:GetClass():GetFName():ToString().
- Parameters / return values / ownership / thread / lifetime: borrowed wrappers,
  immediate reads in queued callback. Upstream property iterator accepts true to stop.
  No raw references retained, no UFunction invocation, no field values read.
- Observation and reproduction steps: prepare 10 observed/owner-derived lookup paths,
  enforce exact kind/name match; cap field rows and time. Source and archive examples
  justify probing; installed-fork property behavior still needs test 001-T.
- Limitations, confidence and next experiment: base property types are not complete
  signatures; flags/directions/reference details remain unknown. No reviewed flags
  getter was found; do not invent one. Run one targeted main-menu capture.

### First targeted lookup/field and iterator failure
- Status: Observed for first class/field and failure; cause is a source-supported hypothesis.
- Game build and framework version: Steam 25106786; CB 3.0.1 Beta #0 d935b5b;
  Lua 5.4; POC 0.0.1-poc01.1.
- Source: [test 001-T1 and matching commit source links](experiments/001-targeted-metadata-failure.md), 2026-11-25.
- Fully qualified symbol and signature: Class /Script/Common_Data.META_BaseMission
  resolved exactly; metadata field OnMetaMissionExpired / MulticastInlineDelegateProperty.
  This is metadata, not a callable signature or live campaign instance.
- Parameters / return values / ownership / thread / lifetime: immediate name/base-type
  read succeeded; no values read or UFunctions invoked. Capture failed on first iterator
  callback completion; later press rejected by disabled guard.
- Observation and reproduction steps: raw timestamp 18:30:13, found=1 fields=1
  callbacks=1 errors=1; error object was a Lua function. Maintainer reports no hitch.
- Limitations, confidence and next experiment: get_bool consumes a false result before
  the source iterator discards that index again. Nil continuation is a narrow repair
  hypothesis, not yet runtime-confirmed. Revision 0.0.1-poc01.2 passes all 22 mock cases;
  rerun one menu capture after closed-game deployment. Preserve failure evidence.

### Class metadata success and Lua UFunction wrapper limit
- Status: Observed class metadata and failure; upstream wrapper limitation source-confirmed.
- Game build and framework version: Steam 25106786; CB 3.0.1 Beta #0 d935b5b;
  Lua 5.4; POC .2.
- Source: [001-T2 report and binding/export references](experiments/001-metadata-wrapper-limit.md).
- Fully qualified symbol and signature: three previously derived class paths resolve;
  25 field names/base types recorded in report. GetId function lookup resolves, but
  ForEachProperty is not registered/inherited by the matching Lua UFunction wrapper.
- Parameters / return values / ownership / thread / lifetime: class metadata only;
  values, function parameter declarations and game ownership/lifetimes remain unknown.
- Observation and reproduction steps: raw timestamp 18:35:51; 25 callbacks/fields
  across three classes; error at first function before any function-property callback;
  2.0 ms CPU total; maintainer reports no hitch. Raw log preserved locally.
- Limitations, confidence and next experiment: .3 explicitly skips function fields;
  retest at menu. SDK export is a source-reviewed alternative for signatures, not yet
  run; preloading must remain off and raw headers local. No wrapper cast or API invented.

### Wrapper-aware menu metadata capture and reproducibility
- Status: Verified for the stated menu-only class metadata/lookup reproduction;
  function signatures and game behavior remain Unknown.
- Game build and framework version: Steam 25106786; CB 3.0.1 Beta #0 d935b5b;
  Lua 5.4; POC .3, compared against .2 class output.
- Source: [001-T3](experiments/001-wrapper-aware-success.md), raw timestamp 18:40:47.
- Fully qualified symbol and signature: all three class and seven function paths
  configured in main.lua resolved with exact expected names/kinds. 25 class field
  names/base types match prior launch. No function parameter signatures established.
- Parameters / return values / ownership / thread / lifetime: metadata only;
  borrowing/queue implementation unchanged; no game field values or UFunctions accessed.
- Observation and reproduction steps: .3 menu capture found=10 missing=0 fields=25
  callbacks=25 skipped=7 truncated=false errors=0 cpu_ms=4.0. Compare class field rows
  to .2 preserved log; sets exactly identical. No reported error entries.
- Limitations, confidence and next experiment: two-launch class metadata reproduction
  does not prove invocation safety, active instances, campaign ownership or travel
  lifetime. Stop redundant scans; close game before controlled local SDK export
  preparation. Keep asset preloading off and do not upload/track raw headers.

### SDK typed declarations and mission descriptor lead
- Status: Observed generated reflection declarations; bridge behavior Unknown.
- Game build and framework version: Steam 25106786; CB 3.0.1 Beta #0 d935b5b.
- Source: [001-S results](experiments/001-sdk-results.md), local header/hash manifest.
- Fully qualified symbol and signature: owner UMETA_BaseMission declares GetId
  returning TSubclassOf<UMETA_MissionID>, GetFullInfo returning FMETA_MissionDatabase,
  GetParameters taking TMap<FGameplayTag,int32>&, and GetMapSettings taking
  EIGS_HubBackdropTypes&. Generated declarations are not validated call contracts.
- Parameters / return values / ownership / thread / lifetime: referenced types and
  reference/const syntax observed; direction flags, liveness and safe invocation unknown.
- Observation and reproduction steps: manual CTRL+H at menu with only SDK key enabled,
  forced preloading off; 3,958 headers in 5.2967432 seconds; no pause reported. Inspect
  selected declarations; disable exporter and restore configuration with game closed.
- Limitations, confidence and next experiment: FPSMissionInfo.FPSMissionID type matches
  GameInstanceFramework.StartMission argument type, a bridge lead only. GetMapSettings
  is not an observed launch-map API. ProgressionManager is not established as campaign
  result handler. Probe actual object candidates next; no game UFunctions called.

### Save/configuration root and backup
- Status: Observed location and verified local copy; restoration Unknown.
- Game build and framework version: Steam 25106786; Windows current environment.
- Source: local filesystem metadata and .local/backups/pre-campaign-001 manifest;
  [001-S results](experiments/001-sdk-results.md).
- Fully qualified symbol and signature: not applicable; root is
  %USERPROFILE%/Saved Games/CrimeBoss, not the old install-folder candidate.
- Parameters / return values / ownership / thread / lifetime: 93 files / 627,494 bytes,
  including 13 .sav; active slot/account mapping not established.
- Observation and reproduction steps: with game closed, hash source, copy full tree
  locally, rehash source and copy; all hashes matched and source remained unchanged.
  No saves parsed/modified. Steam install-folder SaveGames holds only auto-cloud metadata.
- Limitations, confidence and next experiment: restore/Cloud behavior untested. Never
  restore automatically or use valued campaign slots for experiments. Keep backup private.

### Targeted first-instance lookup
- Status: Proposed for installed fork; binding source Observed at matching commit.
- Game build and framework version: Steam 25106786; CB 3.0.1 Beta #0 d935b5b; POC .4.
- Source: [001-I](experiments/001-instance-candidates.md) and linked source.
- Fully qualified symbol and signature: global FindFirstOf(string short_class_name)
  returns borrowed object wrapper; immediate IsValid/GetFullName/GetClass reads only.
- Parameters / return values / ownership / thread / lifetime: one candidate per class,
  callback-local references; short-name collision/inheritance/CDO behavior not assumed.
- Observation and reproduction steps: verify exact class path/kind, query first object,
  log name and actual class; nine targets, soft 50 ms budget; no global Lua traversal.
- Limitations, confidence and next experiment: no hard native deadline; nil first result
  does not prove all instances absent. Default__ is only a hint. Run one menu capture
  before disposable campaign/private-lobby comparisons; no field values or calls.

### First instance-candidate menu capture
- Status: Observed (one configured menu instance capture); five queries unattempted.
- Game build and framework version: Steam 25106786; CB 3.0.1 Beta #0 d935b5b;
  Lua 5.4; POC .4; rechecked 2026-11-26 executable and installed Lua hashes unchanged.
- Source: [001-I1](experiments/001-instance-menu-results.md), raw timestamp 13:36:26.
- Fully qualified symbol and signature: first candidates are BP_MultiplayerGameInstance_C,
  BP_GameMode_MainMenu_C, BP_GameState_MainMenu_C and BP_MenuController_C;
  full returned class paths in report. No game UFunction signatures invoked.
- Parameters / return values / ownership / thread / lifetime: validity and immediate
  names/classes read in queued callback; no references retained. Authoritative world
  membership and survival across travel remain unknown.
- Observation and reproduction steps: menu CTRL+ALT+F8; queried=4 found=4 errors=0,
  cpu_ms=61.0, truncated=true. No default-name hints in queried candidates.
- Limitations, confidence and next experiment: game instance in menu is not evidence
  of an active session/campaign hosting. Five later targets not queried, never inferred
  absent. Next compare native private-lobby UI state with unchanged probe; no launch.

### Private-lobby UI instance comparison
- Status: Observed runtime candidates plus maintainer lobby report; session behavior Unknown.
- Game build and framework version: Steam 25106786; CB 3.0.1 Beta #0 d935b5b; POC .4.
- Source: [001-I2](experiments/001-instance-lobby-results.md), raw 13:41:25, 2026-11-26.
- Fully qualified symbol and signature: BP_GameMode_Menu_C class under
  /Game/00_Main/Core/GameModes/BP_GameMode_Menu; world context MultiplayerMenu.
  BP_MultiplayerGameInstance_C full instance-name string matches earlier menu capture.
- Parameters / return values / ownership / thread / lifetime: immediate names/classes
  only; matching name string does not prove pointer identity or persistence guarantee.
- Observation and reproduction steps: native UI private lobby reported; key once;
  queried=2 found=2 errors=0, cpu_ms=57.0, truncated=true. Seven targets unattempted.
- Limitations, confidence and next experiment: frontend world is not proof of active
  private hosting. .5 prepared for resumable later-target coverage; no game calls.

### Timing-label qualification
- Status: Observed log labels; interpretation qualified by primary source.
- Game build/framework: current Windows/MSVC runtime; POC uses Lua os.clock.
- Source: [001-I2 timing sources](experiments/001-instance-lobby-results.md).
- Symbol/signature: Lua os_clock delegates to C clock; Microsoft CRT documents elapsed
  wall time rather than ISO C CPU time. Exact installed clock not instrumented.
- Observation/reproduction: preserve historical cpu_ms labels/values, annotate .5
  timing=lua_os_clock and interpret as reported duration, not CPU utilization.
- Limitations/next: not high-resolution frame profiling or a native-call deadline.

### Full resumable lobby target cycle and quickplay context
- Status: Observed full configured target coverage; game authority/ownership Unknown.
- Game build/framework: Steam 25106786; CB 3.0.1 Beta #0 d935b5b; POC .5.
- Source: [001-I3 results](experiments/001-resumable-lobby-results.md), 2026-11-26.
- Symbol/signature: BP_GameState_QuickplayMenu_C, BP_Quick_JobManagerComponent_C,
  BP_Quick_CrewManagerComponent_C, META_StoryMission, IGS_SaveManager and
  IGS_ProgressionManager candidates; exact class paths in report.
- Parameters/ownership/lifetime: names show quickplay manager components under lobby
  game state and first base mission under game-instance QuickMissionsDatabase.
  These are outer-context clues, not validated selected-campaign ownership.
- Observation/reproduction: same private-lobby UI, five manual presses; first four
  cover indices 1–9 once, all found, no errors/default hints; fifth starts new cycle.
- Limits/next: no fields or game functions accessed. META_StoryMission class alone is
  not campaign selection. Compare existing disposable city map, with refreshed backup.

### UObject name repeats across confirmed process restart
- Status: Observed negative identity finding.
- Game build/framework: same Steam 25106786 and CB runtime across .4/.5 launches.
- Source: local .4/.5 lobby logs, compared in [001-I3](experiments/001-resumable-lobby-results.md).
- Symbol/signature: BP_MultiplayerGameInstance_C full instance-name string identical.
- Ownership/lifetime: process was closed/relaunched between captures; same string
  cannot prove a surviving pointer, campaign/session identity or durable object key.
- Reproduction: compare full logged game-instance candidate name across runs; match.
- Limits/next: do not serialize pointers or use full names as persistent protocol IDs.

### Refreshed pre-campaign backup and disposable data confirmation
- Status: Verified local copy; restoration/Cloud behavior Unknown.
- Date/environment: 2026-11-26, game closed; full Saved Games/CrimeBoss root.
- Source: private .local/backups/pre-campaign-002-2026-11-26 manifest/summary.
- Observation: 101 files / 735334 bytes / 13 .sav; source before/after and copy hashes
  all equal. No save contents parsed/modified. Maintainer confirms existing disposable
  campaign, avoiding creation/overwriting valued slots.
- Next: normal UI continue disposable campaign; capture stable city-map candidates.
  No experimental save/result mutation until restore/Cloud handling verified.

### Disposable campaign city-map candidate cycle
- Status: Observed full configured query cycle; selected campaign ownership Unknown.
- Game build/framework: Steam 25106786; CB 3.0.1 Beta #0 d935b5b; POC .5.
- Source: [001-C results](experiments/001-campaign-city-map-results.md), 2026-11-26.
- Symbol/signature: BP_MetaGameMode_C, BP_GameState_MetaMenu_C,
  BP_JobManagerComponent_C; global crew query still BP_Quick_CrewManagerComponent_C;
  base mission query META_Ambush under META_MissionsDatabase.
- Ownership/lifetime: campaign job candidate outer is MetaGameMode; quick-class crew
  outer is MetaMenu game state. Outer names are clues, not verified gameplay authority.
- Observation/reproduction: indices 1–9 in three windows, all found, zero errors,
  reported durations 57/53/31 ms. No fields, game functions or result/save handlers used.
- Limits/next: database first mission is not selected descriptor. Class names cannot
  separate campaign/quickplay authority. One-trigger orchestration added before later
  ownership investigation; no repeat multi-press city-map batch needed.

### One-trigger scheduling capability lead
- Status: Proposed installed-fork behavior; matching upstream binding/source Observed.
- Game build/framework: same CB runtime; POC .6 prepared.
- Source: [001-A source references](experiments/001-one-press-cycle.md).
- Signature: ExecuteWithDelay(integer milliseconds, callback), then ExecuteInGameThread(callback).
- Ownership/thread/lifetime: delayed callback enqueues only; object queries stay in
  game-thread windows. Only numeric/boolean cycle state persists; no raw references.
- Reproduction/limits: 49 mocks pass; timer and queue failures, bounded window count,
  no-progress, stale callbacks and object release covered. Native delay/thread behavior
  not proven. Next one-press menu test; hold UI state until final cycle summary.

### Single-trigger native menu cycle completion
- Status: Observed controlled native behavior; configured one-cycle test passed.
- Game build/framework: Steam 25106786; CB 3.0.1 Beta #0 d935b5b; Lua 5.4; POC .6.
- Source: [001-A native results](experiments/001-one-press-menu-results.md), 2026-11-26.
- Signature/behavior: one explicit key led to ExecuteWithDelay/ExecuteInGameThread
  continuation across three windows, then exactly one final cycle summary.
- Ownership/thread/lifetime: no field values or game UFunctions used; only numerical
  aggregation persists. Actual native thread identity not independently instrumented.
- Reproduction: query indices 1–9 exactly once; 6 found/3 absent/0 errors; reported
  work 123 ms, elapsed 2160 ms. No second cycle in collected log.
- Limits/next: job/crew/mission no valid first candidate at menu; not universal absence.
  Capture normal campaign mission lifecycle next; no two-human/authority proof yet.

### Vanilla campaign baseline confirmation
- Status: Maintainer-reported, confirmed 2026-11-26; not agent-observed gameplay.
- Game/framework: Steam build 25106786, unmodded disposable campaign.
- Source: maintainer confirms ordinary heist and successful save/reload on current build.
- Limits: execution date/details, outcomes and file/UI comparisons not supplied.
  Do not invent economic correctness or restore validation from this confirmation.

### Owned-job access bindings and CurrentJob probe preparation
- Status: Observed in reference source/local SDK; Proposed in installed runtime.
- Game build and framework version: Steam 25106786; runtime d935b5b; probe .7.
- Source: [001-O1](experiments/001-owned-job.md) links matching UObject header/implementation and records SDK declarations.
- Fully qualified symbol and signature: UMETA_JobManagerComponent::CurrentJob -> UMETA_BaseMission* (SDK); UObject:GetOuter(), IsA(UClass), GetPropertyValue(string) (framework bindings).
- Parameters / return values / ownership / thread / lifetime: GetPropertyValue Operation::Get wraps an object pointer; GetOuter wraps native outer. Wrappers borrowed within one scheduled callback; actual native thread identity uninstrumented.
- Observation and reproduction: .7 guards CurrentJob ObjectProperty metadata, manager class, outer class and returned mission class. Deployed five hash-matched Lua files, POC-only activation unchanged; native test NOT_RUN.
- Limitations, confidence and next experiment: 66 mock cases pass, not installed-fork proof. One menu-only key request next; no campaign/restore needed. Candidate owner type does not establish current campaign authority. No game UFunction invoked.


### CurrentJob reflected field at menu (.7)
- Status: Observed, one menu runtime capture; not a value read.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .7; 2026-11-26.
- Source: [001-O1 menu results](experiments/001-owned-job-menu-results.md), local hash recorded there.
- Fully qualified symbol and signature: `/Script/CrimeBossMeta.META_JobManagerComponent.CurrentJob`, ObjectProperty. SDK declares UMETA_BaseMission*; no runtime target-type metadata inspected.
- Parameters / return values / ownership / thread / lifetime: FindFirstOf(META_JobManagerComponent) has no valid first candidate; no outer/value read performed. One scheduled callback, borrowed class metadata only.
- Observation and reproduction: one menu key, one BEGIN/END, NO_MANAGER, 26 ms os.clock, no diagnostic errors.
- Limitations and next experiment: not proof of global absence or instance API safety. Fresh backup/disposable campaign before map/preparation value probe; no heist completion required.

### Save protection before owned-job campaign probe
- Status: Verified for stable copy/hash equality only, 2026-11-26.
- Game build and framework version: Steam 25106786, .7; game closed confirmed.
- Source: local pre-owned-job-003-2026-11-26 backup/manifest; [001-O2](experiments/001-owned-job-campaign.md).
- Symbol / parameters / ownership / thread / lifetime: filesystem copy only; no game API or source writes.
- Observation and reproduction: 109 files / 825,250 bytes / 12 .sav; source before/after and destination inventories/hash values equal. Menu test reported no problems. Maintainer explicitly confirms all saves disposable and fresh campaign safe.
- Limitations and next experiment: restore/Cloud untested; no inferred reason for count changes. Fresh campaign map/preparation property probe next, no heist completion.

### Owned CurrentJob read in campaign preparation
- Status: Observed, one map/preparation sequence; not verified selection authority.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .7, 2026-11-26.
- Source: [001-O2 results](experiments/001-owned-job-campaign-results.md), local preserved log/hash.
- Fully qualified symbol and signature: META_JobManagerComponent.CurrentJob, ObjectProperty; second result class `/Script/Common_Data.META_MoneyMaking`.
- Parameters / return values / ownership / thread / lifetime: guarded GetPropertyValue(CurrentJob); manager IsA(META_JobManagerComponent), immediate outer IsA(META_BaseGameMode), returned job IsA(META_BaseMission). Job outer META_MissionsDatabase; wrappers callback-local. Active-world authority/native thread identity uninstrumented.
- Observation and reproduction: requested map/preparation captures return null/invalid then MoneyMaking, 31/33 ms, no diagnostic errors. Maintainer title Polizei-Überfall, subtitle Geldmacher-Mission, no hitches/all normal. UI subtype consistency is inference, not exact mission ID.
- Limitations and next experiment: cancel normally and capture map once; test whether job clears instead of assuming. SDK bIsSelected and nested MoneyMakingMissionSave.MissionID are untested future property leads. No UFunctions, full descriptor, launch or save bridge verified.

### CurrentJob remains populated after normal cancellation
- Status: Observed; hypothesis that normal cancellation always clears CurrentJob refuted for this sequence.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .7, 2026-11-26.
- Source: [001-O3 results](experiments/001-owned-job-cancel-results.md); local hash recorded there.
- Fully qualified symbol and signature: META_JobManagerComponent.CurrentJob -> candidate META_MoneyMaking, same full-name string as preparation.
- Parameters / return values / ownership / thread / lifetime: guarded read, same manager/outer names, callback-local wrappers; name equality is not native identity proof.
- Observation and reproduction: cancel normally to map, one key, OBSERVED / 32 ms, no diagnostic errors. Maintainer confirms normal map return, no problems, then game closed.
- Limitations and next experiment: retained last job versus persistent selection unknown. Pointer presence must not authorize launch/result commits. .8 reads reflected bIsSelected only after BoolProperty and lifetime checks; 72 mocks pass, native flag access NOT_RUN. Compare prep/cancelled map before inferring semantics.

### bIsSelected changes while owned CurrentJob remains populated
- Status: Observed, one preparation/cancelled-map sequence; no general selection-authority claim.
- Game build and framework version: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, .8, 2026-11-26.
- Source: [001-S1 results](experiments/001-selection-flag-results.md), preserved local hashes there.
- Fully qualified symbol and signature: `/Script/Common_Data.META_BaseMission.bIsSelected`, reflected BoolProperty; GetPropertyValue returns Lua true then false.
- Parameters / return values / ownership / thread / lifetime: guarded callback-local owned META_MoneyMaking reads; same manager/outer/job name strings, not native identity proof. No UFunctions/setters; actual native thread identity uninstrumented.
- Observation and reproduction: preparation capture true/41 ms; normal cancelled-map capture false/30 ms; both OBSERVED, no diagnostic errors. Preparation no-problem confirmation; map completion reported without a separate hitch statement.
- Limitations and next experiment: flag and pointer now distinguish these two states in this sequence, not every campaign/transition/build. Exact .8 mission title not separately supplied. Review nested MoneyMaking save struct MissionID access before next probe; no capture repetition or full mission needed now.

### Mapped struct access and MissionID module — batch preparation
- Status: Observed in matching reference source and local SDK; Proposed in installed runtime.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .9, 2026-11-26.
- Source: [001-B1](experiments/001-batched-runtime.md) links property/UScriptStruct/UClass implementations; SDK Common_Data and PaybackDefinitions declarations inspected.
- Fully qualified symbol and signature: META_MoneyMaking.m_MoneyMakingMissionSave -> FMETA_MoneyMakingMissionSave; inherited MissionID -> TSubclassOf<UMETA_MissionID>. Candidate base class `/Script/PaybackDefinitions.META_MissionID`, not Common_Data.
- Parameters / return values / ownership / thread / lifetime: UObject GetPropertyValue gives mapped UScriptStruct for StructProperty; struct field indexing uses reflected lookup and returns UClass for ClassProperty. Struct IsValid alone does not establish mapping. Check mapped object/property and matching mapped field, job validity, returned IsClass/IsChildOf. Wrappers callback-local; no struct UObject/UStruct iterator/name method or offsets used.
- Observation and reproduction: .9 seven-file deployment verified, 99 mock checks pass. One key queues four independent bounded stages; native batch/ID NOT_RUN.
- Limitations and next experiment: SDK supplies inherited ID schema; runtime nested field type is validated through returned UClass/ancestry, not struct metadata iteration. Other job subclasses explicitly unsupported. One-launch prep/cancel-map/optional solo private-lobby batch next; no UFunctions or mission launch.

### Batched mission ID, launch symbols and private-lobby context
- Status: Observed in one three-state session; repeated campaign ID read in two captures.
- Game build and framework version: Steam 25106786; UE4SS-CB d935b5b; .9, 2026-11-26.
- Source: [001-B1 results](experiments/001-batched-runtime-results.md), local log hash and exact asset class path recorded there.
- Fully qualified symbol and signature: m_MoneyMakingMissionSave.MissionID returns BP_mm_PoliceRaid-Highway_Drugs_C, UClass descendant of runtime-resolved `/Script/PaybackDefinitions.META_MissionID`. StartMission and HostFromLobby exact function paths resolve in all states; no invocation/signature test.
- Parameters / return values / ownership / thread / lifetime: mapped struct guards and UClass ancestry pass; wrappers reacquired per stage. Selection true at preparation, false at cancelled map, same job/ID name strings. Lobby has no valid first campaign manager candidate; QuickplayMenu game state in MultiplayerMenu. Global candidates not active-world proof.
- Observation and reproduction: three keys in one launch, 12 paired stages, no diagnostic errors; elapsed 3184/3152/3155 ms. 16 declaration rows per metadata stage identical across states, two explicit unsupported-function-field skips. Context work 61/59/59 ms illustrates soft budget overshoot; no hard limit claim.
- Limitations and next experiment: campaign title as previously reported; private operation Operation Kälteschlag is separately labelled, not mapped to campaign ID. No native lobby operation ID, FPSMissionID, peer join, mission bridge or progression verified. Investigate ID mapping and native descriptor together before next deployment; no repeat capture/full mission now.

### Native quickplay descriptor fields — offline follow-up
- Status: Observed SDK declarations only, runtime field access Unknown.
- Game build and framework version: SDK from Steam 25106786 / d935b5b; reviewed 2026-11-26.
- Source: [001-B1 results offline follow-up](experiments/001-batched-runtime-results.md#offline-follow-up--native-lobby-descriptor-leads), local BP_quick_JobManagerComponent.hpp, CrimeBossMeta.hpp, Common_Data.hpp.
- Fully qualified symbol and signature: UBP_Quick_JobManagerComponent_C.CurrentMission, generated `FPSMission ID`, QPLobbyMissionInfo; FIGS_QPLobbyMissionInfo.MissionID -> TSubclassOf<UMETA_MissionID>.
- Parameters / return values / ownership / thread / lifetime: SDK types only, no runtime owner/value confirmation. No getters/launch functions invoked. Space-bearing generated field spelling must be confirmed through reflection; no offset use.
- Observation and reproduction: inspect local declarations without invoking binaries or copying headers into tracked files.
- Limitations and next experiment: prepare combined campaign/native descriptor metadata and guarded reads for later batch. No established campaign/native operation equivalence, identity mapping or launch authority.
