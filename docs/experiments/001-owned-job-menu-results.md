# Test 001-O1 results — Owned-job menu probe

- Date / revision: 2026-11-26; 0.0.1-poc01.7; no code change during test.
- Game / framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment / player count: stable main menu, solo, POC-only configuration.
- Prerequisites: installed five-file probe, previous scripts/log/config preserved.
  The prior disposable campaign is finished; no new campaign or restoration.
- Steps: [001-O1](001-owned-job.md), launch to menu, one CTRL+ALT+F8, wait 15
  seconds. Maintainer reports done; agent preserves log before another launch.
- Expected result: CurrentJob field declaration and explicit final summary;
  NO_MANAGER is acceptable at menu.
- Actual result: **Pass for menu metadata and explicit no-candidate handling**.
  One queued request, one BEGIN/END pair. CurrentJob appears as ObjectProperty
  on `/Script/CrimeBossMeta.META_JobManagerComponent`. Final status NO_MANAGER,
  reason no_valid_first_candidate, reported duration 26 ms. No probe error or
  DISABLED record. Maintainer subsequently confirms game closed, no problems.
- Evidence: local-only `.local/evidence/001-owned-job-menu-2026-11-26-UE4SS.log`,
  23,548 bytes, SHA256
  `F6C8A924D186FECACED9D626E4825D0C2A0414C86C1896FD42441922931B8A88`.
  Raw timestamp 14:46:07, timezone unestablished. BOOT reports .7 / Lua 5.4.
- Follow-up: close game, refresh save backup, identify fresh disposable campaign
  data before one map/preparation probe. No heist replay or restore required.

Sanitized final summary:

```text
OWNED_END scan=1 status=NO_MANAGER reason=no_valid_first_candidate reported_ms=26.0
```

Code reaches the narrow manager query only after all three exact class lookups
match and CurrentJob metadata validates within budget. No valid first manager
candidate means outer access, IsA on instances and GetPropertyValue did not run.
This test does not verify those bindings in this fork, prove all manager instances
absent, or demonstrate a campaign property read. Duration is Lua os.clock, not
frame hitch measurement. POC 01 remains PARTIAL / feasibility HOLD.
