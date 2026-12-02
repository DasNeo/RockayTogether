# Test 001-N1 results — Native lobby ID and null FPS ID

- Date / revision: 2026-11-26; unchanged 0.0.1-poc01.10; no Git metadata.
- Game / framework: Steam 25106786; UE4SS-CB d935b5b; Lua 5.4.
- Environment / player count: solo disposable campaign then private lobby, same
  launch. Maintainer reports completed sequence and the same missions as before:
  campaign **Polizei-Überfall / Geldmacher-Mission**, lobby **Operation Kälteschlag**.
  No explicit hitch or save/profile comparison was supplied in this reply.
- Prerequisites / backups: .10 eight-file deployment, POC only; existing local
  script/log/save backups retained. No restoration or mod-driven game mutation.
- Steps: [001-N1](001-native-descriptor.md), campaign preparation then private
  lobby, one key/five stages each. No mission start was requested.
- Expected result: exact reflected fields/types, qualified owner and IDs or
  explicit missing/null outcomes; no game UFunction calls.
- Actual result: **Pass for configured execution and guarded native lobby reads;
  PARTIAL for FPS descriptor/mapping discovery.** Both batches complete; all ten
  stage begin/end pairs occur exactly once. No diagnostic error/disable markers.
- Evidence: local-only `.local/evidence/001-native-descriptor-2026-11-26-UE4SS.log`,
  42,825 bytes, SHA256
  `B24F91D3738EBC9448945170B0DEDAEA77C1546C72D62B5EFB146BC268A2A071`.
  Raw log timestamps have no established timezone. Eight source/install/manifest
  hashes still match. Agent did not launch the game.

| State | Batch / raw time | Native stage | Native ms | Batch elapsed ms |
|---|---|---|---|---|
| Campaign preparation | 1 / 15:43:17–21 | NO_MANAGER after four reflected field matches | 45 | 4197 |
| Private lobby | 2 / 15:43:58–15:44:02 | OBSERVED; object/ID and explicit nulls | 38 | 4207 |

## Native lobby observations

Both batches reflect exactly CurrentMission/ObjectProperty,
LastPlayedMission/ObjectProperty, `FPSMission ID`/ClassProperty and
QPLobbyMissionInfo/StructProperty on BP_Quick_JobManagerComponent_C. The
space-bearing spelling is now runtime-observed. Campaign's first native-manager
query returns no valid candidate; this does not establish global absence.

The lobby manager passes the class and outer checks under
BP_GameState_QuickplayMenu_C in MultiplayerMenu. CurrentMission returns
META_StoryMission under QuickMissionsDatabase. LastPlayedMission and
`FPSMission ID` return null/invalid wrappers and are explicitly logged NATIVE_NULL;
no FPS class was obtained. These nulls are observations in the prelaunch lobby,
not evidence that the fields never populate or that hosting is unsupported.

QPLobbyMissionInfo passes the mapped UScriptStruct checks. Its MissionID returns
a UClass descending from PaybackDefinitions.META_MissionID:

```text
/Game/00_Main/Maps/MapDatabase/Quickplay/MissionIDs/Contracts/BP_Quick_ops_WinterOps-Boat_MissionID.BP_Quick_ops_WinterOps-Boat_MissionID_C
```

This is the native operation's mission-definition ID, not an FPSMissionID or
unique execution ID. Its association with Operation Kälteschlag is a single
maintainer-labeled capture, not a verified localization mapping.

## Campaign and existing stages

Campaign preparation again reads bIsSelected=true and the MoneyMaking ID:

```text
/Game/CrimeBossMeta/Resources/MetaMissions/MissionsID/mm_MoneyMaking/Specific/BP_mm_PoliceRaid-Highway_Drugs.BP_mm_PoliceRaid-Highway_Drugs_C
```

The campaign and native lobby definition IDs differ. No mapping or equivalence
between them is established. Lobby's campaign-manager queries return no valid
first candidate; campaign destruction/restoration remains unproven.

Both metadata stages report 16 fields, four targets, two explicit UFunction
iteration skips, zero missing targets/errors and no truncation. Both launch-symbol
lookups resolve; no functions were invoked. World contexts remain campaign
MetaMenu and lobby MultiplayerMenu. World-context work is 59/58 ms, beyond the
soft 50 ms limit; native queries remain non-preemptible. This measures reported
os.clock duration, not frame hitch or CPU utilization.

## Conclusion and follow-up

The exact native schema, GameState ownership path and mapped lobby-definition ID
access are observed in this environment. The proposed prelaunch FPS class field
does **not** supply a usable descriptor in this capture. Preserve that negative
finding; do not replace null with the campaign ID or invoke a guessed getter.

POC 01 stays PARTIAL; overall HOLD. Offline review should identify a value owner
available during native mission startup/gameplay and the normal mapping call
path before another instrumented session. Batch that later native mission
inspection with disabled-mod regression where practical. No repeat preparation/
lobby capture, code change, deployment or mission replay is requested now.
130 prior mocks remain the offline baseline; tests were not rerun for this
evidence-only documentation update.
