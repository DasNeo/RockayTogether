# Compatibility manifest

Updated 2026-12-06. Current builds: RockayBridge 0.18.9, RockayLiveSync 0.5.0,
RockayStoryProbe 0.4.0 and Rockay Together Companion 0.1.0, all run against
Steam build 25106786 with UE4SS-CB 3.0.1 Patch 4 (d935b5b). These are
experiment builds tested by the maintainer (with a guest where the experiment
note says so), not a supported release. Per-build notes are in the
[changelog](../CHANGELOG.md).

## Phase 0 probe (history)

The last probe build `0.0.3-poc03.5` had sixteen matching source and installed Lua
hashes in `.local/deployments/poc03-launch-context-installed.json`. The
executable and UE4SS hashes match Steam 25106786 / UE4SS-CB d935b5b.
The source passed 412 Lua mocks and eight Python tests. The latest live
log is from .3.4. [Pending .3.5 playtest](experiments/003-campaign-quickplay-round-trip.md)

Prior `0.0.3-poc03.4` had sixteen matching source/install hashes in
`.local/deployments/poc03-quickplay-configuration-installed.json`. Steam
25106786, UE4SS-CB d935b5b, settings and activation match the previous setup.
F9 captured private lobby configuration for Strip Mall Downtown Canal and
Gas Station and metadata for five candidates. A native two-player Gas Station
run ended in a win and returned both players to Missions.
[003-B1 results](experiments/003-quickplay-lobby-configuration-results.md),
[003-B2 results](experiments/003-native-two-player-control-results.md)

Prior `0.0.3-poc03.3` had sixteen matching source/install hashes in
`.local/deployments/poc03-standalone-installed.json`. The game and framework
hashes, settings and activation match the previous deployment. The guarded
standalone query returned true at the main menu in 13 ms and false in
private quickplay in 7 ms. Campaign Gas Station returned true in 14 ms.
[003-A4 controls](experiments/003-standalone-world-results.md),
[003-A5 campaign result](experiments/003-gas-station-standalone-results.md)

Prior `0.0.3-poc03.2` had sixteen matching source/install hashes in
`.local/deployments/poc03-world-network-installed.json`. Steam 25106786,
UE4SS-CB d935b5b, settings and activation matched before and after deployment.
F9 sampled three worlds. Private quickplay returned an EOS driver and the
campaign sample returned driver null or invalid.
[003-A3 results](experiments/003-active-world-network-results.md)

Prior `0.0.3-poc03.1` had fifteen matching source/install hashes in
`.local/deployments/poc03-campaign-launch-metadata-installed.json`. Steam build
25106786 and UE4SS-CB d935b5b matched pinned binaries. The .16 observer
reached normal Gas Station gameplay and reported three hook removal failures.
F9 found all five metadata targets at the main menu and preparation.
[003-A1 results](experiments/003-campaign-launch-results.md),
[003-A2 results](experiments/003-campaign-launch-metadata-results.md)

Prior `0.0.2-poc02.16` had fifteen matching source/install hashes in
`.local/deployments/poc02-display-crew-mission-tile-installed.json`. The Steam 25106786
executable, UE4SS-CB d935b5b binaries, settings and activation matched before and
after deployment. All 382 Lua 5.4 mocks pass. Revision .1 verified guarded scalar
reads in [002-A](testing/002-day-balance-results.md). Revision .2 verified the
array wrapper and lengths in [002-B](testing/002-crew-counts-results.md).
Revision .6 verified the owned slot cache in [002-C4](testing/002-owned-selection-results.md).
Revision .7 qualified the actor and world and observed blank tags in
[002-D](testing/002-slot-tags-results.md). The character data and generic ID
probe found both actor pointers unavailable in [002-E2](testing/002-focused-character-ids-results.md).
F7 ran twice in 1,062/1,069 ms. [002-F](testing/002-career-cache-results.md)
verified the career cache and FString reads. [002-G](testing/002-id-scope-results.md)
found different values in the account and quickplay caches. The one-process
revisit observed a different career ID on Continue. [002-H results](testing/002-career-revisit-results.md).
[002-I](testing/002-mission-descriptor-results.md) verified the selected Strip
Mall descriptor and cancellation control. [002-J](testing/002-paperdoll-crew-results.md)
observed the campaign paperdoll subclass.
[002-J2](testing/002-paperdoll-subclass-results.md) verified field metadata and
found the backlink unavailable. [002-K](testing/002-display-crew-mission-tile-results.md)
verified the Strip Mall tile and repeatable same-slot display candidates.
[002-K2](testing/002-display-crew-slot-move-results.md) verified Ace across slots.
[002-S](testing/002-saved-campaign-results.md) read the observed save envelope
for this build offline. [002-L](testing/002-gas-station-descriptor-results.md)
verified Gas Station live and saved fields and the exact lobby definition
join on the same build.

