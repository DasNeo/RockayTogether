# POC 03 — Multiplayer mission launch

Status **PARTIAL**. Approach A has a solo baseline of the unmodified campaign
launch. The POC passes when a second human joins a private session
and completes a mission traceably derived from the selected campaign descriptor.

The next gameplay test uses the exact native counterpart and a manual
campaign handoff, then checks Continue in the same run.
[003-B3 procedure and native result evidence](003-campaign-quickplay-round-trip.md)

## 003-A1 — Gas Station campaign launch trace

- Prepared 2026-11-27 with the installed `0.0.2-poc02.16` probe.
  Steam 25106786, UE4SS-CB 3.0.1 Patch 4 d935b5b, Lua 5.4. No Git metadata.
- Actual result **PARTIAL**. Gas Station loaded and three removal requests
  failed. [003-A1 results](003-campaign-launch-results.md). Historical procedure
  below. Use 003-A2 for the next test.
- Preflight verified 15 source and installed script hashes against the .16
  manifest and matched the executable hash. The live log matched the preserved
  002-L copy. The fresh closed-game backup is under
  `.local/backups/pre-poc03-gas-station-campaign-launch-2026-11-27/`.
  All 138 files (764,820 bytes, including 13 `.sav` files) matched the source
  before and after copying. Restoration remains untested.
- Same Lua entrypoint, scripts and settings. Offline checks passed 382 Lua
  mocks and seven Python snapshot tests.

### What this test can observe

The exact campaign and quickplay Gas Station definitions share the cooked
`BP_RobberyStoreMissionObject_C` class and
`Mission.SmallHit.Robbery.Cheap_GasStation` scenario. Their bonus objective
presets differ. Match the current campaign definition in preparation and record
the objective text shown after launch. [002-L descriptor and join](../testing/002-gas-station-descriptor-results.md)

The installed F9 observer watches two GameInstance Blueprint helpers and three
quickplay Blueprint helpers. The earlier private launch delivered all three
quickplay callbacks and neither GameInstance callback. Its deferred launch
window read a null quickplay FPS field and GameInstance `NO_ID`. Use that as the
private-launch comparison. The observer ignores hook arguments. It records
callback delivery and queues guarded reads for up to two windows.
[001-L5 private launch](001-priority-capture-results.md)

If preflight succeeds and all five counters stay zero, record that no watched
helper callback was delivered during this run. The observer covers neither
`IGS_GameInstanceFramework.StartMission` nor `StartMissionInternal`. Callback
counts and loaded gameplay leave the exact call graph, network authority and
remote joining open. Record missing or partial reads with their explicit result.

### Local procedure

1. Let Steam finish syncing and use the same disposable career as 002-L. Stop
   if Steam reports a Cloud conflict. Launch normally to the main menu and
   confirm `BOOT version=0.0.2-poc02.16` and `SCRIPT_OBSERVER_READY` in
   `<WIN64>\UE4SS.log`, where `<WIN64>` is `CrimeBoss\Binaries\Win64` in
   the Steam game directory. The [installation guide](../installation.md)
   identifies the mod folder and activation.
2. Press **Ctrl+Alt+F9** once in the main menu. Wait for
   `SCRIPT_OBSERVER_ARMED targets=5` before continuing. If you cannot check
   the log, report **armed** and stay in the menu for confirmation.
3. Continue Baker's Battle and open **Gas Station Robbery** preparation.
   If unavailable, request detach with **Ctrl+Alt+F9**, exit normally and report
   that the mission was unavailable. If available, select a normal crew. Press
   **Ctrl+Alt+F8** once. Hold preparation at least seven seconds and until
   `BATCH_END`. The expected descriptor is
   `BP_mm_ROB_GasStation_DowntownCenter_MissionID_C`. Stop if the batch
   reports an error or a different definition. If you cannot check the log,
   report **prep** and stay in preparation for confirmation.
4. Start the mission once through the normal campaign UI. When gameplay is
   responsive, note the mission and objective text, including any visible
   bonus objective. From a safe stable state, press **Ctrl+Alt+F9** once for
   detach. Expect five target summaries and `SCRIPT_OBSERVER_DETACH_REQUESTED
   targets=5` with `errors=0`. That log records a removal request.
