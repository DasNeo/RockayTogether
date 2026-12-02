# Test 001-T — Targeted reflection metadata

**Latest result:** revision .2 read 25 class fields, then failed on UFunction property iteration. See [001-T2](001-metadata-wrapper-limit.md). Revision .3 completed with zero errors, 25 fields and seven explicit function-field skips; [successful capture](001-wrapper-aware-success.md).

- Date / implementation: 2026-11-25; 0.0.1-poc01.1; no Git metadata.
- Status: 0.0.1-poc01.1 capture **FAIL** after first field; [failure report and repair](001-targeted-metadata-failure.md). Revision 0.0.1-poc01.2 is prepared; retest pending.
- Hypothesis: exact lookup and property metadata enumeration can inspect relevant
  loaded symbols with less work than broad UObject traversal.
- Acceptance: actual lookup names/kinds match, metadata names/base types are readable,
  output limits hold, and the menu remains responsive. This does not pass POC 01
  by itself or establish any safe game-function invocation.
- Game/framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Preconditions: game fully closed for deployment; existing loader/POC baseline;
  menu only. No campaign/save operation in this test. No asset loading enabled.
- Implementation: `Scripts/metadata.lua` and updated `main.lua` under POC 01.
  Previous `runtime_access.lua` is retained for reproduction/tests but not bound.
- Expected vs observed: expected metadata output; first runtime capture failed after one field; repaired revision awaits retest.
- Evidence: [prior broad scans](001-menu-scans.md); no targeted output yet.
- Blockers: lookup/property API behavior on installed fork remains unverified.
- Conclusion: proceed with one menu capture; inspect errors and timing before repeat.

## Scope and limits

CTRL+ALT+F8 queues one capture on the same scheduling path demonstrated by menu
scans. It resolves seven exact function paths observed in 001-M, plus three class
lookup paths derived from their owners: META_BaseMission, IGS_CrewManagerBaseComponent
and IGS_ProgressionManager, with fully qualified paths in main.lua. The class paths
are lookup hypotheses until exact returned kind/name matches. Missing lookups are
logged, not replaced with guessed objects.

The probe reads only each reflected field's name and base property type. It does
not read property values, invoke UFunctions, discover active instances, follow
object references, load assets, mutate saves, or create network sessions.
These are incomplete signature metadata: parameter flags/direction, reference
types, container element types, enum/struct/class identity and invocation safety
are not established by base types alone. Do not call candidates based on this output.

At most 10 explicit lookups, 32 field rows per target, 160 total rows, soft 50 ms
CPU budget checked before lookups and field reads. Upstream iterator supports true
to stop; guards still cap reads if fork ignores it. No hard native-call deadline
is guaranteed. Inherited/declared field coverage is unverified. No super traversal.
Any lookup/type/metadata error disables further requests until restart/review.
An unavailable symbol produces META_MISSING and PARTIAL; it does not prove the
symbol cannot exist in another game state.

## API evidence and limitations

Version-pinned upstream references reviewed 2026-11-25:

- [LuaMod.cpp v3.0.1](https://github.com/UE4SS-RE/RE-UE4SS/blob/v3.0.1/UE4SS/src/Mod/LuaMod.cpp):
  `StaticFindObject(string)` returns object wrapper; no object creation requested.
- [LuaUStruct.cpp v3.0.1](https://github.com/UE4SS-RE/RE-UE4SS/blob/v3.0.1/UE4SS/src/LuaType/LuaUStruct.cpp):
  `ForEachProperty(callback)` supports true to stop, unlike ForEachUObject.
- [LuaXProperty.cpp v3.0.1](https://github.com/UE4SS-RE/RE-UE4SS/blob/v3.0.1/UE4SS/src/LuaType/LuaXProperty.cpp),
  [LuaXFieldClass.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/v3.0.1/UE4SS/src/LuaType/LuaXFieldClass.cpp):
  property name and base type access.

CB archive's `Mods/ConsoleCommandsMod/Scripts/dump_object.lua` also demonstrates
ForEachProperty, GetFName and GetClass metadata reads. That utility remains disabled.
These references justify a controlled probe, not a compatibility claim. No verified
property-flags getter was found in the reviewed binding; none was invented.

## Exact run, stop and rollback steps

1. After deployment, launch normally through Steam and stay at the main menu.
   BOOT must identify `0.0.1-poc01.1 mode=metadata`; READY identifies targeted metadata.
2. With game focused, press CTRL+ALT+F8 once. Wait ten seconds without another press.
   Expected markers: META_QUEUED, META_BEGIN, META_TARGET/META_FIELD or META_MISSING,
   then META_END with counters, error count and CPU time.
3. Remain at menu and report completion plus any hitch. Agent reads the local log;
   no upload of raw logs or dumps is required. Do not enter a campaign yet.
4. Stop on META_ERROR/DISABLED, missing END, freeze, crash, unexpected state change
   or visible hitch over one second. Preserve log and exit; no retry/hot reload.
5. For rollback, close game and restore prior main.lua from the local deployment
   backup, or disable RockayTogetherPOC01 in mods.txt. The old scanner module is
   unchanged. Deleting metadata.lua is optional once its entrypoint is no longer used.

Local logs stay under ignored `.local/evidence`; record sanitized report excerpts
only after review. Compare CPU time with prior 272/283 ms captures, but obtain a
separate wall-clock measurement if a frame-time claim is needed.

## Offline coverage

`tools/test_poc01.py` runs 11 existing scanner/entrypoint cases and 11 metadata
cases using Lua 5.4. Metadata cases cover queue/busy guards, missing symbols,
wrong-kind lookups, quotas with and without early-stop support, CPU cutoff,
malformed fields, escaping and lookup/iteration/field/scheduling failures.
Mock function objects throw if invoked; successful capture does not call them.
No game compatibility is inferred from these tests.
