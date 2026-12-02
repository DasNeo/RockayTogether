# Test 001-N2 results — Native mission inspection, no GameInstance ID

- Date / revision: 2026-11-26; unchanged 0.0.1-poc01.11; no Git metadata.
- Game / framework: Steam 25106786; UE4SS-CB d935b5b; Lua 5.4.
- Environment / players: maintainer confirms **mission failed, one human**.
  AI count, hitch and profile-change observations were not supplied. Requested
  private-lobby/mission/return sequence produced three captures in one launch.
- Prerequisites / backup: nine-file .11 deployment, POC only; verified local
  pre-instance-context backup retained (112 files / 774,317 bytes / 13 .sav).
  No restore or mod-driven game mutation. Normal gameplay can write its own profile.
- Steps: [001-N2](001-instance-mission-context.md); stable lobby, native gameplay,
  then post-mission MultiplayerMenu. Exact third UI screen (lobby/debrief) is not
  independently identified by the sampled world context.
- Expected result: six bounded attempts per key; actual context/ID or explicit
  absence, no launch/result/getter calls from the probe.
- Actual result: **Pass for configured diagnostics/native gameplay inspection;
  no usable GameInstance ID obtained.** Three complete batches, all 18 stage
  begin/end pairs exactly once, zero diagnostic error/disable markers. The normal
  mission failure is separate from diagnostic execution success.
- Evidence: local-only `.local/evidence/001-instance-context-2026-11-26-UE4SS.log`,
  52,274 bytes, SHA256
  `2CAF5A9CB1EBA6474B84B25D67BD2F6AFFB0BB8DD1FA9EAB0F78D5B3F3CCE61A`.
  Raw timestamps have no established timezone. Nine source/install/manifest hashes
  still match; no code change, redeployment or agent game launch followed collection.

| State | Batch / raw time | Context ID | Context ms | Batch elapsed ms |
|---|---|---|---|---|
| Initial native lobby | 1 / 15:57:04–09 | NO_ID | 9 | 5242 |
| Native gameplay | 2 / 15:57:47–52 | NO_ID | 7 | 5189 |
| Post-failure MultiplayerMenu | 3 / 15:58:41–46 | NO_ID | 5 | 5180 |

## GameInstance result and limits

All three stages reflect CurrentMission/StructProperty on the exact
BP_MultiplayerGameInstance_C class, qualify its GameEngine outer and pass the
mapped UScriptStruct checks. The SDK-generated nested key is attempted without
a logged exception, but yields no valid class. The probe reports NO_ID for all
three states. Consequently no IsClass/IsChildOf result or FPS/campaign family was
observed. A null/invalid result alone is not runtime proof of the nested field's
existence/type; its spelling/type remains SDK evidence. Do not manufacture an ID.

The GameInstance/engine full-name strings repeat through this launch. References
are reacquired per callback; name repetition is not independent pointer identity,
object lifetime continuity, campaign persistence or execution-ID evidence.
The finding rules out this field as a usable descriptor in the sampled stable
states, not possible transient population during startup or other game modes.

## Native gameplay and return observations

Initial lobby again has CurrentMission/META_StoryMission under
QuickMissionsDatabase, null LastPlayedMission and FPSMission ID, and lobby ID:

```text
/Game/00_Main/Maps/MapDatabase/Quickplay/MissionIDs/Contracts/BP_Quick_ops_WinterOps-Boat_MissionID.BP_Quick_ops_WinterOps-Boat_MissionID_C
```

Gameplay context is:

```text
/Game/00_Main/Maps/MidHeists/OPS_WinterOps/OPS_Persistent.OPS_Persistent
GameMode: /Game/00_Main/Core/GameModes/BP_GameMode.BP_GameMode_C
GameState: /Game/00_Main/Core/GameModes/BP_GameState.BP_GameState_C
```

The native menu-manager first query returns no valid candidate during gameplay;
this is not proof that all campaign/native descriptor state is destroyed.
After failure, context returns to MultiplayerMenu with new menu GameMode/
GameState name suffixes. Native manager is qualified under the returned quickplay
GameState. CurrentMission and QPLobbyMissionInfo.MissionID are null; LastPlayedMission
now returns META_StoryMission under QuickMissionsDatabase; FPSMission ID remains
null. The returned mission object's name differs from the initial one, so these
observations do not establish pointer continuity or exact mission equivalence.

All three metadata stages retain 16 declaration rows and two explicit function
iterator skips; zero errors/missing targets/truncation. Campaign-manager first
queries return no valid candidate in all three states. World-context work is
56/66/43 ms; the first two exceed the unchanged soft 50 ms threshold because
native calls are not preemptible. Native stage work is 29/34/33 ms. os.clock values
do not measure frame hitches or CPU utilization. No hitch conclusion follows.

## Conclusion and next step

Native multiplayer gameplay inspection is now observed with one human and a
failed mission. No campaign-derived launch, crew mapping, reward integration,
save restoration or persistence is demonstrated. Explicit disabled-mod regression
and broader authority/lifetime evidence remain open; POC 01 PARTIAL / overall HOLD.

Preserve both null FPS routes. Review the independent menu MissionData/UMissionData
descriptor path and available static mapping evidence offline before another
deployment. Do not repeat .11 captures simply to retry the empty field, infer a
mapping from shared map text, or call a getter based on its name. Any later runtime
session should batch compatible descriptor reads and needed regression checks.
157 prior mocks remain the offline baseline; no mocks were rerun for this
evidence-only documentation update. No new test is requested by this report.
