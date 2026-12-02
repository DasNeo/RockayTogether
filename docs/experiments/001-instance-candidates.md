# Test 001-I — Name-only instance candidates across game states

- Date / revision: 2026-11-25; 0.0.1-poc01.4; no Git metadata.
- Status: **PARTIAL**; first menu capture found four candidates with zero errors and 61 ms CPU, then budget stopped further queries. [Results and next private-lobby capture](001-instance-menu-results.md).
- Hypothesis: targeted first-instance queries can identify loaded campaign/session
  object candidates across menu, disposable campaign and private lobby states.
- Acceptance: exact class declarations resolve, instance name/class can be read
  safely, absence/default hints/truncation/errors are explicit, no stored UObject
  references or game-function calls. Broader POC 01 acceptance remains separate.
- Game/framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Implementation: instances.lua behind main.lua's adapter; CTRL+ALT+F8 binding.
  Previous broad/metadata modules remain for offline reproduction but are not bound.
- Actual result: first menu result above; five later targets unqueried, not absent. 35 offline cases passed (11 scanner/entrypoint,
  12 metadata and 12 instance cases). This does not prove FindFirstOf on the fork.
- Backup: pre-campaign-001 local hash-verified copy; restoration untested. Menu
  capture touches no campaign. Do not create/overwrite a valued campaign afterward.

Nine configured classes: game-instance framework, game mode/state/controller,
job and crew managers, mission object, save manager and progression manager.
Game-specific lookup paths come from observed names and generated SDK declarations;
new paths are hypotheses until exact runtime Class lookup. Each class is looked up
before a short-name query. Actual returned class is logged; inheritance, class-name
uniqueness, active world membership and ownership are not assumed.

Matching upstream [LuaMod.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/Mod/LuaMod.cpp)
binds `FindFirstOf(string short_class_name)` and returns an object wrapper. The probe
checks wrapper validity and immediately reads its full name and class full name.
There is at most one candidate per class. Nil/invalid first result does not prove
all instances are absent. `Default__` is a name hint only, not an authoritative CDO flag.

No game UFunction, field value, array/map payload, mutation, asset loading, session
operation or save operation is requested. Only strings/counters persist. Names are
diagnostic labels, not stable identities; matching names across travel do not prove
the same UObject survived. No GetId/GetFullInfo/StartMission/save/result calls.

Bound: nine class lookups plus at most nine first-instance searches, up to nine
candidate rows, soft 50 ms CPU check before each class query. A native search has
no hard deadline. Error disables requests; no per-frame polling or automatic scan.
COMPLETE means all configured searches ran, not that POC passed or every active
instance was inventoried. PARTIAL reports missing classes, default hints or budget.

## First run — menu only

1. Launch normally with only POC enabled. BOOT must show 0.0.1-poc01.4 mode=instances.
2. Stay at stable main menu; focus game; press CTRL+ALT+F8 once; wait ten seconds.
3. Expect INSTANCE_QUEUED/BEGIN, CANDIDATE/ABSENT/MISSING_CLASS, then INSTANCE_END.
   Remain at menu and report completion plus any hitch. Agent inspects local log.
4. Stop on INSTANCE_ERROR/DISABLED, missing END, freeze/crash or visible hitch above
   one second. No rapid retries and no campaign navigation until first run reviewed.

## Later state comparison — only after menu review

Use a new disposable campaign through normal UI, never overwrite an existing slot.
Capture at city map, preparation if accessible, a stable mission point, stable results
and city map return. Separately create a private lobby through ordinary UI if solo
hosting is supported. No friends/tester or injection needed for this stage. Label
each scan externally by state/time and correlate scan number. Further exact setup
depends on menu query evidence and available disposable-save UI.

Preserve expected vanilla save changes and compare UI/day/crew; the probe cannot
prevent autosaves. Restore testing/Cloud handling remains required before any
experimental write. Cleanup: game closed, disable POC or restore prior main.lua
from deployment backup. Raw local logs remain ignored; redact personal identifiers
before adding minimal evidence to the ledger.
