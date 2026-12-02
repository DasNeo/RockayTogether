# Test 001-O3 results — CurrentJob remains populated after cancellation

- Date / revision: 2026-11-26; unchanged .7; Steam 25106786; UE4SS-CB d935b5b.
- Environment: solo disposable campaign; previous preparation for Polizei-Überfall,
  subtitle Geldmacher-Mission. Pre-owned-job-003 backup retained.
- Steps: [001-O3](001-owned-job-cancel.md); cancel through normal UI, return to
  stable map, one key and 15-second wait. Maintainer confirms normal map return,
  no problems, then game closed.
- Expected result: explicit retained/cleared pointer; do not assume clearing.
- Actual result: **Pass for capture; pointer-clearing hypothesis refuted in this
  sequence**. Scan 3 returns OBSERVED, META_MoneyMaking with the same full-name
  string as preparation, same manager/outer name strings, 32 ms, no diagnostic
  errors or reported hitches. This is not proof of native pointer identity.
- Evidence: local-only `.local/evidence/001-owned-job-cancel-2026-11-26-UE4SS.log`,
  26,386 bytes, SHA256
  `CA0174B28980CD6D4F0E62599A5FD1D55862D8BAFDB88E03736FAB3F97E72199`.
  Raw timestamp 14:53:52; timezone unestablished. Earlier scans 1–2 are 001-O2.
- Follow-up: guarded read of declared bIsSelected and comparison at preparation
  versus cancelled map, [001-S1](001-selection-flag.md); no mission launch.

CurrentJob presence cannot distinguish preparation from the map after backing out.
It may be a retained last job, a selection that persists through UI navigation, or
another game-specific meaning. These are hypotheses; no internal selection state
was read by .7. The probe must not treat a populated pointer as permission to
launch or commit results. No game UFunctions, setters or save handlers invoked.
POC 01 remains PARTIAL / feasibility HOLD; no mission identity/hosting proof.
