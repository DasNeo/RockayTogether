# Test 001-L5 — Reserve the StartMission state sample

- Date / revision: 2026-11-27; 0.0.1-poc01.17; no Git metadata.
- Actual result: **Run complete.** See [001-L5 results](001-priority-capture-results.md).
  Fourteen suites / 314 mocks pass.
- Environment: unchanged Steam 25106786 / UE4SS-CB Patch 4 d935b5b / Lua 5.4 candidate.
- Deployment: fourteen hashes match `.local/deployments/poc01-priority-capture-installed.json`;
  .16 scripts/log/mods.txt retained under `.local/deployments/poc01-before-priority-capture/`.
  EXE/framework/activation/settings unchanged; no agent game launch.
- Backup: pre-priority-capture-2026-11-27; 118 files / 739,438 bytes / 13 .sav;
  stable source/destination hashes verified. Restoration remains untested.
- Evidence motivating correction: [001-L4 results](001-event-capture-results.md).
  Two early windows finished in 38/22 ms with null FPS field/NO_ID; StartMission
  was counted but its state sample was blocked by the two-window cap. Five removal
  requests returned without errors. No root StartMission snapshot was exercised.
- Hypothesis / acceptance: at most one preparation window and one launch window
  run; early log helpers cannot consume the launch slot. Record StartMission as
  the source of a queued launch-kind window, with explicit reader outcomes.

The same three primitive signal sources, two readers, soft 50 ms shared deadline,
no argument/UObject retention, cancellation and error guards from
[001-L4](001-event-capture.md) apply. No additional read, hook, getter, timer,
budget increase or game invocation is added. The change is admission priority.
Further preparation signals after a completed preparation window log RESERVED.
StartMission promotes a preparation window only if it has not started; a running
preparation read gets a separate deferred launch window. A launch-first burst
needs only one window. After launch completes, later signals cannot add reads.
Queue delay for a promoted launch measures from StartMission admission.

## Local test

1. With game closed, preserve .16 scripts/final 001-L4 log and fresh stable
   hash-verified saves. Keep disposable data, framework/settings and POC-only
   activation. Install all fourteen .17 Lua files, main.lua last; no hot reload.
2. Launch to main menu, press CTRL+ALT+F9 once and say **"armed"**. Stay there
   until the agent verifies all five registrations and .17 BOOT/ARMED.
3. After confirmation, use normal UI to start one ordinary solo private mission.
   Once gameplay is responsive, say **"loaded"** without pressing F9 yet.
4. The agent checks a launch-kind window correlated with StartMission. It may
   be window 1 after promotion or window 2 after a preparation window. Null/absent/
   partial reader results remain valid evidence, not permission for blind retries.
5. On confirmation, press CTRL+ALT+F9 once to request detach, then leave/exit
   normally and say **"done"** with any problems. The agent preserves local log.

Use the exact log location, stop/error conditions and safe handling in 001-L4.
In particular, stop on errors, hangs, missing ARMED or unexpected behavior;
preserve evidence and restart rather than guessing cleanup or replaying a mission.
Rollback with game closed restores .16 Scripts, main.lua last; no files were added
to the mod in .17, so no module deletion is needed. Saves are not restored.

Five added regressions cover the actual early/helper/root order, launch-first,
pending promotion, root arriving during a running preparation read, and cancellation
of a separately queued launch. Existing 309 cases remain covered. The run exercised
the distinct deferred launch branch. POC 01 PARTIAL / feasibility HOLD.
