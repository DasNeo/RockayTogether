# Step 3 — MVP decision (2026-11-30)

**Recommendation: build the real mod.** The one question in POC_PLAN.md has a yes:
the Baker's Battle campaign accepts results from jobs played outside it.

## What worked

- `BP_JobManagerComponent.ProcessReturnedFromFpsData`, called from Lua with a
  hand-built success payload, runs the campaign's own return path. You get the
  stock debrief, the job resolves and leaves the map, costs are charged, and it
  all survives save and reload. Other jobs still open.
- Two humans won the stock Invite Only quickplay counterpart. The host's result
  went into the campaign on day 1 and again on day 2 (Step 2).
- RockayBridge 0.2.3 needs no keypresses. It captures the win from the quickplay
  debrief, matches it to the campaign job by mission ID name, applies it when the
  host opens that job's preparation, and credits the full payout, including the
  +20% co-op bonus.
- Built and proven in one evening instead of the planned day plus a guest session.

## What is hacky

- **Payload.** Only result, payout and clean execution are passed through. Crew
  injuries and deaths, XP, the bonus objective (debrief shows 2 of 3 stars) and
  loot types are not.
- **Money.** It is credited separately through `MissionMoneyEarned`, because the
  handler pays from loot maps. Quickplay pays about 1.5–2× the campaign's
  expected value. The user chose the full payout.
- **Manual routing.** The host has to find the matching quickplay lobby by hand.
- **Job coverage.** 17 of 28 campaign money jobs match a quickplay job by name.
  Turf wars, story and other job types are untested.
- **Hook lifetime.** BP hooks are re-registered after map reloads and stack up
  (debounced for now). Native hooks on `IGS_MetaTransferHandler` hang the game.
- **Guest view.** The guest sees nothing of the campaign.

## Next, in order

1. Launch the matching Invite Only quickplay lobby straight from campaign
   preparation, so there is no manual routing.
2. Pass campaign crew in and out: who played, injuries and deaths, the bonus
   objective.
3. Extend the job mapping past name matching, and decide what turf wars and
   story jobs do.
4. Clean up hooks, make the payout policy configurable, and package the mod.

Voting, persistent lobbies and a guest-side campaign UI stay out until 1–3 work.
The production roadmap is [ROCKAY_TOGETHER_PLAN.md](../ROCKAY_TOGETHER_PLAN.md).
