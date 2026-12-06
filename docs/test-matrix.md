# Test matrix

Frozen at 2026-11-30: this matrix covers the Phase 0 probe checks only. Results
since then (experiments 004–014) are in each note in `docs/experiments/`, with
the open items per issue in [HANDOFF.md](HANDOFF.md).

POC 01 runtime access passed. Runtime passes below cover only the stated narrow
checks, not campaign-hosting feasibility or production readiness.

| Check | Prerequisites | Expected result | Actual / evidence |
|---|---|---|---|
| Campaign-selected private Gas Station and Continue | .3.5 host, exact campaign job, disposable and backed-up profiles, one guest | Both win the exact private counterpart. Host resumes the same original career with the job pending | **Partial**. Same job reported. Paired captures for the combined run are pending. [003-B3](experiments/003-campaign-quickplay-round-trip.md) |
| Native heist start and result processing | Installed build 25106786 assets and existing local decoder | Identify the transfer handoff and what the campaign return processor requires | **Pass offline**. Launch sequence and return body decoded. Runtime result ownership and lifetime open. [Cooked check](experiments/003-campaign-quickplay-round-trip.md#offline-result-transport-check--2026-11-30) |
| Gas Station campaign launch trace | `0.0.2-poc02.16`, verified backup, disposable campaign with Gas Station | Capture exact preparation definition, opening objectives, five observer summaries and any event windows | **Partial**. Normal gameplay, five zero counters, three failed removal requests. [003-A1 results](experiments/003-campaign-launch-results.md) |
| Campaign launch metadata | `0.0.3-poc03.1`, verified backup, stable menu and heist preparation | Bounded guarded lookup of widget, framework and networking functions | **Pass for metadata**. Same five targets, 11 and 23 ms, zero errors. [003-A2](experiments/003-campaign-launch-metadata-results.md) |
| Active world network evidence | `0.0.3-poc03.2`, verified backup, disposable campaign, private session | Qualify current world and record driver and connection presence by state | **Pass for comparison**. Private quickplay had an EOS driver. MainMenu and campaign had none or invalid. The disposable career ended. [003-A3](experiments/003-active-world-network-results.md) |
| Standalone status | `0.0.3-poc03.3`, verified backup, main menu and solo private quickplay | Guard one Kismet boolean query after world qualification | **Pass for controls**. Main menu true, 13 ms. Quickplay false, 7 ms. [003-A4](experiments/003-standalone-world-results.md) |
| Gas Station standalone status | `0.0.3-poc03.3`, fresh disposable career and selected Gas Station | Join the preparation definition to the developer-reported gameplay capture | **Pass for campaign mode**. True, driver null or invalid, 14 ms. [003-A5](experiments/003-gas-station-standalone-results.md) |
| Native quickplay lobby configuration | `0.0.3-poc03.4`, backed-up saves and one private Shops lobby | Capture exact definition, three config enums and five function owners and raw flags | **Pass**. Strip Mall Downtown Canal and exact Gas Station each returned private settings. Five runtime flags match cooked exports. [003-B1](experiments/003-quickplay-lobby-configuration-results.md), [003-B2](experiments/003-native-two-player-control-results.md) |
| Private two-player quickplay control | `0.0.3-poc03.4` host, verified backup, one invited guest | Capture the lobby definition, then both players join, load and reach results and return | **Pass**. Both players won the exact Gas Station counterpart and returned to Missions without a lobby. [003-B2 results](experiments/003-native-two-player-control-results.md) |
| .17 offline priority | Existing local Lua 5.4/Lupa | Preparation cannot starve launch; promotion/running/cancel cases | **Pass**, 314 total mocks / five added |
| .17 reserved launch state | Fourteen-file .17 deployment, fresh backup | StartMission-correlated launch-kind window under unchanged bounds | **Pass for window execution and removal requests**. 40/15 ms, both readers absent in both windows, zero errors. [001-L5 results](experiments/001-priority-capture-results.md) |
| Stock mission table mapping | Steam 25106786 cooked packages and local Python 3.14 | Compare exact definition IDs and nested FPS classes | **Pass offline**. Resolved both previously observed IDs and a separate jewelry candidate. [Source review](experiments/001-mission-table-source-review.md) |
| Jewelry definition selection | Installed .17, fresh backup, both jobs accessible through normal UI | Two exact IDs in one launch using F8 with no mission start | **Partial**. Exact jewelry lobby ID and substitute campaign gas station ID; 12 stages, zero errors. [001-N4 results](experiments/001-stock-pair-confirmation-results.md) |
| POC-disabled save comparison | Verified .17 activation off and fresh backup | Compare save writes without the probe | **Pass for startup and path comparison**. The same six paths changed, exact UI equivalence and semantics unverified. [001-R1 results](experiments/001-disabled-save-control-results.md) |
| Gas station definition pair | Preserved campaign ID, installed .17, private Shops lobby | Exact expected lobby ID for one F8 batch | **Pass**. Shops yielded the exact ID, all six stages completed and zero errors. [001-N5 results](experiments/001-gas-station-lobby-results.md) |
| POC 02 offline campaign state | Local Lua 5.4/Lupa | Guarded reads, private cache comparisons, mission and tile JSON, and display crew IDs | **Pass**, 382 total mocks |
| Campaign day and balance | `0.0.2-poc02.1`, verified backup, stable disposable map | No menu values, two matching map snapshots and UI comparison | **Pass**. Day 1 and balance 135000 twice. UI displayed 135k. [002-A results](testing/002-day-balance-results.md) |
| Campaign crew counts | `0.0.2-poc02.2`, verified backup, map and preparation | Qualify arrays and compare with displayed crew | **Pass for lengths**. Roster five in both, on-job zero with two visible preparation picks. [002-B results](testing/002-crew-counts-results.md) |
| Preparation slot IDs | `0.0.2-poc02.3`, verified backup and disposable map | Sample active preparation slot IDs and suppress reads after cancellation | **Partial**. Found root field, hit cap before reading it. [002-C results](testing/002-preparation-slots-results.md) |
| Preparation metadata cutoff retest | `0.0.2-poc02.4`, verified backup and disposable map | Stop once required metadata qualifies, then check active slot IDs and map controls | **Partial**. Read menu pointer. Guard rejected class before screen lookup. [002-C2 results](testing/002-preparation-retest-results.md) |
| Preparation widget metaclass retest | `0.0.2-poc02.5`, verified backup and disposable map | Qualify cooked widget classes and compare empty and selected slots | **Partial**. Menu class qualified. No valid active-screen pointer in four samples. [002-C3 results](testing/002-widget-metaclass-results.md) |
| Owned preparation widget | `0.0.2-poc02.6`, verified backup and disposable map | Read owned selection cache for empty, filled and map states | **Pass for slot reads**. Filled `224,3,255,255`. Cancellation unverified. [002-C4](testing/002-owned-selection-results.md) |
| Preparation character tags | `0.0.2-poc02.7`, verified backup and disposable map | Sample tags and compare a confirmed map return | **Pass for tag read**. Filled slots returned `None`. Map return unverified. [002-D](testing/002-slot-tags-results.md) |
| Preparation character IDs | `0.0.2-poc02.8`, verified backup and disposable map | Compare linked character IDs and capture a confirmed return to map | **Partial**. Both attempts sampled empty slots and rejected a busy request. [002-E results](testing/002-character-ids-results.md) |
| Focused preparation capture | `0.0.2-poc02.9`, verified backup and disposable map | F7 reads slots first and the selected job after one delay | **Pass for F7 and cancellation**. Character pointers unavailable. [002-E2 results](testing/002-focused-character-ids-results.md) |
| Career cache presence and slot match | `0.0.2-poc02.10`, verified backup and disposable map | Qualify world ownership and report booleans for filled cache and ID presence | **Pass**. No campaign on fresh menu. Filled, slot match and ID present on map. [002-F results](testing/002-career-cache-results.md) |
| Cached ID scope | `0.0.2-poc02.11`, verified backup and disposable map | Compare career ID to account and quickplay IDs without logging raw values | **Pass**. Both differed. [002-G results](testing/002-id-scope-results.md) |
| Career ID across Continue | `0.0.2-poc02.12`, same disposable run, map and menu | Baseline, no-campaign gap, then a private equality comparison | **Pass for comparison**. The ID changed. [002-H results](testing/002-career-revisit-results.md) |
| Selected mission descriptor | `0.0.2-poc02.13`, verified backup, preparation and map | One versioned row in preparation and no row after cancel | **Pass for Strip Mall**. [002-I results](testing/002-mission-descriptor-results.md) |
| Linked paperdoll crew IDs | `0.0.2-poc02.14`, verified backup, preparation and map | Candidate generic ID after matching actor backlink and enum | **Partial**. Map passed. Filled capture stopped on the subclass. [002-J results](testing/002-paperdoll-crew-results.md) |
| Campaign paperdoll subclass | `0.0.2-poc02.15`, verified backup, two filled preparations and a map control | Class and inherited fields qualify before reading candidate IDs | **Partial**. Class and fields qualified; backlink unavailable in both samples. [002-J2 results](testing/002-paperdoll-subclass-results.md) |
| Display crew IDs and selected mission tile | `0.0.2-poc02.16`, verified backup, preparations and map | Repeat candidate ID and tile data in preparation, no new rows on map | **Pass for tile and same-slot IDs**. The fourth batch mixed selection states. [002-K results](testing/002-display-crew-mission-tile-results.md) |
| Export campaign snapshots | Python, one .16 UE4SS log | Join valid records and exclude contradictory batches | **Pass**. Seven fixture tests and the 002-K log produced two selected, one map and one mixed batch. |
| Ace across preparation slots | Same .16, two F7 requests in one preparation | Compare candidates in slots 2 and 3 | **Pass**. Both returned ID 2. [002-K2 results](testing/002-display-crew-slot-move-results.md) |
| Closed account and career comparison | Verified local save copies, Steam 25106786, bounded Python reader | Compare attempt count across known runs and corroborate crew and mission fields | **Pass for the tested copies**. Attempts 5 and 6, saved Ace ID 2, two saved missions matched. [002-S results](testing/002-saved-campaign-results.md) |
| Gas Station live descriptor | Same .16, verified backup, Gas Station preparation | Compare one live snapshot to saved and cooked rows | **Pass**. Captured fields match; exact lobby definition mapped; crew slots empty. [002-L results](testing/002-gas-station-descriptor-results.md) |
| .16 offline event capture | Existing local Lua 5.4/Lupa | Primitive handoff, deferred reads, shared deadlines, coalescing/caps, cancel/error/lifetime contracts | **Pass**, 309 total mocks / 25 added |
| .16 event-timed state | Fourteen-file deployment, fresh backup, normal private launch | Observed helper signals queue guarded readers; explicit results/partial/cancel and detach | **Pass for early reads/removal requests**, 38/22 ms, null FPS/NO_ID; StartMission capped; [001-L4 results](experiments/001-event-capture-results.md) |
| .15 offline script batch | Existing local Lua 5.4/Lupa | All-target preflight, unsafe rejection, rollback/budgets, cap/summary and failure contracts | **Pass**, 284 total mocks / 32 new |
| .15 five-helper call comparison | Thirteen-file deployment, fresh backup, normal private launch | Five guarded script registrations, target call counts/zero evidence and removal requests | **Pass for setup/delivery/removal requests**, three quickplay helpers once each; both GameInstance targets zero; gameplay/no problems confirmed; [001-L3 results](experiments/001-script-observer-results.md) |
| .14 offline host observer | Existing local Lua 5.4/Lupa | Opt-in registration, no argument reads/retention, exact metadata, caps and failure/removal guards | **Pass**, 252 total mocks / 22 new |
| .14 normal HostFromLobby observation | Twelve-file deployment, fresh backup, normal private multiplayer launch | Arm, count/zero-call evidence and explicit detach request without unexpected effects | **Pass for registration/removal request**, zero callbacks during reported gameplay, no problems; delivery unexercised; [001-L2 results](experiments/001-host-observer-results.md) |
| .13 offline launch contracts | Local Lua 5.4/Lupa | Four metadata targets, guards/budgets/failures and entrypoint routing | **Pass**, 230 total mocks, 33 new; no hook behavior simulated |
| .13 native launch metadata | Eleven-file deployment, main menu, stable backup | Declaring owners/raw flags/API presence or explicit partial/error; observer remains blocked | **Pass for one metadata capture**, four owners/raw flags in 3 ms, six stages/zero diagnostic errors; hooks/arguments unexercised; [001-L1 results](experiments/001-launch-contract-results.md) |
| .12 offline menu descriptor | Local Lua 5.4/Lupa | Owned pointer, schema/class, ID/map/conversion and failure guards | **Pass**, 197 total mocks, 40 new |
| .12 owned menu descriptor | Ten-file deployment, private lobby/mission-info panel | Actual class/owner/FPS ID/map or explicit missing/null/partial | **Pass for execution/root inspection**, 12 stages/zero errors/no problems reported; NO_DATA twice; downstream reads NOT_EXERCISED; [001-N3 results](experiments/001-menu-mission-descriptor-results.md) |
| .11 offline mission context | Local Lua 5.4/Lupa | Exact generated key, ancestry, guards/failures, six-stage entrypoint | **Pass**, 157 total mocks, 27 new |
| .11 native mission context | Nine-file deployment, fresh backup, normal private session | Lobby/gameplay/return ID family or explicit absence/truncation | **Pass for diagnostics/native inspection**, 18 stages/zero errors; three NO_ID results; one human/failed mission confirmed. FPS mapping unresolved; [001-N2 results](experiments/001-instance-mission-context-results.md) |
| .10 offline native-descriptor contracts | Local Lupa 2.6 / Lua 5.4 | Exact fields/owner, class ancestry, mapped struct, failure/budget/null guards and five-stage entrypoint | **Pass**, 130 total mock cases, 31 new; no native safety claim |
| .10 native descriptor comparison | Verified eight-file deployment; disposable campaign/private lobby | Exact reflection/owner and actual IDs or explicit negative outcomes in one launch | **Pass for reads/execution**, two five-stage captures, zero diagnostic errors; lobby definition ID read, FPS class null; mapping **PARTIAL**; [001-N1 results](experiments/001-native-descriptor-results.md) |
| Offline diagnostic suites | Lua 5.4, mocked adapters | Guards, budgets, wrapper limits and failure paths | **Pass**, 49 cases at .6 preparation; development.md |
| Distribution/layout inspection | Exact CB archive | Identify version/settings/layout | **Pass** for inspection; compatibility.md |
| Vanilla menu | Installed unmodded game | Reach menu and exit | **Pass**, maintainer report |
| Vanilla campaign/save baseline | Disposable campaign, current build | Mission/results/save-reload | **Pass, maintainer-confirmed 2026-11-26**; detailed outcome/log comparison not supplied |
| Loader installation | Closed game, no conflicts | Hash-matched files, utilities off | **Pass**, 22 staged hashes, original executable unchanged |
| Loader-only menu | Loader installed, no mods | Event loop, no reported fatal error | **Pass for one run**, experiments/001-loader-baseline.md |
| Initial POC startup | POC only | BOOT/READY, Lua version | **Pass**, Lua 5.4 observed |
| Broad menu scans | Initial probe | Completed markers and explicit limits | Two partial captures, zero errors, 272/283 ms CPU, small hiccup; experiments/001-menu-scans.md |
| Targeted .1 metadata | Menu | Field enumeration | **Fail** after first field; experiments/001-targeted-metadata-failure.md |
| Targeted .2 class metadata | Nil continuation, menu | Multiple fields | 25 fields across 3 classes, then **Fail** on unsupported UFunction iterator; experiments/001-metadata-wrapper-limit.md |
| Targeted .3 metadata | Wrapper-aware probe | Explicit skips, no errors | **Pass for configured capture**, 10 lookups / 25 fields / 7 skips / 0 errors / 4 ms CPU; experiments/001-wrapper-aware-success.md |
| Class field reproducibility | .2/.3 logs | Matching declarations | **Pass**, all 25 field rows match; no value/lifetime claim |
| SDK export callback setup | Only bundled SDK key | One CTRL+H binding, no startup export | **Pass**, staged Lua mock routing check |
| Local SDK export | Menu, forced preloading off | Generated declarations without crash | **Pass**, 3,958 files / 9,458,280 bytes / 5.2967432 seconds, no pause reported; experiments/001-sdk-results.md |
| Save backup copy | Closed game, actual Saved Games root | Stable source and matching copy | **Pass for copy only**, 93 files / 627,494 bytes; restoration/Cloud behavior untested |
| .4 instance menu | Name-only probe | Candidates/absence and explicit budget | **Partial**, 4 found / 0 errors / 61 ms CPU, five targets unqueried; experiments/001-instance-menu-results.md |
| Native private-lobby capture | Normal UI, private session, no mission | Compare candidate classes/context and solo hosting availability | **Partial**, MultiplayerMenu/BP_GameMode_Menu_C, 2 found/0 errors/57 ms reported time, seven unqueried; experiments/001-instance-lobby-results.md |
| Ordinary-heist preparation/gameplay/terminal results | Disposable data, .6 probe | Query coverage and actual outcome path | **Pass for three query cycles**, zero errors; loss/Baker death/campaign end, no map return or other problems; [001-M1 results](experiments/001-heist-loss-results.md) |
| Nonterminal ordinary-heist city-map return | Surviving disposable campaign | Native return observation | Not run; previous campaign finished |
| Turf-war preparation/gameplay/results/return | Disposable campaign, .6 one-press probe | Nine queries per state, no errors | **Pass for query coverage only**, four cycles, win/no hitches/unexpected changes reported; [001-T1](experiments/001-turfwar-lifecycle-results.md) |
| Disabled-mod regression | Closed-game deactivation | Normal startup, no fresh BOOT | **Pass for startup**. [001-R1 results](experiments/001-disabled-save-control-results.md) |
| Save restoration and Cloud handling | Verified copy, controlled disposable data | Recover expected state | Not run; required before experimental writes |
| Two-human campaign loop | POCs 01–06 and tester | Correct results, save/reload, second mission | Deferred to POC 07 |

Next is the [POC 02 day/balance read contract](experiments/POC-02.md).
A matching class name is not proof of current-world authority, session membership
or object identity. Unqueried targets are not absent. Raw logs/headers/saves stay local.

Resumable .5 runtime completed full lobby cycle: nine indices exactly once, zero errors; [001-I3 results](experiments/001-resumable-lobby-results.md). Next: [existing disposable campaign city map](experiments/001-campaign-city-map.md). Historical timing values are os.clock deltas, not a CPU utilization claim.

Refreshed save copy 2026-11-26: 101 files / 735,334 bytes / 13 .sav, stable source and all destination hashes match. Restoration/Cloud untested.

| Check | Prerequisites | Expected result | Actual / evidence |
|---|---|---|---|
| Disposable city-map .5 cycle | Confirmed disposable campaign, protected saves | Configured target coverage | **Pass**, nine targets / zero errors; experiments/001-campaign-city-map-results.md |
| One-trigger cycle mocks | Mock timer/game queues | One bounded cycle, no delayed object access, guarded failures | **Pass**, 11 new cases / 49 total |
| Native one-trigger .6 | Menu only, .6 | One key, exactly one final summary | **Pass**, nine queries, three windows, zero errors, 2.16 seconds; experiments/001-one-press-menu-results.md |

| Check | Prerequisites | Expected result | Actual / evidence |
|---|---|---|---|
| .7 owned-job mocks | Lua 5.4 mock wrappers | Guard value reads and fail explicitly | **Pass**, 17 new / 66 total; development.md |
| .7 closed-game deployment | Prior .6 manifest unchanged | Five matching Lua hashes, original EXE/activation | **Pass**, local owned-job manifest and rollback backup |
| .7 menu property/candidate probe | Stable menu, one key | OWNED_FIELD and explicit OWNED_END | **Pass for metadata/no-candidate handling**, NO_MANAGER / 26 ms / no diagnostic errors; [results](experiments/001-owned-job-menu-results.md) |
| .7 owned CurrentJob value | Fresh disposable campaign and backup | Owner/type-guarded pointer read | **Pass for configured access**, map null/invalid, preparation META_MoneyMaking, no errors/hitches; [001-O2 results](experiments/001-owned-job-campaign-results.md) |

| Check | Prerequisites | Expected result | Actual / evidence |
|---|---|---|---|
| Pre-owned-job save copy | Game closed | Stable source / equal backup hashes | **Pass for copy**, 109 files / 825,250 bytes / 12 .sav; restoration untested |
| Fresh campaign owned-job map/prep | All saves confirmed disposable, new backup | Pointer/null and owner evidence | **Observed**, two captures 31/33 ms, UI Polizei-Überfall / Geldmacher-Mission; exact ID unknown |
| Owned job after cancel | Existing preparation, no launch | Explicit retained/cleared result | **Observed retained**, same mission name, 32 ms, no errors/hitches; [001-O3 results](experiments/001-owned-job-cancel-results.md) |

| Check | Prerequisites | Expected result | Actual / evidence |
|---|---|---|---|
| .8 selection mocks | Mock metadata and boolean values | Reject wrong types/failures, preserve false | **Pass**, 72 total including 6 new cases; development.md |
| .8 closed-game deployment | Prior .7 hashes match | Five source matches, rollback, original EXE/activation | **Pass**, local selection-flag manifest |
| .8 prep/cancelled map flag | Same disposable campaign, no launch | Pointer and typed flag or explicit limit | **Pass for configured reads**, true then false, same job name, 41/30 ms, no diagnostic errors; [results](experiments/001-selection-flag-results.md) |

| Check | Prerequisites | Expected result | Actual / evidence |
|---|---|---|---|
| .9 batch/identity mocks | Lua 5.4 and mock wrappers | Guard failures, mappings, scheduling and subclass ID | **Pass**, 99 total; development.md |
| .9 closed-game deployment | Prior .8 hashes unchanged | Seven matching Lua files, rollback, original EXE/activation | **Pass**, local batch manifest |
| .9 multi-state batch/ID | Disposable campaign, solo private lobby | Four bounded attempts per key and explicit outcomes | **Pass for attempts and guarded ID access**, all 12 stages, no diagnostic errors; [001-B1 results](experiments/001-batched-runtime-results.md) |
