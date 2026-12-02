# 007 — Straight back to the campaign with the result applied

2026-12-02. Solo, host only. Timebox 2 hours of game time. Issue #12 (B1, B2).

## Question

Can the host go from a quickplay debrief straight to the campaign map, with the
job result already applied, without pressing Continue or reopening the job's
preparation?

**Pass:** after a won quickplay job started with Ctrl+Alt+H, the host lands on
the campaign map without touching a menu, cash has gone up by the captured
payout, the job's marker is gone, and the campaign still shows this after a
quit to desktop and Continue.

## Change (RockayBridge 0.10.0)

- **B1.** Once a success is captured for the job in `wanted.txt`, the bridge
  waits `RETURN_DELAY_MS` (20 s; 8 s in 0.10.2; since 0.11.0 it waits for the debrief's Continue instead) so the debrief can be read, then does what the
  main menu's Continue does: `ClearCachedCareerSaveData`,
  `IGS_MetaTransferHandler.ClearAll`, destroy the online session, then
  `IGS_OpenLevel("MetaMenu", "?resume_career=1")`. Ctrl+Alt+C does the same at
  once, at any time.
- **B2.** On the campaign map, while a capture is pending, the bridge waits
  until the job manager and city map have been up for 3 s, finds the captured
  job in `JobsOnMap`, `SetCurrentJob` (or writes `CurrentJob`, as 006's F9
  did), runs the usual apply, then plays the map's event queue
  (`HandleAllQueuedMapEvents`) and fires the finance/job UI events. The old
  apply-on-preparation path stays as a fallback.

## Steps (maintainer)

1. Back up the save root, as in 006.
2. Install RockayBridge 0.10.0. Continue the campaign, open a money job's
   preparation (Gas Station is fine), note cash, press Ctrl+Alt+H.
3. Win the quickplay job solo. Stay on the debrief.
4. Expect: about 20 s later the game loads the campaign map by itself. Cash
   should rise by the payout and the job's marker should disappear within a few
   seconds.
5. Quit to desktop, start again, Continue: cash and job list as in step 4.
6. Send `UE4SS.log` lines with `[RB]` (search for `RETURN_`, `LOAD_APPLY`,
   `APPLY_`).

## Round 1 (0.10.0, 18:50–18:52 local): return and apply PASS, payout not checked

Gangster Robbery (Highway Drugs), hosted with Ctrl+Alt+H, quickplay twin
`ROB_GangsterRobbery_IndustrialHarbor_1`, won with RockayStoryProbe's Ctrl+Alt+F10
after 21 s of play.

| Time | Log | Screen |
|---|---|---|
| 18:51:09 | captured, `objective_value=0`, every `RewardCalculations` row 0 | quickplay debrief |
| 18:51:29 | `RETURN_BEGIN`; `ClearAll` and `DestroySession` raised errors; `MetaMenu?resume_career=1` opened | loads campaign by itself |
| 18:51:35 | `LOAD_APPLY` found the job on the map, payout 0 so objective value 30,000 credited | a second reward screen, the campaign's own |
| 18:51:36 | balance 169,140 → 195,940 (+26,800, so the return handler took 3,200) | map looks right |

- **Return and apply work.** No Continue, no reopening of the job.
- **Payout not checked.** The instant win carried no loot, so the result held 0 and
  the bridge fell back to the campaign objective value. The 600k the maintainer saw
  on the quickplay debrief is not in `MissionResult`; possibly the quickplay
  profile's cash. A real run with loot is needed.
- **Two reward screens.** The quickplay debrief, then the campaign's own result
  screen, which `ProcessReturnedFromFpsData` opens (the old apply-in-preparation
  path does the same).
- **Waits.** 20 s on the debrief, 5 s on the map before the apply.
- **Bug, fixed in 0.10.1.** `SetCurrentJob` fires the preparation hook, which
  re-armed the finished job in `wanted.txt` (`swapped=0`), so the next visit to
  the multiplayer menu would have opened its lobby. The prep hook now does nothing
  while an apply runs; the installed `wanted.txt` was disarmed by hand.
- `ClearAll` and `DestroySession` failed but were not needed for the host alone.

## Round 2 (0.10.1, 19:00–19:05 local): PASS

Gas Station (Downtown Center), played normally for 189 s, one human. Career from
the 2026-11-30 backup with the mid-launch flags cleared (`currentJob`,
`currentJobTileId` = None, `bWasPlayerTransferredToFPSSide` = false), kept as
`.local/saves/gas-station-day1.sav`; the unedited backup dropped Continue straight
into the heist.

| Source | Amount |
|---|---|
| Captured `MissionResult`: objective loot 33,000 − fencing 4,950 = 28,050, plus bonus loot 3,863 | 31,913 |
| Quickplay debrief on screen | 44,678 |
| Campaign result screen | −1,800 |
| Cash 135,000 → 165,113 | +30,113 = 31,913 − 1,800 |

- Return, apply and marker removal work without Continue or reopening the job.
- The campaign is credited exactly what the bridge captured, less the return
  handler's −1,800.
- The quickplay screen shows 44,678 = 31,913 × 1.4. That 1.4× factor is not in
  `MissionResult`; it is applied after the bridge reads the result, or kept somewhere
  else. Whether to pay it is the payout decision in issue #7 (C5), not part of this
  issue.
- `ClearAll` and `DestroySession` failed again, harmlessly.

## Next step

Issue #12 is done for the host. Left open: the waits (20 s debrief, ~5 s on the
map) and whether to keep the campaign's own result screen. The guest's return
waits for the guest mirror (#2, #3).

## Round 3 (0.11.0, 19:13–19:15 local): Continue as the trigger PASS

At the maintainer's request the timer is gone. After a capture for the hosted job
the return is armed (`RETURN_ARMED`), and pressing Continue on the quickplay
debrief starts it. The ModKit export of `UMG_MultiplayerMenuBase` shows the
debrief's `OnContinueEvent` delegate calling the custom event
`OnContinueFromDebriefScreen`, which RockayBridge now hooks (`DEBRIEF_CONTINUE`
in the log). Ctrl+Alt+C stays as the fallback if the hook does not fire.

Run: `RETURN_ARMED` at the debrief, `RETURN_BEGIN debrief Continue` when Continue
was pressed 15 s later, campaign loaded, Gas Station applied (135,000 → 156,200).
The maintainer saw the Play menu for about a second before the load: the hook
waited 0.3 s and the return another 1 s before `OpenLevel`.

## 0.11.1: shorter Play menu flash

UE4SS hooks cannot cancel the button's own action, but they run before it. The
return now starts inside the hook: it covers the screen with the menu's own fade
and loader (`IGS_SetMenuFadeTransitionStateLatent.ShowMenuTransition`, the call the
multiplayer menu makes before opening the debrief), clears the save cache and
starts `OpenLevel` with no waits. Continue's `ClearAll` and `DestroySession` are
dropped: both errored in every run and the host does not need them.

## Round 4 (0.11.1, 19:18–19:20 local): not tested, capture dropped

Instant win again. `QP_RESULT` was logged but never `CAPTURED`: the duplicate check
compared it with round 3's capture (same job, all values 0, already applied) and
skipped it as a repeat. Nothing was armed, so Continue stayed in the Play menu, as
designed. 0.11.2 checks for duplicates only against an unapplied capture. The
0.11.1 cover and no-wait return are still untested.

## Round 5 (0.11.2 + RockayStoryProbe 0.1.8, 19:25–19:27 local): PASS

Instant win, `CAPTURED`, `RETURN_ARMED`, Continue at 19:27:19: cover
(`ShowMenuTransition`, `ok=true`) and `OpenLevel` in the same frame, campaign
loaded, Gas Station applied (135,000 → 156,200). The Play menu now shows for
about 200–500 ms before the fade (was about 1.3 s). What is left is the game's
own time to put the cover widget and loading screen up, not a wait in the mod.
Hiding it fully would need the stock close not to run, which a UE4SS hook
cannot prevent. Left as is: polish, out of scope for the MVP (`AGENTS.md`).

Earlier the same day one Ctrl+Alt+F10 press crashed the game inside `EndMission`
with the heist running (no dump); the retry worked. Treated as a one-off.

## Result

Issue #12 passes for the host: from the debrief's Continue straight to the
campaign map, result applied, no Continue on the main menu and no reopening of
the job. The guest's half of B1 waits for the guest mirror (#2, #3). The 1.4×
quickplay payout factor belongs to #7.
