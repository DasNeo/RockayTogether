# Test 001-S — Local SDK declaration export

- Date / game / framework: 2026-11-25; Steam build 25106786; UE4SS-CB runtime
  3.0.1 Beta #0 d935b5b, distribution 3.0.1 Patch 4; Lua 5.4.
- Status: **PASS for local export**; typed declarations inspected; [results](001-sdk-results.md). Exporter disabled and original configuration restored after game closed.
- Hypothesis: bundled CXX header generator can reveal typed reflected declarations
  that the Lua UFunction wrapper cannot enumerate directly.
- Acceptance: native export returns without crash, relevant headers are readable,
  declarations resolve mission/crew candidates and missing/unsupported details are
  recorded. Export completion alone is not proof of safe function invocation or
  campaign-hosting feasibility.
- Preconditions: game closed for configuration changes; prior menu baselines;
  no existing CXXHeaderDump directory observed; sufficient local disk space observed.
  Menu only. No campaign operation or save modification requested.
- Implementation: use bundled Keybinds mod with only its documented
  CXXHeaderGenerator configuration entry retained (CTRL+H). Original registration
  logic is unchanged; all other utility bindings omitted. POC and all other bundled
  mods disabled. No new native hooks, framework binaries or production code.
- Offline result: staged script loaded under Lua 5.4 with mocked registration;
  exactly one CTRL+H binding appeared, no generator call at startup, and invoking
  that mocked callback called only mocked GenerateSDK. Stage activation enables
  only Keybinds; settings assertions passed. This is not a native export test.
- Actual result: 3,958 files / 9,458,280 bytes; native duration 5.2967432 seconds; no pause reported. See result report for limitations.
- Evidence: local stage `.local/sdk-export-stage/`; no third-party script copied
  into tracked project code. Original hashes captured for conflict checks/rollback. Original script, mods.txt, settings and log backed up in `.local/deployments/poc01-before-sdk/`; installed configuration hashes in `.local/deployments/sdk-only-installed.json`. Settings and game executable unchanged.
- Blocker addressed: B09, Lua UFunction parameter iteration unavailable.
- Follow-up: native export at stable menu, then inspect selected local declarations
  and retain only minimal sanitized evidence. Do not upload or track full headers.

## Verified preparation and source boundaries

The exact installed archive script defines CTRL+H for GenerateSDK through
RegisterKeyBindAsync. Only that configuration entry is retained for this session;
the original script logic is not rewritten. The binding has no one-shot guard:
**press once only**, never repeatedly while waiting.

Matching upstream [LuaMod.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/Mod/LuaMod.cpp)
routes GenerateSDK to `working_directory/CXXHeaderDump`.
[UE4SSProgram.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/UE4SSProgram.cpp)
checks asset-preloading configuration and logs `SDK generated in ... seconds.`
It also performs framework force-loaded-asset cleanup; this is not a guarantee
of zero effects on runtime object lifetime. Run only at menu, with no concurrent
mod/asset activity. Installed-fork export behavior is not yet demonstrated.

Confirmed settings remain 0: LoadAllAssetsBeforeGeneratingCXXHeaders,
LoadAllAssetsBeforeDumpingObjects, EnableHotReloadSystem, ConsoleEnabled,
GuiConsoleEnabled and GUIUFunctionCaller. No engine-version overrides or offsets
changed. Only mod activation and the utility's key configuration change.

## Exact local test

1. After configuration deployment, launch through Steam and remain at main menu.
   Expected startup: Keybinds starts; RockayTogetherPOC01 is disabled. No POC READY
   message is expected in this run. CTRL+ALT+F8 is inactive.
2. With game focused and no loading/navigation in progress, press **CTRL+H once**.
   This is a bulk local reflection export; unlike metadata capture it has no 50 ms
   budget and may pause the game. Do not navigate, start campaigns or join sessions.
3. Wait 30 seconds without another key press. Stay at menu and report completion,
   visible pause, error/crash, or if the game still appears busy. Agent will inspect
   local log and output before any retry or further action. Do not assume 30 seconds
   is a completion deadline; partial output is not proof of success.
4. Expected output path, based on source and observed working directory:
   `<GAME>/CrimeBoss/Binaries/Win64/CXXHeaderDump/`. This path is not yet runtime
   verified. Agent will check output timestamps/count/size and generator completion
   or errors, then inspect only relevant class/struct declarations.
5. If startup errors occur or game crashes, do not keep pressing or relaunching
   with utility enabled. Preserve logs/partial headers locally and report last action.
   If the game appears stuck, report that state before retrying or forcing closure.
6. After evidence collection, exit game before restoring prior mods.txt and original
   Keybinds script from the local deployment backup. Verify POC .3 is again the only
   enabled mod and SDK binding is off. Keep generated headers outside Git/releases.

## Interpretation

Generated declarations are reflection evidence, not original source code or proof
that a handler is safe or preserves campaign rules. Record owning type, declaration,
return/parameter types, referenced structs/enums and coverage gaps; do not invent
unreflected fields or assign campaign semantics from names alone. Never use generated
offsets as an integration contract. If export fails, preserve that result and assess
other reflection tools before changing framework version or considering native work.
