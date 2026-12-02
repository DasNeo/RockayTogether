# Rockay Together — Phase 0: Technical Feasibility Study

**Current — 2026-11-30:** Run one playable vertical slice. POCs 01 and 02
passed their scoped gates. [003-B2](docs/experiments/003-native-two-player-control-results.md)
proved a private two-player win on the exact Gas Station quickplay counterpart.
The maintainer reports that the same campaign Gas Station job remains available.
The next experiment is solo result capture before quickplay cleanup. Collect
the missing full round-trip evidence at the next scheduled guest run.
[003-B3 evidence and next experiment](docs/experiments/003-campaign-quickplay-round-trip.md)

**Historical — 2026-11-27:** [POC 01 passed runtime access](docs/experiments/POC-01.md).
[001-N5](docs/experiments/001-gas-station-lobby-results.md) resolved the Gas
Station lobby ID through Shops and completes the pair with the campaign ID
captured in 001-N4. The four changed save paths were also seen with the POC
disabled. [002-A](docs/testing/002-day-balance-results.md) verified repeatable
day and balance reads. [002-B](docs/testing/002-crew-counts-results.md) verified
crew array lengths and found different values for `HeistersOnJob` and the
visible preparation picks. [POC 02](docs/experiments/POC-02.md#acceptance)
passed for the tested read-only data path.
[002-C](docs/testing/002-preparation-slots-results.md) qualified `Meta Menu Base`
and stopped at the metadata cap before reading it.
[002-C2](docs/testing/002-preparation-retest-results.md) reached the widget
class guard. [002-C3](docs/testing/002-widget-metaclass-results.md) verified the
menu class and found no valid active-screen pointer.
[002-C4](docs/testing/002-owned-selection-results.md) verified slot cache reads.
[002-D](docs/testing/002-slot-tags-results.md) read empty character tags for
both filled slots. The candidate character ID probe matches fifteen script
hashes and passed 347 mocks. Both [002-E attempts](docs/testing/002-character-ids-results.md)
recorded empty slots and rejected a busy request. Revision .9 adds a focused
two-stage capture. [002-E2](docs/testing/002-focused-character-ids-results.md)
verified the slot reset after cancellation. The two candidate character data
pointers were absent. [002-F](docs/testing/002-career-cache-results.md) verified a
filled career cache, matching slot and populated ID field. [002-G](docs/testing/002-id-scope-results.md)
found different account and quickplay values. [002-H](docs/testing/002-career-revisit-results.md)
found the career ID changed after Continue in the same process.
[002-I](docs/testing/002-mission-descriptor-results.md) verified one selected
Strip Mall descriptor and the cancellation control.
[002-J](docs/testing/002-paperdoll-crew-results.md) reached the live campaign
paperdoll subclass. [002-J2](docs/testing/002-paperdoll-subclass-results.md)
qualified the inherited fields and found the backlink unavailable. Revision
.16 logs the direct UI candidate and selected mission tile. All 382 mocks
pass. [002-K](docs/testing/002-display-crew-mission-tile-results.md) verified
tile and same-slot display IDs. The offline exporter excludes a mixed batch
from assembled snapshots. [002-K2](docs/testing/002-display-crew-slot-move-results.md)
verified the same Ace ID across slots. [002-S](docs/testing/002-saved-campaign-results.md)
corroborated the crew ID and found a profile-local attempt counter that
distinguishes the two tested campaigns.
[002-L](docs/testing/002-gas-station-descriptor-results.md) joined the live
Gas Station parameters to the exact saved and lobby definitions. PoC03
starts with the native campaign hosting trace.
Overall feasibility HOLD.

**Prior preparation — 2026-11-26 session:** .15 delivered three quickplay helper
callbacks, one each, with zero errors; gameplay/no problems confirmed.
[001-L3 results](docs/experiments/001-script-observer-results.md). .16 now queues
guarded state reads from those events, with no borrowed arguments/UObjects
retained, two natural windows, shared soft 50 ms budget, coalescing and cancellation.
309 mocks / fourteen installed hashes pass. New event-timed reads NOT_RUN;
next [001-L4](docs/experiments/001-event-capture.md). POC 01 PARTIAL / feasibility HOLD.

**Prior preparation — 2026-11-26:** .14 registered HostFromLobby and requested
removal but observed zero calls; maintainer confirms gameplay/no problems.
[001-L2 results](docs/experiments/001-host-observer-results.md). .15 now batches
five declared void Blueprint helpers, with no argument/UObject reads in callbacks
or native launch hook. All-target preflight, rollback and output/soft-budget caps
are implemented. 284 mocks pass; thirteen installed hashes match. New runtime
delivery NOT_RUN; next [001-L3](docs/experiments/001-script-observer.md).
POC 01 PARTIAL / feasibility HOLD; production gate unchanged.

**Prior preparation — 2026-11-26:** .14 adds opt-in count-only observation of
the known void Blueprint HostFromLobby event. No native launch hooks or argument
reads; startup never registers a hook. Matching source review supports serialized
script dispatch/removal separately from the native cleanup concern. 252 mocks
pass; twelve installed hashes match. Next: [001-L2](docs/experiments/001-host-observer.md),
one normal private launch with explicit arm/detach. Hook compatibility NOT_RUN.
POC 01 PARTIAL / feasibility HOLD; production ordering and approval gate unchanged.

**Latest evidence — 2026-11-26:** .13 main-menu capture completes six stages,
zero diagnostic errors. Four declaring owners/raw function flags and hook API
presence observed; launch metadata takes 3 ms. Hooks/arguments remain unexercised.
[001-L1 results](docs/experiments/001-launch-contract-results.md). No new capture
or restart requested; next review callback/thread/cleanup contracts offline.
230 prior mocks remain the baseline. POC 01 PARTIAL / feasibility HOLD.

**Prior preparation — 2026-11-26:** .13 replaces the empty menu descriptor
stage with four exact launch/mapping metadata lookups. It checks declaring
owners, raw function flags and hook API presence; it does not register hooks.
Matching reference-source review identifies cleanup/thread/lifetime contracts
still required before observation. Eleven installed hashes match; 230 mock cases
pass. Native metadata NOT_RUN; next is [001-L1](docs/experiments/001-launch-contract.md),
one menu capture without a mission. POC 01 PARTIAL / feasibility HOLD.
Historical evidence and next-action notes below describe their stated revisions.

**Latest evidence — 2026-11-26:** .12 lobby/confirmed mission-info captures complete,
12 stages/zero diagnostic errors, no problems reported. MissionData root absent
in both, downstream descriptor reads unexercised. [001-N3 results](docs/experiments/001-menu-mission-descriptor-results.md).
197 prior mocks remain the offline baseline. Three sampled cache routes supply
no FPS class; next review normal call-path observation contracts offline before
any observer. No repeat test/getter/hook added. POC 01 PARTIAL / overall HOLD.

**Latest evidence — 2026-11-26:** .11 completed native lobby/gameplay/post-failure
menu inspection, 18 stages, zero diagnostic errors. Maintainer confirms failed
mission with one human. GameInstance ID absent in all three samples; no FPS
descriptor/bridge obtained. [001-N2 results](docs/experiments/001-instance-mission-context-results.md).
Explicit disabled-mod regression and broader ownership/authority remain open;
POC 01 PARTIAL / overall HOLD. Next: independent descriptor-path review offline,
no repeat capture. The earlier chronology below retains historical pending states.

**Historical status — 2026-11-26:** Phase 0 / POC 01 was PARTIAL; production
transition remains unapproved and overall feasibility is HOLD. Steam build 25106786
is unchanged. Loader startup, menu name/class metadata and local SDK declaration
export are demonstrated. Revision .4 found four menu object candidates with zero
errors in 61 ms CPU; budget left five configured queries unattempted. Native private-lobby UI capture observed MultiplayerMenu/BP_GameMode_Menu_C, but
actual session behavior remains unverified. Resumable .5 covered all nine lobby targets without errors. Existing disposable campaign city-map cycle also covered all nine targets.
The .6 single-trigger menu cycle completed nine queries with zero errors.
Solo turf-war lifecycle now has four complete nine-query cycles, zero errors; win/no hitches/unexpected changes reported. This does not establish ordinary-heist, multiplayer or persistence compatibility.
Ordinary-heist preparation/gameplay/terminal-results queries now complete without errors; loss, Baker death and campaign end reported with no other problems. Map return is not applicable; disposable campaign is finished.
The .7 menu probe observed CurrentJob/ObjectProperty and NO_MANAGER, 26 ms, no diagnostic errors; owner/value path remains untested. Fresh closed-game backup verified (109 files / 825,250 bytes / 12 .sav); maintainer confirms all saves disposable. Campaign map/preparation .7 now observed qualified CurrentJob read (null/invalid then META_MoneyMaking), 31/33 ms, no errors/hitches; UI Polizei-Überfall / Geldmacher-Mission. Cancellation retains CurrentJob (32 ms, no errors/hitches); pointer presence cannot identify preparation. The .8 comparison now reads bIsSelected true at preparation and false after cancellation, same CurrentJob name, 41/30 ms, no diagnostic errors. Next: deployed .9 `docs/experiments/001-batched-runtime.md`, one-launch prep/cancel-map/optional solo private-lobby batch. Mapped-struct campaign ID now observed in both preparation/cancelled map; all 12 batch stages complete without diagnostic errors. Private lobby Operation Kälteschlag has no established campaign equivalence. Next offline FPS-ID mapping/native-descriptor investigation before another batched deployment. 99 mocks previously passed; see `docs/experiments/001-batched-runtime-results.md`. Exact ID/authority unverified; see `docs/experiments/001-selection-flag-results.md`. No full heist or automatic restore required; 66 mocks pass. See `docs/experiments/001-owned-job.md` and prior `docs/experiments/001-heist-loss-results.md`.
Save/configuration backup is hash-verified; restoration/Cloud handling untested.
Approved usability change, 2026-11-26: one key press completes each future bounded
diagnostic cycle automatically; retain read-only access and per-window limits.
See `docs/feasibility.md`, `docs/discovery.md` and `docs/experiments/POC-01.md`.

## Purpose and scope

Prove that Crime Boss: Rockay City (Steam, Windows PC) can host a persistent cooperative Baker's Battle campaign before investing in production development. The target is 2–4 players, host-owned progression, a read-only city map for guests and mission voting. The latter two features are deferred until feasibility is demonstrated.

The developer is experienced, has no modding tools installed yet, and has a second tester occasionally. Codex writes experimental code and tests; the developer runs the game locally and supplies logs and dumps. Public release is the eventual goal, not a Phase 0 deliverable.

## Instructions and precedence

- Read `AGENTS.md` and `ROCKAY_TOGETHER_PLAN.md` before starting. This document supersedes their milestone ordering where it conflicts: Phase 0 precedes production implementation.
- Keep experiments small, isolated and disposable under `poc/`. Do not build production UI, voting, networking abstractions or extensive scaffolding before the feasibility gate passes.
- Do not invent game classes, function signatures, offsets, RPCs or supported capabilities. Record evidence and distinguish verified observations, hypotheses and unknowns.
- Verify documentation and dependency compatibility against the installed game build and UE4SS-CB release. Never treat generic Unreal APIs as proof of game-specific behavior.
- Use private sessions and disposable saves only. Back up saves, avoid normal multiplayer progression, and never bypass anti-cheat or platform security. Do not redistribute proprietary game files or raw dumps containing personal data.
- Ask for local testing when required; do not claim that mocked or offline tests prove in-game behavior.

## Setup and baseline

1. Record Steam build ID, game version, executable location, UE4SS-CB version and test environment.
2. Verify installation and Lua API instructions from the [UE4SS-CB distribution](https://modworkshop.net/mod/47749). [Upstream UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) is a reference, not proof of fork compatibility.
3. Establish a clean vanilla baseline: campaign mission, results, save/reload, private multiplayer hosting and joining where possible.
4. Back up campaign/profile saves and isolate test data; account for Steam Cloud synchronization. Confirm restoration before any write experiment.
5. Install the minimum read-only diagnostic mod. Defer the [official ModKit](https://store.epicgames.com/p/crime-boss--modkit) unless an experiment requires it. See [ModKit documentation](https://igstudios.atlassian.net/wiki/spaces/CBMK/overview).

All external links are starting points; verify current instructions and availability. See the scoped runtime, campaign-data and native multiplayer controls above.

## Experiment sequence

| ID | Gameplay capability | State | Testing |
|---|---|---|---|
| 01 | Runtime access | Pass, scoped | Prior evidence |
| 02 | Identify a selected campaign job and exact native counterpart | Pass, scoped | Prior evidence |
| 03 | Play a live campaign selection with a friend in private multiplayer | Partial | Exact stock counterpart verified. Capture campaign handoff at next guest run |
| 04 | Continue the same campaign with the selected job still pending | Partial | Same job reported. Paired captures pending |
| 05 | Apply one actual host result to the matched campaign job through native handlers | Next | Solo capture and commit first |
| 07 | Two players complete a selected job, apply its result and begin the next job | Open | One batched two-player run |
| 06 | Use campaign crew and preserve full roster consequences | Deferred | After the playable slice |

Start each investigation with one blocking question, one target and a pass
condition. Budget up to 60 minutes for the first offline investigation and
one local test per hypothesis. After two attempts with no new actionable
evidence, pivot to the next evidenced native route. Batch compatible steps
in one launch and trial new result handling solo before booking the guest.
After each run record gameplay demonstrated, current blocker and the next
experiment. Keep the safety gates for private sessions, disposable saves,
verified backups and native API verification.

### POC 01 — Runtime access

**Hypothesis:** UE4SS-CB exposes enough relevant runtime objects and reflected functions to investigate campaign and multiplayer flows.

- Load a minimal Lua mod and verify initialization logs.
- Enumerate relevant objects/classes/functions with bounded, read-only scans on the appropriate game thread. Avoid indiscriminate hooks and excessive logging.
- Capture snapshots at main menu, campaign map, mission preparation, campaign mission, results, private multiplayer lobby and multiplayer mission.
- Compare game modes, game instance, session objects, controllers, mission descriptors and object lifetimes. Record actual signatures, ownership and observed call sites where available.

**Pass:** Reliable runtime inspection with evidence of relevant campaign and multiplayer objects and accessible properties/functions. No crash or unexpected save changes during baseline tests.

**Fallback:** Verify loader compatibility, inspect assets/reflection or investigate lawful native integration. Do not fabricate missing APIs.

### POC 02 — Campaign data access

**Hypothesis:** Campaign state can be extracted without mutation.

- Locate day, finances, roster, character IDs, available mission IDs/descriptors, territory ownership, equipment and save identity.
- Export a structured JSON snapshot of the minimum necessary fields; compare it to the in-game UI.
- Track stable IDs versus transient pointers and distinguish generated mission parameters from display labels.

**Pass:** Repeated snapshots accurately identify a standard mission, campaign and crew, and enough parameters to attempt launch. Document missing fields; city-map completeness can be deferred if it does not block the loop.

### POC 03 — Multiplayer mission launch

Use the exact Gas Station definition pair already observed. The host selects
Gas Station in Baker’s Battle, captures the live descriptor and hosts the
verified counterpart through the stock Invite Only flow. A fixed one-job
mapping, manual transitions, reinvites and default multiplayer characters
are allowed. Record observed differences in difficulty, loot and objectives.

**Pass** when two humans complete the native private heist linked by exact
definition to the live campaign selection. The native multiplayer control
covered the heist alone. [003-B3](docs/experiments/003-campaign-quickplay-round-trip.md)
adds the selection and same-process campaign return.

If stock Shops cannot provide a supported heist reliably enough to start a
second job, test one verified native selection path or a single guarded
configuration change in a private lobby. The normal campaign launch runs
standalone on the tested path. Revisit direct hosting if evidence supplies a
private session-start route that preserves campaign context.

### POC 04 — Campaign state preservation

In the same run, leave the disposable career pending, finish the private
heist and use native Continue. Compare the job definition and tile, day,
balance and roster size against the preparation baseline. Use closed-game
copies to corroborate campaign identity when the UI or snapshots leave it
ambiguous.

**Pass** when the same career and pending job return with no unexplained
change. If Continue loses state, use a verified native checkpoint path and
reacquire campaign objects. Confirm backup restoration before any result
write. The 003-B3 bridge leaves campaign result application for POC 05.

### POC 05 — Mission result integration

Test one ordinary success. First qualify a real host quickplay result in the
native transfer path with a solo private run. Start with
`UIGS_MetaTransferHandler` and `UIGS_FPS2MetaAdapter`. Use the normal
campaign preparation and return consumers where possible. The cooked path
places `SetupFPSHeist` inside the campaign launch. The return body
`ProcessReturnedFromFpsData` uses the pending job and transfer mission data
and can save and clear transfer state.
[Cooked call-site evidence](docs/experiments/003-campaign-quickplay-round-trip.md#offline-result-transport-check--2026-11-30)

Allow a manually triggered commit after verifying the active host campaign,
pending job, known build, payload, ownership, thread and safe native entry.
Use one local execution record to tie the host result to the chosen job.
Preserve a restorable pre-mission backup, record the attempted apply and
stop on an uncertain write. Use a fresh attempt for another run. Document
temporary omissions in crew effects. Actual host results and native
economics are required. Stock quickplay profile changes are allowed on
backed-up test profiles, with any extra changes investigated.

**Pass** when one actual success completes the intended campaign job,
credits native campaign earnings once and leaves the map usable. If the
transfer is empty after return, inspect the native producer at the results
boundary and capture before cleanup. If the manual round trip cannot restore
pending-job context, pivot to the smallest verified native preparation and
return path that preserves it. Avoid fabricated rewards and save edits.

### POC 07 — Complete cooperative campaign loop

After one solo result commit works, run the whole sequence with a friend in
one session. Select a supported job in the campaign, play and win together in
an Invite Only lobby, return to the original campaign and apply the actual
host result once. Confirm the first job is resolved and earnings are credited.
Then select the next supported campaign job and get both players into gameplay.
Use manual reinvites and stock crew. Expand the mapping only to cover the next
job if needed.

**Pass** when two humans enter the second campaign-selected job after the
first result updates the original campaign. Restart persistence, failure,
cancellation, interrupted commits and wider mission coverage are follow-up
acceptance tests. Stop on unexpected save or progression changes.

### POC 06 — Crew identity and possession (deferred)

After POC 07, verify campaign crew assignment and roster consequences.
Full fidelity, day advancement, duplicate/interrupted commit recovery,
persistent lobbies, voting, UI and four-player validation remain later work.

## Go/no-go gate

| Status | Meaning |
|---|---|
| NOT_RUN | No runtime evidence yet |
| PARTIAL | Some criteria met; unresolved requirements remain |
| PASS | All stated acceptance criteria met with reproducible evidence |
| BLOCKED | Known blocker or missing environment/tester |
| FAIL | Tested approach demonstrably fails |

**GO for feasibility:** POCs 01–05 and 07 pass. Default multiplayer crew
are sufficient for this gate. Production design and implementation still
require maintainer approval and separate acceptance for crew, recovery
and release readiness.

**HOLD:** Critical criteria unverified, including waiting for a second tester. Continue targeted experiments or offline analysis only.

**NO-GO for current approach:** Critical experiment fails and reasonable alternatives are exhausted. Document evidence, alternatives, remaining unknowns and scope changes. This is not proof that every possible implementation is impossible.

Do not begin production code until the gate is satisfied and the developer approves. Passing this gate reduces major architectural risk; it does not establish compatibility with all missions, four players, DLC or future game versions.

## Repository layout

```text
AGENTS.md
ROCKAY_TOGETHER_PLAN.md
POC_PLAN.md
README.md
poc/
  01_runtime_access/
  02_campaign_data/
  03_mission_injection/
  04_campaign_preservation/
  05_result_injection/
  06_character_possession/
  07_campaign_loop/
docs/
  discovery.md
  feasibility.md
  blockers.md
  experiments/
  decisions/
tools/
tests/
src/                 # deferred production implementation
```

Create directories only as needed; retain existing project files and follow AGENTS.md documentation requirements. Keep logs, local paths, backups, proprietary dumps and personal identifiers out of Git. Commit sanitized evidence and reproduction instructions instead.

## Documentation and handoff

Maintain `docs/feasibility.md` as the live experiment status matrix, `docs/discovery.md` as the verified API/evidence ledger and `docs/blockers.md` as the prioritized risk register. Use `docs/experiments/POC-XX.md` for each experiment, including:

```markdown
# POC-XX — Title
- Status:
- Hypothesis and acceptance criteria:
- Game build / tool versions:
- Preconditions and backup/rollback:
- Implementation / commit:
- Reproduction steps:
- Expected vs observed results:
- Evidence (sanitized log references, timestamps):
- Verified APIs and limitations:
- Offline tests vs actual runtime tests:
- Blockers and alternatives:
- Conclusion / next smallest experiment:
```

For each local testing request, give exact install/run steps, expected output, stop conditions, rollback steps and the files or snippets to return. Never mark a pass based solely on code compiling or mock tests. If results are inconclusive, say so.

## Immediate next task

Check native host result availability at debrief and after returning to
Missions in one solo Invite Only success. Batch the campaign selection and
Continue comparison into the next guest run.
[Evidence and next experiment](docs/experiments/003-campaign-quickplay-round-trip.md)

Approved workflow change, 2026-11-26: maintainer requests batching compatible
read-only checks and UI states to reduce game restarts. Revision .9 implements
one key/four bounded stages; .10 adds one native-descriptor stage to that batch.
Revision .11 adds a sixth GameInstance mission-context stage for native travel
inspection. Per-stage budgets and error isolation are unchanged. This changes
diagnostic workflow only, not POC ordering, production gate or mutation scope.
