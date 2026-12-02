# Test 001-M1 — Ordinary solo campaign mission lifecycle

- Date / revision: planned 2026-11-26; unchanged 0.0.1-poc01.6.
- Status: **PARTIAL lifecycle; three diagnostic captures passed**. Ordinary heist
  lost; Baker died and campaign ended, so no map return applies. No other problems
  reported. See [001-M1 results](001-heist-loss-results.md). The earlier
  [turf-war test](001-turfwar-lifecycle-results.md) remains separate evidence.
- Objective: observe candidate worlds/classes before, during and after a normal
  campaign heist without invoking/modifying mission, reward or save handlers.
- Scope: POC 01 runtime access/lifetime investigation, not cooperative hosting,
  campaign state extraction, results integration or POC 07.
- Prerequisites: existing campaign is maintainer-confirmed disposable; unmodded
  heist and save/reload baseline on current build confirmed. Full Saved Games backup
  pre-campaign-002 exists and hashes match; restore/Cloud procedure untested.
- Environment: Steam 25106786, solo normal campaign UI/gameplay, POC .6 only.

## Steps — one key press per state

1. Continue the existing disposable campaign. Select one ordinary heist through
   normal UI; use a standard available crew/loadout. Do not create/overwrite a
   valued slot, use developer commands, inject mission data or join public sessions.
2. If a stable preparation/crew screen is available, press CTRL+ALT+F8 once there.
   Wait 15 seconds with that screen unchanged. Note state label `prep` and first
   capture order. If no separate preparation screen exists, record not accessible.
3. Launch normally through game UI. At a safe, quiet point after mission loading,
   press the same key **once**, wait 15 seconds without travel/menu changes and
   record label `mission`. Do not trigger a scan during loading or active combat.
4. Play normally. Success or ordinary failure is acceptable; do not force an outcome
   or edit results. On a stable results screen, capture **once**, wait 15 seconds,
   label `results`. If the screen automatically advances, skip that capture and
   report it instead of modifying timers or forcing the screen to remain open.
5. On return to a stable city map, capture **once**, wait 15 seconds, label `map-return`.
   If campaign ends or UI returns elsewhere, record actual state instead; do not
   reload/restore saves simply to manufacture the expected return path.
6. Leave the game open in a safe stable screen and report capture labels/order,
   normal success/failure/cancellation, any skipped state, hitch/error and any
   unexplained money/day/crew behavior. Do not relaunch before the log is collected.

The mod does not select missions, change crew, apply rewards or save. Ordinary
gameplay does change disposable progression and may autosave; compare what is
shown with normal game behavior, not an expectation of identical file hashes.

Stop on INSTANCE_ERROR/DISABLED, missing final INSTANCE_CYCLE_END after the wait,
crash/freeze, hitch above one second or unexplained campaign/profile behavior.
Do not retry keys, force travel, or restore saves after a stop; report last successful
state and preserve local evidence. No experimental write or automatic recovery.

## Expected evidence and limits

Each requested state should produce exactly one cycle summary with coverage and
timing, or a specific limitation/error. Compare actual class and world contexts for
game mode/state/controller, job/crew candidates, database mission and subsystems.
Candidate names may repeat or refer to globally first stale/database objects; they
cannot establish authoritative campaign state, stable identity or survival alone.

No expected game class/map/function names are invented for the mission. Return-path
differences and inaccessible states are useful evidence, not automatic infeasibility.
Only the maintainer's UI labels identify preparation/results when object types stay
unchanged. A cycle still spans multiple samples; report any state change during it.

Actual result: Three complete nine-query cycles, zero errors; loss/Baker death/
campaign end confirmed. No map return applies. Local evidence preserved; see the
linked result report. The campaign is finished; do not repeat these historical
steps without new disposable data. No replay or restoration is requested now.
This test cannot prove two-human joining or persistent co-op.
