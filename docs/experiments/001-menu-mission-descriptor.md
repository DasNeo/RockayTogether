# Test 001-N3 — Independent owned menu mission descriptor

- Date / revision: 2026-11-26; 0.0.1-poc01.12; no Git metadata.
- Actual result: **Pass for execution/root inspection; descriptor not obtained.**
  Both lobby/mission-info captures report NO_DATA, 12 stages/zero diagnostic errors;
  maintainer reports no problems. [Results](001-menu-mission-descriptor-results.md).
  Downstream descriptor/schema/value reads remain NOT_EXERCISED. 197 prior mocks
  are an offline baseline, not native safety/mapping evidence.
- Environment: Steam 25106786; UE4SS-CB Patch 4 / d935b5b; Lua 5.4; solo private UI.
- Deployment: completed with game closed; ten source/install/manifest hashes
  match `.local/deployments/poc01-menu-descriptor-installed.json`. .11 scripts/
  log/mods.txt retained at `.local/deployments/poc01-before-menu-descriptor/`.
  EXE/framework/activation/settings unchanged; agent did not launch the game.
- Backup: local pre-menu-descriptor-2026-11-26, 113 files / 768,813 bytes /
  13 .sav; source-before/source-after/destination hashes equal. Restore untested.
- Hypothesis: the menu's owned MissionData wrapper exposes an FPS definition class
  and map context independently of the null job-manager/GameInstance fields.
- Acceptance: record root/descriptor class paths and outers, exact reflected
  fields, actual class/map values or explicit missing/null/partial outcomes.
  A usable FPS definition is only a lead; campaign mapping/launch remains unproven.

## Offline evidence and selection

Local BP_GameState_QuickplayMenu.hpp declares MissionData/UUMissionData_C pointer.
UMissionData.hpp declares MetaMission/META_BaseFPSMission, Mission/
FCommonMissionDataBase and the exact space-bearing `Meta 2FPS Data`/
FIGS_Meta2FPS_Data. Common_Data.hpp declares Mission.ID as a subclass of
IGS_BaseMissionObject and Mission.Map as FName. Common_Save.hpp declares transfer
MapName as FString. These are declarations, not observed field values or call sites.

No full package path for UMissionData_C was found in preserved logs/headers.
The probe **does not invent one** or globally search for a first descriptor. It
reads only the known GameState.MissionData pointer, logs its actual full class
path/outer, and requires SDK class FName UMissionData_C, BlueprintGeneratedClass
under /Game with that exact class suffix, plus all three exact reflected fields.
The package is discovered at runtime, not independently allowlisted. This
qualifies a schema-bearing candidate; it is not proof of active-world authority
or exact selected-operation semantics. An unexpected class/schema fails clearly.

The root has more than 32 declaration rows before MissionData. This new stage
allows 64 root field inspections and stops immediately at MissionData; descriptor
fields have a separate 16-inspection cap. Other stage limits do not change.

Matching reference-source review (2026-11-26):

- [UObject handlers](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUObject.cpp)
  construct wrappers for FName/FString and mapped structs on Get.
- [UScriptStruct indexing](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUScriptStruct.cpp)
  resolves reflected properties and dispatches handlers; unknown name lookup can
  return nil. Thus .11's NO_ID does not alone prove the generated key exists.
- [FName](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaFName.cpp)
  and [FString](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaFString.cpp)
  expose framework ToString conversions. These are not game UFunctions.
- [Struct property GetStruct](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaXStructProperty.cpp)
  creates the same local UScriptStruct wrapper, with no mapped data. It is not a
  verified route to a distinct safe remote property iterator. Do not use inherited
  UObject/UStruct methods on that local wrapper to enumerate nested fields.

These immutable upstream reference sources match the runtime's reported commit,
not a proof of every CB fork binding. No mapping getter purity/call graph was found.

## Implementation, ownership and limits

