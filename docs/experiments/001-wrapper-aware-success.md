# Test 001-T3 — Wrapper-aware menu metadata capture

- Date / implementation: 2026-11-25; 0.0.1-poc01.3; no Git metadata.
- Game/framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment: solo main menu, POC only. No campaign navigation or mutation requested.
- Preconditions: earlier captures and source-reviewed Class/UFunction distinction;
  prior scripts/log backed up; update installed with game closed and hashes checked.
- Steps: normal Steam launch, focus menu, press CTRL+ALT+F8 once, remain at menu.
  Maintainer reported completion; no new hitch measurement supplied.
- Expected result: all ten lookups resolve, class metadata reads succeed, function
  fields are explicitly skipped, and META_END reports zero errors with PARTIAL coverage.
- Actual result: **Pass for this configured capture**, not full POC 01 acceptance.
  `found=10 missing=0 fields=25 callbacks=25 skipped=7 truncated=false errors=0 cpu_ms=4.0`.
  All 25 field declarations exactly match the prior .2 run, where class enumeration
  succeeded before the function-wrapper error. No standalone error/warning/failed/
  fatal/exception entries found in current log.
- Evidence: `.local/evidence/001-wrapper-aware-success-UE4SS.log`, 29,412 bytes,
  SHA256 `ABD68D6D6979E56FE902FEB459159941C250B13C03F537CDEA7002A51307EFE5`.
  Raw capture timestamp 18:40:47; timezone not established.
- Follow-up: stop redundant menu scans; evaluate one local SDK declaration export
  to resolve the function-signature gap. Game must be closed before activation.

Observed class fields are listed in [001-T2](001-metadata-wrapper-limit.md).
The successful class metadata path has now been reproduced across two launches;
function name lookup also succeeded for all seven configured candidates. These
results establish neither active campaign state access nor safe game-function calls.
No class field values, parameter flags, reference types, result handler semantics,
session behavior, save preservation or travel lifetimes have been demonstrated.

PARTIAL is expected: seven function parameter inventories are unavailable through
the reviewed Lua wrapper and intentionally unattempted. No skipped metadata was
treated as empty or successful signature extraction. CPU time is not a measured
wall-clock frame duration.

Current overall status remains POC 01 PARTIAL / feasibility HOLD. Preserve the
two negative targeted results; nil continuation and wrapper guards solve different
issues. No native offsets, casts or alternate loader versions were introduced.