5. Exit via the game's normal menus at the first safe opportunity. The trace
   ends at initial gameplay. Report which states you reached, any unexpected
   behavior, and the objective text you could see. Preserve `UE4SS.log` before
   relaunch. The agent can collect it locally. If sharing excerpts, include the
   BOOT record, preparation batch, observer and event-window rows and redact
   player identifiers and machine paths.

Stop on a crash, freeze, hitch over one second, probe error, unexpected
progression or missing arm/batch/detach marker after 15 seconds. Preserve the
log and report the last step. Avoid rearming or repeating the mission to fill
missing evidence. Normal gameplay can autosave or change the disposable career.
No script rollback is needed for this run. To deactivate the probe, close the
game and use the [uninstall instructions](../installation.md). Leave the
backup intact and report any recovery need before restoring saves.

### Decision after collection

Compare the preparation descriptor, objective text and the five target
summaries against 002-L and 001-L5. If the campaign delivers a helper, check
whether a deferred window ran and what its guarded roots exposed. Use positive
delivery or an explicit coverage gap to choose any next observation target.
Keep approach A open until evidence establishes whether the campaign world
supports native hosting and remote participation. Then apply the fallback order
in [POC_PLAN.md](../archive/phase0-2026-11-30/POC_PLAN.md#poc-03--multiplayer-mission-launch).

### Offline follow-up candidates

Three headers match the preserved [001-S SDK manifest](001-sdk-results.md).
`UMG_MetaMenu_HeisterSelection.hpp` declares `void StartMission()` on
`UUMG_MetaMenu_HeisterSelection_C`. The .16 preparation reader already
qualifies an instance of that widget class. The declaration gives a narrower
campaign launch observation candidate if 003-A1 leaves a coverage gap.
Its UFunction identity, flags, call delivery and hook contract need review
before registration. `BF_FrameworkBase.hpp` still provides the separate
framework declarations recorded in [001-L1](001-launch-contract.md).

`Engine.hpp` declares `IsStandalone`, `IsServer` and `IsDedicatedServer`
on `UKismetSystemLibrary`, each returning `bool` and taking
`const UObject* WorldContextObject`. Standalone and listen-server modes call
for distinct observations. This is a candidate for a later read-only
comparison of validated campaign and native multiplayer gameplay worlds.
Confirm the installed reflected function flags, invocation contract and
world context before a call. A world mode alone leaves private-session
visibility and remote joining open.
[Epic Kismet API](https://dev.epicgames.com/documentation/unreal-engine/API/Runtime/Engine/Kismet/UKismetSystemLibrary?application_version=5.5),
[Epic UE4.27 client-server model](https://dev.epicgames.com/documentation/unreal-engine/client-server-model?application_version=4.27)

## 003-A2 — Campaign launch metadata

- Ran as `0.0.3-poc03.1`. Both captures observed the same five functions in
  11 and 23 ms with zero errors. [003-A2 results](003-campaign-launch-metadata-results.md)
- Main-menu evidence: `.local/evidence/003-campaign-launch-metadata-menu-2026-11-27-UE4SS.log`,
  25,334 bytes, SHA256
  `5EBBA0AB383731EEE95CED8B0550AEFD27768BC042B3AF32A3B2E626A84BA24A`.
  Two shared reads and the copied bytes matched.
- All 15 source and installed hashes agree. The game, framework, settings and
  activation hashes stayed the same. The verified 139-file backup includes
  13 `.sav` files and is under
  `.local/backups/pre-poc03-campaign-launch-metadata-2026-11-27/`.
- F9 queues one metadata capture. The entrypoint makes zero hook registrations.
  F7 and F8 keep their campaign capture paths. The snapshot exporter accepts both
  revisions and excludes the metadata request from the campaign batch sequence.
- Each capture checks up to five exact UFunction paths, including the campaign
  widget and three Kismet networking helpers. It checks the wrapper, declaring
  owner and lifetime before reading flags. The soft 50 ms budget reports
  truncation and cannot preempt native work.
- Offline verification passed 383 Lua mocks and eight Python tests.

1. Use Steam 25106786, UE4SS-CB d935b5b and a backed-up disposable campaign.
   Let Steam finish syncing and stop on a Cloud conflict. Use the
   [.3.1 installation](../installation.md). Confirm
   `BOOT version=0.0.3-poc03.1` and `LAUNCH_READY` in `<WIN64>\UE4SS.log`.
2. At the main menu press **Ctrl+Alt+F9** once. Stay there until `LAUNCH_END`
   and `LAUNCH_REQUEST BATCH_END`.
3. Continue the campaign. Open Gas Station preparation if available, or choose
   one other ordinary heist. Press **Ctrl+Alt+F9** once in stable preparation
   and wait for both end markers. Note the mission name, then back out of
   preparation without launching the mission.
4. Exit normally. Preserve `<WIN64>\UE4SS.log` before relaunch. Report the
   preparation state and any error or hitch. The agent can collect the log
   locally. Redact identifiers and local paths if sharing excerpts.

Expect `LAUNCH_FUNCTION` or `LAUNCH_MISSING` per queried candidate. The
campaign widget may be absent at the main menu. `OBSERVED` means the
metadata checks passed. Stop on `LAUNCH_ERROR`, `LAUNCH_DISABLED`, a hitch
over one second, unexpected state change or missing end markers within
15 seconds. Preserve the log and avoid retries. Deactivate or roll back
with the game closed. [Installation](../installation.md)

For the later role comparison, the pinned Lua world wrapper exposes no
`GetNetMode` binding in its source. The generic UFunction call path
requires both a function and a valid calling object. It marshals arguments
through reflected properties before `ProcessEvent`. A future diagnostic
must qualify the function library's calling object and a separate live
world context before trying the Kismet calls. Installed behavior remains
unverified.
[Pinned world wrapper](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUWorld.cpp),
[Pinned Lua call path](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUObject.cpp#L64-L103)

The verified `Engine.hpp` dump also declares `UWorld.NetDriver` and
`UNetDriver.ServerConnection` and `ClientConnections`. Candidate property
reads would need runtime field and active-world ownership checks. They could
corroborate a world-mode sample. The checked install and user log directories
provided no separate game log for such a comparison.

## 003-A3 — Active world network evidence

- Installed as `0.0.3-poc03.2` on Steam 25106786 with UE4SS-CB d935b5b.
  All sixteen installed and source hashes matched. The main menu and
  campaign Robbery reported `driver=null_or_invalid`. Private quickplay
  Robbery reported `NetDriverEOS` with no valid server connection.
  [003-A3 results](003-active-world-network-results.md)
- Interim evidence collected 2026-11-28:
  `.local/evidence/003-active-world-network-campaign-2026-11-28-UE4SS.log`,
  24,934 bytes, SHA256
  `C6B47A36A663D4B2F040679E48DC7109178C2CD21D3A71AD48AD81FD6528C6D5`.
  Two shared reads and the copied bytes matched.
- Backup: `.local/backups/pre-poc03-world-network-2026-11-27/`.
  All 140 files (765,244 bytes, including 13 `.sav` files) matched the
  source before and after copying. Restoration remains untested.
- Offline checks passed 393 Lua mocks and eight Python tests. The new cases
  cover owner mismatches, invalid metadata, read failure and budget overruns.

The probe starts from the observed `BP_MultiplayerGameInstance_C`. It verifies
its engine outer and the engine's reflected `GameInstance` pointer, then uses
the existing UE4SS `GetWorld` wrapper. It checks the returned `UWorld` and
its `OwningGameInstance` before reading `NetDriver`. A present driver must
refer back to the same world before the probe reads `ServerConnection`.
The local SDK declares all five pointer fields. Each read requires matching
runtime `ObjectProperty` metadata and a live owner. Object comparisons use
qualified names within the same callback. The probe logs the world and driver
class, plus connection presence. It leaves connection identity out of the log.
The 50 ms soft budget and 64 fields per class limit bound inspection.
[Pinned GetWorld wrapper](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/include/LuaType/LuaUObject.hpp#L465-L469)

1. Close the game before updating. Use the verified installation and backup.
   Let Steam finish syncing and stop on a Cloud conflict. Open the main menu
   and confirm `BOOT version=0.0.3-poc03.2` and `WORLD_NETWORK_READY` in
   `<WIN64>\UE4SS.log`. [Installation and rollback](../installation.md)
2. Press **Ctrl+Alt+F9** once. Stay at the main menu and reply **menu** after
   `WORLD_NETWORK_END`. The agent checks the first result before travel.
3. After a qualified main-menu sample, continue the disposable campaign and
   launch Gas Station if available, or one ordinary heist. At a safe,
   responsive point in gameplay, press **Ctrl+Alt+F9** once. Wait for
   `WORLD_NETWORK_END` and record the mission and state. Finish the heist
   through normal play and record the outcome. Leaving a campaign heist
   requires a terminal outcome and can end the disposable career.
4. In the same game process, create a normal private invite-only quickplay
   lobby. Select Gas Station if available, or one ordinary job. If solo
   launch is available through normal UI, capture once in safe gameplay with
   **Ctrl+Alt+F9**. If solo launch is unavailable, report the reason. Keep the
   lobby observation distinct from gameplay if you take a lobby capture.
5. Exit normally. Preserve `<WIN64>\UE4SS.log` before relaunch and report
   mission names, capture states, issues and any skipped steps. The agent can
   collect the log in place.

Use the disposable campaign and private sessions only. Normal play can
autosave. Stop on unexpected state, crash, hitch above one second,
`WORLD_NETWORK_DISABLED`, `status=ERROR`, or a missing end marker within
15 seconds. Report any missing context, owner mismatch or budget outcome
before continuing the test. Keep the log and avoid retries. A driver or
server connection observation supports comparison of these samples. The
world's exact mode, session visibility and remote joining require further
evidence.

## 003-A4 — Standalone world check

- Installed as `0.0.3-poc03.3`. Main menu returned true in 13 ms and
  private quickplay Robbery returned false in 7 ms, with zero diagnostic
  errors. [003-A4 results](003-standalone-world-results.md). All sixteen
  installed and source hashes match. The 003-A3 campaign end is confirmed.
  The post-A3 backup contains 140 files, including 12 `.sav` files.
- Keep the 003-A3 read-only world and driver evidence. After the world is
  qualified, compare the exact reflected `KismetSystemLibrary:IsStandalone`
  name, owner, wrapper and observed `0x14022401` flags. Use one boolean
  query per F9 request and the same soft 50 ms budget.
- SDK signature: `bool IsStandalone(const UObject* WorldContextObject)`.
  The calling object is a loaded `Default__KismetSystemLibrary` found by
  exact path and class. A missing calling object returns PARTIAL without
  loading or constructing it. The already-qualified game instance supplies
  the separate world context. Arguments and wrappers stay callback-local.
  A missing function, unknown context or changed metadata prevents the call.
- The pinned binding wraps exact lookups and dispatches an unbound UFunction
  with the supplied caller before marshaling the remaining input. The
  installed callable and its boolean return still need a runtime check.
  [Pinned lookup](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/Mod/LuaMod.cpp#L774-L798),
  [Pinned call dispatch](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUObject.cpp#L64-L127),
  [Epic network modes](https://dev.epicgames.com/documentation/en-us/unreal-engine/networking-overview?application_version=4.27)
- Offline verification passed 399 Lua mocks and eight Python tests.

1. Keep Steam 25106786 and UE4SS-CB d935b5b. Launch to the main menu, confirm
   `BOOT version=0.0.3-poc03.3` and `WORLD_NETWORK_READY` in
   `<WIN64>\UE4SS.log`, then press **Ctrl+Alt+F9** once.
2. Stay at the main menu for the agent to verify
   `WORLD_NETWORK_STANDALONE` and `WORLD_NETWORK_END`.
   A `PARTIAL`, `ERROR`, hitch above one second or missing end marker after
   15 seconds ends the test. Preserve the log before relaunch.
3. After a successful menu sample, use one ordinary solo private quickplay
   mission for the gameplay positive control. Capture once with F9 in stable
   gameplay, exit normally and preserve the log. Record the mission and
   outcome. Reuse the 003-A3 campaign driver sample for context.

Leave a fresh campaign gameplay sample until the probe's first live call
is verified and a disposable career is available. A campaign heist requires
finishing or dying to exit, and can end the career. Use rollback if needed.
[Installation](../installation.md)

### Campaign standalone sample

Use the existing .3.3 installation with a fresh, backed-up disposable
Baker’s Battle career when available. Prefer Gas Station to correlate with
002-L. Capture preparation with **Ctrl+Alt+F8** and hold until `BATCH_END`.
In stable gameplay, capture the same mission once with **Ctrl+Alt+F9**.
Record the heist name, opening objective and exact outcome. Finish the heist
through normal play. Preserve `<WIN64>\UE4SS.log` before relaunch. Follow
the stop conditions above. One combined run provides the campaign
definition and direct standalone status. A standalone result leaves any
alternate route for installing a native session unresolved.
[003-A5 results](003-gas-station-standalone-results.md)

## 003-B1 — Native quickplay lobby configuration

- Installed as `0.0.3-poc03.4` on Steam 25106786 / UE4SS-CB d935b5b.
  Pass for native configuration and loaded UFunction metadata. Sixteen
  installed source hashes match. [003-B1 results](003-quickplay-lobby-configuration-results.md)
- The direct campaign approach remains blocked on a verified native
  session-start path. This experiment starts investigation of approach B.
  It observes one built-in lobby, as a prerequisite to any injection.
- Backup: `.local/backups/pre-poc03-quickplay-configuration-2026-11-28/`,
  143 files and 13 `.sav` files. Source before and after and the copied bytes
  matched. Restoration remains untested.
- A single F9 request first reads exact owner, wrapper and flags for
  `SetCurrentJob`, `SetCurrentJobDifficulty`, `SetMissionConfiguration`,
  `SetCurrentMissionUserData` and the SDK-spelled
  `DEBUG_SetCusomMissionData`. All five are declaration candidates.
  The probe then samples the previously qualified quickplay manager and
  the mapped `QPLobbyMissionInfo` structure. A valid selected definition
  gates the scenario difficulty, user difficulty and visibility enum reads.
  Each stage has a 50 ms soft budget. The stages share one key request and
  run in separate queued callbacks. No setters or hooks are used.
- Offline verification: 404 Lua mocks and eight Python tests passed.

1. Let Steam finish syncing. Stop on a Cloud conflict. Launch normally
   and confirm `BOOT version=0.0.3-poc03.4` and `QUICKPLAY_READY` in
   `<WIN64>\UE4SS.log`. [Installation](../installation.md)
2. Open **Missions → Small Jobs → Shops** and create one private lobby
   through the normal UI. Record the displayed job, difficulty and
   visibility. Shops may offer another variant.
3. Press **Ctrl+Alt+F9** once and hold the lobby until
   `QUICKPLAY_REQUEST BATCH_END`. Look for `LAUNCH_END`, `NATIVE_END`,
   `NATIVE_ID source=QPLobbyMissionInfo.MissionID` and
   `NATIVE_LOBBY_CONFIGURATION`. The SDK declares private visibility as
   2. The runtime value remains to be observed.
4. Leave the lobby and exit normally without starting the mission.
   Preserve `<WIN64>\UE4SS.log` before relaunch and report the offered
   job and any error or hitch. One attempt is enough if Shops offers
   another variant. The agent can collect the local log.

Stop on an error, crash, unexpected progression, a hitch above one second
or a missing batch end within 15 seconds. A missing field, budget outcome,
or different definition still provides evidence for this run. The
Gas Station comparison requires the exact prior
[lobby definition](001-gas-station-lobby-results.md). The enum row captures
three fields. Loot selection, bonus objectives and launch behavior remain
open. Function metadata cannot establish a safe invocation contract.
Follow [installation](../installation.md) for rollback.

## 003-B2 — Two-player quickplay control

Use the installed .3.4 host probe with one invited player. Prefer the exact
Gas Station variant if offered. Record whether both players join, load,
complete and return through the built-in flow.
[003-B2 procedure](003-native-two-player-control.md)

The run passed on the exact Gas Station counterpart. Both players won and
returned to Missions without a lobby. Campaign-to-session transport and
campaign-derived completion remain open.
[003-B2 results](003-native-two-player-control-results.md)
