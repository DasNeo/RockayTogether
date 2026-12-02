# Test 001-L1 results — Launch metadata available

- Date / revision: 2026-11-26; 0.0.1-poc01.13; no Git metadata.
- Actual result: **Pass for one metadata capture; observer remains blocked.**
- Environment: Steam 25106786 candidate; loader reports 3.0.1 Beta #0 / d935b5b,
  engine 4.27; probe reports Lua 5.4. One human performed the requested capture.
- Setup / reproduction: [001-L1](001-launch-contract.md); main-menu context is
  present in the log. Maintainer replied "done"; no explicit hitch, crash, save
  comparison or normal-exit assessment was supplied.
- Evidence: `.local/evidence/001-launch-contract-2026-11-26-UE4SS.log`, 32,756 bytes,
  SHA256 `341F113F3ABC293D91979CF247FF324AE3841AC31C8B142E1412B526CFE0F7DB`.
  Stable double-read snapshot preserved locally; direct Get-FileHash on the live
  log was denied by file sharing. Read-sharing capture and saved-copy hash checks
  succeeded. The sharing lock does not establish which process held the file.
- Source/install/manifest: all eleven hashes still match the .13 deployment.
  No runtime code change, deployment or mock rerun accompanies this report.

## Capture validation

One batch at raw log times 22:04:49–22:04:55 has six matched stage begin/end pairs,
each appearing exactly once, and BATCH_END COMPLETE after 5,167 ms reported elapsed.
Raw log timezone is unestablished. Automated checks found zero diagnostic errors,
zero DISABLED markers and no framework Error/Fatal entries. This does not establish
absence of gameplay effects or native safety in other states.

World context is MainMenu with BP_GameMode_MainMenu_C and BP_GameState_MainMenu_C.
Both queries complete in 34 ms total. Campaign manager reads and the native menu
manager query return NO_MANAGER. Crew/launch metadata resolves four targets and
16 declaration rows; two UFunction iterators are explicitly skipped, giving the
expected PARTIAL result. No campaign descriptor extraction executes.

## Launch metadata

LAUNCH_API reports RegisterHook and UnregisterHook as functions, registered=false.
LAUNCH_END reports OBSERVED, found=4, missing=0, truncated=false, errors=0 and
3 ms elapsed. Each function passes the configured wrapper/declaring-owner guards:

| Function | Exact declaring class | Raw flags |
|---|---|---|
| StartMission | /Script/BF_FrameworkBase.IGS_GameInstanceFramework | 0x04022401 |
| StartMissionInternal | /Script/BF_FrameworkBase.IGS_GameInstanceFramework | 0x08080C00 |
| GetFPSMissionInfoBP | /Script/Common_Data.META_MissionsDatabase | 0x04420401 |
| HostFromLobby | /Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C | 0x0C000000 |

The first three owners report Class; HostFromLobby reports BlueprintGeneratedClass.
All rows retain signature_source=SDK_NOT_RUNTIME. These are observed raw flags;
this experiment does not decode flag semantics or inspect function pointers.

## Limits and next step

The metadata read and owner guards are now observed for these four loaded symbols
in this environment. Hook API presence is observed; registration, argument access,
real call threads, safe cleanup and invocation behavior remain **NOT_EXERCISED**.
No normal game call was observed, no FPS class was extracted, and no campaign/native
mapping was demonstrated. The source-level cleanup concern remains unresolved.

Next: continue offline review of callback marshaling, actual calling threads and
safe cleanup or a supported alternative. Do not repeat this menu capture, retry
empty caches, invoke a getter or add a speculative hook based on these flags.
An explicit disabled-mod regression and broader ownership/lifetime evidence also
remain open. No new game test or restart is requested by this report.

230 previously passing mocks remain the offline baseline. POC 01 stays PARTIAL;
overall feasibility stays HOLD; production remains unapproved.
