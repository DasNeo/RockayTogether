# Test 001-N3 results — Owned menu descriptor absent

- Date / revision: 2026-11-26; unchanged 0.0.1-poc01.12; no Git metadata.
- Game / framework: Steam 25106786; UE4SS-CB d935b5b; Lua 5.4.
- Environment / player count: requested solo private UI; maintainer confirms
  second capture in **mission-info panel**, **no problems**. First capture is
  requested native lobby. No mission start requested. Detailed player/profile
  comparison was not supplied; the no-problems report is not a save audit.
- Prerequisites / backup: ten-file .12 deployment, POC only; local verified
  pre-menu-descriptor backup retained (113 files / 768,813 bytes / 13 .sav).
  No restoration or mod-driven game mutation.
- Steps: [001-N3](001-menu-mission-descriptor.md); native lobby then mission-info
  panel, one six-stage batch per state. Same world candidates in both captures.
- Expected result: qualify owned descriptor and values, or explicit missing/null
  outcome; no global descriptor fallback, getters, offsets or launch calls.
- Actual result: **Pass for configured execution/root-property inspection;
  negative for obtaining a descriptor in these sampled states.** Two complete
  batches, all 12 stage begin/end pairs exactly once, zero diagnostic error/
  disable markers. Both new stages report NO_DATA; downstream reads never run.
- Evidence: local-only `.local/evidence/001-menu-descriptor-2026-11-26-UE4SS.log`,
  44,488 bytes, SHA256
  `FE78864B5020ACEDF05404DA28BB2637BB9B2C60BA7CCF73DD9F61900998CE9B`.
  Raw timestamps have no established timezone. Ten source/install/manifest hashes
  match; Steam manifest remains build 25106786. No code change/redeployment or
  agent game launch followed evidence collection.

| Maintainer-labeled state | Batch / raw time | Menu stage | Menu ms | Batch elapsed ms |
|---|---|---|---|---|
| Native lobby | 1 / 16:14:40–45 | NO_DATA | 13 | 5195 |
| Mission-info panel | 2 / 16:14:47–52 | NO_DATA | 13 | 5214 |

## Root observation and unexercised boundary

Both stages resolve the known BP_GameState_QuickplayMenu_C, reflect
MissionData/ObjectProperty and qualify the first GameState candidate. Its outer
is the MultiplayerMenu PersistentLevel. Reading MissionData returns no valid
object (the probe does not distinguish null from an invalid returned wrapper).
This is not a metadata miss or soft-budget truncation.

No UMissionData object/class path or outer was observed. Its runtime class
qualification, three-field schema, MetaMission pointer, mapped Mission/transfer
structs, FPS ancestry and FName/FString conversions remain **NOT_EXERCISED**.
There are no MENU_DATA, MENU_FPS_ID or MENU_TEXT rows. Do not describe the new
probe's mock coverage as native descriptor extraction or fork-wide wrapper safety.
This root may be used elsewhere or transiently; absence here does not refute
the declaration or prove the game has no usable descriptor.

## Existing stages and context

Both captures remain MultiplayerMenu with BP_GameMode_Menu_C and
BP_GameState_QuickplayMenu_C. World-context work 54/52 ms exceeds the unchanged
soft 50 ms threshold; native queries cannot be preempted. No hitch conclusion
comes from these os.clock timings; maintainer reports no problems.

Both native stages read CurrentMission and LastPlayedMission as distinct named
META_StoryMission objects under QuickMissionsDatabase. FPSMission ID is still
null/invalid. QPLobbyMissionInfo.MissionID again returns:

```text
/Game/00_Main/Maps/MapDatabase/Quickplay/MissionIDs/Contracts/BP_Quick_ops_WinterOps-Boat_MissionID.BP_Quick_ops_WinterOps-Boat_MissionID_C
```

This is a native mission-definition ID, not an FPS class or a verified localized
title mapping. No fresh UI title was supplied. Native stages take 38/12 ms.
Metadata stages still resolve four targets/16 declaration rows, skip two function
iterators explicitly, and report no errors/missing targets/truncation. Campaign
manager queries have no valid first candidate. No mapping or launch invocation.

## Conclusion and change of investigation

Three sampled cache routes have supplied no usable FPS definition: the quickplay
manager FPS field, GameInstance generated ID key, and menu GameState.MissionData.
The last route stops before the descriptor, so another deployment merely retrying
its downstream fields is unjustified without new lifecycle/usage evidence.

Next: review how to observe normal launch/mapping calls without invoking them,
including actual argument types, framework callback support, thread/lifetime
requirements and callback cleanup. This is an **offline investigation proposal**,
not verified hook availability or authorization to add speculative native hooks.
No observer/hook, getter, mutation or new test was added in this update. Keep
native C++ hooks deferred. Mapping/authority remain unknown; explicit disabled-mod
regression remains open. POC 01 PARTIAL / overall HOLD.

197 prior mocks remain the offline baseline; no mocks were rerun for this
evidence-only documentation update. No repeated lobby/mission capture is requested.