POC 01 baseline .17: fourteen source/install hashes matched
`.local/deployments/poc01-priority-capture-installed.json`; EXE/framework/settings/
activation unchanged. .16 rollback/final log and fresh stable backup (118 files /
739,438 bytes / 13 .sav) retained. 314 mocks pass. .17 ran the reserved launch
window on Steam 25106786 / UE4SS-CB d935b5b. Both readers yielded no FPS class.
[001-L5 results](experiments/001-priority-capture-results.md). The packaged
definition rows are readable offline on this build. [001-N4](experiments/001-stock-pair-confirmation-results.md)
confirmed the jewelry lobby and campaign gas station definition paths.
[001-R1](experiments/001-disabled-save-control-results.md) ran with the POC
disabled. After restoring activation, [001-N5](experiments/001-gas-station-lobby-results.md)
confirmed the exact Gas Station lobby counterpart. POC 01 runtime access passed
for this build and loader combination.
No supported co-op build.

Historical .16: fourteen source/install hashes match
`.local/deployments/poc01-event-capture-installed.json`; EXE/framework/activation/
settings unchanged. .15 rollback/001-L3 log and fresh stable hash-verified backup
(117 files / 745,082 bytes / 13 .sav) are retained. 309 mocks pass. New event-timed
native reads NOT_RUN. Latest runtime evidence: three .15 quickplay callbacks,
five removal requests, no errors/truncation, gameplay/no problems confirmed.
This does not verify arguments/thread/FPS mapping. Next [001-L4](experiments/001-event-capture.md).

Historical .15: thirteen source/install hashes match
`.local/deployments/poc01-script-observer-installed.json`. Candidate EXE/framework,
activation/settings unchanged. .14 rollback/001-L2 log and a fresh stable verified
backup (116 files / 750,662 bytes / 13 .sav) are retained. 284 mocks pass; new
five-helper metadata/dispatch/removal behavior NOT_RUN. Latest runtime: .14 script
registration/removal request, zero callbacks, gameplay/no problems confirmed.
Source/mocks do not prove delivery. Next [001-L3](experiments/001-script-observer.md).

Historical .14: twelve source/install hashes match
`.local/deployments/poc01-host-observer-installed.json`; candidate game/framework
hashes, activation and settings unchanged. Prior .13 scripts/001-L1 log and fresh
hash-verified backup (115 files / 755,901 bytes / 13 .sav) are retained locally.
252 mocks pass. Optional HostFromLobby script registration/dispatch/removal are
NOT_RUN; argument/native observation remains gated. Metadata observations from
.13 do not prove hooks safe. Next: [001-L2](experiments/001-host-observer.md).

Historical .13: Steam 25106786 / UE4SS-CB Patch 4 d935b5b remain the candidate.
Eleven source/install hashes match `.local/deployments/poc01-launch-contract-installed.json`;
EXE/framework/settings/activation remain unchanged. Prior .12 scripts/log and a
fresh stable save backup (114 files / 762,170 bytes / 13 .sav) are retained locally.
230 prior mock cases pass. One .13 main-menu batch now observes GetFunctionFlags,
declaring-owner checks and hook API presence: four functions, launch stage 3 ms,
six stages/zero diagnostic errors. Hook registration/cleanup remain unexercised.
See [001-L1 results](experiments/001-launch-contract-results.md). No supported co-op build.

**Prior runtime-tested revision:** .12 completed two six-stage lobby/mission-info captures without diagnostic errors; no problems reported. Owned MissionData returns NO_DATA twice; downstream descriptor/class/schema/text/ancestry boundaries NOT_EXERCISED. [001-N3 results](experiments/001-menu-mission-descriptor-results.md). Historical .12 baseline: ten hashes and 197 mocks. World-context 54/52 ms exceeds soft 50 ms. No supported co-op builds.

As of 2026-11-26 (Phase 0): limited diagnostic testing; no campaign co-op builds yet.

.12 deployed with game closed: ten source/install/manifest hashes match
`.local/deployments/poc01-menu-descriptor-installed.json`. EXE/framework hashes,
activation and settings unchanged. .11 rollback/log/mods.txt retained under
`.local/deployments/poc01-before-menu-descriptor/`. Fresh pre-menu-descriptor
backup: 113 files / 768,813 bytes / 13 .sav; source-before/source-after/destination
hashes equal. No restoration or agent game launch. Root read now observed in
[001-N3 results](experiments/001-menu-mission-descriptor-results.md), no valid
descriptor returned; downstream wrapper compatibility remains untested.

