# 011 — Patch the turf war's start data in place

2026-12-03. Solo, host only. Timebox 2 hours. Issue #8, follow-up to 010.

## Question

Does a bridged turf war get enemies and allies if the quickplay start struct carries the
campaign's tiers and gang?

**Pass:** enemies (and allied soldiers) spawn in a turf war opened through F11.

## What the exports say

- The campaign starts a mission with `PrepareMeta2FPS_Data`, `SetupFPSHeist` (the warzone numbers),
  `IGS_Meta2FPSAdapter.TransferDataToFPS` and `IGS_GameInstanceFramework.StartMission`. Quickplay
  sends its own struct natively from `BP_Quick_JobManagerComponent.StartMission`.
- The transfer handler is a game-instance subsystem, and the struct is a real property on it
  (`Meta2FPSData`, next to `MetaData`, `MissionData` and `SharedData`). So Lua can write single
  fields on the live instance, with no table round trip. Round 5's `SendMetaData` with a Lua
  table wiped the struct and set `StartupSource` to 1 ("auto set by SetData functions").
- The warzone spawning is native. The pressure manager logs "Can not calculate Desired Pressure …
  (Warzone Tier …)", and the tier code checks `inTier != AT_Unknown`. The bridged dump had both
  enemy tiers at 128, which is likely `AT_Unknown`. That fits "no enemies".

## Change (RockayStoryProbe 0.3.0)

- When F11 opens a lobby for a turf war, the probe arms two automatic patches:
  - on `BP_GameState_QuickplayMenu.Multicast_OnServerTravel` (leaving the lobby);
  - when the mission's `IGS_GameStateGame` is created (level load).
- Each patch copies fields from `meta2fps_campaign.txt` into the live `Meta2FPSData`, logs the
  struct before and after (`POKE …`), and sends the turf numbers again.
  - **Variant A** (default): enemy and ally gang and tiers, hub variant, difficulty, heat, respect.
  - **Variant B:** A plus `CampaignType`, `StartupSource` and `QPModeSource`, so the start looks like a
    campaign start. This may change what happens after the mission.
- **Ctrl+Alt+F5** cycles A → B → off (kept in `m2f_variant.txt`). **Ctrl+Alt+F12** patches by hand.
  **Ctrl+Alt+F8** also prints the live struct.

## Steps (maintainer)

Career: the turf-war test career (backup `.local/backups/pre-010-turfwar-2026-12-03/`).

1. Continue, open a turf war's preparation, Ctrl+Alt+F7.
2. Title screen, Play, Ctrl+Alt+F11, start the mission. Look for enemies and allies.
3. If none: quit, press Ctrl+Alt+F5 once (variant B), and repeat step 2.
4. Win (Ctrl+Alt+F10) and Continue, and note whether the return to the campaign still works.

The `POKE` lines are in `Mods/RockayStoryProbe/lobby_log.txt`.

## Round 1 (0.3.0, variant A, 20:49 UTC): PASS

- **Enemies, allies and the captain spawned.** Quickplay's debrief showed a 600k win. After
  Continue the game switched to the campaign, showed the turf war's result screen, and the tile
  went to Baker.
- **The level-load patch is the one that counts.** At lobby exit the struct was still quickplay's
  half-built one, and quickplay overwrote it afterwards: at level load the tiers were back at 128
  (`PrimaryEnemyTier`, `SecondaryEnemyTier`) and `StartupSource` was 2. The level-load write set
  them to the campaign values, and that was enough. Variant B (campaign start type) was not needed.
- Single-field writes on `IGS_MetaTransferHandler.Meta2FPSData` work from UE4SS; no errors.

## Next step

- Use the attacked tile's real values instead of the fixed campaign dump: the gang that owns the
  tile, its tiers and the army sizes for the `WZA`/`WZD` numbers. F7's out-parameter calls failed
  in 010, so read them from the campaign struct itself: start the turf war's mission data in the
  campaign (`PrepareMeta2FPS_Data`, or the transfer handler right after the campaign builds it)
  and save that, instead of a hand-made dump.
- The lobby-exit hook can go; keep only the level-load patch.
- Then move the patch from the probe into RockayBridge, and try it with a guest.

## Round 2 (RockayStoryProbe 0.3.1): the attacked tile's real values

F7 now asks the campaign for the open turf war's values instead of relying on the fixed dump:
- **Start struct** (`turf_fps` in `candidate.txt`), from single-return functions on the campaign
  job manager, the same ones `PrepareMeta2FPS_Data` uses:
  - enemy gang `GetPrimaryEnemyVariationFromMission` and its tier `GetEnemyTier`;
  - ally gang `GetAllyVariation`, ally tier `GetWarzoneAllyTier` (or `GetEnemyTier` for the ally gang);
  - `CalculateDifficultyForMission`, `GetFPS_DifficultyForMission`, `CalculateHeatState`,
    `GetPlayerRespect`, and the hub variant from the mission info.
- **Army numbers** (`turf_meta`): F7 runs the campaign's own `ApplyPlayerSoldierAmount` and
  `ApplyEnemyStrength`, which set them with `SetMetaData`, then reads them back from the live
  handler's `MetaData` map.

Every value falls back to the earlier one (campaign dump or the fixed numbers), and the log says
which source each value came from (`TW fps …`, `TW MetaData.SmallHit… (campaign|fallback)`).
The level-load patch uses `turf_fps` first. The lobby-exit hook is gone.

**Risk:** reading the `MetaData` map (a TMap) from Lua is new. If F7 crashes the game, the last
line in `lobby_log.txt` is `TW MetaData map read start`.

**Steps:** as in round 1 with variant A. If you can, pick a different tile and gang than in
round 1. Before F7, assign soldiers in the preparation if the game lets you.
