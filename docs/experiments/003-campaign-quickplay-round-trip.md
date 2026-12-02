# Test 003-B3 — Campaign selection, private Gas Station win and return

- **Status** — The maintainer reports the same Gas Station job remains
  available. The latest local UE4SS log is the .3.4 native two-player
  control. No paired .3.5 captures are available to confirm the whole
  campaign-to-private-session-to-Continue sequence. All thirteen live save
  files match the pre-test backup. The offline handler check below ran.
- **Hypothesis** — A Gas Station job selected in Baker’s Battle can drive a
  manual choice of its exact native quickplay counterpart. The host can win
  with a friend and resume the same campaign with the job still pending.
- **Host baseline** — Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, installed
  `0.0.3-poc03.5`. The sixteen source and installed Lua hashes match. No new
  deployment is needed. The guest can use the stock game and default crew.
- **Backup** — With the game closed, all thirteen live `.sav` files matched
  the paths and bytes in `.local/backups/pre-poc03-launch-context-2026-11-30/`.
  The backed-up career is filled, has no pending end and contains one exact
  Gas Station job. Confirm the saves are disposable on both machines, use a
  backed-up test profile, and stop on a Steam Cloud conflict. Stock quickplay
  can update account and quickplay progression on both machines.

## One game launch

1. Host starts the game and checks `<WIN64>\UE4SS.log` for
   `BOOT version=0.0.3-poc03.5`, `READY` and `QUICKPLAY_READY`. Continue
   Baker’s Battle and open **Gas Station Robbery** preparation. Do not start
   the campaign mission. Record day, cash and the job’s map location. Press
   **Ctrl+Alt+F8** once and stay in preparation until `BATCH_END`.
   `MISSION_JSON` must end its `definition_path` with
   `.BP_mm_ROB_GasStation_DowntownCenter_MissionID_C`. Record the tile from
   `MISSION_TILE_JSON`. If the job or capture is unavailable, end this run.
2. Back out of preparation and leave Baker’s Battle through the normal menu.
   In **Missions → Small Jobs → Shops**, create an **Invite Only** lobby.
   Press **Ctrl+Alt+F9** once and hold the lobby until
   `QUICKPLAY_REQUEST BATCH_END`. Check `NATIVE_ID` for the exact suffix
   `.BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID_C` and
   `NATIVE_LOBBY_CONFIGURATION` for `visibility=2` before inviting. If Shops
   offers a different job, retry once at most. End the run if neither lobby
   matches. The `NATIVE_LAUNCH_CONTEXT` row is optional for this manual path.
3. Invite the guest via the normal game flow and confirm two humans in the
   lobby. Start through the host UI with default multiplayer characters.
   Both players confirm they can act, then finish the job. Host records the
   outcome, objectives, any actual payout shown, and where both players
   land after the results. The prior control returned to Missions. Accept
   the stock difficulty, loot and bonus objectives for this experiment.
4. The host returns to **Baker’s Battle → Continue**, without starting a new
   run or advancing the day. Reopen the same Gas Station preparation and take
   one more **Ctrl+Alt+F8** capture. Check the same tile and definition, day,
   cash and roster size. Record any differences in the mission parameters.
   Cancel preparation and exit normally. Preserve `<WIN64>\UE4SS.log` before
   relaunch. Report the two-player outcome and whether the original Gas
   Station job remained available. The agent can collect the host log and
   compare closed saves locally.

**Pass** — A live campaign selection led to the exact verified private
counterpart, both humans won, and Continue returned to the same campaign with
that job pending and no unexplained changes to day, cash or roster. A solo run
can establish the return path but leaves the campaign-selected two-player gate
open. Score the private launch and campaign return separately if only one works.

**Stop** on an unexpected progression change, lost campaign, crash, capture
error, or missing batch end after 15 seconds. Save the log and the observed
screen state before retrying. Treat a stock multiplayer payout as test-profile
progression. Campaign result application is a separate write experiment.
For cleanup, close the game and keep the backup intact. Report any need for
save recovery before restoring. [Installation, deactivation and rollback](../installation.md)

## Offline result transport check — 2026-11-30

The existing read-only cooked Blueprint decoder completed `SetupFPSHeist`,
`TryingToStartFPS` and `ProcessReturnedFromFpsData` on build 25106786. The
campaign start body contains this sequence on its heist launch path:
`SetupFPSHeist` → `IGS_Meta2FPSAdapter.TransferDataToFPS` →
`LastPreparationBeforeFPSMission` → `IGS_GameInstanceFramework.StartMission`.
The return body reads `CurrentJob` and transfer `MissionData`, processes crew
and earnings, and contains branches that call `LoadCareer`, `Save` and
`IGS_MetaTransferHandler.ClearAll`. A direct call can touch campaign state
and needs the native pending-job context in addition to the two structs.
The SDK declares the transfer handler as a game-instance subsystem. It also
declares `IGS_FPS2MetaAdapter.LoadFPSData` and `TransferDataToMeta`.
Quickplay’s `GetDebriefDataFromFPS` consumes FPS result data.
`PrepareDebriefData` forwards to a menu event graph that contains
`DoFPSDataExist`, `ReadSharedData` and `ClearAll` calls. This gives the
next test a results-screen capture point ahead of possible cleanup.
The actual host result producer, cleanup timing and campaign correlation
remain unverified. The offline check invoked no runtime functions.

```powershell
$runtime = Get-Content .local/handoff-runtime.json -Raw | ConvertFrom-Json
& $runtime.python -B .local/source-review/003-quickplay-bytecode.py '<GAME>' BP_JobManagerComponent.uasset SetupFPSHeist TryingToStartFPS ProcessReturnedFromFpsData
& $runtime.python -B .local/source-review/003-quickplay-bytecode.py '<GAME>' BP_GameState_QuickplayMenu.uasset PrepareDebriefData GetDebriefDataFromFPS ExecuteUbergraph_BP_GameState_QuickplayMenu
```

Next, test whether one real host quickplay result is available through the
native transfer path. Sample at the results screen and once after return to
distinguish the payload from cleanup. Use a solo private success to qualify
that read before booking the guest again. Collect any remaining 003-B3
end-to-end evidence in the next planned guest session. For result
application, prefer the normal campaign return consumer with the correct job
restored. A manual trigger is acceptable after confirming the owner, thread,
payload and pending-job state. Apply once on a restorable disposable save.
