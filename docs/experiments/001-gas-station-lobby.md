# Test 001-N5 — Capture a Shops lobby definition

- Status: **Pass.** Shops yielded the exact gas station ID in one private
  lobby. [Capture results](001-gas-station-lobby-results.md), [availability findings](001-shops-availability.md).
- Environment: Steam 25106786, UE4SS-CB d935b5b, one local player.
- Evidence already collected: [001-N4](001-stock-pair-confirmation-results.md)
  read the exact campaign definition. The [stock table comparison](001-mission-table-source-review.md)
  found one counterpart with the same FPS class, scenario and selected fields.
  The bonus-objective presets differ. Repeating campaign preparation adds no
  required evidence for this test.
- Backup: `.local/backups/pre-shops-lobby-2026-11-27/CrimeBoss/` holds
  125 files, 765,466 bytes and 13 `.sav` files with stable source/copy hashes.

## One private lobby

1. Use the restored original activation and installed .17 files. The control
   log and fresh backup are already preserved.
2. Launch through Steam. Open **Missions**, then **Small Jobs → Shops** in
   English or the corresponding localized tile. Create one **private** lobby
   alone for whichever job Shops offers. Record its displayed title and variant.
   Press **Ctrl+Alt+F8** once and hold the lobby for 15 seconds.
3. Leave and exit normally. Skip the capture if Shops or a private lobby is
   unavailable. Keep diagnostic keys untouched in other states. Do not start
   the mission, retry the selection, or join a public session.
4. Report **done**, the state reached and any issues. The agent preserves and
   checks `<WIN64>\UE4SS.log` before the next launch.

Expect `BOOT version=0.0.1-poc01.17`, six matched batch stages, `BATCH_END`,
and `NATIVE_ID source=QPLobbyMissionInfo.MissionID`. The exact gas station path
is:

```text
/Game/00_Main/Maps/MapDatabase/Quickplay/MissionIDs/Moneymaking/BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID.BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID_C
```

An exact gas station match would connect the two independently observed
definition IDs. Any other Shops result provides catalog selection evidence.
Live parameters, mission launch and effects remain open. Stop on errors, a
crash, a hitch over one second, unexpected progress
or a missing `BATCH_END` after 15 seconds. Keep backups and report any failure.
