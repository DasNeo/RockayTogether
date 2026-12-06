# Test 003-B2 — Private quickplay with two players

- Date and revision — 2026-11-30, `0.0.3-poc03.4`. No Git metadata.
- Environment — Steam host build 25106786, UE4SS-CB Patch 4 d935b5b,
  Lua 5.4, one host and one invited player. Record the guest's platform and
  build if available. The guest can use the stock client.
- Actual result — **Pass for the native control.** Both players won Gas
  Station and returned to Missions without a lobby.
  [003-B2 results](003-native-two-player-control-results.md)
- Prerequisites — The host's 16 installed scripts, game executable and
  loader matched the pinned hashes. The closed-game backup under
  `.local/backups/pre-poc03-two-player-quickplay-2026-11-30/` contains 142
  files and 13 `.sav` files. Source before and after and the copied bytes
  matched. Let Steam finish syncing and stop on a Cloud conflict.

## Steps

1. On the host, open **Missions → Small Jobs → Shops** and create an
   **Invite Only** lobby. Use Gas Station Robbery if Shops offers it.
   Keep the offered mission if it selects another variant. Record the
   title and chosen difficulty.
2. Invite the guest through the game's normal invite flow. Both players
   confirm that two humans appear in the lobby. If joining fails, record
   the exact error and preserve the log.
3. At the stable lobby, press **Ctrl+Alt+F9** once on the host. Wait for
   `QUICKPLAY_REQUEST BATCH_END` in `<WIN64>\UE4SS.log`. Hold the lobby
   steady for a few seconds if the log is out of view.
4. Start the mission through the normal host UI. Both players confirm
   they reach gameplay and can act. Note the opening and bonus objectives
   shown on each screen. Finish normally and record the result and return
   screen on both machines.
5. Preserve the host log before relaunch. Report the mission title, join
   and loading behavior, objectives, result and return screen. The agent
   can collect the host log locally. Redact identifiers from any shared
   excerpts.

## Expected evidence

The host lobby capture should show the exact definition and configuration
enums, including `visibility=2` for private. The runtime config capture
states which lobby was observed. The two players' observations establish
joining, gameplay and return behavior. Record any unexpected result,
disconnect, crash, major hitch or probe error and stop further
experiments in that session. [Host log and rollback](../installation.md)

If Shops offers `BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID_C`,
join the evidence to the campaign Gas Station descriptor by exact
definition and cooked row. Compare the objectives displayed during this
run with the recorded campaign data where available.
[Gas Station counterpart](../testing/002-gas-station-descriptor-results.md)

A successful run validates native two-player quickplay as a control.
The PoC03 acceptance run still requires a private mission launched from
the selected campaign descriptor. Normal quickplay can change the
quickplay profile. [PoC03 gate](../archive/phase0-2026-11-30/POC_PLAN.md#poc-03--multiplayer-mission-launch)
