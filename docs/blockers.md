# Blockers

Updated 2026-12-06. The MVP passed; open problems now live in the GitHub issues
and the current step in [HANDOFF.md](HANDOFF.md). The full Phase 0 register is
[archived](archive/phase0-2026-11-30/docs/blockers.md).

1. **Result bridge: resolved (2026-11-30).** `ProcessReturnedFromFpsData`,
   called from Lua with a success payload, applies a quickplay result to the
   campaign job. [DECISION.md](DECISION.md)
2. **No direct campaign hosting: worked around.** Campaign missions run
   standalone ([003-A5](experiments/003-gas-station-standalone-results.md)).
   Every job is played as its quickplay counterpart through RockayBridge.
3. **Hook cleanup across travel: open, not blocking.** BP hooks re-register
   after map reloads and stack up; RockayBridge debounces them. Hardening is
   out of scope until release.
4. **Guest availability: standing constraint.** Batch all two-player checks
   into one session.