.11 deployed with game closed on 2026-11-26: nine source/install hashes match
`.local/deployments/poc01-instance-context-installed.json`. EXE/framework hashes,
activation and settings unchanged. Prior .10 scripts/log/mods.txt are preserved
under `.local/deployments/poc01-before-instance-context/`. Fresh verified save
backup: pre-instance-context-2026-11-26, 112 files / 774,317 bytes / 13 .sav;
source-before/source-after/destination hashes equal. No restore or game launch
performed by agent. [001-N2 results](experiments/001-instance-mission-context-results.md)
now observe the root field/owner/mapping and three NO_ID outcomes; nested class
ancestry remains untested because no valid class returned.

.10 deployed with game closed on 2026-11-26. All eight installed Lua hashes match
source and `.local/deployments/poc01-native-descriptor-installed.json`. EXE,
UE4SS.dll, dwmapi.dll hashes match the recorded baseline; activation/settings are
unchanged, POC only. Prior .9 scripts/log/mods.txt preserved under ignored
`.local/deployments/poc01-before-native-descriptor/`. No game launch performed by
agent; maintainer's [001-N1 results](experiments/001-native-descriptor-results.md)
now cover these specific reads. Mapping, invocation and mission behavior remain unverified.

| Component | Candidate / evidence | Local runtime status |
|---|---|---|
| Game | Steam appid 2933080; build ID 25106786 | Vanilla main-menu startup confirmed by maintainer |
| Framework | UE4SS-CB distribution label 3.0.1 Patch 4; runtime banner 3.0.1 Beta #0, Git d935b5b | One loader-only menu run observed; no reported errors |
| Engine | Loader detects 4.27 | Loader observation, not independent source/build verification |
| POC | 0.0.1-poc01 | BOOT/READY and two partial menu scans; zero scan errors |
| Lua | Probe uses Lua 5.4-compatible syntax | Runtime reports Lua 5.4 in BOOT log |
| Test bridge | Lupa 2.6, `lupa.lua54`, Python 3.14.3 | 35 mock cases passed for .4 preparation |

Installed executable observed on 2026-11-25:
`<GAME>/CrimeBoss/Binaries/Win64/CrimeBoss-Win64-Shipping.exe`, 124,512,256 bytes,
SHA256 `BA3FC33EADE72E89293A13E6FCC549F4C765098AD1B66F5D73E39AEDF3A3BDF9`.
FileVersion/ProductVersion metadata are blank; displayed game version is still unknown.
Build ID comes from matching local Steam app manifest, not an online inference.
Before deployment no UE4SS/dwmapi/xinput loader or mod activation files were found.
The maintainer subsequently confirmed vanilla main-menu startup and exit.
No CrimeBoss process was running during installation.

Archive downloaded from the distribution's download link on 2026-11-25:
`UE4SS-CB.zip`, SHA256
`A9F31C3BE756A0753F87E22C057940B57B044B15E5EB73713044656AA4894C88`.
This identifies inspected bytes, not a publisher signature or compatibility proof.
Archive retained only under ignored `.local/`. Its 22 files are now installed
beside the executable, with `Mods/mods.txt` changed to disable every bundled mod.
All installed files match the staged hashes. The original game executable hash
is unchanged. No game launch or binary execution was performed by the agent.

Installed DLL SHA256 values:
- `UE4SS.dll`: `8AC18FBFFC1EF96B0662D4A2D537B3F224C26D65CAABA7989A9404C566102B26`
- `dwmapi.dll`: `CE596412BEFA68C30B7F88F65BEB77D9BDAD55E9B96A276A5A9CF690C63F24BB`

Local rollback inventory: `.local/poc01-loader-manifest.json` records all 22 added
files and hashes. No existing destination files were overwritten.

Loader-only run 001 on 2026-11-25 reached `Event loop start`; all 10 bundled mods
reported disabled. No standalone error/warning/failed/fatal/exception entries found.
Actual log path is `<GAME>/CrimeBoss/Binaries/Win64/UE4SS.log`. The maintainer reports
menu/exit completed. This is one startup observation, not campaign/travel compatibility.
See experiments/001-loader-baseline.md for sanitized evidence.

POC is now the sole enabled mod (`RockayTogetherPOC01 : 1`); both installed Lua
hashes match repository sources. Original mods.txt is backed up locally in
`.local/evidence/001-mods-before-poc.txt`. First menu startup logged BOOT/READY and Lua 5.4 at raw log timestamp 18:18:48, without reported errors. Two partial menu scans completed: 272.0/283.0 ms CPU, zero errors, identical 240 emitted names; small hiccup reported. See experiments/001-menu-scans.md.

