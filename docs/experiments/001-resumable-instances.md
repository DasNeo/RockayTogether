# Test 001-I3 — Resumable name-only target coverage

- Date / revision: 2026-11-26; 0.0.1-poc01.5; Steam 25106786;
  UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Status: Deployed; **PASS for full configured lobby target cycle**, not POC acceptance. All nine indices covered once with zero errors; [results](001-resumable-lobby-results.md). 38 mock cases passed.
- Hypothesis: bounded manual target windows can cover later game-specific classes
  without raising the prior 50 ms soft clock budget or retaining live objects.
- Rationale: .4 menu queried 4/9; lobby queried 2/9. Repeatedly starting from target
  one prevents later managers/mission objects from being investigated.
- Implementation: same nine targets/adapters and validity checks. Each press checks
  at most three targets and stops earlier at budget; next press resumes at the next
  completed target. End of target list resets index to one and advances cycle number.
- Safety: only numeric cursor/cycle/counters persist. No UObject references, property
  values, game UFunctions, networking or save operations. No polling/timed auto-capture.
- Actual result: complete lobby cycle in four captures; fifth press started cycle 2. Mock coverage includes window completion/rollover, CPU
  truncation/resumption and missing-class advancement. These do not prove fork safety.

## Log contract

INSTANCE_BEGIN adds cycle, first_index, max_targets and timing=lua_os_clock.
INSTANCE_QUERY reports each completed target index/query and its reported duration.
INSTANCE_END adds cycle, complete_cycle, next_index and reason (none/cpu_budget/
target_window). Existing cpu_ms fields are historical labels; see timing qualification
in [001-I2](001-instance-lobby-results.md). No new timing API or native offsets used.

PARTIAL may mean one target window only. complete_cycle=true means the configured
target list has been traversed across presses, not that all targets exist, that all
results came from one instant, or that POC passed. Missing class/default hints/errors
remain explicit. An absent first candidate still does not prove all instances absent.

## Exact first run

1. After closed-game deployment, launch normally and recreate the same native private
   invite/friends-only lobby through ordinary UI. Stay in lobby; do not start a mission.
2. BOOT must show 0.0.1-poc01.5 mode=instances. CTRL+ALT+F8 is unchanged.
3. Press once, wait ten seconds, then repeat four more times with ten-second waits.
   Keep lobby/UI state unchanged for this batch. No held/repeated key while queued.
4. Remain in lobby and report completion plus any hitch/errors. Agent checks cursor,
   cycle and missing/absent findings before requesting additional presses or state changes.
   Five presses may or may not finish a cycle; do not infer unseen results.
5. Stop on missing END, DISABLED/error, crash/freeze or hitch above one second. No
   extra presses after failure. Keep raw local log for inspection.

All queries use fresh wrappers per press. A cycle is a series of timestamped samples,
not an atomic campaign snapshot. If UI/world changes mid-cycle, report it; do not merge
those pages into a claimed same-state snapshot. Finishing a cycle does not establish
UObject survival across travel. No campaign navigation until this batch is reviewed.

Rollback: game closed, restore prior main.lua and instances.lua from deployment
backup or disable POC. Other two Lua modules and framework settings stay unchanged.
Save backup remains private and restore/Cloud behavior untested.
