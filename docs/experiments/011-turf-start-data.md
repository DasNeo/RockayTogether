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

## Round 2 result (0.3.1): right gang and tier, army numbers still fixed

West End (Tile 16), attack. The campaign showed enemy 20 (tier 3) and your army 22 (tier 1).
- **In the mission:** the right enemy gang at tier 3, enemies and allies spawned, and the tile
  changed hands afterwards. The fight was 20 vs 30: the fixed fallbacks, not 22 vs 20.
- **From the campaign:** enemy gang 7 and its tier 4 (`GetEnemyTier`), shown as tier 3, so the
  FPS tiers look like bit flags (Tier1 1, Tier2 2, Tier3 4, Special 8, Unknown 128). Difficulty 1/1
  and heat 3 also came through.
- **Didn't work:**
  - reading the `MetaData` map (a TMap) after `ApplyEnemyStrength` failed, so the army numbers fell
    back;
  - the turf war's own soldier count was 0 at F7;
  - `GetWarzoneAllyTier` and the mission-info read failed, and the stand-in ally tier came out 0;
  - respect read 0, probably from the wrong player manager.

## Round 3 (RockayStoryProbe 0.3.2): army numbers and ally tier

- **Enemy army:** a Blueprint post-hook on `BP_CityMapComponent.GetAiArmySizeOnTile` (which
  `ApplyEnemyStrength` calls) captures its outputs: army size and how many spawn at once on each
  side. Log: `TW GetAiArmySizeOnTile numbers=…`.
- **Your soldiers:** if the turf war's own count is 0, the player's available army
  (`GetPlayerArmyAmount`).
- **Ally tier:** the player's army tier (`GetPlayerArmyTier`), mapped Low/Normal/High/Special to
  1/2/4/8. Respect comes from `META_PlayerManagerComponent`.

Expected for West End: 22 vs 20, allies at tier 1.

## Round 3 result (0.3.2): tiers right, army numbers still fixed

Riverside (Tile 5), attack. Prep screen: your army 17 (tier 1), enemies 23 (tier 1), reward
2 soldiers, daily income $4,690, preparation cost $26,400. Lobby on Hard.
- **In the mission:** 20 vs 30 again (the fallbacks); enemy type and tiers correct.
- **Back in the campaign:** turf-war result screen (+330 XP, +$4,690 daily income, +2 soldiers,
  shown as Normal difficulty), tile to Baker, army 23/23 → 25/25, cash unchanged at $151.86K.
- **Tier values:** the enemy tier for a tier-1 gang read 0, and tier 3 read 4 in round 2. So the
  FPS tiers are not bit flags, and 0.3.2's ally mapping (tier 1 → 1) was wrong. Round 2's stand-in,
  `GetEnemyTier` for the ally gang, gave 0 for a tier-1 army and was right.
- **Army numbers, both routes failed:** `GetPlayerArmyAmount` with an out table errored, like
  every out-parameter call so far, and the Blueprint post-hook on `GetAiArmySizeOnTile` registered
  but never fired when `ApplyEnemyStrength` was called from Lua.
- **Not like a campaign turf war yet** (unchecked against one): the $26,400 preparation cost
  wasn't charged, soldiers lost in the fight weren't taken off the army, and the lobby's
  difficulty doesn't carry over.

## Round 4 (RockayStoryProbe 0.3.3): find the prep screen's numbers

Pivot: the preparation screen already shows 17 vs 23, so the numbers are stored somewhere.
- F7 logs the numeric properties of the turf war object and of every visible widget whose class
  name mentions turf, war, army, soldier, prep, strength or gang, plus the names of all visible
  widget classes (`ARMY …` lines).
- The ally tier goes back to `GetEnemyTier` for the ally gang.

Only F7 is needed this round: open the turf war's preparation with the army numbers on screen,
press Ctrl+Alt+F7, and note the two numbers shown.

## Rounds 4–6 (0.3.3–0.3.6): where the prep screen keeps the army numbers

Same turf war each time; the screen showed army 19, enemies 12.
- 0.3.3: no 19 or 12 in the turf war's numeric properties or in widgets named after turf/army.
- 0.3.4: a dump of every visible number as text was capped at 150 lines, and each styled text is
  drawn six times (three colours, each with a shadow), so it missed them.