Stage six becomes menu_mission_descriptor, replacing the .11 empty GameInstance
stage. Six-stage cap, five dispatch-only 1,000 ms delays, prior five stages and
all soft 50 ms stage budgets remain unchanged. mission_context.lua is retained
as legacy source/mock coverage, not loaded by .12. Ten Lua files are packaged.

New menu_descriptor.lua performs three exact class lookups, one first GameState
query, at most 64+16 field inspections and seven field-value reads:
GameState.MissionData; descriptor MetaMission/Mission/Meta 2FPS Data; nested ID,
Map and MapName. MetaMission is only a validated object/outer name, no game getter.
Mission.ID must be UClass under the known FPS base before logged as MENU_FPS_ID.
Structs must be valid and mapped to the expected properties. Nested member types
come from SDK plus returned ancestry/wrapper checks, not nested property iteration.

FName/FString ToString is called only for explicitly recognized wrapper types;
unknown types/null text are skipped with explicit partial coverage. No speculative
conversion through a UObject method. Strings are bounded/sanitized; empty/None
context is an observation. Missing FPS ID remains NO_FPS_ID, never fake success.
All root/data/outer references remain in one callback and are revalidated before
value reads. Errors throw after MENU_END ERROR and disable the batch. Missing
state/data/classes and soft truncation are explicit outcomes. Native calls cannot
be preempted; pcall cannot catch native crashes. Stages form a non-atomic sample.

## Setup and one-launch collection — no mission start

1. Close game. Preserve .11 scripts/log/activation and retain save backups; refresh
   a local hash-verified backup of actual Saved Games/CrimeBoss. Do not restore or
   change Cloud. Copy all ten source Lua files, main.lua last, then verify hashes,
   build/framework and POC-only activation. No hot reload or utility mods.
2. Launch once; expect BOOT `0.0.1-poc01.12 mode=batch` and READY. Open the native
   **private** multiplayer lobby alone, select Operation Kälteschlag if available,
   and note actual title. Do not launch a mission or join public matchmaking.
3. In stable lobby, press **CTRL+ALT+F8 once**, wait **15 seconds** without
   navigating. Label `native-lobby`. Expect six stage pairs and BATCH_END plus
   MENU_* schema/class/outer/ID/context rows or explicit absence/partial outcomes.
4. If normal UI offers a mission-information/details panel for that selected
   operation, open it and capture once, waiting 15 seconds. Label `mission-info`;
   report the actual panel/title. This optional state may initialize different
   descriptor data. Skip if unavailable; do not force UI or start gameplay.
5. Report state order, operation/panel titles, skipped states and any hitch or
   unexpected change. Leave game open for local `<WIN64>/UE4SS.log` collection.
   No upload/manual dump required. No repeated native failure or campaign mission.

Stop on any diagnostic error/DISABLED/BATCH_END ERROR, freeze/crash, hitch over one
second, unexpected profile/state change, or no BATCH_END after 15 seconds. Do not
retry keys, change loader settings, force travel or restore saves. If first capture
fails, do not continue. COMPLETE means attempts completed, not feasibility PASS.

## Cleanup, checks and next gate

Exit before changes. Disable RockayTogetherPOC01 in mods.txt or restore .11 Scripts
from pre-menu-descriptor rollback, main.lua last; then remove only the added
menu_descriptor.lua. No save restoration. Existing .11 negative findings remain.

197 mocks pass: 157 prior plus 40 new cases, including root field after index 32,
no global descriptor fallback, schema/type/lifetime/mapping/ancestry guards,
nulls, text wrapper skips, conversion failures, budgets and batch containment.
Entrypoint coverage verifies six stages with the replacement module. Native
descriptor/class path/wrapper behavior remains NOT_RUN. Explicit disabled-mod
regression requires a separate restart; defer until this evidence is reviewed,
then group it with the next compatible runtime work. POC 01 PARTIAL / overall HOLD.
