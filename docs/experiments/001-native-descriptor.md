# Test 001-N1 — Native quickplay descriptor comparison

- Date / revision: 2026-11-26; 0.0.1-poc01.10; workspace has no Git metadata.
- Actual result: **Pass for configured reads/execution; mapping PARTIAL.** Two
  five-stage batches completed without diagnostic errors. Lobby MissionID read;
  FPSMission ID null. See [results](001-native-descriptor-results.md). 130 prior
  mocks remain an offline baseline, not a general native-safety claim.
- Environment: Steam build 25106786; UE4SS-CB Patch 4 / d935b5b; Lua 5.4; solo.
- Deployment: completed with game closed; eight source/install/manifest hashes
  match. EXE/framework/activation/settings unchanged. Prior .9 scripts/log/mods.txt
  retained under `.local/deployments/poc01-before-native-descriptor/`; current
  manifest `.local/deployments/poc01-native-descriptor-installed.json`.
- Hypothesis: native private-lobby manager exposes a campaign-definition ID and
  an FPS-definition ID without invoking game functions.
- Acceptance: record exact reflected field names/types, candidate owner and actual
  returned IDs or explicit missing/null/truncated outcomes. Compare with campaign
  ID evidence. A completed batch alone does not establish a mapping.

## Offline findings

The local SDK export declares BP_Quick_JobManagerComponent_C, derived from
IGS_Quickplay_JobManagerComponent. Its exact runtime class path is supported by
the preserved .5 lobby log, not inferred from a filename:
`/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent.BP_Quick_JobManagerComponent_C`.
That log places its JobManager candidate under **BP_GameState_QuickplayMenu_C**,
not the menu GameMode. Owner class path is
`/Game/00_Main/Core/GameModes/BP_GameState_QuickplayMenu.BP_GameState_QuickplayMenu_C`.
The outer/IsA qualification is now observed in the linked .10 runtime results.

Selected declaration leads from BP_quick_JobManagerComponent.hpp and Common_Data.hpp:

| Field | Declared type | Planned read |
|---|---|---|
| CurrentMission | META_BaseMission object | Borrowed object name and outer |
| LastPlayedMission | META_BaseFPSMission object | Borrowed object name and outer |
| `FPSMission ID` | Subclass of Common_Data.IGS_BaseMissionObject | UClass name after ancestry check |
| QPLobbyMissionInfo | IGS_QPLobbyMissionInfo struct | Mapped struct's MissionID only |
| QPLobbyMissionInfo.MissionID | Subclass of PaybackDefinitions.META_MissionID | UClass name after ancestry check |

The space in `FPSMission ID` is intentional. Generated C++ spelling is not proof
of runtime spelling. The probe requires exactly that reflected name/ClassProperty;
missing/renamed/wrong fields fail before any values are read. No offset fallback.

Common_Data.META_MissionsDatabase declares
`GetFPSMissionInfoBP(TSubclassOf<UMETA_MissionID>, bool& outSucceeded)` returning
FMETA_FPSMissionInfo, whose FPSMissionID is a subclass of IGS_BaseMissionObject.
The quickplay Blueprint declares PrepareMissionData, StartMission and
Create Mission Object Client with relevant input/output types. **Negative finding:**
these exported headers contain declarations, not function bodies or Blueprint
call graphs. They do not establish a call from PrepareMissionData to the database
getter, whether either mutates state, or the getter's thread/ownership contract.
Mapping invocation remains deferred. Simultaneously populated IDs in a lobby
would be a useful observation, not proof that one was derived from the other or
that the selected campaign heist is equivalent to that operation.

Local-only evidence: CXXHeaderDump and
`.local/evidence/001-resumable-lobby-2026-11-26-UE4SS.log` (candidate rows at raw
13:51:35/47). Raw log timezone remains unknown. No headers are copied into release
content. Existing [001-B1 results](001-batched-runtime-results.md) retain campaign
BP_mm_PoliceRaid-Highway_Drugs_C and distinct lobby title Operation Kälteschlag.

## Implementation and limits

