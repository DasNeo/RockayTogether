# POC-01 — Runtime access / solo session 001

- Status: **PASS for runtime access**, 2026-11-27, Steam 25106786 with UE4SS-CB d935b5b. Overall feasibility HOLD.

## Exit evidence

| Runtime-access criterion | Evidence |
|---|---|
| Load and inspect bounded targets | [Loader startup](001-loader-baseline.md), repeated automatic .17 batches and explicit absence/error outcomes. Native queries have a soft budget and can finish over it. |
| Required UI and world states | [City map](001-campaign-city-map-results.md), [ordinary heist prep, gameplay and terminal results](001-heist-loss-results.md), [turf-war map return](001-turfwar-lifecycle-results.md), [private lobby, native gameplay and menu return](001-instance-mission-context-results.md). |
| Campaign and multiplayer properties/functions | Guarded selected IDs in [001-N4](001-stock-pair-confirmation-results.md) and [001-N5](001-gas-station-lobby-results.md), exact function metadata in [001-L1](001-launch-contract-results.md) and actual quickplay script delivery in [001-L5](001-priority-capture-results.md). The two Gas Station IDs independently join to the cooked FPS class and scenario. |
| Baseline behavior | Maintainer reported no hitches or other problems in the ordinary-heist lifecycle. The [disabled control](001-disabled-save-control-results.md) reproduced writes to the same six save paths. 001-N5 changes were confined to the account/quickplay subset, with no new or missing saves. No diagnostic-attributable crash or unexpected progression was observed in the available evidence. |

All fourteen .17 Lua hashes matched and all 314 mocks passed. World candidates
and borrowed reads are scoped to their samples. The pass covers reliable access
and observed ownership. Live generated parameters, actual session authority,
restoration, progression semantics and two-player launch still require evidence.
The next milestone is [POC 02 campaign data access](POC-02.md).

## Initial preparation — 2026-11-25

- Date / implementation: 2026-11-25, 0.0.1-poc01; no Git metadata/commit available.
- Hypothesis: UE4SS-CB exposes enough loaded campaign and multiplayer reflection
  to investigate bridging. Acceptance: reliable runtime inspection, relevant campaign
  and multiplayer objects plus accessible properties/functions, no diagnostic crash
  or unexplained save changes. Initialization/name matches alone are insufficient.
- Game build / tool versions: Steam appid 2933080, build 25106786; executable hash in compatibility.md;
  CB 3.0.1 Patch 4 archive inspected; runtime Lua 5.4; offline Lua 5.4 via Lupa 2.6.
- Preconditions and backup/rollback: follow [installation](../installation.md);
  establish vanilla baseline and backups; disposable campaign/private sessions only.
- Implementation: `poc/01_runtime_access/RockayTogetherPOC01/Scripts/`.
  Manual keybind, game-thread queue, immediate validity/name reads, bounded output,
  no UObject retention or game-state writes. Names do not contain full signatures.
- Actual result: **Partial**. Vanilla main menu confirmed by maintainer;
  loader-only menu run reached event loop with no reported errors. POC is now
  installed and sole enabled mod; first startup logged BOOT/READY and Lua 5.4 at raw timestamp 18:18:48 without reported errors. Two partial menu scans completed with zero errors, 272/283 ms CPU and a small reported hiccup.
- Evidence: [loader baseline](001-loader-baseline.md); [menu scan report](001-menu-scans.md); no full dumps yet.
  Offline suite rerun successfully: 11 mock tests. Report in development.md.
- Verified APIs and limitations: repeated menu name reads demonstrated; game-specific signatures and behavior unverified. See
  discovery.md. Native enumeration cannot be hard time-bounded with the referenced API.
- Blockers: B01/B02/B03. Alternatives: investigate loader failure, targeted reflection
  or lawful asset inspection; do not invent APIs or enable speculative native hooks.

## Reproduction — staged solo session

1. Perform vanilla and framework-only baselines, then activate the POC per installation.md.
2. At main menu, wait for startup to settle. Note run label `001-menu`, time and
   current state in your local test notes. Press CTRL+ALT+F8 once; wait for END.
3. If there are no errors and hitch is under one second, repeat once in the same
   stable menu as scan 2. Names/counters may vary naturally; compare cost and errors.
   Preserve the log before restarting. Stop broader collection if either scan stalls.
