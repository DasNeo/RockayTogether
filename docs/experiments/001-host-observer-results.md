# Test 001-L2 results — No HostFromLobby callback during reported launch

- Date / revision: 2026-11-26; 0.0.1-poc01.14; no Git metadata.
- Actual result: **Pass for registration/removal request; call observation inconclusive.**
- Environment: Steam 25106786 candidate; UE4SS-CB Patch 4 / runtime d935b5b,
  engine 4.27; Lua 5.4.
- Maintainer report: mission reached gameplay between the two F9 presses;
  no problems reported. No explicit save comparison or mission result supplied.
- Setup / steps / backup: [001-L2](001-host-observer.md). The agent did not launch
  the game, restore saves or invoke game functions.
- Evidence: `.local/evidence/001-host-observer-2026-11-26-UE4SS.log`, 23,808 bytes,
  SHA256 `44B270D59529576A94455157A7C7F01F312F5815E7A5FF4A6822DB60ABD8BF81`.
  Stable double-read snapshot and saved-copy hash verified; twelve .14
  source/install/manifest hashes match.

## Observed sequence

BOOT .14 / Lua 5.4 and both READY markers occur at raw log time 22:23:05.
At 22:23:32 the framework reports Registered script hook (1, 1) for the exact
HostFromLobby symbol; the probe reports ARMED. At 22:24:17 the framework reports
Unregistering script hook with id 1, followed by DETACH_REQUESTED, calls_logged=0,
truncated=false, confirmed=false and rearm=false. The observation interval spans
45 raw-log seconds. Raw log timezone is unestablished.

There are no HOST_OBSERVER_CALL, LIMIT, ERROR or late-callback rows, and no
framework Error/Fatal entries. F8 batches were not requested. The log does not
independently identify the loaded mission/map or actual UI action times; gameplay
is established by the maintainer's report, not inferred from hook registration.

The loader reports ProcessInternal and ProcessLocalScriptFunction resolution and
Enabling custom events. Both corresponding settings remain enabled. This excludes
an obvious disabled dispatcher setting; it does not demonstrate successful
callback delivery for this function or all Blueprint calls. No native addresses
are recorded here or used as integration offsets.

## Interpretation and follow-up

The expected function/owner/flag guards, script-branch IDs, registration and
removal request are now observed. Actual callback execution and marshaling remain
**NOT_EXERCISED**. Zero callbacks does not prove HostFromLobby was never executed,
that another function was executed, or that the hook framework works universally.
Removal return/logging does not prove subsequent callback detachment.

Matching reference LuaMod.cpp routes Blueprint observation through
ProcessLocalScriptFunction on this engine family and matches the frame's fully
qualified function name. The installed loader reports enabling that route, but
the game call graph and entry path remain unknown. Source review therefore
supports a broader, fixed count-only comparison of declared local launch helpers,
not argument reads or a repeated HostFromLobby-only mission test.

Next: batch HostFromLobby with GameInstance.ServerTravelToMap and the known
quickplay manager's StartMission, LogStartFPSMission and LogStartQuickplayMission.
Validate each loaded wrapper/owner/flags before registration, reject native or
delegate targets, and use only void SDK declarations. All callbacks must ignore
arguments and retain no UObjects. Missing/unsafe targets or partial registration
must fail clearly with rollback of known handles outside callbacks. These helpers
are candidates, not verified positive controls or an asserted normal call chain.

252 prior mocks remain the .14 offline baseline; no mock rerun was needed to
collect this evidence. POC 01 PARTIAL / overall feasibility HOLD.
