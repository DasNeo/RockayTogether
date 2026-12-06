# Architecture

Updated 2026-12-06. Experiment code, not production architecture.

## Current shape (MVP and after)

Campaign missions run standalone, so every job is played as its stock quickplay
counterpart in an Invite Only lobby and the result is bridged back.

- **Host: `mvp/RockayBridge`** (UE4SS Lua). From a campaign job's preparation or
  a turf war's soldier screen, Ctrl+Alt+H opens the matching quickplay lobby
  (`jobmap.lua` maps campaign to quickplay mission IDs; story and turf-war start
  data are patched at level load). It captures the win from the quickplay
  debrief and, back on the map, applies it through
  `BP_JobManagerComponent.ProcessReturnedFromFpsData` with a success payload,
  crediting the payout separately. In turf wars it also respawns guests and
  clears stuck spawn invulnerability. [DECISION](DECISION.md),
  [007](experiments/007-straight-back-to-campaign.md),
  [010](experiments/010-turf-wars.md) to [013](experiments/013-turf-defence.md)
- **Guest: `mvp/RockayLiveSync`** (UE4SS Lua). Swaps in the host's career and
  reloads every campaign manager in place (Ctrl+Shift+F12), so the guest's
  map mirrors the host's. [009](experiments/009-full-mirror.md)
- **Both: `companion/`** (.NET 10 WPF). The host's companion watches the career
  file and sends it over TCP; each guest's companion backs up the guest's own
  career, hands the host's to RockayLiveSync (or the save slot when the game is
  closed) and restores the guest's afterwards. [014](experiments/014-companion.md),
  [protocol](protocol.md)

## Phase 0 (history)

