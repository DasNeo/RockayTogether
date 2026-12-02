# Test 001-A results — One key completes one native menu cycle

- Date / revision: 2026-11-26; 0.0.1-poc01.6; Steam 25106786;
  UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment: main menu, POC only. No campaign/UI navigation during capture.
- Steps: launch, reach stable menu, press CTRL+ALT+F8 once, wait 15 seconds;
  maintainer reports done. Agent preserves log and checks event records.
- Expected result: one requested cycle, bounded automatically delayed windows,
  all configured targets queried, final aggregate summary, no second automatic cycle.
- Actual result: **Pass for this controlled native menu test**. Exactly one cycle
  BEGIN/END pair and query indices 1–9 once. Three windows, zero errors, no missing
  class/default hints. Six valid first candidates, three absent first results.
  Work windows: 46/48/29 ms; aggregate reported work 123 ms; reported elapsed 2,160 ms.
  No separate hitch measurement supplied. No second cycle present at collection.
- Evidence: `.local/evidence/001-one-press-menu-2026-11-26-UE4SS.log`, 27,756 bytes,
  SHA256 `F2718AF85A8BE85B8D5C0642AE305EAD5CD69B00DFB4307447F23E1EBE2A83C2`.
  Raw cycle timestamps 14:11:15–14:11:17; timezone not established.
- Follow-up: use one press for each future capture state. No code/config change
  needed. Next missing runtime evidence is ordinary campaign mission lifecycle.

Final summary:

```text
INSTANCE_CYCLE_END cycle=1 status=COMPLETE windows=3 checked=9 queried=9 found=6 absent=3 missing_classes=0 default_hints=0 errors=0 work_ms=123.0 reported_elapsed_ms=2160.0 reason=complete
```

The first-candidate queries for IGS_JobManagerBaseComponent,
IGS_CrewManagerBaseComponent and META_BaseMission returned no valid candidate in
this menu capture. Those classes exist, and instances were found in lobby/map
captures. This is a state-specific first-query result, not a proof that every object
of those types is absent or that future lazy initialization cannot create one.

Runtime delay/dispatch completion is demonstrated in menu; actual native thread
identity was not instrumented. No field values, game UFunctions, saves or network
operations requested. CPU-labelled historical fields remain os.clock durations,
not CPU utilization or high-resolution frame-time measurements.

Parser check matches an event immediately after `[RTPOC01]`; bare substring matching
would incorrectly count READY's reference to INSTANCE_CYCLE_END as an event.

## Maintainer-confirmed vanilla baseline

On 2026-11-26 the maintainer confirms this disposable campaign completed an ordinary
unmodded heist and successful save/reload on Steam build 25106786. This is a
maintainer-reported baseline, not agent-observed gameplay or a supplied save/log
comparison. Exact execution date and money/crew outcome details were not supplied.
No extra baseline replay is requested solely to recreate that confirmation.

Overall POC 01 remains PARTIAL: preparation/mission/results/return, explicit
diagnostic regression and broader preservation/ownership evidence remain outstanding.