- 0.3.5: one layer per text, no cap. The enemy number is text on `UMG_MetaMenu_SendHoodlums`
  ("Tier I (12 soldiers)"); the army number was no text at all.
- 0.3.6: **`UMG_MetaMenu_SendHoodlums` has both as properties:** `SoldierCount=19` (the soldiers
  slider, 10–25) and `Ai Army Size=12`, plus `EnemyGang`, `EnemyArmyTier` and `IsTurfWar`.

## Round 7 (RockayStoryProbe 0.3.7): army numbers from the prep screen

F7 reads `SoldierCount` and `Ai Army Size` from the open `UMG_MetaMenu_SendHoodlums` (the
turf war's soldier screen), so F7 must be pressed there, after choosing the soldiers. How many
spawn at once isn't on the screen, so those stay 8 and 6, capped at the army sizes. The failed
routes (TMap read, Blueprint post-hook, discovery dumps) are removed.

Expected: the mission shows your chosen soldiers vs the screen's enemy number.

## Where the soldier screen gets its numbers (ModKit export)

`UMG_MetaMenu_SendHoodlums` (`/Game/00_Main/Maps/MetaGame/MetaMenu/CommonWidgets/`), exported with
the headless ModKit editor:
- **Enemies:** `InitEnemyArmyInfo` takes the tile and gang from
  `BP_CityMapComponent.GetEnemyGangFromTurfMission(mission)`, then calls
  `GetAiArmySizeOnTile(tile, gang, job type)` and keeps `AiArmySize`. 010 called it with only tile and
  gang, so its failure may have been the argument list, not the out parameters.
- **Your soldiers:** the slider. It starts at the tile's minimum
  (`MapTile.GetMinAmountOfSoldiersForAttack` / `…ForDefence`) and goes up to your available army.
  Only Start writes the choice onto the turf war (`SetPLayersSoldiersAmount`, with `SetEnemyGang`),
  which is why the turf war read 0 at F7.

## Round 8 (RockayStoryProbe 0.3.8)

- Own soldiers: the slider's `SoldierCount` (the maintainer's choice to keep this from the screen).
- Enemies and spawn counts: `GetAiArmySizeOnTile(tile, gang, job type)`, tried with an out table and
  with plain return values; the gang from `GetEnemyGangFromTurfMission` the same way, else from the
  screen. If the call still fails, the log shows the screen's enemy number for comparison and the
  fixed fallbacks are used.

Round 8 F7 (Tile 24, screen 19 vs 12): soldiers 19 from the slider. `GetEnemyGangFromTurfMission`
and `GetAiArmySizeOnTile(tile, gang, job type)` both failed again, with an out table and without.
That is the third route for these out-parameter functions, so it's closed. **0.3.9** falls back to
the soldier screen's `Ai Army Size`, which the game computed with that same call; the fixed 30
stays only for when the screen isn't open.

## Round 8 result (0.3.9, bridged, Tile 24): PASS for the fight

After restoring the career to the game's own copy from before an accidental campaign start
(`.local/backups/pre-restore-011-2026-12-04` holds the replaced files):
- F7: soldiers 19 from the slider, enemies 12 from the soldier screen; all four warzone numbers
  came from the campaign side (`… (campaign)`). F11 lobby, level patch, instant win.
- **The mission showed 19 vs 12 with the right gang.** Continue returned to the campaign, Tile 24
  went to Baker, and the army dropped by the soldiers lost.
- **Still different from a campaign turf war:**
  - the preparation cost ($28,100 for 19 soldiers) was not charged;
  - the sent soldiers stayed available (20/20) instead of being busy until the next day.

  Both come from the soldier screen's Start button, which the bridge skips: it calls
  `META_TurfWar.SetPLayersSoldiersAmount` and `SetEnemyGang`, and `StartCurrentJob` then charges
  `GetSendingCostOfSoldiers` and commits the soldiers.

## Next step

Make the bridge do what Start does for the turf war, without launching the campaign mission: set
the soldier count on the turf war and charge the sending cost, and find where the campaign marks
soldiers as busy until the next day.

## Round 9 (RockayBridge 0.14.0, RockayStoryProbe 0.4.0): cost and busy soldiers

Where the campaign does it (`BP_JobManagerComponent`):
- **Cost:** `PayMoneyForTurfWar(job type)` charges `GetSendingCostOfSoldiers(type, soldiers)` through
  `ChangeBalance`, with the soldiers read from the turf war (`GetPLayersSoldiersAmount`).