Eight Lua files; main.lua adds quickplay.lua as stage five after the original four
stages. Every stage uses a fresh scheduled game callback. Four 1,000 ms delays only
dispatch callbacks; wrappers never cross stages. Stage count cap changes from four
to five; per-stage soft 50 ms limits and previous query/field caps stay unchanged.
The batch is non-atomic: keep the UI stable for the whole attempt.

The new stage inspects at most 32 property callbacks, six exact class lookups and
one first-instance query. It reads at most four owner properties plus one nested
ID. Class absence, no first candidate, another owner and budget truncation are
explicit outcomes. Other owners receive no value reads. Null mission objects/IDs
are logged, without substituting values. Schema/type/default-object/mapping/read
errors log NATIVE_END ERROR, throw to batch.lua and disable subsequent requests.

The mapped-struct access uses the same wrapper methods/indexing as observed in .9;
QPLobbyMissionInfo is a **new schema boundary**. Its reflected StructProperty and
mapping name are checked; nested ID type is supported by the SDK and returned
UClass ancestry, not an attempted struct property iterator. UObject references
are reacquired and checked before each value read; no raw pointer is retained.
These guards cannot catch a native crash or prove active-world authority.
Native queries are not preemptible; timing limits are soft. The iterator may
deliver an additional stop callback (or more if a fork ignores stop); after the
inspection cap, callbacks return without reading property metadata or values.

## Setup and one-launch sequence

1. Close the game before deployment. Preserve the current UE4SS.log, activation
   and all seven prior Lua files under ignored local rollback storage. Keep
   existing save backups; no save restore. Verify Steam build, EXE/framework
   hashes and POC-only activation against [compatibility](../compatibility.md).
2. Copy all eight source Scripts/*.lua to the existing flat Win64/Mods/
   RockayTogetherPOC01/Scripts directory, main.lua last. Verify every installed
   hash. Keep all utility mods disabled. Do not hot reload. If deployed by the
   agent, the local poc01-native-descriptor-installed.json records these hashes.
3. Launch once. Confirm BOOT `0.0.1-poc01.10 mode=batch` and READY. Continue the
   disposable campaign and open ordinary-heist preparation without launching.
   Note the displayed title/subtitle. Press **CTRL+ALT+F8 once**, wait **15 seconds**,
   and label this capture `campaign-prep`. Do not navigate during the wait.
4. Cancel normally and use normal UI to open a **private** multiplayer lobby alone.
   If private status is unclear or unavailable, skip and report it. Note the
   operation title. Press **CTRL+ALT+F8 once**, wait **15 seconds**, label
   `private-lobby`. No mission start, public session or second tester is required.
5. Report labels/order, actual titles, skipped states and any hitch/problem. Leave
   the game open for local log collection; agent reads `<WIN64>/UE4SS.log` before
   another launch can overwrite it. No upload or raw dump is required.

Expect five BATCH_STAGE_BEGIN/END pairs and one BATCH_END per key. The fifth stage
prints NATIVE_FIELD, NATIVE_MANAGER when present, NATIVE_OBJECT/NATIVE_ID/NATIVE_NULL
when qualified, then NATIVE_END. Campaign may produce OTHER_OWNER/NO_MANAGER/
MISSING_CLASS; lobby fields may be null. Record exact outcomes. BATCH_END COMPLETE
means all attempts ran, not complete descriptor coverage or feasibility PASS.

Stop on any error/DISABLED/BATCH_END ERROR, crash, freeze, hitch over one second,
unexpected campaign/profile change, or absent BATCH_END after 15 seconds. Do not
retry, force travel, change loader settings or restore saves. Preserve evidence.
If the first state fails, do not continue to the second.

## Cleanup and next gate

Exit before changing scripts. Deactivate by setting RockayTogetherPOC01 : 0 in
mods.txt, or restore all .9 Scripts from the new pre-native-descriptor rollback
directory, main.lua last; remove only the newly added quickplay.lua afterward.
Keep logs, backups and manifests local. No save restoration is part of cleanup.

After reviewing descriptor results/cost, plan native solo-private mission
instrumentation and disabled-mod regression together. No completed-mission test
is requested here. Normal multiplayer progression must stay separate from any
experimental campaign result integration. POC 01 remains PARTIAL; overall HOLD.
