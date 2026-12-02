# Test 001-L3 — Fixed batch of five Blueprint launch helpers

- Date / revision: 2026-11-26; 0.0.1-poc01.15; no Git metadata.
- Actual result: **Pass for setup, three quickplay deliveries and removal requests.**
  StartMission, LogStartFPSMission and LogStartQuickplayMission each fire once;
  both GameInstance targets remain zero. Five reverse removal requests, zero
  errors/truncation; gameplay/no problems confirmed. [Results](001-script-observer-results.md).
  Arguments, actual calling thread and FPS mapping remain uninspected. Thirteen
  suites / 284 prior mocks remain the .15 offline baseline.
- Preflight evidence: `.local/evidence/001-script-observer-preflight-2026-11-26-UE4SS.log`;
  captured before mission launch. First three target flags are 0x0C000000;
  LogStartFPSMission and LogStartQuickplayMission report 0x0C820000. Signatures
  remain SDK-derived; registration is not callback execution proof.
- Environment: Steam 25106786 / UE4SS-CB Patch 4 d935b5b / Lua 5.4 candidate.
- Deployment: completed with game closed; thirteen source/install hashes match
  `.local/deployments/poc01-script-observer-installed.json`. Prior .14 Scripts,
  mods.txt and preserved 001-L2 log are retained under
  `.local/deployments/poc01-before-script-observer/`. EXE/framework/settings/
  activation unchanged; agent did not launch the game.
- Backup: pre-script-observer-2026-11-26; 116 files / 750,662 bytes / 13 .sav;
  source-before/source-after/destination hashes match. Restoration untested.
- Prerequisite: [001-L2 results](001-host-observer-results.md) observed HostFromLobby
  script registration/removal request but zero callbacks. Maintainer confirms
  gameplay between presses and no problems. Dispatcher resolution/enabling is
  logged; it is not a proven callback delivery control.
- Hypothesis: at least one declared local launch helper is visible through the
  reviewed Blueprint dispatcher during normal private launch.
- Acceptance: all five metadata checks and registrations, bounded per-target call
  evidence or explicit zero counts, then removal requests without unexpected
  effects. Missing/unsafe targets or ambiguous partial setup must fail clearly.

## Targets and source contracts

| Declaring Blueprint class | Helper | Local SDK signature |
|---|---|---|
| BP_MultiplayerGameInstance_C | HostFromLobby | void; PlayerController, FServerSettings, FString |
| Same class | ServerTravelToMap | void; FString |
| BP_Quick_JobManagerComponent_C | StartMission | void; META_BaseMission pointer |
| Same class | LogStartFPSMission | void; no parameters |
| Same class | LogStartQuickplayMission | void; no parameters |

Full owners are the existing `/Game/00_Main/Core/BP_MultiplayerGameInstance` class
and `/Game/00_Main/Core/MainMenu/Managers/BP_quick_JobManagerComponent` class,
including their previously observed generated class suffixes. The exact five
paths are source constants in script_observer.lua. New helper paths are derived
from same-build local SDK declarations, not observed calls. These are candidates,
not verified positive controls or an asserted game call chain. Getter-like helper
names are never invoked by the mod.

