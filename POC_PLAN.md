# Rockay Together — fast MVP plan

**Done (2026-11-30).** Steps 1–3 passed: the campaign accepts a bridged
result, two players looped into a second job, and the decision was to build
the real mod ([DECISION.md](docs/DECISION.md)). Work now runs by GitHub issue;
the current step is in [docs/HANDOFF.md](docs/HANDOFF.md). The plan below is
kept as the record of the MVP; its rules for every step still apply.

This plan replaced the Phase 0 feasibility study
([archived](docs/archive/phase0-2026-11-30/POC_PLAN.md)).

## The one question

Can a mod make the Baker's Battle campaign accept the result of a job that
was played outside campaign mode?

If yes, co-op is "play the stock multiplayer counterpart with a friend, then
bridge the result into the host's campaign". If no, the idea is dead unless
a campaign mission can be made joinable directly.

## What we already know

- Campaign missions launch **standalone** (no network driver), so a friend
  cannot join one as-is. [003-A5](docs/experiments/003-gas-station-standalone-results.md)
- Campaign Gas Station has an exact quickplay counterpart, and two humans
  can win it through the stock Invite Only flow.
  [002-L](docs/testing/002-gas-station-descriptor-results.md),
  [003-B2](docs/experiments/003-native-two-player-control-results.md)
- The campaign return handler `BP_JobManagerComponent.ProcessReturnedFromFpsData`
  reads `CurrentJob` and `IGS_MetaTransferHandler` mission data, processes
  crew and earnings, and can call `Save`. Quickplay's debrief reads FPS result
  data through `GetDebriefDataFromFPS` / `PrepareDebriefData`.
  [Offline check](docs/experiments/003-campaign-quickplay-round-trip.md#offline-result-transport-check--2026-11-30)
- The read-only probe can find the live campaign job, its definition ID, day,
  cash and roster. Reuse it; do not extend it.

## Step 1 — Save-bridge kill test (solo, 1 day) — passed (route A)

Everything on a disposable, backed-up career. Restore the backup freely.

**Route A — runtime bridge (first ~4 hours).**
1. Continue Baker's Battle, open Gas Station preparation so `CurrentJob` is
   set. Note day, cash and the job.
2. Leave the campaign and win the Gas Station quickplay counterpart solo in
   an Invite Only lobby. At the debrief, dump whatever the transfer handler
   holds (one keybind, no hook needed).
3. Continue the campaign, reopen Gas Station so `CurrentJob` is set again,
   and from Lua call `ProcessReturnedFromFpsData` (or `TransferDataToMeta`
   then the return handler) with the captured or a hand-built success payload.
4. Check: job resolved, cash changed, campaign advances, save reloads clean.

**Route B — save edit (fallback, ~4 hours).** With the game closed, edit the
career `.sav` (GVAS; try `uesave` or similar) to mark the Gas Station job
done and add the payout. Load and Continue.

**Pass:** either route leaves a campaign that shows the job completed, the
money applied and lets you start another job after a save and reload.
**Kill:** neither route works after one day. Optionally spend one evening on
direct hosting (make the campaign world a listen server and have a friend
join) before shelving the project.

## Step 2 — Two-player loop (one guest session) — passed

Host selects Gas Station in the campaign, both players win the quickplay
counterpart, the host applies the result with the Step 1 bridge, then both
start a second campaign-selected job. Manual steps, reinvites and default
multiplayer crew are fine.

**Pass:** the second job starts with both players and the campaign reflects
the first result. This is the MVP.

## Step 3 — Decide — build the real mod ([DECISION.md](docs/DECISION.md))

Write half a page: what worked, what is hacky, and whether to build a real
mod (job mapping beyond Gas Station, crew, UI, voting). The production
roadmap is [ROCKAY_TOGETHER_PLAN.md](ROCKAY_TOGETHER_PLAN.md).

## Rules for every step

- **Timebox:** each experiment gets a written goal and a time limit (default
  2 hours, Step 1 gets a day). When time is up, stop and decide.
- **Pivot rule:** two attempts with no new useful information means switch
  route, not add instrumentation.
- **Write to the game early.** Calling functions, hooking and editing saves
  on a disposable backed-up career are all allowed. Crashes are information.
- **Skip what the MVP does not need:** crew identity, city map, voting,
  edge cases, other missions, hook cleanup polish, mock coverage.
- **One short note per experiment:** goal, what happened, next step. No
  status rewrites across multiple files.
