# Test 001-O3 — Cancel preparation and inspect owned job

- Date / revision: run 2026-11-26; unchanged .7.
- Status: capture passed; CurrentJob remains populated.
  [Results](001-owned-job-cancel-results.md); no errors/hitches, normal map return.
- Environment: Steam 25106786, UE4SS-CB d935b5b, solo disposable campaign.
- Prerequisites: [001-O2](001-owned-job-campaign-results.md) collected before
  another launch; current preparation for Polizei-Überfall / Geldmacher-Mission.
  Pre-owned-job-003 backup retained; no restore required.
- Objective: test whether the observed owned CurrentJob remains valid after normal
  cancellation. Do not assume cancellation clears it.

1. Back out of preparation through normal UI to a stable city map. Do not launch
   the mission. If cancellation is unavailable, report and skip the test.
2. Press CTRL+ALT+F8 once. Wait 15 seconds with UI unchanged.
3. Report done, whether map returned normally and any hitch/unexpected change.
   Leave game open until UE4SS.log is preserved.

Expected output: one OWNED_BEGIN/END with metadata, manager/outer and a pointer
or explicit absence. NO_CURRENT_JOB would support selection/cancellation
correlation; a retained job is useful counterevidence, not probe failure. Neither
outcome proves that pointer is authoritative or that exact mission ID is known.

Stop on OWNED_ERROR/DISABLED, no final OWNED_END after 15 seconds, freeze/crash,
hitch over one second or unexplained campaign behavior. Do not retry, force travel
or restore saves. Ordinary UI may save normally. Probe invokes no game UFunctions.
Cleanup: no code change; exit before future updates. No heist completion required.

Actual result: OBSERVED META_MoneyMaking, same full-name string as preparation,
32 ms, no errors/hitches. Pointer presence does not identify preparation. Next
guarded selection-flag comparison; POC 01 PARTIAL / feasibility HOLD.
