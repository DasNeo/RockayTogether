# Test 001-B1 — One deployment, multiple read-only checks

- Date / revision: 2026-11-26; 0.0.1-poc01.9 deployed/tested.
- Status: configured three-state batch and guarded ID read passed;
  [results](001-batched-runtime-results.md). Hosting/descriptor still unverified.
- Environment: Steam 25106786; UE4SS-CB d935b5b; Lua 5.4; solo disposable data.
- Maintainer direction: batch compatible checks and states into one game launch
  to reduce restart cost. No restart between states in this test.
- Objective: gather selection, identity, crew/launch declarations and candidate
  world context together. No game UFunctions, setters, hooks or networking calls.
- Prerequisites: .8 comparison collected; game confirmed closed for deployment.
  All saves disposable; local pre-owned-job-003 backup retained, restore/Cloud
  untested. Prior .8 scripts/log/config preserved in pre-batch rollback directory.
- Deployment: seven Lua files match sources and local poc01-batch-installed.json;
  original EXE and POC-only activation unchanged. New batch.lua and identity.lua
  remain disposable POC files. Original .8 stages are retained.

## Four automatic stages per key

| Order | Stage | Reads / limits |
|---|---|---|
| 1 | owned_state | Existing guarded manager, outer, CurrentJob, bIsSelected; soft 50 ms |
| 2 | crew_and_launch_metadata | Crew/MoneyMaking class fields, at most 16 each / 32 total; two launch-function name lookups; soft 50 ms |
| 3 | world_context | First GameModeBase/GameStateBase candidates, at most two queries; soft 50 ms |
| 4 | mission_identity | Reacquire guarded owned job, then MoneyMaking struct and MissionID class; soft 50 ms |

Each stage runs through ExecuteInGameThread. One-shot 1,000 ms delay callbacks
only queue the next stage; no UObject access on delay callbacks. No raw object
or struct wrapper crosses stages. State must remain stable for the full attempt.
One key produces one BATCH_END, no polling or automatic second batch. Busy/token
guards reject overlapping requests and duplicate/stale callbacks. Errors stop and
disable subsequent batches; absence/truncation remain explicit stage outcomes.
Existing modules receive an immediate scheduler only inside the outer queued game
callback. Metadata/function errors cannot fall back to speculative invocation.

New ID logic runs last, so a failure there does not discard earlier check output.
BATCH_END COMPLETE means all configured stages were attempted, not complete field
coverage, a supported descriptor or a feasibility pass. Review individual summaries.
Stages are non-atomic; never merge their samples across unreported UI changes.

## Identity source review and limits

SDK Common_Data declares META_MoneyMaking.m_MoneyMakingMissionSave and inherited
FMETA_BaseMissionSave.MissionID. **The META_MissionID base class is declared in
PaybackDefinitions**, not Common_Data; exact candidate class lookup is
`/Script/PaybackDefinitions.META_MissionID`. Its runtime existence is untested.

Matching d935b5b reference sources:

- [UObject property handlers](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUObject.cpp): Get of StructProperty returns mapped UScriptStruct; ClassProperty returns UClass.
- [UScriptStruct implementation](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUScriptStruct.cpp): field indexing uses reflected lookup; IsValid alone checks struct type, not data mapping. No GetPropertyValue member is declared here.
- [UClass bindings](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUClass.cpp): IsChildOf(UClass) checks ancestry.

Probe verifies MoneyMaking class, StructProperty metadata, valid mapped wrapper,
mapping to the expected property, and job validity before indexing save.MissionID.
It validates returned UClass/expected ancestry. Only this job subtype is supported;
others report UNSUPPORTED_JOB. Null ID and budget limits are explicit. No native
offset or game getter is used. No inherited UObject/UStruct iterator/name method
is invoked on the local UScriptStruct wrapper; that compatibility is unproven.
The inherited MissionID field type is supported by the SDK declaration and checked
through returned UClass ancestry, not runtime field-type enumeration of the struct.
This is a new native boundary; pcall cannot catch a native access violation.

Crew fields are declarations only; no roster array access. StartMission and
HostFromLobby paths are source/SDK-derived lookup candidates, not proven launch
APIs. UFunction field enumeration stays explicitly skipped because the installed
wrapper does not support the previously attempted iterator. No signatures are
fabricated, and no function is invoked. World candidates are globally first,
not independently proven active-world authority.

## One game launch — test sequence

1. Launch once; continue the existing disposable campaign. Open ordinary-heist
   preparation, preferably Polizei-Überfall / Geldmacher-Mission; note actual
   title/subtitle. Do not launch the mission.
2. Press CTRL+ALT+F8 once. Keep UI unchanged for 15 seconds. Label `prep`.
3. Cancel normally to city map. Capture once, wait 15 seconds. Label `cancel-map`.
4. If normal UI lets you leave campaign and open a native **private** multiplayer
   lobby alone, do so in the same launch. Capture once, wait 15 seconds; label
   `private-lobby`. Do not start a mission, join public sessions or invite anyone.
   Skip this step if private status is unclear or lobby creation is unavailable.
5. Report labels/order, displayed mission title/subtitle, skipped states and any
   hitch/unexpected behavior. Leave game open for local UE4SS.log collection.
   No manual dump or log upload is required; agent reads the installed log.

Expected startup BOOT .9 mode=batch and READY. Each key should produce four
BATCH_STAGE_BEGIN/END pairs, individual OWNED/META/INSTANCE summaries and final
BATCH_END within the wait. Identity may report a class path, explicit lack of
supported job/ID, budget truncation or error. Record actual outcome, not an assumed
path. In lobby, no manager/job is acceptable; independent metadata/context still run.

Stop and report on freeze/crash, hitch over one second, unexpected progression,
OWNED_ERROR/META_ERROR/INSTANCE_ERROR/DISABLED, BATCH_END ERROR or no BATCH_END after
15 seconds. Do not retry keys, force travel or restore saves. If an error stops
the first capture, do not proceed through later states. No full heist is needed.

## Checks, cleanup and handoff

99 mock cases pass: prior 72, two owned-extension checks, eight batch scheduling
checks and 17 identity wrapper/guard checks. Native batch/identity access now
observed in linked results, not full descriptor or launch support.
Mocks verify false/invalid/unmapped/wrong-class/exception paths, delay-only dispatch,
busy/duplicate/stale callbacks and continued independent work after absence. They
do not prove native wrapper memory safety. Initial identity fixture missed the
colon-call self argument; corrected before the complete suite passed.

Exit before updates. Disable POC in mods.txt, or restore .8 Scripts from local
`.local/deployments/poc01-before-batch/Scripts/`, main.lua last. The two added files
may be removed after restoring main; no save restore. Deployment manifest and raw
evidence remain local. Keep future compatible tests in batches; a failed boundary
or required instrumentation change may justify a later restart. POC 01 PARTIAL /
feasibility HOLD; no production transition.
