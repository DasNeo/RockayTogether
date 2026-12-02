# Test 001-L1 — Launch observation prerequisites

- Date / revision: 2026-11-26; 0.0.1-poc01.13; no Git metadata.
- Actual result: **Pass for one metadata capture.** Four function owners/raw
  flags observed, six stages, zero diagnostic errors; launch stage 3 ms.
  [Results](001-launch-contract-results.md). Hooks/arguments remain unexercised.
  230 previously passing mocks remain the offline baseline.
- Environment: candidate Steam 25106786; UE4SS-CB Patch 4 / d935b5b; Lua 5.4.
- Deployment: completed with the game closed; eleven source/install hashes match
  `.local/deployments/poc01-launch-contract-installed.json`. Prior .12 Scripts/log/
  mods.txt are retained in `.local/deployments/poc01-before-launch-contract/`.
  EXE/framework/settings/activation unchanged; agent did not launch the game.
- Backup: pre-launch-contract-2026-11-26; 114 files / 762,170 bytes / 13 .sav.
  Source-before/source-after/destination hashes match; restoration untested.
- Hypothesis: loaded launch/mapping UFunctions expose declaring owners and raw
  flags through the installed fork without installing an observer.
- Acceptance: four exact lookups produce validated owners/raw flags or explicit
  missing/budget/error outcomes. API presence and metadata never authorize hooks.

## Offline review and observer gate

Local SDK declarations identify these candidates. They are not observed calls:

| Declaring class / function | SDK signature |
|---|---|
| BF_FrameworkBase.IGS_GameInstanceFramework.StartMission | void; const UObject* inWCO, TSubclassOf<IGS_BaseMissionObject> inMissionID |
| Same class, StartMissionInternal | Same declared arguments and return |
| Common_Data.META_MissionsDatabase.GetFPSMissionInfoBP | FMETA_FPSMissionInfo; TSubclassOf<META_MissionID> inMissionID, bool& outSucceeded |
| BP_MultiplayerGameInstance_C.HostFromLobby | void; APlayerController*, FServerSettings, FString |

The first and fourth symbols were observed in prior metadata captures. The second
and third exact paths are declaration-derived lookup candidates; missing results
remain partial. SDK declarations supply no parameter direction flags, call graph,
purity guarantee, invocation thread or lifetime contract.

Matching reference sources reviewed on 2026-11-26:

- [LuaMod.cpp, d935b5b](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/Mod/LuaMod.cpp):
  registration chooses native/script behavior from flags and function pointer,
  not path alone. Native callbacks bracket execution; script observation uses a
  separate path. Callbacks receive borrowed argument storage. Nil preserves the
  original result. A thread marker is a framework promise, not an OS-thread test.
  Registration returns generic IDs mapped to native IDs. Cleanup compares stored
  native IDs against supplied generic IDs; equality is not guaranteed. Removal
  during an active callback also lacks an established safe contract. These are
  source-level concerns, not demonstrated CB fork failures. Do not unregister
  inside a callback or assume current upstream documentation describes this build.
- [LuaUObject.hpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/include/LuaType/LuaUObject.hpp):
  argument wrappers borrow storage and expose get/set. Never retain them for a
  delayed read or use set in discovery.
- [LuaUFunction.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUFunction.cpp):
  GetFunctionFlags returns metadata directly; it does not invoke the UFunction.
  The wrapper also exposes a setter, which this probe never calls.

**Observer remains BLOCKED.** Presence, owners and raw flags cannot resolve actual
argument marshaling, calling thread, safe cleanup or fork-specific behavior.
Next offline work must establish those contracts or a supported alternative.
No native hook, game getter, launch, result or save call is introduced.

## Implementation and bounds

launch_contract.lua replaces the unproductive menu descriptor as stage six.
The first five stages, six-stage cap and five 1,000 ms delays remain unchanged.
main.lua samples only the type of RegisterHook and UnregisterHook. The stage does
four exact function lookups, checks full name, UFunction wrapper, exact declaring
class and lifetime, then reads at most four raw unsigned 32-bit flags. No masks
are guessed and no parameter iterator is used. Missing APIs/symbols and a soft
50 ms budget produce PARTIAL. Final-read overruns also produce PARTIAL. Errors
throw after LAUNCH_END ERROR and disable the batch. All wrappers stay local.

Package all eleven Lua files; menu_descriptor.lua remains inactive rollback/mock
coverage, alongside mission_context.lua and runtime_access.lua. OBSERVED means
metadata read, not a safe call path, descriptor mapping or POC pass.

## Reproduction — one menu capture, no mission

1. Close the game and let Steam synchronize. Preserve UE4SS.log before launch.
   Retain a hash-verified local save/profile backup. Restoration remains untested;
   never restore or modify a save for this experiment.
2. Install all eleven source Scripts/*.lua files into the existing POC Scripts
   folder, copying main.lua last. Keep POC as the sole enabled mod and preserve
   loader/settings. Do not hot reload. Stop on unexpected source/install hashes,
   changed game/framework, another enabled mod or a running game.
3. Launch normally to the main menu. Confirm BOOT version=0.0.1-poc01.13 and READY.
   Press CTRL+ALT+F8 once; keep the same screen for at least six seconds and until
   BATCH_END. No campaign, lobby or mission replay is required.
4. Expect six matched stage pairs and LAUNCH_BEGIN/LAUNCH_API/LAUNCH_END.
   LAUNCH_FUNCTION rows contain exact paths/owners/raw flags when available.
   Every launch summary retains observer=BLOCKED, including OBSERVED results.
   Missing functions/APIs or budget limits are evidence, not permission to retry
   with broader searches. Stop after one capture.
5. Exit normally. Preserve `<WIN64>/UE4SS.log` locally. Return the BOOT, batch and
   LAUNCH rows, exact UI state, and any hitch/error or unexpected save behavior.
   Redact account/player identifiers and machine-specific paths before sharing.

Stop immediately on a crash, hang, disabled/error marker, missing batch end or
unexpected behavior. Preserve evidence; do not retry hooks/getters or launch a
mission to compensate. Lua pcall cannot catch native memory faults.

Rollback with the game closed: restore the retained .12 Scripts, copying main.lua
last, then remove only the added launch_contract.lua. Deactivation instead sets
RockayTogetherPOC01 to 0 in mods.txt with the game closed. Restart normally;
deactivation must produce no fresh RTPOC01 BOOT. Never restore saves automatically.

## Offline validation

Run `python tools/test_poc01.py` using the existing local Lupa setup described in
[development](../development.md). Eleven suites / 230 mock cases pass. New cases
cover exact paths, owner/wrapper/lifetime validation, absent APIs/symbols, invalid
flags, native-read failures, every budget boundary including final-read overrun,
wrapper collection and batch disable. Entrypoint coverage confirms six ordered
stages and type-only capability sampling. Native metadata is now observed in
001-L1; hook/argument behavior remains NOT_EXERCISED. No mock rerun accompanies
the evidence report. Phase 0 / POC 01 stays PARTIAL; feasibility stays HOLD.
