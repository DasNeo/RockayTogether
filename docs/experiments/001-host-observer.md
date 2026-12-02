# Test 001-L2 — Opt-in HostFromLobby call counter

- Date / revision: 2026-11-26; 0.0.1-poc01.14; no Git metadata.
- Actual result: **Pass for script registration/removal request; zero callbacks.**
  Maintainer confirms gameplay between presses and no problems. [Results](001-host-observer-results.md).
  Callback execution/marshaling remain unexercised. 252 prior mocks remain the
  .14 offline baseline; mock results do not establish installed hook compatibility.
- Environment: Steam 25106786 / UE4SS-CB Patch 4 d935b5b / Lua 5.4 candidate.
- Deployment: completed with the game closed; twelve source/install hashes match
  `.local/deployments/poc01-host-observer-installed.json`. Prior .13 scripts and
  its preserved 001-L1 capture log are retained under
  `.local/deployments/poc01-before-host-observer/`. Game/framework/activation/
  settings remain unchanged; agent did not launch the game.
- Backup: pre-host-observer-2026-11-26; 115 files / 755,901 bytes / 13 .sav;
  source-before/source-after/destination hashes match. Restoration untested.
- Hypothesis: the normal private multiplayer flow executes the already observed
  void Blueprint HostFromLobby function and exposes its Lua callback safely.
- Acceptance: explicit arming, callback count or explicit zero-call result, then
  a detach request without changing game behavior. A count does not prove mission
  launch success, arguments, FPS mapping, authority or campaign co-op feasibility.

## Why this route qualifies for an isolated experiment

001-L1 observed the exact HostFromLobby symbol, BlueprintGeneratedClass owner and
raw flags 0x0C000000. Its local SDK declaration is void with PlayerController,
FServerSettings and FString arguments. The new module accepts only that exact
loaded name, declaring owner, UFunction wrapper and observed flag value.

Matching [LuaMod.cpp at d935b5b](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/Mod/LuaMod.cpp)
provides separate script dispatch/removal. Dispatch holds the shared recursive
mutex; removal erases the matching script identifier. The callback reads no
Unreal data, so it does not require a claim about the actual calling thread.
Registration/removal metadata uses the existing scheduled queue. Removal occurs
outside the event callback, with a callback-active guard for reentrancy. The void
signature avoids result conversion; the callback returns nil.

The native cleanup concern was too broad: native detachment uses mapped native
IDs correctly before the separate Lua-reference cleanup comparison. A mismatch
can retain references; it does not alone establish failed native detachment.
That native path remains deferred. No native launch function is hooked here.
The low-level dependency pinned as UEPseudo d09b721 could not be retrieved from
its recorded URL (404), so this report does not claim a full low-level audit.

[LuaUObject.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUObject.cpp)
constructs object/string parameter wrappers and a local struct wrapper before
calling Lua. Ignoring arguments does not eliminate framework marshaling cost or
native failure risk. The observer never reads/converts/retains those wrappers.
The reference [Lua call implementation](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/deps/first/LuaMadeSimple/src/LuaMadeSimple.cpp)
uses a protected call, but native faults remain outside Lua protection.

These source contracts justify this narrow runtime experiment, not an installed
hook safety claim. Argument observation, native hooks and getter calls stay gated.

## Implementation and lifecycle

host_observer.lua is an adapter-backed, count-only module. CTRL+ALT+F9 first queues
validation and one registration; pressing F9 again queues one detach request.
There is no automatic registration at startup, rearm, timer, object search loop,
argument read, game invocation or save write. Existing CTRL+ALT+F8 six-stage batch
remains available. Its registered_by_stage=false describes only that metadata
stage; observer=BLOCKED still refers to argument/launch-data observation.

Only counters, booleans and numeric handles survive callbacks. At most eight call
rows and one limit row are emitted. Reaching the output limit leaves the hook
registered until explicit detach or process exit; framework marshaling continues.
Metadata/registration/removal cost has no hard time bound and is not timed by this
module. A failed lookup/owner/wrapper/flag guard prevents registration. Uncertain
registration/handles/removal disables rearm and requires process restart. Successful
UnregisterHook return logs DETACH_REQUESTED with confirmed=false, since the API
has no confirmation value. One unexpected late callback is reported as an error.

The script path returns equal IDs in the reviewed source. Unexpected handles fail
clearly; the module never guesses IDs or retries an ambiguous registration.
Missing APIs/F9/conflicting key/module setup disable only this observer, preserving
the original F8 diagnostics. Install all twelve Lua files; hot reload stays off.

## Local test — one launch, normal private multiplayer flow

1. With the game closed, retain the .13 scripts/log and a fresh hash-verified
   save/profile backup. Keep POC as the sole enabled mod and preserve settings.
   Install all twelve .14 Lua files, with main.lua last. Restoration remains
   untested; do not restore saves for this test. Use disposable data only.
2. Launch to the main menu. Confirm BOOT .14, READY and HOST_OBSERVER_READY.
   Press **CTRL+ALT+F9 once**. Wait for HOST_OBSERVER_ARMED before changing UI.
   F8 is optional and is not needed to repeat the completed metadata capture.
3. Use only the normal UI to create a solo private multiplayer lobby, then start
   one ordinary native mission if available. Do not select campaign hosting,
   invoke console commands, change progression settings or inject mission data.
   This tests the instrumented launch path, not the prior empty caches.
4. After loading/when normal UI is responsive, press **CTRL+ALT+F9 once more**.
   Expect HOST_OBSERVER_DETACH_REQUESTED with calls_logged=0..8, truncated status
   and confirmed=false. A zero count is a valid negative finding; do not replay
   missions merely to force this event. A BUSY callback-active result means
   removal was not attempted; wait for responsive UI before one further request.
5. Finish or leave through normal game UI, then exit normally. Preserve
   `<WIN64>/UE4SS.log` locally. Report "done", the UI actions/states reached, and
   any hitch, crash, unexpected save behavior or departure from the normal flow.
   The agent inspects the local log; do not upload raw logs or account identifiers.

Stop on an observer ERROR/DISABLED marker, hang, crash, missing ARMED marker or
unexpected behavior. Preserve the log and exit normally if possible; restart
instead of attempting hot reload, re-registration or guessed cleanup handles.
Do not force a mission launch or restore saves to compensate for failed evidence.

Rollback with the game closed: restore .13 Scripts with main.lua last, then remove
only host_observer.lua. Alternatively disable RockayTogetherPOC01 in mods.txt.
Neither operation restores or changes saves automatically.

## Offline checks

`python tools/test_poc01.py` passes twelve suites / 252 mock cases. The 22 new
cases cover deferred registration, exact metadata, stale/duplicate callbacks,
poison arguments, wrapper collection, output caps, manual IDs/removal, no rearm,
late callbacks, registration/scheduling/detach uncertainty, callback reentrancy
and optional F9 setup without auto-arming. Native dispatch and marshaling are not
simulated. POC 01 remains PARTIAL / overall feasibility HOLD.