- **Busy soldiers:** after the mission, `ActionsAfterAttackRival` (and the neutral/defence variants)
  calls `UpdateArmyAfterMission(sent, lost)`, again with the turf war's soldier count.
- The soldier screen's Start sets that count (`SetPLayersSoldiersAmount`). The bridge skipped Start,
  so the count was 0: no cost, and only the losses counted.

Change:
- **Probe 0.4.0:** F11 writes the soldiers sent into the bridge's `wanted.txt` (`soldiers=`).
- **Bridge 0.14.0:** before `ProcessReturnedFromFpsData` on a turf war, it sets the turf war's soldier
  count and calls `PayMoneyForTurfWar(job type)`. Log: `TURF_SOLDIERS …`, `TURF_PAY …`.

Career reset to the game's own pre-mission copy (Tile 24, $151,860, army 25); the replaced files
are in `.local/backups/pre-011-cost-2026-12-04`.

Expected after the win: cash down by the sending cost ($28,100 for 19 soldiers, as on the screen),
and the sent soldiers unavailable until the next day.

## Round 9 result: PASS

Tile 24 again, 18 soldiers on the slider, 12 enemies. Bridge log: `TURF_SOLDIERS set=18 read_back=18`,
`TURF_PAY job_type=1 ok=true`, balance 151,860 → 124,560.
- **Cost:** $27,300 charged as spending (`otherSpending` +27,300), the game's own sending cost for 18.
- **Busy soldiers:** army 25 → 16 (9 lost), available 25 → 7: the 18 sent are busy until the next
  day.
- **Loot:** the reward screen's $8,100 went into the stash as diamonds, as a turf war's loot does.
  Also on the screen: 9 soldiers dead, a Practical Shotgun found.

A bridged turf war now plays and resolves like a campaign one, for the host. The difficulty chosen in
the lobby still doesn't carry over (011 round 3).

## Round 10: everything in RockayBridge 0.15.0

The probe is no longer needed for turf wars. Ctrl+Alt+H on the turf war's soldier screen:
- reads soldiers and enemies from the screen, and the gangs, tiers, difficulties, heat and respect
  from the campaign job manager (the secondary gang now from `PickSecondaryEnemyVariationForMission`;
  HubVariant stays quickplay's), log `TURF_CAPTURE …`;
- writes them to wanted.txt (`turf=1`, `story=1`, `class_path`, `turf_meta`, `turf_fps`);
- opens the lobby with the campaign mission class instead of a quickplay one;
- at level load (`IGS_GameStateGame` created) patches `Meta2FPSData` and sends the warzone numbers,
  log `TURF_PATCH …`, `TURF_META …`. Skipped once the result is captured.

**The map (0.15.1).** Turf wars have several maps. The campaign picks one per tile:
`BP_CityMapComponent.GetSuitableTurfwarMissionID` chooses a turf-war mission ID whose
`BackdropType` matches the tile's, and `BP_JobManagerComponent.PrepareMeta2FPS_Data` copies that
mission's `FPSMissionInfo` `BackdropType` → `HubVariant`, `TileEnviroment` → `TileEnvironment` and
`LightingScenario` into the start struct. The quickplay lobby builds its struct from the quickplay
database, which doesn't have campaign turf-war IDs, and the probe used values dumped from a different
job. The bridge already opens the lobby with the campaign's mission ID, and now also reads the
three values from `job:GetFPSMissionInfo()` and patches them at level load. Log: `TURF_MAP level=…`,
`TURF_PATCH lobby had …`.

The cost and busy soldiers (round 9) stay as they were. Pass: the same 18 vs 12 fight, cost and busy
soldiers as round 9, using only Ctrl+Alt+H.

## Round 10 result: PASS (bridge only)

Tile 24, `BP_generic_TerritoryRivalAttack_Prototype_H1S_MissionID_C`, only Ctrl+Alt+H, no probe keys.
- `TURF_CAPTURE soldiers=19 enemies=12`; the mission was 19 vs 12.
- `TURF_SOLDIERS set=19 read_back=19`, `TURF_PAY ok=true`: balance 151,860 → 123,760, the
  $28,100 sending cost for 19.
- Army 25 → 19 (6 lost), available 6: the 13 survivors are busy.
- Map: Low Haven, a port.

`job:GetFPSMissionInfo()` returned nothing from Lua, so the map fields were not patched. The lobby
already had `HubVariant=1 TileEnvironment=1 LightingScenario=2`. HubVariant 1 is
`Ocean1Side_HarborSK4` if the enum keeps its declared order (AllRandom, Ocean1Side_HarborSK4,
HighwayMiddle, CanalMiddle, Ocean1Side_Beach, Ocean2Side_Harbor), which fits the port. The lobby
likely builds it from the same mission ID's database row (`GetMetaMissionFPSData` also copies
`BackdropType`). 0.15.2 logs the tile's backdrop (`TURF_MAP tile_backdrop=…`) and the error, so the
next run shows whether the lobby's backdrop matches the tile's.