The feasibility path was a manual handoff between native campaign selection,
private quickplay and Baker’s Battle Continue. The rest of this file records
the Phase 0 diagnostics and decisions.
[Phase 0 milestones](archive/phase0-2026-11-30/POC_PLAN.md#experiment-sequence)

## Existing diagnostics and historical decisions

POC 02 reuses the six-stage diagnostic harness. F8 dispatches campaign state,
owned selection, crew counts, career cache, mission identity and preparation
slots. The mission identity stage validates selection from the same owned job.
On a selected ordinary MoneyMaking mission it emits a complete local
`MISSION_JSON` row with the definition path, generated scalars and loot tag.
The same callback emits a separate `MISSION_TILE_JSON` row after qualifying
the nested location fields. Unselected jobs emit neither row.
F7 dispatches preparation slots first and checks owned selection one
second later. Both shortcuts share one pending batch and failure state. Each
stage schedules its own game-thread callback. The campaign state stage checks two expected shapes
from one candidate root in one scheduled callback. The probe logs qualified
metadata, then emits a versioned day/balance JSON row when both values qualify.
Missing data or a soft limit yields a partial observation. A contract error
ends the batch and disables later requests. The JSON format is local evidence.
It omits stable campaign identity and has no network consumer. The crew stage
reacquires the candidate and reads the length of each qualified array. Each
stage holds wrappers only in its own callback and uses a separate soft budget.
The offline snapshot exporter assembles each .16 batch on its own. It rejects
conflicting selection or job names and requires both mission rows for a
selected full snapshot. It exports F7 crew samples without joining them to an
F8 batch. Consecutive stages sample a window of time.
An offline evidence reader compares verified closed-game account and career
copies. It measures a profile-local campaign attempt counter and corroborates
crew and mission fields. The evidence reader has no game-thread consumer or
resume authority.
The preparation stage follows the exact campaign game state's menu pointer to
its owned heister selection widget. It samples four fixed enum fields on qualified
slot widgets. Cache values may remain present outside preparation.
For populated cache slots, the same callback qualifies the menu-slot actor and
paperdoll in the campaign game state's world. It validates the observed
campaign subclass and declaring base, rejects repeated paperdoll references
and records the backlink as matched or unavailable. A contradictory backlink
suppresses that candidate. The probe reads the candidate generic ID from mapped
`CurrentHeisterData` only after its character enum matches the widget cache.
The diagnostic assigns no authority to those values.
Each preparation metadata scan stops after finding its last required field.
The enumeration and time caps bound searches for absent fields.
The game state uses the Engine Blueprint metaclass. The three widget guards
use the UMG Blueprint metaclass and the exact cooked package paths.
The native descriptor module remains available through the existing F9 observer.
The career cache stage qualifies the campaign world's game instance and its
save manager. It checks one cached career object and emits boolean presence
and equality values. It can compare the career ID to the manager's account
and quickplay caches in the same callback. The .12 revisit experiment held one
private Lua string until comparison, a disqualifying result or process exit.
Revision .13 uses the callback-local stage. All Unreal wrappers and slot
strings stay callback-local.

POC 01 .17 admits one preparation and one StartMission window. Repeated early
helpers reserve rather than consume the launch slot. StartMission promotes a
waiting preparation record; a running preparation record keeps its identity and
gets a separate queued launch record. Launch-first needs only one window; late
signals cannot add reads. Both records retain primitives only. Readers, two-window
cap, shared deadlines, cancellation and hook lifecycle are unchanged.

Historical .16 connects the observed script events to event_capture.lua. Hooks hand
off only source strings. The pure orchestrator coalesces a burst and queues at
most two natural windows; it rejects an inline scheduler before Unreal reads.
Quickplay and GameInstance roots are reacquired inside the queued callback, with
one shared soft 50 ms deadline plus existing reader guards. Only primitive
counters/timestamps/source names/tokens persist; no borrowed argument wrapper.
The observer cancels pending captures before detach/rollback and on errors, while
still attempting all known hook cleanup after a cancellation-handler failure.
Reader errors disable future captures, absence stays partial, and stale work is
inert. No timer, additional hook, game invocation or save mutation. Window COMPLETE
means attempts completed, not verified FPS mapping. See [001-L4](experiments/001-event-capture.md).

Historical .15 replaces the active host_observer with script_observer.lua; the .14
module remains inactive for mock/rollback coverage. F9 arms a fixed five-helper
comparison. Each metadata preflight returns only primitive data; every target
qualifies before any registration. Independent metadata continues after a miss,
within one soft 50 ms arm budget. Registration failure rolls back known handles
in reverse, logging all cleanup failures and explicit unknown partial ownership.
Callbacks ignore arguments/UObjects, cap global call output at eight plus one
limit row, and retain per-target counts capped at nine. Removal occurs outside
callbacks with no rearm and confirmed=false. F8's six stages remain unchanged.
No native launch hooks or game invocations. See [001-L3](experiments/001-script-observer.md).

Historical .14 adds host_observer.lua alongside the unchanged six-stage layout.
Optional CTRL+ALT+F9 first schedules exact HostFromLobby metadata validation and
one script registration; a second request schedules removal outside callbacks.
The callback ignores every argument, counts at most eight logged calls, reports
truncation once and returns nil. It touches no UObject and retains no borrowed
storage. Only primitive state/handles survive. There is no automatic arm/rearm or
native launch hook. Errors/uncertain handles require restart. Removal is reported
as requested, not runtime-confirmed. Missing observer capabilities preserve F8.
See [001-L2](experiments/001-host-observer.md) for serialized script lifecycle
evidence and the distinction between native detachment and reference cleanup.
Argument observation remains blocked. Historical architecture follows.

Historical .13 replaces stage six with launch_contract.lua; menu_descriptor.lua is
inactive legacy/mock coverage. The stage uses four exact function lookups, checks
wrapper/declaring owner/lifetime and reads raw flags. main.lua supplies only hook
API type strings. No registration, parameter iteration or game invocation occurs.
Wrappers remain local; errors throw and disable the batch, while missing data or
soft-budget truncation is PARTIAL. Every summary retains observer=BLOCKED.
Six-stage cap, five 1,000 ms dispatch-only delays and prior five stages stay fixed.
See [001-L1](experiments/001-launch-contract.md) for the offline cleanup concern
and unresolved callback/thread/lifetime contracts. Historical architecture follows.

Historical diagnostic extension (.12): quickplay.lua remains stage five; stage six
now uses menu_descriptor.lua instead of the empty GameInstance route. It follows
known menu GameState.MissionData, logs the descriptor's full class/outer, qualifies
SDK class name plus exact schema, and reads FPS ID/map/transfer map/meta pointer.
No guessed package path or global descriptor fallback. New root/data field caps
are 64/16; metadata stops when required fields are found. Every wrapper remains
callback-local. Six-stage cap, five 1,000 ms dispatch-only delays and soft 50 ms
budgets stay unchanged. Errors throw/disable batch; null/missing/partial outcomes
remain explicit. No game UFunctions or bridge. See [001-N3](experiments/001-menu-mission-descriptor.md).

Decision recorded 2026-11-25: maintainer explicitly selected POC_PLAN ordering.
Keep experimental code under `poc/`, use Lua first, and defer production components.
Alternative production scaffold from the roadmap would spend effort before
establishing whether campaign-to-multiplayer bridging works. Consequence: POC code
has no compatibility promise and may be discarded after the gate.

`main.lua` checks loader capabilities, loads `runtime_access.lua` and registers
CTRL+ALT+F8 once. Its adapter owns all Unreal access. The scanner knows only
schedule/enumerate/read-name/log/CPU-clock operations, injected for offline tests.

```mermaid
flowchart LR
    K[Manual key press] --> Q[One queued game-thread callback]
    Q --> E[Native UObject traversal]
    E --> R[Validity and name reads within budget]
    R --> L[Bounded local UE4SS log]
    E --> S[Summary and truncation status]
```

Lifecycle: BOOT → READY → QUEUED → BEGIN → END → READY. Missing APIs, registration,
scheduling or scan errors disable the probe until process restart. A callback that
never executes leaves the busy guard set; do not enqueue more work or try alternate
threads. Restart and return evidence. No hook teardown API is assumed; hot reload
is disabled and full game restart is required on install, update and removal.
Existing key binding is treated as a conflict, preventing duplicate registration.

Only names/counters survive callbacks; raw objects never survive scan or travel.
The probe touches no game fields, invokes no game UFunction, binds no mission hooks,
creates no network endpoint and performs no file I/O except framework log output.
Function/class classifications are name-prefix heuristics, not type proofs.

Decision: cap reads (30,000), emitted rows (80 per kind) and soft read CPU budget
(200 ms), but disclose native full traversal. Upstream 3.0.1 offers no supported
early-stop callback. Do not implement speculative offsets or unsafe exception-based
escape. Log traversal count and total CPU time to evaluate whether a more targeted
inspection strategy is necessary. No per-frame polling or automatic scan occurs.

Limits are trusted source constants in `main.lua`; changing them requires restart
and recording the new values. Names over 1,024 bytes fail closed. Output omits
property values but still requires privacy review. Campaign/state/network schemas
and architecture remain undecided pending POC evidence.

## Targeted metadata revision

As of 0.0.1-poc01.1, main.lua binds metadata.lua instead of the broad scanner. Reason: two broad scans cost 272/283 ms CPU, saturated output quotas and caused a reported small hiccup. Ten lookups and capped field metadata replace global traversal. The same adapter boundary, queue guard, process-restart lifecycle and immediate borrowed-object handling apply. New metadata APIs are source-reviewed but not yet tested in the fork. No complete signature or game-function invocation is inferred. See experiments/001-targeted-metadata.md for scope and limits.

## Instance-candidate revision

Revision .4 binds instances.lua. Exact class lookup precedes at most one FindFirstOf query per configured class. Returned name/class and default-name hints are logged; no field values or game methods are called. Candidate paths do not establish authoritative instances, ownership, world membership or stable IDs. References are callback-local across travel. Legacy modules remain unbound for reproduction. FindFirstOf was checked in matching upstream source; fork behavior awaits first menu run.

## Resumable target windows

Revision .5 keeps only next target index and cycle number between manual requests. At most three targets per press, unchanged soft 50 ms reported-clock budget, no automatic scheduling between pages. Fresh wrappers per target; cycles are non-atomic timestamped samples and must not be merged across unreported UI/world changes. Per-query timing exposes native lookup cost without increasing game-thread work budget.

## Single-trigger bounded cycle (.6)

At user request, one key starts a fresh complete target cycle. Each completed window returns only counts/flags. A one-shot ExecuteWithDelay callback waits 1,000 ms then enqueues a fresh ExecuteInGameThread callback. It does not access objects. Busy guard spans waits; generation tokens reject stale callbacks. At most nine windows, with no-progress/dispatch/timer/query failures stopping and disabling the run. No recurring polling or automatic second cycle. UI must remain stable; samples remain non-atomic. Source review covers delayed-action processing and game-action queue lifecycle; installed-fork timer behavior awaits menu test.

## Guarded owned-job mode (.7)

Current main.lua loads owned_job.lua instead of the historical instance cycle.
One key queues one callback with a soft 50 ms os.clock budget. Three exact classes,
up to 32 metadata reads and one narrow manager query precede optional CurrentJob
read. Outer type qualifies the candidate without proving active-world authority.
Only counts/names/log output escape the callback. No delayed/recurring work or
UFunctions. Failures disable requests, while missing candidate/null job/budget
results remain explicit. Runtime test is pending; source review and 66 mocks are
not a native-safety claim. See [001-O1](experiments/001-owned-job.md).

## Selection flag extension (.8)

CurrentJob remains populated after cancelling preparation, so its presence cannot
authorize preparation/launch. The optional flag stage validates bIsSelected as
BoolProperty on META_BaseMission, checks job validity again and reads a boolean.
False is a valid observation. Values carry no assumed game-state meaning. Same
callback scope, no retained wrappers, no UFunctions or mutation. Metadata reads
are capped at 32 per class (64 total), within unchanged soft budget. Native
comparison awaits [001-S1](experiments/001-selection-flag.md).

## One-key multi-stage diagnostic batch (.9)

Current entrypoint uses batch.lua for four fixed stages: owned state, crew/launch
metadata, world context, then mission ID. Each scheduled game callback creates
fresh probes/wrappers. Delay callbacks only dispatch the next callback; stage state
contains indices/tokens/timing, never UObjects. Existing modules receive synchronous
scheduler adapters only inside that queued game callback. New ID boundary runs
last to preserve preceding results. Errors disable the batch; explicit absence or
truncation does not suppress independent later stages. BATCH_END COMPLETE means
configured attempts, not complete property coverage. No production modules or
networking introduced. [001-B1](experiments/001-batched-runtime.md) records source
contracts, limits, runtime NOT_RUN status and one-launch sequence.

### .9 observed boundary result

One launch now completed preparation/cancelled-map/private-lobby batches. Guarded
MoneyMaking campaign ID and true/false selection read work in this environment;
ID wrappers do not cross stages. Campaign mission-definition ID must remain distinct
from FPS launch descriptor, operation ID, campaign ID and execution ID. Runtime
symbols for launch resolve but no architecture is selected from that fact. Native
lobby descriptor ownership and mapping are next research tasks. No production bridge.
