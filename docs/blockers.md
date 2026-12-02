# Blockers

Updated 2026-11-30. The full Phase 0 register is
[archived](archive/phase0-2026-11-30/docs/blockers.md).

1. **Result bridge (deciding).** Unknown whether the campaign accepts a
   result from a job played in quickplay. The return handler
   `ProcessReturnedFromFpsData` needs `CurrentJob` set and transfer data in
   `IGS_MetaTransferHandler`. Tested by [Step 1](../POC_PLAN.md#step-1--save-bridge-kill-test-solo-1-day).
2. **No direct campaign hosting.** Campaign missions run standalone
   ([003-A5](experiments/003-gas-station-standalone-results.md)). Worked
   around by the quickplay counterpart; only revisit if the bridge fails.
3. **Hook cleanup across travel.** Quickplay hook removal failed after
   campaign travel ([003-A1](experiments/003-campaign-launch-results.md)).
   Not an MVP blocker; register hooks after travel or restart the game.
4. **Guest availability.** Batch all two-player checks into one session.