The reviewed [d935b5b LuaMod.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/Mod/LuaMod.cpp)
uses serialized script dispatch/removal and fully qualified frame names; the
engine-family dispatch backend is ProcessLocalScriptFunction. It still constructs
argument wrappers before Lua. The count callback reads none and returns nil;
no UObject thread/lifetime access is authorized by receiving a callback.
The [EFunctionFlags reference](https://dev.epicgames.com/documentation/unreal-engine/API/Runtime/CoreUObject/EFunctionFlags?lang=en-US)
documents Native/Delegate/MulticastDelegate masks. This external reference is not
proof of a modified fork's internal enum. Runtime registration must also return
the equal positive IDs expected from the reviewed script branch. Unexpected
valid pairs are rolled back using the actual returned values; unusable handles
or exceptions leave explicit uncertainty and require restart.

## Implementation and bounds

script_observer.lua replaces the active single-target host_observer module;
the old module remains inactive for rollback/mock coverage. Install all thirteen
Lua files. F8 retains the existing six-stage diagnostic batch. F9 remains opt-in:
first request arms once, second requests removal; no automatic arm or rearm.

All five targets preflight before any registration. Each checks exact function
name, UFunction wrapper, declaring owner, lifetime and unsigned 32-bit flags.
Native/delegate flags are rejected. HostFromLobby must match its observed .13
flags exactly. Other candidates log actual flags, retaining SDK_NOT_RUNTIME
signature provenance. An absent/unsafe helper prevents all registration, but the
remaining independent metadata checks still run within the soft 50 ms budget.

Registration has the same cumulative soft budget. On partial failure, all known
returned pairs are removed in reverse order, outside event callbacks. Cleanup
attempts continue after an error, logging each failure. An exception before usable
handles return is explicitly unknown partial registration; no guessed cleanup or
retry follows. Native calls cannot be preempted; budget overruns can require
rollback and are not a hard stall bound. Removal work has a fixed five-target
limit but no hard time bound.

Callbacks retain only source strings, numeric IDs/counters and booleans. Across
all targets, at most eight call rows and one truncation row are logged. Per-target
counts saturate at nine; summaries state calls_capped and cap=9, not exact totals
beyond that cap. Output truncation leaves hooks registered until explicit removal
or process exit. Framework marshaling still runs on omitted calls.

Removal reports DETACH_REQUESTED with confirmed=false; framework return is not
proof of subsequent detachment. Callback-active removal is rejected. Unexpected
late callbacks produce one error per target. Actual signatures, calling thread,
FPS arguments, mission mapping and campaign authority remain unverified.

## One local launch for the new instrumentation

1. Close the game and let Steam synchronize. Preserve .14 scripts/001-L2 log and
   a fresh stable hash-verified save/profile backup. Use disposable data; save
   restoration remains untested. Install all thirteen .15 Lua files, main.lua
   last; keep POC-only activation/settings and hot reload disabled.
2. Launch to main menu. Confirm BOOT .15 and SCRIPT_OBSERVER_READY. Press
   **CTRL+ALT+F9 once**. Wait for SCRIPT_OBSERVER_ARMED targets=5. Metadata alone
   is not an armed observer. If any PREFLIGHT_ERROR/ERROR appears, preserve the
   log and exit; do not launch or retry a subset.
3. Use normal UI to create a solo private multiplayer lobby and start one ordinary
   native mission. This instruments additional candidate call paths; it does not
   repeat old cache reads. Do not invoke mod/game launch commands, change saves
   or attempt campaign hosting.
4. Once gameplay/UI is responsive, press **CTRL+ALT+F9 again**. Expect five
   TARGET_SUMMARY rows and DETACH_REQUESTED targets=5 errors=0 confirmed=false.
   Zero counts are valid negative evidence; do not replay to force callbacks.
   A callback-active BUSY result means removal was not attempted; wait for
   responsive UI before one further request. Never rearm in the same process.
5. Leave/finish through normal game UI and exit normally. Say "done", confirm
   whether gameplay was reached and report any problems. The agent reads local
   `<WIN64>/UE4SS.log`; raw logs/account identifiers stay local.

Stop on a hang, crash, missing ARMED marker, any observer error, or unexpected
behavior. Preserve evidence and exit normally if possible. Restart after an
uncertain registration/removal; no hot reload or guessed cleanup. Ordinary game
UI can still save normally; the probe performs no game invocation/save mutation.

Rollback with game closed: restore .14 Scripts with main.lua last, then remove
only script_observer.lua. Deactivation instead disables RockayTogetherPOC01 in
mods.txt. Neither action restores saves.

## Offline validation and continuation

Run `python tools/test_poc01.py` using the existing local Python/Lupa setup.
284 mocks pass. New coverage includes all-target preflight and metadata after an
independent miss, wrong owner/wrapper/lifetime/flags, native/delegate rejection,
rollback of partial/ambiguous setup, cumulative budgets, cleanup failures, poison
arguments and wrapper collection, global cap/per-target summaries, reentrancy,
late callbacks and stale scheduling. F9 entrypoint and six-stage F8 routing remain
covered. No new dependency or native hook/helper is added.

On completion, inspect registration/dispatch/removal evidence and continue under
AGENTS.md. A zero result will not justify another blind target expansion. It will
require a demonstrated dispatch control or new game call-path evidence before
another runtime observer or any argument access. POC 01 PARTIAL / feasibility HOLD.
