# Test 001-M — Two main-menu name scans

- Date / commit / mod version: 2026-11-25; no Git metadata; 0.0.1-poc01.
- Game build / UE4SS-CB version: Steam 25106786; runtime 3.0.1 Beta #0 d935b5b;
  Lua 5.4; detected engine 4.27. Binary hashes in compatibility.md.
- Environment / player count: Windows / Steam, solo main menu, only POC enabled.
- Prerequisites and backup instructions: successful vanilla and loader-only startup;
  no campaign navigation requested. No save mutations or restores performed by agent.
- Steps: focus stable game menu, press CTRL+ALT+F8; inspect log; repeat occurred
  in the same run. Two BEGIN/END pairs were present by evidence collection.
- Expected result: scheduled callback runs, immediate validity/name reads complete,
  no errors; capped output and explicit partial status when budgets are exceeded.
- Actual result: **Pass for repeated, capped main-menu name inspection only**.
  Both callbacks completed with zero invalid objects/errors among inspected entries.
  Maintainer reports a "Small hickup"; wall-clock duration was not measured.
  This is not a POC 01 acceptance pass: coverage is incomplete and property,
  function signature, campaign, private lobby and lifetime tests are still missing.
- Evidence: raw snapshot `.local/evidence/001-menu-scans-UE4SS.log`, 83,416 bytes,
  SHA256 `DCA1BE0A801DD92CFAFBEAB18BAA40215C791EB2789750D3E671738C18F602B9`;
  POC-only lines retained locally in `001-menu-scans-RTPOC01.txt`.
- Follow-up: stop broad repeated scans. Close game before a targeted inspection
  update. Prioritize observed game modules and verify property/signature enumeration
  before invoking any reflected function. Back up/isolate saves before campaign runs.

| Scan | Raw log timestamp | Visited | Inspected | Emitted | Matching callbacks | Errors | CPU ms | Status / reason |
|---|---|---:|---:|---:|---:|---:|---:|---|
| 1 | 18:21:29 | 130,524 | 29,691 | 240 | 2,193 | 0 | 272.0 | PARTIAL / cpu_budget |
| 2 | 18:22:18–18:22:19 | 130,523 | 28,267 | 240 | 2,178 | 0 | 283.0 | PARTIAL / cpu_budget |

Timestamps are preserved as logged; timezone is not established. CPU time from
os.clock is not a wall-clock frame-time measurement. The 200 ms soft budget stops
additional object reads; native enumeration continues and explains total CPU cost
exceeding that budget. Per-kind quotas also filled (80 class/function/object rows).
Both scans emitted the same 240 unique paths; differing inspected counts are not
proof of object loss. Output is ordered and truncated; absent symbols are inconclusive.

Selected exact observed names, retained as minimal evidence:

```text
Class /Script/CrimeBossUGC.IGS_UGCBaseGameInstance
Function /Script/Common_Data.META_BaseMission:GetFullInfo
Function /Script/Common_Data.META_BaseMission:GetId
Function /Script/Common_Data.META_BaseMission:GetMapSettings
Function /Script/Common_Data.META_BaseMission:GetMissionResult
Function /Script/Common_Data.META_BaseMission:GetParameters
Function /Script/BF_FrameworkBase.IGS_ProgressionManager:ProcessMissionResult
Function /Script/CrimeBossMeta.IGS_CrewManagerBaseComponent:GetHeisterByID
```

Observed module/class/function names are investigation leads. No parameters,
return types, invocation ownership, active object instances or lifetime rules were
established. In particular, `ProcessMissionResult` is not established as a campaign
result handler; it might concern other progression. No listed function was called.
Likewise, Steam/AdvancedSessions reflected classes do not prove active transport,
private hosting support, replication capabilities or campaign-hosting feasibility.
