# Rockay Together

Resuming in another agent/session? Read [agent handoff](docs/HANDOFF.md) first,
then the three specifications it lists.

**PoC02 passed for read-only campaign data on Steam build 25106786.**
[Acceptance and scope](docs/experiments/POC-02.md#acceptance).

**Current goal** — Play one campaign-selected job with a friend, apply
the host result to the original Baker’s Battle career, then start a second
job together. This feasibility slice uses manual transitions, Invite Only
sessions and stock multiplayer crew.
[PoC milestones](POC_PLAN.md#experiment-sequence)

**Next experiment** — Check whether the real host result survives from
the quickplay debrief to Missions in a solo private win. The maintainer
reports that the same campaign Gas Station job remains available. The
combined two-player handoff and Continue still need paired evidence.
[003-B3 evidence](docs/experiments/003-campaign-quickplay-round-trip.md)

**PoC03 is partial.** A solo Gas Station campaign launch reached gameplay.
Three observer removal requests failed after travel. With hooks disabled,
the metadata follow-up found five targets at the main menu and preparation.
Probe `0.0.3-poc03.2` found an EOS driver in private quickplay Robbery.
Campaign Robbery had no valid driver, and the follow-up confirmed Gas
Station starts standalone from Baker’s Battle. Probe
`0.0.3-poc03.4` captured the exact Gas Station quickplay lobby.
The host and invited player won through the native flow. Campaign-derived
multiplayer remains unverified.
[Launch results](docs/experiments/003-campaign-launch-results.md),
[campaign mode](docs/experiments/003-gas-station-standalone-results.md),
[two-player control](docs/experiments/003-native-two-player-control-results.md)

The earlier `0.0.2-poc02.16` probe sampled the selected mission's tile and
candidate crew IDs from the owned UI. Fifteen scripts match deployed hashes
and 382 Lua mocks pass. [002-K](docs/testing/002-display-crew-mission-tile-results.md)
verified the Strip Mall tile and the repeated slot-2 candidate for Ace.
[002-K2](docs/testing/002-display-crew-slot-move-results.md) confirmed Ace's
display ID across slots. [002-S](docs/testing/002-saved-campaign-results.md)
corroborated the ID and found a profile-local campaign attempt counter.
[002-L](docs/testing/002-gas-station-descriptor-results.md) matched the
live Gas Station parameters to the saved row and exact quickplay counterpart.
[002-J2](docs/testing/002-paperdoll-subclass-results.md)
qualified the paperdoll subclass and found the backlink unavailable.
[002-I](docs/testing/002-mission-descriptor-results.md) verified the selected
Strip Mall mission descriptor and absence after cancellation.
[002-A](docs/testing/002-day-balance-results.md) verified day and balance.
[002-B](docs/testing/002-crew-counts-results.md) verified roster size and
found `HeistersOnJob=0` with two displayed picks. The first preparation sample
stopped at the field cap. [002-C3](docs/testing/002-widget-metaclass-results.md)
verified the menu class and found no active-screen value.
[002-C4](docs/testing/002-owned-selection-results.md) verified the owned slot
cache. [002-D](docs/testing/002-slot-tags-results.md) found blank tags for
both selected slots. [002-E2](docs/testing/002-focused-character-ids-results.md)
verified the slot reset after cancellation. [002-F](docs/testing/002-career-cache-results.md)
verified career cache fields. [002-G](docs/testing/002-id-scope-results.md)
observed different account and quickplay values. [002-H](docs/testing/002-career-revisit-results.md)
found the career ID changed after Continue and ruled it out as a stable campaign key for that path.

**POC 01 baseline:** .17 activation was restored after the save comparison.
Fourteen Lua files match their hashes and
314 offline mock cases pass. One preparation slot and one reserved StartMission
slot correct [.16's missed launch snapshot](docs/experiments/001-event-capture-results.md).
The three quickplay helpers delivered callbacks
in [.15 testing](docs/experiments/001-script-observer-results.md), with gameplay/no
problems confirmed. The probe uses those events to queue fresh guarded manager and
GameInstance reads: two natural windows, coalescing, shared soft 50 ms budget and
cancellation on detach/error. .17 promotes a waiting preparation window when
StartMission arrives, or queues a distinct launch window after a running one.
No borrowed arguments/UObjects are read in hooks
or retained across the queue; startup never registers hooks.
In 001-L5 the reserved window ran and both fields yielded no FPS class. A
separate offline table comparison resolved the known definition IDs and found
an ordinary jewelry candidate. POC 01 runtime access passed. Feasibility remains HOLD.
[001-L5 results](docs/experiments/001-priority-capture-results.md),
[mission table review](docs/experiments/001-mission-table-source-review.md).

**Prior metadata revision:** 0.0.1-poc01.3, wrapper-aware metadata. Revision .2 read 25 class fields without hitch but failed at unsupported function-property iteration. Revision .3 completed its menu capture: all 10 lookups, 25 class fields, 7 explicit function-field skips, zero errors, 4 ms CPU. Signatures and campaign behavior remain unverified.

Feasibility study for persistent Baker's Battle co-op in Crime Boss: Rockay City
(Steam, Windows). Cooperative campaign hosting is **unproven**.

Phase 0 takes precedence over the production roadmap. Current code consists of
disposable, read-only diagnostics. No supported co-op build, campaign
bridge, result integration or persistence behavior has been established.
The game is installed (Steam build 25106786); the maintainer confirmed vanilla
main-menu startup. UE4SS-CB completed one loader-only startup with no reported
errors. The read-only POC is installed as the only enabled mod. Its first
menu startup logged BOOT/READY using Lua 5.4. Later stages verified the
campaign property values listed above. Launch and result authority remain open.

Installation and collection details are in [installation](docs/installation.md).
The exact Gas Station definition IDs were captured in campaign preparation and
a private Shops lobby. The PoC02 read-only data gate now passes for the tested
campaign and stock missions.
[POC 01 acceptance](docs/experiments/POC-01.md), [001-N5 results](docs/experiments/001-gas-station-lobby-results.md),
[POC 02](docs/experiments/POC-02.md).
Use UE4SS-CB 3.0.1 Patch 4 as the initial **candidate**, not a verified compatible
dependency. Do not substitute upstream UE4SS based on its higher version number.

The opt-in probe queues name reads through `ExecuteInGameThread`, caps reads and
output, and disables itself on errors. Native object traversal has no hard time
bound. Revision .9 may read guarded CurrentJob, bIsSelected and MoneyMaking MissionID properties. It does not invoke
game functions, host sessions or write saves. .15 optionally counts five Blueprint
helpers without reading arguments. Vanilla gameplay can still save normally.

- [Specifications and experiment sequence](POC_PLAN.md)
- [Feasibility and next step](docs/feasibility.md)
- [Evidence ledger](docs/discovery.md) and [blockers](docs/blockers.md)
- [Compatibility](docs/compatibility.md)
- [Development and offline checks](docs/development.md)
- [Architecture and decisions](docs/architecture.md)
- [Test matrix](docs/test-matrix.md) and [changelog](CHANGELOG.md)

No public release or license selection has been made. Third-party binaries,
raw dumps, logs and saves must remain local and excluded from any distribution.

Current installed revision: **0.0.1-poc01.17**. CTRL+ALT+F8 queues six
bounded stages with automatic delays, ending at BATCH_END. Legacy modules remain inactive for rollback;
SDK exporter and bundled utilities remain disabled. Source review does not prove
installed-fork property safety. See [evidence ledger](docs/discovery.md).
