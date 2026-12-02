# Blockers and risks

Updated 2026-11-30. Overall feasibility HOLD. No technical impossibility established.
Historical failures remain in experiment reports; this register describes current state.

The next blocker is whether a real host result remains available before
quickplay transfer cleanup. The cooked return handler reads the pending
job and transfer state and can save. Qualify the result in a solo private
run. The maintainer reports the same Gas Station job remains available.
Confirm the full native handoff and Continue during the next guest run.
[003-B3 procedure and offline evidence](experiments/003-campaign-quickplay-round-trip.md)

B04/B12 update: [003-A1](experiments/003-campaign-launch-results.md) reached
normal Gas Station gameplay with zero callbacks. Three quickplay removal
requests failed after travel. [003-A2](experiments/003-campaign-launch-metadata-results.md)
qualified the loaded metadata. [003-A3](experiments/003-active-world-network-results.md)
found the EOS driver only in private quickplay.
[003-A5](experiments/003-gas-station-standalone-results.md) measured standalone
true in normal campaign Gas Station. Direct hosting awaits a verified
session-start path that preserves the campaign context. Hook cleanup and
campaign-derived remote joining remain open.

B04 approach B: [003-B1](experiments/003-quickplay-lobby-configuration-results.md)
qualified the private lobby fields and five quickplay function flags. The
cooked Blueprint exports supply parameter order and direction.
[003-B2](experiments/003-native-two-player-control-results.md) verified the
exact Gas Station lobby with two humans and a win. Call order, mutation
scope and any post-mission session reuse remain open.

