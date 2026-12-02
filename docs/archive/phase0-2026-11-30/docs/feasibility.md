# Feasibility status

For a fresh agent/session, start with [HANDOFF.md](HANDOFF.md) and its resume sequence.

**POC 02 passes for the tested read-only data path.**
[002-L](testing/002-gas-station-descriptor-results.md) verified Gas Station's
live and saved parameters and exact lobby counterpart.
[002-K](testing/002-display-crew-mission-tile-results.md)
verified the selected tile. [002-K2](testing/002-display-crew-slot-move-results.md)
verified Ace's ID across slots. [002-S](testing/002-saved-campaign-results.md)
corroborated that ID and established a profile-local campaign counter candidate.
All seven Python tests, 382 Lua mocks and fifteen installed hashes pass.
[002-J2](testing/002-paperdoll-subclass-results.md) qualified the paperdoll
subclass and found the backlink unavailable.
[002-I](testing/002-mission-descriptor-results.md) verified the selected Strip
Mall descriptor and cancellation control.
[002-H](testing/002-career-revisit-results.md) found that the career ID
changed after Continue.
[POC 01 passed runtime access](experiments/POC-01.md) after the
[Gas Station lobby capture](experiments/001-gas-station-lobby-results.md).
Overall feasibility HOLD.

**Current action** — Qualify a real host result at the debrief and after
returning to Missions in one solo private win. The maintainer reports the
same Gas Station job remains available. Collect the rest of the
campaign-to-private-to-Continue evidence during the next guest run.
[003-B3 status](experiments/003-campaign-quickplay-round-trip.md)

**Prior action:** [001-L4](experiments/001-event-capture.md), queued state
sampling at the three observed quickplay callbacks. .16 is installed; 309 mocks /
fourteen hashes pass. .15 delivered three helpers, one each; gameplay/no problems
confirmed. New timing evidence justifies these previously empty field routes,
without reading borrowed arguments in hooks. Event-timed results NOT_RUN; actual
argument/thread/FPS mapping/authority remain unverified. POC 01 PARTIAL / overall HOLD.

**Prior action:** [001-L3](experiments/001-script-observer.md), one normal
private launch with five count-only Blueprint helper candidates. .15 is installed;
284 mocks / thirteen hashes pass. .14 registered/unregistered the script target
but observed zero callbacks; gameplay/no problems confirmed. This does not prove
the function unused or the dispatcher working. No argument reads/native launch
hooks. New metadata/delivery NOT_RUN; POC 01 PARTIAL / feasibility HOLD.

**Prior action:** [001-L2](experiments/001-host-observer.md), one normal
private launch with opt-in count-only Blueprint observation. .14 is installed;
252 mocks and twelve source/install hashes pass. No automatic registration or
argument/UObject reads inside callbacks; no native launch hooks. Runtime hook
compatibility is NOT_RUN. The new experiment uses source-reviewed serialized
script dispatch/removal; actual arguments/thread/FPS mapping remain gated.
POC 01 PARTIAL / feasibility HOLD.

**Prior action:** offline callback/thread/cleanup contract review.
[001-L1 results](experiments/001-launch-contract-results.md) observe four .13
launch owners/raw flags in 3 ms, six stages/zero diagnostic errors. Eleven
installed hashes match; 230 prior mocks pass. Hooks/arguments remain unexercised.
Source cleanup-ID concerns and actual thread/argument contracts remain unresolved;
observer stays BLOCKED. No repeat menu capture or restart requested.
Three prior sampled caches supply no FPS class; do not repeat them. No hook,
getter or game invocation added. Overall HOLD / POC 01 PARTIAL.

Updated 2026-11-27. **HOLD: guarded runtime reads and cooked mission data observed.** Production is not approved.
Phase 0 setup history follows. The game installation is present;
Steam build 25106786 and executable hash are recorded in compatibility.md.
The maintainer confirmed vanilla main-menu startup and a subsequent loader-only
menu run. The loader reached its event loop without reported errors. The POC is
now installed as the only enabled mod; its first startup logged BOOT/READY (Lua 5.4) without reported errors; two partial scans completed with zero errors and 272/283 ms CPU.
Maintainer confirmed unmodded heist and save/reload on current build; detailed outcome/save comparisons not supplied.

| POC | Runtime status | Evidence / next gate |
|---|---|---|
| 01 Runtime access | PASS | Stable campaign, lobby and gameplay reads. Two live Gas Station definition IDs join to the stock descriptor. The disabled control reproduced save writes by path |
| 02 Campaign data | PASS | Structured Strip Mall snapshots, Ace's scoped ID, offline attempt counter and Gas Station live/saved/lobby join. [Scoped acceptance](experiments/POC-02.md#acceptance) |
| 03 Multiplayer launch | PARTIAL | [003-A5](experiments/003-gas-station-standalone-results.md) confirms normal campaign launch is standalone. [003-B2](experiments/003-native-two-player-control-results.md) confirms a native two-human win on the exact counterpart. Campaign-derived launch remains open |
| 04 Campaign preservation | PARTIAL | Same Gas Station job reported. Paired captures pending for the combined round trip |
| 05 Result integration | NOT_RUN | Native handler and cleanup identified offline. Qualify actual host payload and pending job |
| 07 Complete loop | NOT_RUN | Two humans, native result application and entry into a second campaign-selected job |
| 06 Crew identity | DEFERRED | Default multiplayer crew during the feasibility slice |

The feasibility gate is entry into a second campaign-selected mission with
both players after the first result updates the original campaign.
[Scope and later acceptance tests](../POC_PLAN.md#poc-07--complete-cooperative-campaign-loop)

POC 01 passes only with reliable campaign and multiplayer inspection, evidence of
accessible properties/functions, and no diagnostic-attributable crash or unexplained
save changes. The initial probe yields names, **not signatures or property values**;
staged reflection follow-up is required before marking PASS.

POC 02 verified the live and saved Strip Mall and Gas Station descriptors.
The known exact Gas Station lobby definition supplies a PoC03 input.
The native campaign launch trace and authority are open.
Review cost/errors and useful symbol coverage before broader
captures or optional built-in dumps. If names truncate, adjust a targeted window
or inspect selected reflected classes; do not infer absence from missing output.

If a gate fails, record the failing gameplay step and try the next evidenced
native route within the POC timebox. Production work requires separate
maintainer approval after the feasibility gate.

Latest targeted result: revision 0.0.1-poc01.1 failed after the first field; requests disabled and no hitch reported. POC 01 remains PARTIAL. Retry prepared as 0.0.1-poc01.2 after source review; no campaign access or invocation allowed by this evidence. See experiments/001-targeted-metadata-failure.md.