Archive evidence: flat root `dwmapi.dll`, `UE4SS.dll`, `UE4SS-settings.ini`, `Mods/`;
ModsFolderPath defaults to DLL-directory/Mods. README says extract beside
GameName/Binaries/Win64. GUI/console and hot reload are disabled by supplied settings.
Several utility mods are nevertheless enabled in supplied `Mods/mods.txt`; disable
all for the initial loader-only run. POC uses its own keybind and needs none of them.

Record for every run: date, Steam build ID, in-game version, exe version/hash,
framework archive hash/version, UE4SS.dll hash and loader banner, POC file hashes,
Windows version, enabled mods/settings and state/scan ID. Keep absolute paths and
account IDs local. Do not assume current upstream 4.0.0 docs describe this fork.

Unknown builds have no permission to mutate game state: the POC contains no
mutating features at all. Future experiments require a separate reviewed capability
record. Known runtime failures: none observed during loader/POC startup; capped menu scans completed, but campaign behavior remains untested.

Historical source revision: 0.0.1-poc01.1, targeted metadata mode. At that point prior successful scans applied only to 0.0.1-poc01, and installed-fork StaticFindObject/property enumeration remained untested. Candidate API evidence and scope: experiments/001-targeted-metadata.md.

Metadata revision deployed with game closed on 2026-11-25. All three installed
Lua hashes match sources; old runtime_access.lua is unchanged. Only POC remains
enabled; game executable hash unchanged. No game launch performed by the agent.
Prior scripts/config/log are backed up under ignored
`.local/deployments/poc01-before-metadata/`; current hashes are in
`.local/deployments/poc01-metadata-installed.json`. Runtime test remains pending.

Known targeted failure on build 25106786: revision 0.0.1-poc01.1 errors after one field and disables requests; no hitch reported. First observed class is Common_Data.META_BaseMission, first field OnMetaMissionExpired / MulticastInlineDelegateProperty. Revision 0.0.1-poc01.2 uses nil continuation; compatibility pending retest. See experiments/001-targeted-metadata-failure.md.

Revision .3 deployed with game closed; three installed Lua hashes match repository sources and original game executable is unchanged. Previous revision/log retained at `.local/deployments/poc01-before-wrapper-fix/`; hash inventory at `.local/deployments/poc01-wrapper-fix-installed.json`. No game launch performed by agent.

Successful .3 capture: experiments/001-wrapper-aware-success.md. Class field metadata reproduced across .2/.3 launches; .3 completes with explicit missing-signature coverage. No new hitch measurement supplied for this run. Only menu behavior is tested.

Instance revision .4 deployed with game closed; four installed Lua hashes match sources, POC is sole enabled mod, SDK utility disabled, game executable hash unchanged. Previous scripts/log: `.local/deployments/poc01-before-instances/`; new hash inventory: `.local/deployments/poc01-instances-installed.json`. First instance-query runtime test pending.

2026-11-26 recheck: Steam build 25106786, executable SHA256 unchanged, four installed Lua hashes match .4 deployment inventory. First menu instance result: experiments/001-instance-menu-results.md. No absence conclusion for five unqueried targets.

.5 deployed 2026-11-26 with game closed; four Lua hashes match sources, POC sole enabled mod, executable unchanged. Prior scripts/log: `.local/deployments/poc01-before-resumable/`; new inventory: `.local/deployments/poc01-resumable-installed.json`. Resumable runtime batch pending.

.5 runtime lobby coverage: indices 1–9 completed across four captures (57/56/54/39 ms reported clock durations), zero errors; fifth capture began next cycle. No missing/absent/default hints. Full results and limitations: experiments/001-resumable-lobby-results.md. Code/framework unchanged for next campaign capture.

.6 deployed 2026-11-26 with game closed: four Lua hashes match source, POC only, original game executable unchanged. Prior scripts/map log: `.local/deployments/poc01-before-autocycle/`; new hashes: `.local/deployments/poc01-autocycle-installed.json`. Native single-trigger/timer smoke test pending.

.6 native timer/menu result on 2026-11-26: exactly one cycle, 9 checked/6 found/3 absent/0 errors, 3 windows, reported elapsed 2160 ms. No native thread-identity instrumentation or mission-state compatibility claim. Results: experiments/001-one-press-menu-results.md.

2026-11-26 menu follow-up: maintainer confirms no problems and game closed.
New pre-owned-job-003 backup contains 109 files / 825,250 bytes / 12 .sav; stable
source and matching destination hashes. Maintainer confirms all existing saves
disposable. Next [001-O2 map/preparation](experiments/001-owned-job-campaign.md);
no code/config change or restoration.
