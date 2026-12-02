# Test 002-I — Selected mission descriptor

- Date / revision: prepared 2026-11-27, `0.0.2-poc02.13`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for the descriptor and cancelled selection control.**
  [002-I results](002-mission-descriptor-results.md).
- Prerequisites: continue the same disposable Baker's Battle campaign. The
  verified backup `.local/backups/pre-poc02-mission-descriptor-2026-11-27/CrimeBoss/`
  contains 132 files, including 13 `.sav` files. Let Steam finish syncing. Stop
  on a Cloud conflict.

## Two captures in one launch

1. Open **Strip Mall Robbery** preparation from the city map. Use **Gas Station**
   if Strip Mall is unavailable. Keep the current crew selections. Record the
   mission title and the difficulty or loot if the preparation UI displays them.
2. Press **Ctrl+Alt+F8** once. Stay in preparation until `BATCH_END` or for
   **7 seconds**. Do not start the mission.
3. Back out until the full city map is visible. Press **Ctrl+Alt+F8** once and
   wait the same amount. Exit normally and keep `UE4SS.log`.

Keep Ctrl+Alt+F7 and Ctrl+Alt+F9 untouched. Stop on a crash, diagnostic error,
hitch over one second, unexpected progression or no `BATCH_END` after 15
seconds. Leave saves and Steam Cloud as they are. [Script rollback](../installation.md).

## Expected evidence

- `BOOT version=0.0.2-poc02.13` once and two complete six-stage batches.
- The preparation identity stage observes `OWNED_SELECTION value=true`, then
  emits one `MISSION_JSON` row with schema `1`, the exact definition path,
  scenario and user difficulty, gangster and SWAT tiers, wanted stars, intel
  multiplier and selected loot tag. Enum values are numeric. `None` is JSON
  `null`. The values are sampled from the owned `MoneyMaking` job.
- The map control observes `MISSION_DESCRIPTOR_SKIPPED reason=job_not_selected`
  if the job and definition remain available, or reports an absent or unsupported
  job or definition. It emits no `MISSION_JSON`.
- The descriptor covers the fields listed above. Launch suitability, enum-to-UI
  mappings and the separate `Parameters` and `MissionOnTileInfo` fields remain open.

The agent can collect `CrimeBoss\Binaries\Win64\UE4SS.log` in place.
