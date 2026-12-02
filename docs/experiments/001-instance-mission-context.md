# Test 001-N2 — GameInstance mission context across native travel

- Date / revision: 2026-11-26; 0.0.1-poc01.11; no Git metadata.
- Actual result: **Pass for configured diagnostics/native gameplay inspection;
  no GameInstance ID obtained.** Three six-stage captures, zero diagnostic errors;
  NO_ID throughout. Maintainer confirms failed mission, one human.
  [Results](001-instance-mission-context-results.md). 157 prior mocks remain an
  offline baseline, not native-safety evidence.
- Game / framework: Steam 25106786; UE4SS-CB Patch 4 / d935b5b; Lua 5.4.
- Deployment: completed with game closed; nine source/install/manifest hashes
  match, EXE/framework/activation/settings unchanged. Rollback .10 scripts/log
  retained at `.local/deployments/poc01-before-instance-context/` and current
  manifest `.local/deployments/poc01-instance-context-installed.json`.
- Backup: local pre-instance-context-2026-11-26, 112 files / 774,317 bytes /
  13 .sav; source-before/source-after/destination hashes equal. Restore untested.
- Environment / players: solo, disposable data, native private multiplayer only.
- Hypothesis: GameInstance.CurrentMission exposes a definition class before or
  after ordinary native travel, even when the prelaunch job-manager FPS ID is null.
- Acceptance: record reflected owner/field metadata and actual ID family/path or
  explicit missing/null/truncation outcomes in lobby and native mission contexts.
  This does not pass campaign-derived launch, two-human play or persistence gates.

## Offline research and evidence limits

The local .5 log already observes the exact class
`/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C`.
BP_MultiplayerGameInstance.hpp declares its CurrentMission as FStruct_CurrentMission.
Struct_CurrentMission.hpp declares a generic UClass field with the exact key
`MissionID_24_490C4A54431B1923E81C1E83DF62EE64`. No shorter alias is assumed.
The exported type does not prove FPS ancestry: a valid class outside both known
bases is logged OTHER / UNCLASSIFIED_ID, never cast into an FPS descriptor.
GameEngine outer qualification is based on existing full-name observations and
Engine.hpp's GameEngine class declaration; runtime IsA remains a new check.

Other declaration leads reviewed, deliberately deferred:

- BP_GameState_QuickplayMenu.MissionData points to UMissionData_C. That wrapper
  declares Mission/FCommonMissionDataBase, whose ID is an FPS-definition class,
  and MetaMission/META_BaseFPSMission. It may offer another lobby comparison.
  Its pointer ownership and values have not been observed; no getter is called.
- Common_Data.IGS_GameStateBaseWithData.GameStateData declares mission scenario,
  tag, startup source and other gameplay parameters. Reviewed fields do not
  provide an explicit FPS class ID. Do not equate a tag/scenario with that class.
- Common_Save.IGS_Meta2FPS_Data declares MapName/MissionScenario, and menu
  GameMode declares QuickPlayData. These are transfer-data leads, not a verified
  initialization sequence or active descriptor owner.
- MoneyMaking's save struct has no direct FPSMissionInfo field in the reviewed
  declaration; its row-info struct has FPSMissionInfo instead. The existing
  save.MissionID read cannot simply be extended with a fabricated FPSInfo member.
- Database/mission/Blueprint headers still contain declarations only. No normal
  call graph, getter purity, launch authority or mapping contract was established.

Raw headers stay local under CXXHeaderDump. This inspection uses selected schema
identifiers only; no game data, bodies, binaries or offsets are distributed.

## Implementation and bounds

New mission_context.lua runs as stage six after the previous five stages. The
fixed cap increases to six; all existing stage budgets/limits remain unchanged.
One key uses six fresh game callbacks separated by five 1,000 ms dispatch-only
delays. No object reference crosses a delay. Each stage retains a soft 50 ms
budget; native calls cannot be preempted. The batch is not an atomic snapshot.