4. Only after the two-menu check is stable, collect one scan per accessible state
   in the table below using disposable data. For each record run label, scan number,
   timestamp, state, wall-clock hitch, CPU time, END status and anomalies.
   Never scan during loading, travel, active combat, joining, saving, or result application.
5. Normal game UI performs all navigation. Do not use developer commands or the POC
   to host/launch/change results. Ordinary game actions can change profile progression;
   defer any action whose disposable-data isolation is uncertain.
6. Exit normally, relaunch the disposable campaign and record whether expected vanilla
   money/day/crew changes persisted. Compare to the vanilla baseline, rather than
   expecting save hashes to remain unchanged after legitimate gameplay/autosaves.
7. Deactivate the POC, restart and confirm no fresh BOOT marker/behavior regression.

| Local label | State | Expected | Actual |
|---|---|---|---|
| 001-menu | Main menu twice | READY; two distinct BEGIN/END; no errors or long hitch | Not run |
| 001-map | Disposable campaign city map | Snapshot with campaign candidates if loaded | Not run |
| 001-prep | Mission selection/preparation, if separate screen exists | Snapshot before launch; no changes caused by probe | Not run |
| 001-heist | Standard campaign heist, stable safe point | Mission/mode/controller candidates | Not run |
| 001-results | Stable campaign results screen, if accessible | Result-related name candidates | Not run |
| 001-map-return | Back at city map | Compare instance names across travel; no pointer reuse inference | Not run |
| 001-lobby | Native private lobby created through normal UI | Session/lobby candidates; record solo support | Not run |
| 001-mp-heist | Multiplayer mission solo/bots, only if supported and disposable profile baseline established | Multiplayer mission candidates | Not run |
| 001-mp-results | Stable multiplayer results, if accessible | Result candidates; record normal progression | Not run |
| 001-reload | Reload disposable campaign | Expected vanilla state, no unexplained difference | Not run |
| 001-disabled | POC disabled, fresh launch | No new BOOT marker; normal behavior | Not run |

An unavailable UI/state or solo multiplayer restriction is **Blocked/Not accessible**,
not a failure of the hypothesis. Do not invite a second tester yet. Do not perform
campaign-to-multiplayer injection, apply rewards or modify saves in this session.

## Optional reflection follow-up — after stable name captures

The initial name probe intentionally does not guess reflected properties/functions.
First return its evidence for review. If scans are truncated, include summaries
before raising limits. The next action may be targeted inspection of actual classes
rather than bulk dumps. POC 02 remains gated on that evidence review.

If a bulk reflection capture is needed later, the inspected archive supplies a
`Keybinds` utility: `Keybinds : 1`, CTRL+J → `DumpAllObjects()`, CTRL+H → `GenerateSDK()`.
These are archive-script observations, **not tested commands for this installation**.
They are separate, potentially expensive utilities outside the probe's budgets.
Use a separate backed-up run, preserve both `LoadAllAssetsBefore* = 0`, and never
enable ConsoleEnabler/CheatManager/ConsoleCommands for this purpose. Record newly
created output paths (currently unknown), cost, errors and stop on instability.
Disable Keybinds again afterward. Never upload full proprietary SDKs or crash memory.

## Exact evidence to return when installed

Installation is now present. Collect these items during session 001; executable
hash and Steam appid/buildid have already been collected locally:

1. **Environment:** Steam appid/buildid and displayed game version; executable filename,
   version/hash; Windows version; UE4SS-CB label/archive SHA256, UE4SS.dll SHA256,
   loader banner and POC Lua hashes. Report installed location locally as `<GAME>`.
2. **Loader:** sanitized loader-only startup excerpt and POC startup excerpt through
   BOOT/READY or DISABLED. Include complete error context, not only the final line.
   Report actual framework log relative path; do not assume the candidate location.
3. **Scans:** all `[RTPOC01]` lines for both menu scans and each completed state,
   including every BEGIN/END, NAME row, BUSY/DISABLED and exception. Include nearby
   loader errors if any. Keep separate files/run labels before logs are overwritten.
