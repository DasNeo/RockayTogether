# Test 001-L3 results — Three quickplay helper callbacks delivered

- Date / revision: 2026-11-26; 0.0.1-poc01.15; no Git metadata.
- Actual result: **Pass for five-target setup, three callback deliveries and
  removal requests.** No FPS descriptor or campaign bridge demonstrated.
- Environment: Steam 25106786 candidate; UE4SS-CB d935b5b, engine 4.27; Lua 5.4.
- Maintainer report: reached gameplay; no problems. No explicit save comparison,
  mission result or independently logged gameplay world supplied.
- Setup / backups / reproduction: [001-L3](001-script-observer.md).
- Evidence: `.local/evidence/001-script-observer-2026-11-26-UE4SS.log`, 27,575 bytes,
  SHA256 `D22FE6129B33BE8C2A6BFC22D520917C06901C3E09EA4E3E4BA76FFA8709DF2E`.
  Stable double-read snapshot and saved-copy hash verified. All thirteen
  source/install/manifest hashes match .15. No agent game launch or save restore.

## Setup and observed delivery

BOOT .15 / both READY markers precede five metadata rows. Full owner/wrapper
guards pass. HostFromLobby, ServerTravelToMap and quickplay StartMission flags
are 0x0C000000; LogStartFPSMission and LogStartQuickplayMission are 0x0C820000.
Framework script IDs (1,1) through (5,5) register, then ARMED targets=5 reports
24 ms. No preflight error, rollback, truncation or output limit occurs.

Raw log sequence, timezone unestablished:

| Time | Observation |
|---|---|
| 22:46:03 | All five script observers armed |
| 22:47:22 | Ordinal 1: quickplay LogStartQuickplayMission |
| 22:47:22 | Ordinal 2: quickplay LogStartFPSMission |
| 22:47:22 | Ordinal 3: quickplay StartMission |
| 22:47:42 | Framework removal IDs 5,4,3,2,1; five summaries and detach request |

The observation interval is 99 raw-log seconds. The three deliveries share one
second of timestamp resolution; this is log delivery order, not proof of stack
nesting, causal ordering or an authoritative game call graph. All callbacks log
arguments_read=0. Their borrowed parameters, context, actual OS thread and FPS
definition remain uninspected.

Target summaries exactly match those rows: HostFromLobby=0, ServerTravelToMap=0,
StartMission=1, LogStartFPSMission=1 and LogStartQuickplayMission=1. DETACH_REQUESTED
reports targets=5, calls_logged=3, truncated=false, errors=0, confirmed=false,
restart_required=false and rearm=false. No callback/error/late marker follows in
the captured log. Framework Error/Fatal entries are absent. This is not proof that
future calls could never reach a removed callback.

## Implication and next safe slice

Script callback delivery is now observed for the three exact quickplay helpers
in this environment. The prior zero HostFromLobby result therefore does not
justify declaring all Blueprint observation broken. The two zero targets remain
negative samples, not proof that their game functions were never executed.

Next: signal a bounded state capture from the delivered quickplay callbacks,
queue all Unreal reads through the existing ExecuteInGameThread adapter, and
reacquire manager/GameInstance roots inside that queued callback. Carry only the
source path, counters, timestamps and generation tokens across the queue. Never
capture a borrowed argument/UObject wrapper for later access or read it on an
unverified callback thread.

Reuse the existing guarded quickplay FPS/lobby descriptor and GameInstance
mission-ID readers with one shared soft window budget. Coalesce a burst, cap the
number of natural event-triggered windows, cancel pending work on detach/error,
and report queue delay, skipped reads, partial results and errors. These observed
launch boundaries provide new lifecycle evidence for sampling previously empty
caches; this is not another arbitrary manual retry or permission to invoke getters.

284 mocks remain the .15 baseline. POC 01 PARTIAL / feasibility HOLD. Real argument
access, native launch hooks, FPS mapping, host authority and campaign preservation
remain unproven.
