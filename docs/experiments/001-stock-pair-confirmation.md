# Test 001-N4 — Confirm the jewelry definition IDs

- Date / revision: prepared 2026-11-27 for installed `0.0.1-poc01.17`.
- Actual result: **Partial.** The jewelry lobby ID matched. The campaign
  capture identified the available gas station heist. [001-N4 results](001-stock-pair-confirmation-results.md).
- Environment: Steam build 25106786, UE4SS-CB d935b5b, one local player.
- Setup: keep .17 and POC-only activation as installed. The previous log is
  preserved. Fresh closed-game backup `pre-stock-pair-2026-11-27` contains 120
  files, 752,703 bytes and 13 `.sav` files, with stable per-file source and
  destination hashes. Restoration remains untested. Use disposable campaign data.

## One launch

1. Open the existing disposable Baker's Battle city map. If a jewelry heist is
   available, open its preparation screen and record the displayed title and
   subtitle. If the backdrop is shown, the candidate uses a beach backdrop.
   Press **Ctrl+Alt+F8** once and hold the screen for 15 seconds. Label it
   `campaign-jewelry`. Cancel preparation through the normal UI.
2. In the same process, go to ordinary multiplayer through the normal UI.
   If a matching jewelry job is available, open a **private** lobby alone and
   record the displayed name and variant. Press **Ctrl+Alt+F8** once and hold
   the lobby for 15 seconds. Label it `private-jewelry`. Leave normally.
3. If a candidate is unavailable, skip that state and report it. A similarly
   named job can be recorded for identification when already open, with the
   displayed name labeled accurately. Do not reroll the campaign, advance the
   day, launch a mission, invite anyone or press F9 for this run.
4. Exit normally and report **done**, states captured in order, skipped states,
   and any hitch or unexpected behavior. The agent collects the local
   `<WIN64>\UE4SS.log` before the next launch. No manual upload is needed.

## Expected evidence

Each F8 press should produce one `BATCH_END` and six attempted stages. Match
`IDENTITY_ID` in preparation and `NATIVE_ID` for `QPLobbyMissionInfo.MissionID`
in the private lobby by complete class path. The expected IDs are:

```text
/Game/CrimeBossMeta/Resources/MetaMissions/MissionsID/mm_MoneyMaking/Specific/BP_mm_Jewelry-Show_Jewelry.BP_mm_Jewelry-Show_Jewelry_C
/Game/00_Main/Maps/MapDatabase/Quickplay/MissionIDs/Moneymaking/BP_Quick_mm_Jewelry_Default_Beach_1_MissionID.BP_Quick_mm_Jewelry_Default_Beach_1_MissionID_C
```

Two matching IDs would confirm the prepared pair is reachable in both normal UI
flows. A different or absent ID remains useful evidence, including a case
where the right title points to another variant. The test observes selection
only. The bonus-objective presets already differ offline, and gameplay,
hosting, result handling and persistence remain open.

Stop on crash, freeze, hitch over one second, unexpected progress or save change,
any diagnostic error, or no `BATCH_END` after 15 seconds. Preserve the log and
exit normally if possible. Keep the existing .17 deployment and backups.