4. **Results table:** fill Actual above; record scan ID/time, CPU and visible hitch,
   truncation/errors, inaccessible screens, solo hosting availability, campaign
   money/day/crew observations before/after/reload, and disabled-mod regression.
5. **Reflection snippets if obtained later:** minimal relevant full class/function
   paths with surrounding declarations, parameter/property names and types, owning
   class/superclass, and capture state/build. Preserve technical identifiers exactly.
   Do not send the whole dump. A declaration does not prove invocation safety.
6. **Problems:** last successful action and last complete scan, reproducibility,
   fatal/error log excerpts, and crash dialog text if relevant. Retain raw crash dumps
   locally; they can contain credentials, personal data and proprietary memory.

Redact account/Steam/EOS IDs, usernames, invite/session tokens, addresses and absolute
user paths. Use stable placeholders so states can be compared. Do not submit saves,
executables, full SDK dumps, binary crash dumps or other players' personal data.
Logs and dumps remain local by default; share only reviewed text excerpts when ready.

Conclusion: code and mock behavior are reviewable; actual runtime access, property
availability, safe scheduling, campaign preservation and feasibility remain unknown.
Next smallest experiment is the two-menu baseline after installation, followed by
evidence review and staged campaign/native-private-lobby capture.

Targeted follow-up: revision 0.0.1-poc01.1 resolved META_BaseMission and read one delegate field, then failed and disabled requests. No hitch reported. Nil-continuation repair 0.0.1-poc01.2 is prepared; see [failure report](001-targeted-metadata-failure.md). Overall POC remains PARTIAL.

Latest follow-up: [001-T2](001-metadata-wrapper-limit.md) read 25 class fields without hitch, then failed at unsupported UFunction iteration. Revision .3 explicitly skips function fields; wrapper-aware retest pending. Overall POC remains PARTIAL.

Latest result: [001-T3](001-wrapper-aware-success.md) completed the configured metadata capture: all ten lookups, 25 class fields, seven explicit skips, zero errors, 4 ms CPU. Class field declarations match previous launch. Overall POC remains PARTIAL pending typed signatures, campaign/private-lobby evidence and save/lifetime checks.

Next evidence gap: typed declarations. [Test 001-S](001-sdk-declarations.md) stages one isolated local SDK export with forced asset preloading off and POC disabled. No native export has run yet; POC status remains PARTIAL.

SDK [001-S results](001-sdk-results.md) produced typed declaration leads and exporter was disabled. A name-only [instance probe](001-instance-candidates.md), revision .4, is prepared to compare menu/campaign/private-lobby objects. First menu test pending; overall POC stays PARTIAL.

2026-11-26: [first instance menu result](001-instance-menu-results.md) found four candidates with zero errors in 61 ms CPU; five later queries not attempted. Next unchanged-probe capture is normal native private lobby if solo hosting is supported. No mission launch, public matchmaking or campaign mutation.

2026-11-26 lobby result: [001-I2](001-instance-lobby-results.md) observed MultiplayerMenu/BP_GameMode_Menu_C and unchanged game-instance name string, zero errors. Query budget stopped after two targets; private-session creation/joining not verified. [.5 resumable capture](001-resumable-instances.md) is prepared to reach later targets without raising budget. Overall PARTIAL.

Latest .5 [lobby results](001-resumable-lobby-results.md): all nine targets found in a complete cycle, zero errors. Mission candidate belongs to QuickMissionsDatabase; quickplay managers are not campaign data. Refreshed backup verified and existing disposable campaign confirmed. Next: [city-map capture](001-campaign-city-map.md), unchanged probe and fresh process; overall PARTIAL.

[Disposable city-map results](001-campaign-city-map-results.md) cover all nine candidates without errors, but first mission remains database-owned. User requested one-press future captures; [.6 procedure](001-one-press-cycle.md) implements bounded delayed continuation and awaits native menu smoke test. No further manual multi-press batches requested. Overall POC remains PARTIAL.

[One-press menu test passed](001-one-press-menu-results.md): exactly one cycle, nine queries, three windows, zero errors in 2.16 seconds reported elapsed. Maintainer confirms vanilla heist/save-reload baseline on current build. Next: [solo campaign mission lifecycle](001-campaign-mission-lifecycle.md), one key per accessible stable state. Overall PARTIAL.
