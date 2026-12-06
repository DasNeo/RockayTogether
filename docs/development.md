# Development and offline checks

Updated 2026-12-06.

## Current code

- **Companion** (`companion/`, .NET 10, WPF, CommunityToolkit.Mvvm,
  MaterialDesignThemes): build with `dotnet build companion/RockayCompanion.slnx`;
  `dotnet test companion/RockayCompanion.slnx` runs the 17 xunit tests,
  including a one-PC host → guest → restore test on loopback.
- **MVP mods** (`mvp/`, UE4SS Lua 5.4): no standing test suite; they are
  experiment code checked in game. Experiment 014 ran RockayLiveSync's companion
  loop under Lupa with stubbed UE4SS globals as a one-off check.
- **Job map**: `tools/build_jobmap.py` rebuilds RockayBridge's campaign →
  quickplay map from cooked tables.

## Phase 0 probe (history)

The last installed probe, `0.0.3-poc03.5`, passes **412 Lua mocks** and **eight
Python tests** with the local Python/Lupa runner. The paired game run uses
the existing F8 and F9 probes.
[Playtest and cooked result check](experiments/003-campaign-quickplay-round-trip.md)

In `0.0.3-poc03.4`, `python -B tools/test_poc01.py` passes **404 mocks**.
Five new cases cover three-value lobby configuration, missing lobby ID,
range validation, the soft deadline and the fixed metadata target set.
All eight Python tests pass. [003-B1](experiments/POC-03.md#003-b1--native-quickplay-lobby-configuration)

In `0.0.3-poc03.3`, `python -B tools/test_poc01.py` passes
**399 mocks**. Six new cases exercise the standalone query guards, boolean
return and final budget. All **eight** snapshot parser tests pass.
[003-A4](experiments/POC-03.md#003-a4--standalone-world-check)

In `0.0.3-poc03.2`, `python -B tools/test_poc01.py` passes **393 mocks**.
Package all sixteen Lua files. The ten world probe tests cover qualified
driver/connection reads, absence, ownership, schema failures and the final
read budget. The eight Python tests pass with the new export version.
[003-A3](experiments/POC-03.md#003-a3--active-world-network-evidence)

In `0.0.3-poc03.1`, `python -B tools/test_poc01.py` passes **383 mocks**.
F9 queues one independent metadata request using the existing batch scheduler.
It keeps its batch sequence out of the campaign export. The exporter test
suite passes **eight** tests, including mixed F9 and campaign log rows.
[003-A2 procedure](experiments/POC-03.md#003-a2--campaign-launch-metadata)

In `0.0.2-poc02.16`, `python tools/test_poc01.py` passes **382 mocks** across
fifteen suites using local Lua 5.4/Lupa. The five added cases cover unavailable
backlinks, shared paperdolls, tile JSON, tile failures and tile deadlines.
Package all fifteen Lua files under `RockayTogetherPOC01/Scripts`.
[002-K results](testing/002-display-crew-mission-tile-results.md).

## Export local campaign snapshots

Use a log from one `0.0.2-poc02.16` or `0.0.3-poc03.1` through
`0.0.3-poc03.5` process. Pass the path to
`python -B tools/export_poc02_snapshots.py '<UE4SS.log>'`. The tool writes
JSON to standard output and makes no game or save calls. Keep any redirected
output under `.local/`.

Selected full batches include campaign scalars, crew counts, career cache
booleans, the mission and tile, and four preparation slots. Map batches omit
the mission. F7 batches include selection and slots only. Conflicting flags
or job references and missing data suppress assembled snapshots. Two matching
selection checks do not prove every field came from the same instant.
The schema represents sampled windows and omits a persistent campaign key.

Run the eight parser checks with
`python -B -m unittest discover -s tests -p test_poc02_snapshots.py` from the root.

The build-specific local save comparison uses
`python -B .local/source-review/002-saved-evidence.py` with verified
closed-game copies and Python's standard library. The command emits the
selected evidence fields only. [Save format and scope](testing/002-saved-campaign-results.md).

Reproduce the Gas Station evidence join with
`python -B .local/source-review/002-gas-station-join.py "<GAME>"` after exporting
the 002-L log. It compares the live, saved and cooked definitions with the
exact 001-N5 lobby observation. [Handoff and results](testing/002-gas-station-descriptor-results.md).

Historical .17: the same `python tools/test_poc01.py` command passes **314 mocks** /
fourteen suites. Five regressions cover actual early-helper ordering, launch-first,
pending promotion, launch arriving during a running preparation read, and cancellation
of a separately queued launch. No dependency/module/reader/budget was added.
Fourteen Lua files remain packaged. The distinct deferred launch branch was
observed in [001-L5](experiments/001-priority-capture-results.md).

The separate [stock mission table review](experiments/001-mission-table-source-review.md)
uses a local Python standard-library reader against Steam 25106786. It adds
no runtime dependency or deployed code.

Historical .16: `python tools/test_poc01.py` passes fourteen suites / **309 mocks**.
The 25 added cases cover shared reader deadlines, primitive event/cancellation
handoff and the deferred capture queue: no hook reads, inline refusal, burst
coalescing/two-window cap, stale callbacks, cancel before/during work, errors,
absence, final overruns, reentrant signals and wrapper collection. Existing local
Python/Lupa only; package all fourteen Lua files. An initial added deadline test
incorrectly compared the fixture's read-list table to zero; checking its length
corrected the fixture assertion before all 309 cases passed. No native safety
claim follows from mocks. Event-timed reads are NOT_RUN; next [001-L4](experiments/001-event-capture.md).
Callbacks now signal only source strings; reader UObject access stays queued.

Historical .15: `python tools/test_poc01.py` passes thirteen suites / **284 mocks**,
including 32 new script-observer cases. Existing local Python/Lupa only. New
coverage checks all-target preflight and continued metadata after an independent
miss, unsafe flags, rollback/uncertain handles, cumulative budgets, cleanup errors,
argument isolation/collection, global cap/per-target summaries, reentrancy, late
callbacks and stale scheduling. Package all thirteen Lua files; host_observer.lua
is now inactive legacy/mock coverage. New native delivery is NOT_RUN; next is
[001-L3](experiments/001-script-observer.md). .14's zero-call finding and actual
registration/removal logs are in [001-L2 results](experiments/001-host-observer-results.md).

Historical .14: the existing `python tools/test_poc01.py` command passes twelve
suites / **252 mock cases**, including 22 new host-observer cases. Existing local
Python/Lupa setup only; no dependencies added. Coverage includes opt-in/deferred
registration, metadata guards, poison arguments/no wrapper retention, caps,
manual script IDs, no rearm, late callbacks, ambiguous errors, callback reentrancy
and optional F9 setup without auto-arming. Native marshaling/dispatch are not
simulated. All twelve Lua files must be installed. Runtime test [001-L2](experiments/001-host-observer.md)
is NOT_RUN. The metadata stage now logs registered_by_stage=false to distinguish
its work from a separately armed observer. The observer callback ignores arguments
and performs no UObject reads, so actual callback thread identity remains unknown
without authorizing cross-thread Unreal access.

Historical .13 validation: `tools/test_poc01.py` runs eleven suites / **230 mock
cases**, including 33 launch metadata cases. All passed on 2026-11-26 using the
existing Python 3.14 / local Lupa 2.6 Lua 5.4 setup. No new dependencies. New
coverage checks metadata boundaries, absent APIs/symbols, wrapper/owner/lifetime,
invalid flags, budgets including the final read, collection and batch failure.
Entrypoint coverage confirms six ordered stages with type-only API sampling.
Package all eleven Lua files; menu_descriptor.lua is inactive legacy coverage.
One installed .13 capture now observes four owners/raw flags in 3 ms with zero
diagnostic errors. Hooks/arguments remain unexercised; no mock rerun accompanies
this evidence report. See [001-L1 results](experiments/001-launch-contract-results.md).
Historical counts and deployment descriptions below refer to earlier revisions.

Historical .12 validation: the existing `tools/test_poc01.py` command runs ten
suites / **197 mock cases**, including tests/menu_descriptor_spec.lua (40 cases).
New coverage includes owned-pointer discovery beyond root field 32, runtime class
name/path shape, exact three-field schema, mapped structs, FPS ancestry, text
wrapper allowlists, nulls, errors, lifetime and soft budgets. Entrypoint coverage
verifies six stages with the replacement module. All ten source Lua files must
be packaged; mission_context.lua remains legacy/mock coverage, not active in .12.
Root read now observed as NO_DATA twice in
[001-N3 results](experiments/001-menu-mission-descriptor-results.md); downstream
descriptor/wrapper reads NOT_EXERCISED. No code change/mock rerun for this evidence
update. Matching d935b5b source review and
limits are in [001-N3](experiments/001-menu-mission-descriptor.md); they do not
prove CB fork compatibility, native memory safety or campaign/FPS mapping.

No build/test system existed initially. No Git metadata exists in this workspace;
no commit, repository initialization or push was performed. Preserve the three
specifications; only approved precedence/status notes were added to the plans.

No compilation is needed for the Lua POC. Public scanner contract is documented
at the top of `runtime_access.lua`. Runtime entrypoint has no exported globals.
Use four spaces, local variables, explicit module returns and logged error paths.

From repository root, using a working Python installation:

```powershell
python -m pip install --target .local/python lupa==2.6 --disable-pip-version-check
python tools/test_poc01.py
```

In this session the WindowsApps `python` alias failed. A working Python 3.14.3
executable was invoked by its absolute path. The commands actually run are shown
with that private path replaced by `<PYTHON_EXE>`:

```powershell
& '<PYTHON_EXE>' -m pip install --target .local/python lupa==2.6 --disable-pip-version-check
& '<PYTHON_EXE>' tools/test_poc01.py
```

Lupa 2.6 provides the explicitly selected Lua 5.4 interpreter; no system-wide
dependency installed. Alternatively, with a separately installed Lua 5.4 executable:

```powershell
lua tests/poc01_spec.lua
```

The alternative command was not executed here because no Lua CLI was available.
The test bridge loads/executes both Lua sources, checking syntax as well as behavior.
Its runtime is not evidence of the fork's Lua version or native compatibility.

2026-11-25 result: **11 mock tests passed**: scheduling/busy guard, filtering,
dedup/quotas, traversal versus reads, offset, CPU cutoff, invalid objects, read/
enumeration/scheduling errors, malformed names and entrypoint capability/conflict paths.
Mocks contain only `/Mock/` symbols, never proposed game APIs.

Packaging/install scope is exactly the `RockayTogetherPOC01` folder. No automated
deployment or archive creation is supplied. Never package `.local/` (contains third-party
dependencies/archive), tests, raw evidence, saves, game binaries or local configuration.
No license decision or distribution approval has been made.

Use a full process restart for any Lua change. For debugging, first inspect BOOT,
READY/DISABLED and QUEUED/BEGIN/END; do not enable extra utilities until the isolated
baseline is stable. Keep runtime reports in the experiment ledger, with only
sanitized minimal evidence committed later.

Targeted metadata revision 0.0.1-poc01.1 adds `metadata.lua` and `tests/metadata_spec.lua`. The same Python command now runs **22 cases** (11 existing, 11 metadata), all passed on 2026-11-25. `main.lua` binds only metadata capture; broad scanner is retained for historical reproduction. Deployment now comprises three Lua files. For standalone Lua, also run `lua tests/metadata_spec.lua` (standalone command not executed here).

Iterator regression: metadata mock now rejects false callback continuation, modeling reviewed d935b5b binding behavior. Existing code failed the model; nil-continuation repair passes all 22 cases. This models a native boundary contract; it does not reproduce native stack operations. Revision 0.0.1-poc01.2 changes continuation and version only.

Wrapper regression: 23 cases now pass (11 scanner/entrypoint, 12 metadata). Mock Class targets support fields; mock UFunction target throws if property iteration is attempted. .3 skips function fields with PARTIAL rather than fabricating a signature or reporting complete coverage.

SDK export preparation changes only local installed utility configuration. The original bundled script body is preserved; no third-party script is added to tracked source. Staged Lua mock check verifies exactly one CTRL+H callback, no generator call on initialization, and GenerateSDK routing when pressed. It does not exercise the native exporter.

Revision .4 adds instances.lua and tests/instances_spec.lua. Same Python command passes **35 cases** (11 legacy/entrypoint, 12 metadata, 12 instance). Coverage includes deferred access, missing classes, absent/invalid candidates, wrong kind, default-name hints, CPU cutoff, API/scheduling errors, malformed names and no object invocation. Four Lua files now comprise the POC; no native export or in-game search is simulated as runtime proof.

Revision .5: **38 mock cases pass** (11 legacy/entrypoint, 12 metadata, 15 instances). Added target-window rollover, budget resumption and missing-class advancement. Cursor stores numbers only; no object lifetime extension. Timing fields are os.clock deltas, not CPU profiling; see 001-I2 qualification.

Revision .6: **49 mock cases pass** (11 legacy/entrypoint, 12 metadata, 15 instance paging, 11 automatic-cycle). Added tests/autocycle_spec.lua and missing-timer entrypoint case. It verifies one request yields exactly one cycle, no object reads on delay callbacks, busy state across waits, error/no-progress/window-limit handling, partial aggregation, stale callbacks and collectable synthetic wrappers between windows. Native timing/thread behavior is not inferred from mocks. Same Python runner executes all suites.

Revision .7: **66 mock cases pass**, including 17 owned-job guard cases. Same
Python command runs tests/owned_job_spec.lua plus the four existing suites. Tests
cover deferred reads, busy/duplicate callbacks, missing/wrong classes and property,
wrong/invalid owner, default objects, wrong field type, null job, budget cutoff,
read/iterator/dispatch errors and rejected result types. The first run exposed a
nil-return mistake in the invalid-owner test fixture; explicit branching corrected
the fixture before all suites passed. No native property behavior is inferred.
Packaging now contains five Lua files, including owned_job.lua; main.lua activates
only the new module. Matching upstream source was reviewed through web access;
shell downloads failed DNS and installed no dependency.

Revision .8: **72 mock cases pass** (23 owned-job cases plus prior 49). Six new
cases cover true/false, missing/wrong BoolProperty metadata, a non-boolean result
and read exception. Same runner executed successfully. Read-only bool access was
reviewed in matching d935b5b push_boolproperty source; native flag access remains
untested. At most 32 metadata reads per inspected class / 64 total, same 50 ms soft
budget. All five deployed Lua hashes verified; no new dependency or runner.

## Batch runtime work to reduce restarts

Maintainer direction, 2026-11-26: group compatible read-only checks and multiple
UI states into one deployment/launch. Collect available source/SDK evidence before
asking for a restart; one key should run the fixed bounded stages automatically.
Avoid another deployment for each field. A failed native boundary or new required
instrumentation may justify a later restart, after preserving all available logs.
Do not batch mutations into a read-only experiment or relax native guards/budgets.

Revision .9: **99 mock cases pass**: prior 72 plus two owned extension cases,
eight batch scheduler cases and 17 identity cases. Added tests/batch_spec.lua and
tests/identity_spec.lua to same Python runner. batch.lua isolates scheduling;
identity.lua performs only MoneyMaking schema/ID reads. Seven Lua files now form
the POC; preserve the two new modules on install. No dependency added. Native
struct wrapper safety/ID extraction remains unverified. Source review found no
UObject-style getter on UScriptStruct; use verified field indexing, mapped-data
checks and returned UClass ancestry. Base class is in PaybackDefinitions, not the
Common_Data module containing its consumers.
