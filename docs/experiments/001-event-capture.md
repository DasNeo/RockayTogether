# Test 001-L4 — Queued state capture at observed quickplay launch events

- Date / revision: 2026-11-26; 0.0.1-poc01.16; no Git metadata.
- Actual result: **Pass for two deferred read windows/removal requests; FPS ID absent.**
  Windows finish in 38/22 ms, no errors; both return null FPS field/NO_ID. The
  later StartMission signal hits the two-window cap and is not sampled.
  [Results](001-event-capture-results.md). 309 prior mocks are the .16 baseline.
- Environment: Steam 25106786 / UE4SS-CB Patch 4 d935b5b / Lua 5.4 candidate.
- Deployment: completed with game closed; fourteen source/install hashes match
  `.local/deployments/poc01-event-capture-installed.json`. Prior .15 Scripts,
  mods.txt and preserved 001-L3 log are retained under
  `.local/deployments/poc01-before-event-capture/`. EXE/framework/activation/
  settings unchanged; agent did not launch the game.
- Backup: pre-event-capture-2026-11-26; 117 files / 745,082 bytes / 13 .sav;
  source-before/source-after/destination hashes match. Restoration untested.
- Hypothesis: guarded quickplay/GameInstance fields may expose transient mission
  state near these observed callbacks, even though manual snapshots were empty.
- Acceptance: observe signals, queued window/source correlation, guarded reader
  results or explicit absence/partial/error, then detach/cancellation. A completed
  window is not proof of FPS mapping, selected-mission authority or campaign co-op.

## Safety boundary and source contract

Only the three quickplay helpers observed in 001-L3 may signal a capture:
LogStartQuickplayMission, LogStartFPSMission and StartMission. The existing five
script counters remain unchanged; the two GameInstance candidates are not new
snapshot triggers. The hook callback ignores every borrowed argument/UObject and
hands off only the source path string. No raw wrapper, address or object identity
is carried through the queue.

Matching [ExecuteInGameThread source at d935b5b](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/Mod/LuaMod.cpp#L2795)
enqueues a Lua action; it does not immediately execute the supplied function.
The new orchestrator rejects an accidentally synchronous adapter before any
Unreal read. Actual OS-thread identity of the original helper callback remains
unknown and is not used to authorize Unreal reads there. The scheduled reader
path reuses the queue and ownership/lifetime guards exercised by prior probes.

This is an event-triggered state sample, not a copy of the event's arguments or
an exact snapshot of its call frame. Queue delay and travel may mean a manager
is gone, fields already cleared, or a global first candidate is unrelated.
The source event alone cannot establish selected-state authority.

## Implementation and bounded work

event_capture.lua owns pure queue state: signal, coalescing, cap and cancellation.
main.lua wires script_observer.on_event to signal and on_close to cancel. The
observer invalidates pending captures before removal/rollback and on terminal
errors; a failed cancellation handler never suppresses known hook cleanup.
No additional hooks, getters, timers, game functions or save writes are added.

At most two naturally triggered windows may run per process. A burst coalesces
while a window is pending/running, retaining at most the three source strings.
Each window directly runs quickplay.capture then mission_context.capture under
one shared soft 50 ms deadline. Both readers honor the absolute deadline in
addition to their original per-reader cap; a used budget skips later work.
Unreal roots are reacquired inside each queued window, used locally and released.
No window reschedules itself merely to fill missing coverage.

Native operations cannot be preempted. A final overrun is reported PARTIAL;
cancellation invalidates pending callbacks and later stages, but cannot interrupt
an already executing native read. A window's COMPLETE status means configured
reader attempts completed, not that an FPS descriptor or campaign mapping exists.
Reader absence/partial outcomes remain explicit; exceptions or logged errors stop
later readers and disable future windows. The script hooks still require manual
detach or process exit. No automatic rearm or replay follows a failure.

QUEUED records the accepted primitive signal while waiting for the game callback.
BEGIN/END include window number, source count, queue delay and elapsed time.
SOURCE rows identify the primitive triggers correlated with each window.
Individual reader logs retain actual owner/class, ID/null, budget or error details.
Detach logs CANCELLED and invalidates stale queued callbacks; a callback that
already started gets a CANCELLED end marker before later stages are skipped.
Timing is an os.clock delta, not a claim about CPU utilization.

The two readers are the existing guarded quickplay FPS/lobby descriptor and the
GameInstance generated mission-ID reader. The previously empty menu descriptor
route is not retried. Shared deadlines are optional, so existing F8 diagnostics
retain their original local budgets and six-stage ordering.

## Local test — one launch for the new instrumentation

1. Close the game, let Steam synchronize, and retain .15 Scripts/001-L3 log plus
   a fresh stable hash-verified save/profile backup. Use disposable data only;
   restoration remains untested. Install all fourteen .16 Lua files with main.lua
   last, POC-only activation/settings and hot reload unchanged.
2. Launch to main menu. Confirm BOOT .16 and SCRIPT_OBSERVER_READY. Press
   **CTRL+ALT+F9 once**, then tell the agent **"armed"** and stay in menu. The
   agent verifies five metadata/registration guards and ARMED targets=5 first.
   There should be no capture before an admitted helper actually fires.
3. After preflight confirmation, use normal UI to create a solo private lobby
   and start one ordinary native multiplayer mission. F8 is unnecessary; there
   are no manual timing presses during launch. Do not invoke game commands or
   attempt campaign hosting.
4. Once gameplay/UI is responsive, allow the queued capture to finish. Say
   **"loaded"** while the game remains open if you want the agent to confirm
   EVENT_CAPTURE_END before detaching. Otherwise wait at least six seconds,
   then press **CTRL+ALT+F9 once** to request removal/cancel pending work.
   If the removal races a pending snapshot, CANCELLED is valid evidence; do not
   rearm or replay merely to fill it.
5. Leave/finish through normal game UI, exit normally, and say **"done"** with
   gameplay/problem confirmation. The agent reads local `<WIN64>/UE4SS.log` and
   continues. Closing after the final capture/removal is expected and preserves
   the on-disk log until the next launch overwrites it.

Stop on a crash, hang, ERROR/DISABLED marker, missing ARMED marker, or unexpected
behavior. Preserve evidence, exit normally if possible, and restart instead of
guessing handles or hot reloading. Partial/absent fields are observations, not a
reason to broaden searches or force mission repeats. Ordinary UI gameplay can
still save normally; the probe does not mutate saves or invoke game handlers.

Rollback with game closed: restore .15 Scripts with main.lua last, then remove
only event_capture.lua. Alternatively disable RockayTogetherPOC01 in mods.txt.
Neither operation restores saves automatically.

## Offline validation

`python tools/test_poc01.py` passes 309 cases: prior 284, two shared-deadline
reader cases, five observer handoff/cancellation cases and 18 event-capture
cases. Coverage includes no reads on the hook/signal path, inline dispatch
rejection, coalescing, two-window cap, shared/final budgets, stale callbacks,
cancel before/during dispatch, reader failures/absence, wrapper collection,
primitive-only handoff and cancellation before removal/rollback. Entrypoint
coverage checks wiring and unchanged F8 ordering. No new dependency is added.

Native event-timed reads remain NOT_RUN. Even valid FPS identifiers would be
descriptor leads, not permission to invoke native launch/result/save handlers.
POC 01 PARTIAL / overall feasibility HOLD.