B06 update: the maintainer confirmed 003-A3 ended the disposable career.
Its current path was absent and the previous archive marked pending end.
Campaign heist captures require budgeting for completion or death.
Verified pre- and post-run copies are preserved.
[Save lifecycle evidence](experiments/003-active-world-network-results.md#save-lifecycle)

B12 .17: the reserved StartMission window ran in 15 ms. The quickplay FPS field
was null and GameInstance returned NO_ID, as in the 40 ms preparation window.
Five removal requests returned with zero errors. The timing result is specific
to these sampled roots. [001-L5 results](experiments/001-priority-capture-results.md).

B04 offline: stock mission rows map both known definition IDs to different
FPS classes. A separate jewelry pair shares the class, scenario, backdrop,
lighting and supported loot, with mode-specific objective presets. [001-N4](experiments/001-stock-pair-confirmation-results.md)
observed the jewelry lobby ID and exact campaign Gas Station ID. The matching
quickplay definition was observed through Shops in [001-N5](experiments/001-gas-station-lobby-results.md).
[Cooked source evidence](experiments/001-mission-table-source-review.md).

B12 .15 progress: three quickplay helper callbacks now deliver once each, while
both GameInstance counters remain zero. Five removal requests return without
errors; gameplay/no problems confirmed. This demonstrates those specific script
deliveries, not actual calling-thread, argument identity or full-fork hook safety.
[001-L3 results](experiments/001-script-observer-results.md). .16 samples state
on the existing queued path using primitive signals and fresh roots, bounded to
two natural windows/shared soft deadlines. 309 mocks/fourteen hashes pass; new
event-timed reads NOT_RUN. Next [001-L4](experiments/001-event-capture.md). Mapping
and authoritative campaign selection remain open; no direct argument/native hook.

B12 .14 result: framework registered the exact script target (1,1) and processed
removal ID 1, but no callbacks appeared during maintainer-confirmed gameplay; no
problems reported. Dispatcher resolution/enabling is logged, not delivery proof.
Argument access remains gated. [001-L2 results](experiments/001-host-observer-results.md).
.15 batches five declared local launch helpers, all-target preflight and known
handle rollback, no native/argument observation. 284 mocks/thirteen hashes pass;
next [001-L3](experiments/001-script-observer.md), runtime NOT_RUN. A second zero
result needs dispatch-control or call-path evidence before further expansion.

B12 refinement: native detachment uses mapped IDs correctly; the separate Lua
reference cleanup comparison can retain references. That mismatch alone is not
proof of failed native detachment. Matching source provides a separate serialized
script dispatch/removal path. .14 prepares an opt-in, count-only HostFromLobby
observer there, with no argument/UObject reads in callbacks or native launch
hook. 252 mocks / twelve installed hashes pass; runtime NOT_RUN. Next [001-L2](experiments/001-host-observer.md).
Argument capture, actual call thread, FPS mapping and installed hook compatibility
remain open. Prior source concerns below retain their historical scope.

B12 — Launch observation contract remains unresolved. Matching d935b5b reference
source selects hook paths using flags/function pointer, promises a thread marker
without proving target call threads, and compares native cleanup IDs against
generic IDs. Safe cleanup/in-callback removal and borrowed argument handling need
evidence before an observer. These are reference-source concerns, not observed
CB failures. .13 adds read-only declaring-owner/raw-flag/API-presence inspection;
230 prior mocks pass and eleven installed hashes match. [001-L1 results](experiments/001-launch-contract-results.md)
now observe four owners/raw flags in 3 ms, six stages/zero diagnostic errors.
Hooks/arguments/cleanup remain unexercised; B12/B04 stay open. Continue offline
contract review; no repeat capture, hook/getter or mission replay.

.12 follow-up: [001-N3 results](experiments/001-menu-mission-descriptor-results.md)
observe MissionData/ObjectProperty but no valid owned object in lobby or confirmed
mission-info panel. 12 stages/zero diagnostic errors, no problems reported.
Descriptor class/package/schema/values remain NOT_EXERCISED; 197 prior mocks only.
Three sampled cache routes supply no FPS class. Next review normal launch-call
observation contracts offline; no further cache retry justified without new usage
evidence. No hooks/getters added, no native C++ integration approved. Mapping/
authority and disabled-mod regression remain open. Unsafe local-struct inherited
iterator attempts remain prohibited.

.11 follow-up: [001-N2 results](experiments/001-instance-mission-context-results.md)
observe native gameplay and failed-mission menu return with one human, 18 stages,
zero diagnostic errors. GameInstance.CurrentMission ID absent throughout, so its
family remains unknown and this sampled route supplies no descriptor. Return
LastPlayedMission is populated while CurrentMission/lobby ID clear. Menu MissionData
and GameStateData remain alternative declaration leads, not verified mapping paths.
No getter contract/call graph established; 157 prior mocks remain the offline baseline.

Current B04/B11 follow-up: .10 now observes guarded native descriptor reads under
quickplay **GameState**. Lobby MissionID is WinterOps-Boat; CurrentMission is a
StoryMission under QuickMissionsDatabase. FPSMission ID/LastPlayedMission are null
at prelaunch; no FPS descriptor or campaign/native equivalence established.
SDK headers expose types/signatures but no mapping call graph; GetFPSMissionInfoBP
invocation remains deferred. [001-N1 results](experiments/001-native-descriptor-results.md):
ten stages, zero diagnostic errors; 130 prior mocks remain the offline baseline.
Next review startup/gameplay descriptor ownership offline. B04 critical; overall HOLD.

| ID | Priority / current state | Evidence | Next resolution / alternative |
|---|---|---|---|
| B01 | Installation/menu setup resolved | Steam 25106786; vanilla/loader/POC startup observed | Continue runtime state comparisons |
| B02 | Partially resolved runtime access | Menu names, class fields, exact lookups and SDK declarations observed; .4 first-instance queries work for first four targets | Lobby/city-map/turf-war and terminal ordinary-heist queries complete; verify selected ownership/lifetime and multiplayer mission access |
| B03 | Known broad traversal limit | ForEachUObject ignores stop result; original scans cost 272/283 ms CPU and hiccup | Prefer targeted queries; no recurring global scans |
| B04 | Critical unknown campaign bridge | Both Gas Station definitions observed and resolved to shared stock class and scenario. Live campaign values match the saved row. [002-L](testing/002-gas-station-descriptor-results.md) | Trace native campaign hosting and launch authority in PoC03 before evaluating the fallback approaches |
| B05 | Critical unknown result authority | ProgressionManager declaration is not proof of campaign handler; profile contamination risk | Trace vanilla handlers later; never fabricate rewards or invoke from names alone |
| B06 | Backup copy verified, semantic save comparison open | N4 and [001-R1](experiments/001-disabled-save-control-results.md) found writes to the same six `.sav` paths with the POC enabled and disabled | Establish Cloud and restoration behavior before experimental writes |
| B07 | Later tester constraint | Second player occasional | Batch POCs 03/06/07 after solo investigation; bots do not pass two-human gates |
| B08 | False-continuation issue resolved for class reads | Nil continuation reproduced 25 fields across .2/.3; original .1 failure preserved | Keep nil continuation and regression model; no general native-safety claim |
| B09 | Lua function iterator limitation; declaration fallback demonstrated | UFunction wrapper lacks UStruct iterator; .3 skips fields; local SDK supplies typed declarations | No invented cast/method/offset; validate owners, direction/thread/lifetime before calls |
| B10 | .4 query budget limits coverage | Menu queried 4/9, lobby 2/9; both zero errors, 61/57 ms reported clock durations | Resolved for lobby: .5 covered indices 1–9 in four bounded captures, zero errors; no budget increase |
| B13 | Campaign identity is scoped and resume authority is open | The cached career ID changed on Continue. The saved attempt count stayed stable across eight copies and differed between known runs in this profile. [002-S](testing/002-saved-campaign-results.md) | Confirm account/career pairing, reset behavior and any future resume binding before persistence work |

B11 — Campaign ownership remains unknown. Lobby query META_BaseMission returned
META_StoryMission under QuickMissionsDatabase, while job/crew managers are quickplay
components. Global first-instance lookup is not selected campaign data. Compare
existing disposable campaign city map before field extraction. Full game-instance
name strings repeat after confirmed process restart; do not use as persistent IDs.

B11 update: disposable city-map context differs in game mode/job manager, but the
first mission is META_Ambush under META_MissionsDatabase. Quick-class crew component
also occurs in MetaMenu state. Context must be established through selection/owners,
not class names or global first-instance lookup alone.

Single-trigger .6 timer/menu test passed (nine queries, three windows, zero errors,
2.16 seconds reported elapsed); timer availability is no longer an unresolved menu
blocker. Native thread identity and mission-state scheduling remain uninstrumented.
Maintainer confirms current-build vanilla heist/save-reload baseline; no detailed
UI/economic comparison supplied. Ordinary-heist terminal captures now collected;
next review owned job selection offline before adding a targeted property probe.

Turf-war update 2026-11-26: four complete .6 cycles across preparation, gameplay,
results and map return, zero errors; win/no hitches/unexpected changes reported.
B11 remains open: first crew changes owner/class, and database-owned mission
changes from StoryMission to TurfWar. Gameplay first-query absence does not prove
state loss. Ordinary-heist diagnostics remain next; see
[001-T1](experiments/001-turfwar-lifecycle-results.md). No bridge or persistence gate passed.

B11 update after ordinary heist: preparation still returns database-owned META_TurfWar;
this is direct evidence of selected-mission mismatch. Three cycles complete without
errors; loss/Baker death/campaign end reported, no other problems. No map return
applies. Existing disposable campaign is finished. Review owner-qualified CurrentJob
access offline; do not restore or replay simply to fill a return row. Future campaign
probes require new confirmed disposable data and a fresh backup. See
[001-M1 results](experiments/001-heist-loss-results.md).

B11 .7 preparation: matching source confirms GetOuter/IsA/GetPropertyValue; SDK
CurrentJob pointer lead isolated in guarded read-only probe. Five-file deployment
verified, 66 mocks pass. Native property/outer behavior remains unverified. Next
menu-only [001-O1](experiments/001-owned-job.md); no new campaign required yet.

B11 menu follow-up: .7 reflects CurrentJob/ObjectProperty and returns NO_MANAGER
in 26 ms without diagnostic errors. No valid first candidate means instance
owner/IsA/value code did not execute. Next refresh backup with game closed and
identify fresh disposable campaign data for map/preparation capture, not another
full heist. See [results](experiments/001-owned-job-menu-results.md).

B11 next test ready: menu no-problem confirmation received; game closed and fresh
save copy verified (109 files / 825,250 bytes / 12 .sav). Maintainer confirms all
saves disposable. [001-O2](experiments/001-owned-job-campaign.md) uses unchanged .7
for city-map/preparation only. No restoration or full mission required.

B11 progress: .7 campaign capture demonstrated manager/outer guards and CurrentJob
read, null/invalid at requested map then META_MoneyMaking at preparation. UI title
Polizei-Überfall / Geldmacher-Mission; no errors/hitches. This resolves basic owned
pointer access, not selected ID/authority. Next [001-O3](experiments/001-owned-job-cancel.md)
normal cancellation; then verify selection/ID metadata without assumed getters.

B11 negative finding: CurrentJob is still populated after normal cancelled-map
return; this is not a reliable preparation-state indicator. No errors/hitches.
Next .8 [001-S1](experiments/001-selection-flag.md) compares guarded bIsSelected,
without assuming meaning from its name. Five-file deployment verified; 72 mocks
pass, native flag read pending. Mission ID/authority remains unresolved.

B11 selection evidence: .8 reads true at preparation and false at cancelled map,
with same CurrentJob name; 41/30 ms, no diagnostic errors. Pointer retention is
not preparation authority. The flag helps distinguish this observed sequence,
without proving launch permission or exact mission ID. Next offline nested
MissionID struct/access review; no repeated capture/full heist requested. See
[001-S1 results](experiments/001-selection-flag-results.md).

B11 batch preparation: source-reviewed mapped-struct indexing gives an ID lead;
SDK locates META_MissionID in PaybackDefinitions. Native identity still untested,
including inherited field lookup and returned ancestry. .9 batches owned state,
crew/launch metadata, world context and ID attempt in one key/launch to reduce
restarts. 99 mocks pass, seven installed hashes match; next
[001-B1](experiments/001-batched-runtime.md). No hosting API invocation.

B11 partial resolution: guarded campaign MissionID extraction and selection pattern
now observed in .9 batch. Remaining: exact current-world/selection authority and
full descriptor/roster. Private lobby has no valid first campaign manager result;
not proof of campaign destruction or restoration. B04 remains critical: campaign
ID is not FPSMissionID, and StartMission/HostFromLobby existence is not safe hosting
behavior. Native operation Operation Kälteschlag has no verified equivalence to
campaign Polizei-Überfall. Next investigate mapping and native descriptor together;
see [001-B1 results](experiments/001-batched-runtime-results.md).