The new stage performs up to four exact class lookups, one first-instance query,
32 property inspections and two value reads: CurrentMission then its exact
generated ID field. It stops metadata traversal on finding CurrentMission with
StructProperty type; no need to enumerate the entire large Blueprint class.
Mapped UScriptStruct checks use the same API path observed in .9/.10. No iterator
or UObject getter is attempted on the local struct wrapper. Nested type validation
comes from the SDK declaration plus returned IsClass/IsChildOf checks.

Default objects, wrong lookups/types, invalid owner/mapping/lifetime and read
errors fail explicitly. CONTEXT_END ERROR throws to batch.lua, stopping/disabling
future batches. Missing classes/instances, another owner, null ID, unclassified
UClass and truncation remain explicit non-error outcomes. Reacquiring an instance
after travel does not itself prove identity continuity or campaign preservation.

## Installation, safe data and collection

1. With game closed, preserve the current UE4SS.log, activation and all eight .10
   scripts. Retain existing save backups and make a fresh local copy of the actual
   Saved Games/CrimeBoss root; verify source-before/source-after/destination hashes.
   Do not restore saves or change Steam Cloud. Restoration remains untested.
2. Deploy all **nine** source Lua files, main.lua last. Verify source/install/hash
   manifest and the recorded EXE/framework hashes. Keep POC the sole enabled mod;
   utility mods/hot reload stay off. Agent deployment receipt is in compatibility.
3. Launch once. Expect BOOT `0.0.1-poc01.11 mode=batch` and READY. Use normal UI to
   open a private multiplayer lobby alone, preferably Operation Kälteschlag.
   If unavailable/private status is unclear, report and stop; do not use public
   matchmaking, invite another player or force a session.
4. At the stable lobby, press **CTRL+ALT+F8 once**; wait **15 seconds** without
   navigating. Label `native-lobby`; report the displayed operation title.
5. If normal UI permits starting that private mission solo/with its normal AI,
   launch normally. Do not use console commands, change player requirements or
   inject a mission. If start is blocked, report the UI restriction and skip.
6. Once gameplay is fully loaded and safe to stand still, capture once and wait
   15 seconds. Label `native-mission`; report map/mission title and actual human/AI
   count. Do not trigger during loading or combat. No win or completed mission is
   required. If a stable results screen is reached naturally, capture it once as
   `native-results`; otherwise skip it. Return through normal UI when ready; at a
   stable private lobby capture once as `native-return` and wait 15 seconds.
7. Report state order, skipped states, titles, outcome/cancellation and any hitch
   or unexpected profile change. Leave game open for local log collection at
   `<WIN64>/UE4SS.log`; no upload or manual dump needed. No campaign preparation
   replay is requested. The probe never applies campaign or multiplayer rewards;
   ordinary UI/gameplay may perform its own normal profile writes.

Expected: six stage pairs and one BATCH_END per key, with final CONTEXT_BEGIN,
CONTEXT_FIELD, CONTEXT_INSTANCE and CONTEXT_ID/CONTEXT_END outcomes. IDs may be
null or unsupported. In gameplay, menu job managers may be absent; that is an
observation, not proof of state destruction. Keep each state stable for the whole
batch. COMPLETE means attempts finished, not full descriptor/feasibility PASS.

Stop on error/DISABLED/BATCH_END ERROR, crash/freeze, hitch over one second,
unexpected state/profile change, or no BATCH_END after 15 seconds. Do not retry
keys, force travel, modify loader settings or restore saves. Preserve the log.
If the lobby capture fails, do not continue into gameplay.

## Cleanup and next gate

Exit before changes. Set RockayTogetherPOC01 : 0 to deactivate, or restore .10
Scripts from local pre-instance-context rollback, main.lua last; only then remove
the added mission_context.lua. No save restoration. A separate short restart is
required for disabled-mod regression; plan it after reviewing this session rather
than silently disabling the mod during a live run. Native mission inspection,
ownership, mapping and explicit regression still gate POC 01. Overall HOLD.
