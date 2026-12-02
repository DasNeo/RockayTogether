# Test 001-B1 results — Identity, selection, metadata and lobby context

- Date / revision: 2026-11-26; unchanged 0.0.1-poc01.9.
- Game / framework: Steam 25106786; UE4SS-CB d935b5b; Lua 5.4.
- Environment: solo disposable campaign then native private lobby, same process;
  POC only. Existing local save/config/script backups retained; no restoration.
- Steps: [001-B1](001-batched-runtime.md); preparation, cancelled map, solo private
  lobby in order, one key per state. Maintainer confirms order and campaign title
  as before: Polizei-Überfall / Geldmacher-Mission. Private-lobby operation is
  **Operation Kälteschlag**, separately reported; do not equate these missions.
- Expected result: four bounded attempts per key, explicit outcomes, no UFunction
  invocation or mutation. Missing campaign manager in lobby is acceptable.
- Actual result: **Pass for configured batch execution and guarded MoneyMaking
  mission-ID access**. Three complete batches, all 12 stages paired exactly once,
  no diagnostic errors. No new problems reported. This is not a hosting gate pass.
- Evidence: local-only `.local/evidence/001-batched-runtime-2026-11-26-UE4SS.log`,
  48,242 bytes, SHA256
  `31F9E8DB73A904BD1E9F059E88D83D5C74E0EB8837CB852732B1C178AC9989F8`.
  Raw timestamps below have no established timezone.
- Follow-up: investigate campaign-ID to FPSMissionID mapping and native lobby's
  selected descriptor together before another deployment. No repeat of these
  captures or completed mission requested now. Preserve batching preference.

| Confirmed state | Batch / raw time | Selection | Identity | Elapsed ms |
|---|---|---|---|---|
| Campaign preparation | 1 / 15:23:38–41 | true | BP_mm_PoliceRaid-Highway_Drugs_C | 3184 |
| Cancelled campaign map | 2 / 15:23:49–52 | false | Same ID class path | 3152 |
| Private lobby, Operation Kälteschlag | 3 / 15:24:20–23 | No campaign manager candidate | No campaign manager candidate | 3155 |

## Campaign mission ID read

Both campaign batches validate MoneyMaking's StructProperty, mapped UScriptStruct
and mapping to m_MoneyMakingMissionSave. Reading inherited MissionID returns a
UClass that passes IsClass and IsChildOf for runtime-resolved
`/Script/PaybackDefinitions.META_MissionID`. The returned class is:

```text
BlueprintGeneratedClass /Game/CrimeBossMeta/Resources/MetaMissions/MissionsID/mm_MoneyMaking/Specific/BP_mm_PoliceRaid-Highway_Drugs.BP_mm_PoliceRaid-Highway_Drugs_C
```

ID stage reports 42/31 ms. CurrentJob name remains the same after cancellation,
while bIsSelected changes true to false again. This repeats the .8 pattern in
another process. Selection and ID stages independently reacquire borrowed objects;
no object/struct wrapper crosses their delays. This validates the specific native
wrapper access path, not lifetime guarantees across travel or other subclasses.

The class identifies a campaign mission definition. It is not a unique campaign
ID or execution ID, nor the FPSMissionID required by the proposed StartMission
bridge. No FPSMissionInfo, scenario, seed or campaign economics were extracted.
No GetId/GetFullInfo/GetFPSMissionInfoBP game getter was invoked.

## Crew and launch declarations

Each metadata stage resolves four targets, reports 16 fields (15 crew + one
MoneyMaking), zero missing targets, zero errors and two explicit UFunction-field
skips. Status PARTIAL is expected: function parameter iteration remains unsupported
through the attempted Lua wrapper, rather than a fabricated signature.

Observed crew fields include CrewHeisters and HeistersOnJob as ArrayProperty,
RecoveryInfoOfHeistersInjures as MapProperty, RemovedCrewHeisters as ArrayProperty
and ExcludedHeisters as StructProperty. The probe reads metadata only; no roster
arrays, injuries or character values. All 16 declaration rows match across states.

Both function lookup candidates resolve in all three states:

- `/Script/BF_FrameworkBase.IGS_GameInstanceFramework:StartMission`
- `/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C:HostFromLobby`

These are runtime existence observations. SDK signatures remain declaration leads;
call safety, call sites, authority, session parameters and behavior are unverified.
Neither function was invoked, hooked or substituted.

## Lobby context and timing limits

Campaign batches return MetaMenu / BP_MetaGameMode_C and BP_GameState_MetaMenu_C.
Lobby returns MultiplayerMenu / BP_GameMode_Menu_C and BP_GameState_QuickplayMenu_C.
Both lobby owned stages have no valid first campaign-manager candidate. This does
not prove campaign state destroyed, that all instances are absent, or that the
campaign has been preserved for co-op. Operation Kälteschlag is a UI label; no
native operation ID or equivalence to the campaign heist was established. No peer
joined and no multiplayer mission or native session handshake was inspected.

World-context work reports 61/59/59 ms, exceeding the soft 50 ms threshold because
native queries cannot be interrupted. Both queries complete without truncation;
this is expected soft-limit behavior, not a hard timing guarantee. No budget
increase is proposed. Values labelled cpu_ms are os.clock durations; they do not
measure frame hitches. Other stage work: owned state 32/32/31 ms, metadata
15/0/1 ms, ID 42/31/31 ms (last ID-stage value is no-manager handling).

## Feasibility and next investigation

POC 01 remains PARTIAL: native multiplayer mission inspection, disabled-mod
regression and broader ownership/lifetime coverage are incomplete. Formal POC 02
descriptor extraction remains NOT_RUN; this ID result is preparatory evidence,
not a full campaign descriptor, roster or progression snapshot. Overall HOLD.

Local SDK declares META_MissionsDatabase.GetFPSMissionInfoBP accepting
TSubclassOf<UMETA_MissionID> and an out-success boolean, returning
FMETA_FPSMissionInfo; that struct's FPSMissionID is
TSubclassOf<UIGS_BaseMissionObject>. This is a mapping lead only. Compare native
lobby descriptor ownership and investigate normal game call sites before any
invocation. Do not pass the campaign ID directly to StartMission based on similar
names. Batch compatible mapping, crew and launch-path observations in the next
session; production/network infrastructure and save/result mutation remain deferred.

## Offline follow-up — native lobby descriptor leads

After collecting the batch, local SDK review found
UIGS_Quickplay_JobManagerComponent in CrimeBossMeta, and derived
UBP_Quick_JobManagerComponent_C in BP_quick_JobManagerComponent.hpp. The latter
**declares** CurrentMission (UMETA_BaseMission*), LastPlayedMission
(UMETA_BaseFPSMission*), a class field rendered `FPSMission ID`
(TSubclassOf<UIGS_BaseMissionObject>) and QPLobbyMissionInfo (FIGS_QPLobbyMissionInfo).
Common_Data declares QPLobbyMissionInfo.MissionID as TSubclassOf<UMETA_MissionID>,
plus Name and LobbyVisibility. This is a possible read-only comparison path.

These fields have not been reflected or read by .9. In particular the generated
`FPSMission ID` spelling contains a space: verify the exact reflected name and
ClassProperty type; never normalize the generated identifier or use its offset.
Validate manager ownership and mapped struct/class types first. Avoid reading
DEBUG_Meta2FPSData, invoking result/start functions or assuming a populated field
means ready/authoritative. The next batch should collect metadata before guarded
native descriptor values, and compare IDs without presuming UI mission equivalence.