## Round 11: the map follows the mission ID (PASS)

A different turf war: Tile 6, Midtown, `BP_generic_TerritoryRivalAttack_Prototype_CAN_MissionID_C`,
20 vs 23, mission matched. The lobby had `HubVariant=3` (round 10's `_H1S_` mission had 1).
With the declared enum order, 1 is `Ocean1Side_HarborSK4` and 3 is `CanalMiddle`, matching the
`_H1S_`/`_CAN_` suffixes and the maps seen (port, canal district). The campaign encodes the map in the
turf-war mission ID it picks for the tile, and the lobby opened with that ID fills HubVariant from it.
`MapTile.GetBackdropType` returned nothing from Lua and `GetFPSMissionInfo` fails (the error object
is a function, as with the other struct returns). 0.15.3 drops those reads; nothing to patch.

## Guest run 1: no guest can join a Ctrl+Alt+H lobby (FAIL, fixed in 0.16.0)

- Turf-war lobby from Ctrl+Alt+H: invite button enabled, 3 open slots, but no join code and the
  invite did nothing. The guest's joins timed out.
- Isolation: with all Rockay mods off, then with only RockayBridge, then with all three, the guest
  joined a plain lobby opened from Play. So the mods don't break joining; the Ctrl+Alt+H path does.
- With Play pressed once after starting the game, the Ctrl+Alt+H lobby showed a join code and the
  invite arrived, but the join still timed out, for the turf war and for Gas Station alike.
- No guest had ever joined a Ctrl+Alt+H lobby: MVP step 2 used a lobby opened from Play, and
  0.9.4's invites were only checked solo.

**Cause:** the title screen's Play opens the multiplayer menu with `?listen`
(`UMG_MainMenuBase.OnShouldOpenMultiplayer` → `IGS_OpenLevel(MultiplayerMenu, true, "?listen")`).
Ctrl+Alt+H opened it with no options, so the host advertised a session but wasn't a listen
server. 0.16.0 passes `?listen`. The missing join code without Play is a separate issue: the
bridge's sign-in (`LoginUser` with empty credentials) doesn't do everything Play does. Until that's
fixed, press Play once after starting the game.

## Guest run 2 (0.16.0): the guest joins and plays (PASS, two issues)

Play once, then Ctrl+Alt+H on Tile 6's turf war: join code, invite, the guest joined and the turf
war played to the end (`HOST_SESSION already exists`, `TURF_PATCH` as solo).

Issues:
- **Guest never respawns.** When the host dies, the host swaps into a soldier; when the guest dies,
  nothing happens for them.
- **Pink arms** after a respawn (first-person arms without a material).

What the ModKit shows: the warzone has no respawn logic in blueprints. `BP_WarzoneAttackMissionObject`
is empty, `OBJ_WRZ_Attack` only runs objectives, `BP_HubComp_WarzoneAttack_Helper` only picks the
scenario. The swap is native: `AIGS_ScriptManagerBase::OnWarzonePlayerSwapRequested(Controller)` and
`UPaybackPlayerSwapper` (`ForceSwapToPawn`, `FinishSwap`; `APaybackGameModeBase::HandleInactivePlayersSwap`).
Turf wars are single-player in the campaign, so the native swap may never have handled a remote
player, and the soldier pawns may have no first-person arms. Not known yet whether the pink arms
also happen in the campaign's own turf war.

## Next step

Solo baseline: in the campaign itself (no bridge), die once in a turf war and check whether the
swap gives pink arms too. Then decide whether guest respawn is worth chasing in native code or the
MVP accepts it (a dead guest spectates until the end).
