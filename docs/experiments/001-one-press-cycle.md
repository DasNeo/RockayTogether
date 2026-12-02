# Test 001-A — Single-trigger bounded instance cycle

- Date / source revision: 2026-11-26; 0.0.1-poc01.6.
- Status: **PASS for controlled menu cycle**; [native results](001-one-press-menu-results.md). One press completed nine queries in three automatic windows, zero errors. All 49 mock tests pass. Native mission-state behavior still untested.
- User requirement: one key press per capture state instead of five manual presses.
- Scope: same nine name-only queries, same three-target window and 50 ms soft budget.
  One trigger schedules further bounded windows automatically, then stops.
- Environment: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Safety/lifetime: no game fields/UFunctions or save operations; fresh wrappers per
  window. Delay callbacks only enqueue game-thread work. Only counters/booleans
  persist; weak-reference mock confirms synthetic objects are collectable between windows.
- Offline vs runtime: mocks cover control flow and thread boundary, not native
  ExecuteWithDelay compatibility. Prior .5 query behavior is runtime-demonstrated.

## Behavior

CTRL+ALT+F8 starts one fresh cycle at target one. Busy guard stays set while waiting
between windows, so repeated presses cannot start overlapping cycles. After each
successful incomplete window, a one-shot 1,000 ms delay enqueues the next game-thread
callback. It never searches Unreal objects on the delay thread. No sleep, per-frame
polling or recurring background scan. At most nine windows; no-progress, window-limit,
query, delay or dispatch failures stop and disable the cycle. A new explicit request
is required after successful completion; no automatic second cycle.

Generation tokens reject stale dispatch/delay callbacks. Every native lookup remains
subject to its own unbounded duration; this revision does not raise the work budget
or establish a hard deadline. Keep the UI/world unchanged until final summary.
The resulting cycle is still a series of samples, not one atomic campaign snapshot.

INSTANCE_CYCLE_BEGIN identifies one requested cycle. Existing window records stay.
INSTANCE_CYCLE_END summarizes windows, targets checked, found/absent/missing/default
hints/errors and reported timing. COMPLETE means configured query coverage completed,
not that POC passed, instances are authoritative, or a co-op bridge is feasible.

## Source and scheduling decision

Matching upstream [LuaMod.cpp at d935b5b](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/Mod/LuaMod.cpp)
defines ExecuteWithDelay(integer milliseconds, callback) as a delayed async action.
Its processing code releases the pending-action lock before calling the callback.
ExecuteInGameThread queues actions consumed in the ProcessEvent hook. We use a
delayed callback to re-enter that queue after each window rather than directly
grow the action queue from inside its own processing callback. Main.lua checks both
APIs exist; installed-fork timer behavior still needs this controlled runtime test.

Hot reload remains off; full process restart for updates. Framework timer callbacks
cannot be cancelled through an invented API. Bounded, token-checked callback chain
stops itself; full game exit ends the runtime. No native hooks introduced by POC.

## Exact smoke test — menu only

1. After closed-game deployment, launch normally and stay at main menu. Existing
   city-map evidence is complete; no need to reload campaign for this scheduling test.
2. BOOT must identify 0.0.1-poc01.6. Press CTRL+ALT+F8 **once**.
3. Keep menu unchanged and wait 15 seconds. Report done and any hitch/errors.
   Agent reads log and checks exactly one INSTANCE_CYCLE_END and no second auto-cycle.
   Fifteen seconds is a practical wait, not a guaranteed native completion deadline.
4. Missing final cycle summary, DISABLED/error, crash/freeze or hitch above one second
   is a stop condition. Do not press again to resume; preserve evidence and report it.
5. Future state captures use the same single press, including campaign/lobby/mission
   diagnostics. Wait for completion before navigation or another explicit capture.

Rollback: game closed, restore prior main.lua/instances.lua from deployment backup
or disable POC. Other modules/settings unchanged. No save restoration requested.

## Offline checks

49 cases: prior 38 plus 11 automatic-cycle scenarios. Coverage includes one-trigger
completion, busy through delay, delayed callback doing no object access, errors in
capture/timer/initial/repeated dispatch, window/no-progress stops, partial aggregation,
stale callbacks and no module-held object references. Missing timer API disables
startup. Native threading/ownership/scheduling safety is not inferred from mocks.
