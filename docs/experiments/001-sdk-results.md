# Test 001-S results — Local SDK and declaration leads

- Date / game / framework: 2026-11-25; Steam 25106786; UE4SS-CB 3.0.1 Beta #0
  d935b5b; bundled CXX exporter, only CTRL+H enabled, POC disabled during run.
- Steps: normal Steam launch to menu, CTRL+H once, wait, remain at menu. Maintainer
  reports no pause, then confirms game closed for configuration restoration.
- Expected result: local headers and completion log; no asset preloading.
- Actual result: **Pass for local export/declaration access**. Log reports SDK
  generation from raw timestamp 18:46:54 to 18:46:59, duration 5.2967432 seconds.
  Output: 3,958 files, 9,458,280 bytes under
  `<GAME>/CrimeBoss/Binaries/Win64/CXXHeaderDump/`. No standalone error/warning/
  failed/fatal/exception entries found. No pause reported; asynchronous operation
  and generation duration do not establish a wall-clock hitch measurement.
- Evidence: `.local/evidence/001-SDK-export-UE4SS.log`, 27,115 bytes, SHA256
  `3E2D468B3CBDC9F558FC6E54C4980BEAC929BC7FFCF76AB41B78D7D0DA132471`.
  File/hash manifest: `.local/evidence/001-SDK-header-manifest.json`.
  Canonical manifest SHA256:
  `2CD8BA6A4562C9B83F2E072B718BF4916ABB1C1CF2FB8FB940A8BA8DD365D525`.
  Canonical input is sorted relative filename, byte count and uppercase file hash,
  tab-separated per line, joined with newline and UTF-8 encoded without final newline.
- Cleanup: exporter disabled, original Keybinds script/mods.txt/settings hashes
  restored; POC .3 sole enabled mod at restoration. Game executable unchanged.
  Raw headers remain local; no full SDK copied into tracked source.
- Follow-up: prepare name-only instance queries for menu/campaign/private lobby.
  Do not invoke launch/result/save functions based on declarations alone.

## Minimal observed declarations

These are generated reflection declarations, not original source or verified call
contracts. References are relative to the local export; offsets are intentionally
omitted. No declaration listed below was invoked.

| Owner / local reference | Generated declaration |
|---|---|
| Common_Data.hpp:3956, UMETA_BaseMission | `TSubclassOf<UMETA_MissionID> GetId();` |
| Common_Data.hpp:3958, UMETA_BaseMission | `FMETA_MissionDatabase GetFullInfo();` |
| Common_Data.hpp:3942, UMETA_BaseMission | `void GetParameters(TMap<FGameplayTag, int32>& Parameters);` |
| Common_Data.hpp:3949, UMETA_BaseMission | `void GetMapSettings(EIGS_HubBackdropTypes& outHubBackdropType);` |
| Common_Data.hpp:3945, UMETA_BaseMission | `EMETA_JobResult GetMissionResult();` |
| CrimeBossMeta.hpp:1441, UIGS_CrewManagerBaseComponent | `UMETA_Character* GetHeisterByID(EIGS_CharacterID ID, int32 UniqGenericId);` |
| BF_FrameworkBase.hpp:2231, UIGS_ProgressionManager | `FIGS_ProgressionResult ProcessMissionResult(FIGS_MissionResult& inMissionResult, float inAdditionalPoints);` |
| BF_FrameworkBase.hpp:1896, UIGS_GameInstanceFramework | `void StartMission(const UObject* inWCO, TSubclassOf<UIGS_BaseMissionObject> inMissionID);` |

Generated `class` elaborations were omitted from table types for readability;
type names and reference/const semantics are preserved. Direction flags, runtime
ownership, thread, initialization, lifetime and safe argument values remain unknown.

Observed declaration chain:

- `FMETA_MissionDatabase.MissionInfo` has type `FMETA_FPSMissionRowInfo`.
- Its `FPSMissionInfo` has type `FMETA_FPSMissionInfo`.
- `FMETA_FPSMissionInfo.FPSMissionID` has type `TSubclassOf<UIGS_BaseMissionObject>`,
  matching the framework StartMission argument type. The same struct also declares
  Scenario, lighting, difficulty/heat and Parameters fields.
- `UMETA_MissionID` is declared in PaybackDefinitions.hpp, not Common_Data.hpp.

Inference: a descriptor-to-framework mission bridge has a concrete type-level lead.
This does not prove the descriptor is valid for multiplayer, that calling StartMission
creates a private session, or that progression survives travel. Do not use a similar
map as a substitute for the campaign-derived descriptor.

Negative/corrective findings:

- GetId returns a class reference, not a textual mission ID. A stable serialized ID
  scheme still needs investigation; do not serialize pointers.
- GetMapSettings's declared parameter is a backdrop enum; it is not an observed
  launch map/path API. Prefer the actual FPSMissionInfo lead for further inspection.
- ProgressionManager contains levels/points and takes additional points. Its role
  in campaign results is not established; profile/progression contamination remains a risk.
- Generated Blueprint declarations can contain parameter names with spaces (observed
  in HostFromLobby). The SDK is not a compilable or fully reliable native ABI contract.

Other leads, not invoked or behavior-verified: UIGS_JobManagerBaseComponent declares
GetMissionByID, SetCurrentJob and StartCurrentJob; UIGS_SaveManager is declared in
Common_Save.hpp with separate cached account, quickplay and career saves. Actual
state extraction, UI correspondence, hosting and result/save behavior remain untested.

## Save protection before further tests

Filesystem inspection found `%USERPROFILE%/Saved Games/CrimeBoss` with 93 files,
627,494 bytes, including 13 `.sav` files and configuration/other files. It contains
recent writes from the tested menu sessions. The LocalAppData candidate does not
exist here; install-folder SaveGames contains only steam_autocloud.vdf, not campaign
saves. Do not treat the old install-folder candidate as a sufficient backup.

With the game closed, the full Saved Games tree was copied to ignored
`.local/backups/pre-campaign-001/CrimeBoss/`. Source inventories before and after
copy and every destination hash matched. Source unchanged; no save binary parsed
or edited. Private relative paths/hashes stay in local manifest.json.

This verifies the copy, **not restoration**. Campaign/profile slot mapping, all Cloud
behavior and restore procedure remain unverified. Never automatically restore or
overwrite active saves. Use disposable campaign data for subsequent baseline tests;
no campaign mutation experiments until restore/Cloud handling is established.
