# Changelog

## Experiment 016 — guest return (2026-12-06)

- Rockay Together Companion 0.4.0: a guest session writes `companionsession.txt` for the mod.
- RockayLiveSync 0.6.0 to 0.6.2 (load from the menu widget, repeated until the map is up): with a companion guest session, the debrief's Continue (or Ctrl+Shift+C)
  installs the host's latest career and returns to the campaign map. [016](docs/experiments/016-guest-return.md)

## Experiment 015 — relay (2026-12-06)

- Relay 0.1.0 (`companion/src/RockayCompanion.Relay`, SignalR): pairs a host and up to three
  guests by session code so nobody needs an open port; `tools/deploy-relay.ps1` (Azure F1).
  [015](docs/experiments/015-relay.md) Solo game check through a local relay passed.
- Relay 0.1.1: rate limit per forwarded client IP behind a local tunnel;
  `tools/run-relay-tunnel.ps1` runs it behind a Cloudflare Tunnel (hosting decision, not Azure).
  Two-PC friend run through the tunnel passed, including a real job on the host.
- Rockay Together Companion 0.3.0: Online (relay, default) / Direct; the relay assigns the code.

## Experiment 014 — companion (2026-12-06)

- Rockay Together Companion 0.2.0: soldier counts from the host's career (fixes the open army
  point), host lists its LAN / Tailscale / public addresses, `tools/publish-companion.ps1`.
- Rockay Together Companion 0.1.0 (`companion/`, WPF): host sends its career over direct TCP after
  every change (session code, up to three guests); guest backs up its own career, installs or mirrors the
  host's, and restores its own afterwards, also after a crash. [014](docs/experiments/014-companion.md)
- RockayLiveSync 0.5.0: runs the F12 full mirror when the companion asks
  (`companion\command.txt`) and answers in `companion\ack.txt`; F12 reports its early aborts.

## Experiment 013 — turf-war defence (2026-12-05)

- RockayBridge 0.18.3: the guard and pawn watch keep object paths, not objects, and look them up on
  each check (013 guest run 2 crashed on a destroyed cached controller at mission start).
  [013](docs/experiments/013-turf-defence.md)
- RockayBridge 0.18.4: in turf wars, clears a player's script invulnerability once it has held over
  5 s (`SCM_WRZ_Attack` leaves the first of two players spawning within 2 s invulnerable).
- RockayBridge 0.18.5: logs each player's invulnerability values (`INVULN_STATE`); Ctrl+Alt+V clears
  script and code invulnerability on every player (0.18.4 never saw the flag).
- RockayBridge 0.18.6: the turf-war watchdog reads the `ScriptInvulnerable` property
  (`IsScriptInvulnerable()` can't be called from Lua) and clears it after 5 s; Ctrl+Alt+V stays as a
  manual fallback.
- RockayBridge 0.18.7: when the game clears one player's spawn invulnerability, the bridge clears the
  other players from the same spawn window right away; the 5 s limit is only a fallback.
- RockayBridge 0.18.8: a guest respawned by the bridge gets the weapons of the soldier they took over
  (`GetPlayerLoadoutFromAICharacter` before the swap, `OverridePlayerInventory` after), like the host.
- RockayBridge 0.18.9: Ctrl+Alt+L probes how to read an allied soldier's weapons from Lua (0.18.8's
  call failed every time) and tries to give them to the host.

## Experiment 012 — guest respawn in turf wars (2026-12-05)

- RockayBridge 0.17.0: traces the turf-war swap path (`SWAP_TRACE`), Ctrl+Alt+G swaps dead guests
  into a soldier from the host, Ctrl+Alt+J lists pawns. [012](docs/experiments/012-guest-respawn.md)
- RockayBridge 0.17.1: no hooks on blueprint-only events (0.17.0 crashed on death); the guest-swap
  fallback uses the player's `HeistersBackup` soldiers.
- RockayBridge 0.17.2: still crashed on death; only the game mode and swapper are traced now.
- RockayBridge 0.17.3: crashed again with no trace line; swap tracing is off to test without hooks.
- RockayBridge 0.17.4: no crash without hooks; a hook-free pawn watch (`PAWN_WATCH`) replaces the trace.
- RockayBridge 0.18.0: guest guard. When a guest's pawn dies, the bridge clears the level's `ScriptManagerInstance` for 1.8 s so the turf war's script manager can't swap the host, then restores it, undoes the host's input freeze and swaps the guest. Ctrl+Alt+K arms the same guard for the host's next death (solo test). Dead state now read from `ObjectStatus.R_IsDead`.
- RockayBridge 0.18.1: the guard and the pawn watch find the game mode and controllers every 2 s instead of scanning all objects up to 11 times a second (0.18.0 lagged); guard check every 200 ms.
- RockayBridge 0.18.2: the guard lifts the host's input freeze right after a guest's death instead of after the 1.8 s window.

## Experiment 011 — bridged turf wars are playable (2026-12-03)

- RockayBridge 0.16.0: Ctrl+Alt+H opens the multiplayer menu with `?listen`, as Play does.
  Before, guests could see the invite but timed out joining any Ctrl+Alt+H lobby. Press Play once
  after starting the game, or the lobby has no join code.
- RockayBridge 0.15.0: turf wars need only Ctrl+Alt+H on the soldier screen. The capture, the
  lobby with the campaign mission ID and the level-load patch moved here from RockayStoryProbe.
  0.15.1 also sends the mission's backdrop, tile environment and lighting, as the campaign does.
  0.15.2: reading them fails from Lua; logs the tile's backdrop instead. Round 10 passed with the
  bridge alone (19 vs 12, $28,100 charged, 13 survivors busy).
  0.15.3: the map follows the campaign's mission ID already (round 11, canal map); the map reads
  are removed.
- RockayBridge 0.14.0 / RockayStoryProbe 0.4.0: before the apply, the bridge sets the turf war's
  soldier count from F11 and calls `PayMoneyForTurfWar`, so a bridged turf war charges the sending
  cost and keeps the sent soldiers busy until the next day, like a campaign one.
- RockayStoryProbe 0.3.0 (issue #8): for a turf war opened with F11, the probe writes the enemy
  and ally gang and tiers, district, difficulty, heat and respect into the live transfer
  handler's `Meta2FPSData` field by field when the mission's game state is created. Enemies,
  allies and the captain spawn; the win returns to the campaign and the tile goes to Baker.
  Ctrl+Alt+F5 switches the patch variant, Ctrl+Alt+F12 patches by hand.
  RockayStoryProbe 0.3.1–0.3.9: the gang and tiers come from the campaign job manager, your
  soldiers from the soldier screen's slider and the enemy army from the same screen; a bridged
  turf war now plays with the screen's numbers. Cost and busy soldiers are not applied yet.
  [011](docs/experiments/011-turf-start-data.md)

## Experiment 010 — turf wars: apply works, fight stays empty (2026-12-03)

- RockayBridge 0.13.0 (issue #8): after the return the bridge also finds turf wars
  (`TurfWarsOnMap`) and picks the one on the wanted tile. A turf war won from a quickplay lobby
  hands the tile to Baker.
- RockayStoryProbe 0.1.9–0.2.2: F7 records the job's tile and F11 passes it on; F11 also sends the
  warzone numbers (`MetaData.SmallHit.WZA/WZD.*`). The level still spawns no enemies or allies.
  A native hook on the static `SetMetaData` (0.2.0) hung the game and is gone.
- RockayStoryProbe 0.2.4: Ctrl+Alt+F8 dumps the mission's Meta2FPS struct. A bridged turf war
  starts as quickplay (`StartupSource` 2, tiers unset), which most likely skips the warzone
  setup; writing the struct back from Lua wipes it. Turf wars stay solo for the MVP.
  [010](docs/experiments/010-turf-wars.md)

## Experiment 009 — full guest mirror: PASS (2026-12-03)

- RockayLiveSync 0.4.2 (issue #2). Ctrl+Shift+F12 mirrors a swapped career in place: cash,
  jobs, day, crew, stash, tile owners, turf wars, heat and army update on the map without a
  level reload. Turf wars are removed before the reload (they doubled otherwise), heat is
  redrawn through `BP_CityMap.UpdateHeatAndInvestigation`, and the army counts are sent with
  `PlayersArmyAmountUpdated`.
- RockayLiveSync 0.4.4: goals mirror too. F12 resets the old goal graphs, empties
  `CurrentGoals` and reloads through `BP_GoalManagerComponent.Initialize` (its `Load` returns a
  TMap). A whole different career (Gas Station day 1 over Hielo day 5) swaps in with one goal.
  [009](docs/experiments/009-full-mirror.md)

## Experiment 008 — story results: C1 works, C2 untested (2026-12-02)

- RockayBridge 0.12.0 (issue #1). C1: before the apply, the bridge sets the story out-parameters
  that the story graphs check (`IGS_MetaTransferHandler.SetMissionData`, static), using success
  defaults from the new `storyparams.lua`, e.g. `TargetDead = 1`. C2: the 26 zero-pay story jobs
  (`IgnoreLootAndWeapons`) credit nothing and no longer fall back to the objective value.
  Tested: `TargetDead = 1` is stored with the finished Hielo job, where story checks read it;
  money jobs unchanged. Not seen yet: a story branch taken, and a zero-pay job.
  [008](docs/experiments/008-story-results.md)

## RockayStoryProbe 0.1.8 — stutter fix (2026-12-02)

- Removed the 1 s loop (004 trace hooks and a `FindFirstOf("GameModeBase")` object scan
  every second). That loop caused a once-per-second stutter, gone with 0.1.8 (maintainer).
  Hotkeys unchanged. One Ctrl+Alt+F10 press crashed the game inside `EndMission` the same
  day (no dump); the retry worked.

## Experiment 007 — straight back to the campaign: PASS (2026-12-02)

- RockayBridge 0.11.2: a new result is no longer dropped as a duplicate of an already applied one
  with the same values (two instant wins of the same job in a row).
- RockayBridge 0.11.1: the return starts inside the Continue hook behind the menu's own fade
  and loader, with no waits. The Play menu still shows for 200–500 ms (was about 1.3 s).
- RockayBridge 0.11.0: the return starts when Continue is pressed on the quickplay debrief
  (hook on `UMG_MultiplayerMenuBase.OnContinueFromDebriefScreen`) instead of a timer.
- RockayBridge 0.10.2: shorter waits, 8 s on the debrief (was 20 s) and 1 s on the map
  before the apply (was 3 s).
- RockayBridge 0.10.1: the preparation hook no longer re-arms a job while it is being
  applied from the map (0.10.0 left the finished job in `wanted.txt`).
- RockayBridge 0.10.0 (issue #12, B1/B2). After a captured win of the job hosted with
  Ctrl+Alt+H, the host returns to the campaign by itself after 20 s of debrief
  (Continue's steps, then `MetaMenu?resume_career=1`); Ctrl+Alt+C returns at once.
  On the campaign map the pending result is applied to the job found in `JobsOnMap`,
  and the map event queue is played. Apply-on-preparation stays as a fallback.
  [007](docs/experiments/007-straight-back-to-campaign.md)

## Experiment 006 — live campaign map refresh: PASS solo (2026-12-02)

- New throwaway mod `mvp/RockayLiveSync` 0.3.0 (Ctrl+Shift+F1..F11). Cash, removed,
  added and completed jobs update on the city map without a level reload. A swapped
  career file can be re-read in place (Ctrl+Shift+F11: RemoveJob all, clear the save
  cache, finance/job `Load`, replay `JobAdded`, play the map event queue). Re-running
  `Initialize Components` hangs the game.
  [006](docs/experiments/006-live-map-refresh.md)

## Experiment 004 — story missions in co-op: PASS solo (2026-12-01)

- Story missions use the same job system as money jobs: `UMETA_StoryMission`, same job
  manager, same return path. 140 campaign Story missions: 47 exact quickplay twins,
  52 level-only, 41 story-only levels.
  [004 results](docs/experiments/004-story-missions-results.md)
- New throwaway probe `mvp/RockayStoryProbe` 0.1.7: Ctrl+Alt+F7 dumps jobs, goals and
  twin coverage; Ctrl+Alt+F11 opens an Invite Only lobby with the campaign story ID itself
  (`DEBUG_CreateMission`); Ctrl+Alt+F10 wins the running mission
  (`IGS_PaybackGameplayStatics.EndMission`, Success); flushed `trace.txt` of the quickplay
  result path.
- Verified solo: Gold Cup "Security Inspection" played from quickplay, applied to the
  campaign by RockayBridge, story advanced. Its 1-heister cap blocks invites and bots.
- RockayBridge 0.9.5: reading `MissionResult.MissionClassID` on a story lobby's debrief
  crashed UE4SS; skipped when `wanted.txt` has `story=1`, ID taken from `wanted.txt`.
  Money-job flow and Ctrl+Alt+H unchanged.
- Added [modkit-campaign-coop-prompt.md](docs/modkit-campaign-coop-prompt.md) with the
  story-mission questions for the ModKit.

## MVP step 2 — two-player loop: PASS (2026-11-30)

- Host and friend won the quickplay Gas Station twice (day 1 and day 2) via
  Invite Only; each result auto-applied on opening the campaign preparation and
  removed the job (cash 135,000 → 172,143 → day 2 181,323 → 209,760).
- RockayBridge 0.2.3 credits the full quickplay payout, including the +20%
  Invite Only bonus when 2+ humans played (46,731 and 36,164 reproduced).
- Next: Step 3 decide.
- RockayBridge 0.3.2: opening a campaign job's preparation stores it as wanted;
  any Invite Only quickplay lobby is switched to its counterpart
  (`DEBUG_CreateMission` + `SetMissionConfiguration` + `SetCurrentJob`). Solo run
  verified: right map, payout captured and applied. 0.3.0 crashed reading
  `QPLobbyMissionInfo` and stacking hooks; fixed. 0.4.0 tries creating the lobby
  itself on entering Missions (`BP_GameMode_Menu.RequestMissionLobby`), untested.
- 0.4.3: parked lobby auto-create and the runtime level+scenario scan after four
  tries without a working result (the last stalled the mod's poll silently).
  Campaign and quickplay IDs differ for e.g. armored vans (`ArmoredVan-LoadingTruck`
  vs `AVH_LoadingTruck`); level+scenario (`GetFPSMissionID`, `GetScenario`) is the
  right key, to be built offline from cooked mission tables instead.
- 0.5.0: `Scripts/jobmap.lua`, generated by `tools/build_jobmap.py` from the cooked
  meta and quickplay mission tables (same FPS level + scenario, district preferred),
  maps 301 campaign jobs to a quickplay counterpart (185 have none). Used for the
  lobby switch and for matching captured results. Verified solo with the armored
  truck "Cost-Effective": lobby switched to `AVH_LoadingTruck_DowntownCenter`, win
  captured (39,998) and applied in the campaign.
- 0.7.0 (option A): on reaching the multiplayer menu (Play) with a wanted campaign
  job, the mod opens the lobby screen via `UMG_MultiplayerMenuBase."Open Multiplayer
  LobbyWithMission"` (fallback `BP_GameMode_Menu.RequestMissionLobby`) and presses the
  intro's `OnContinue` once visible. The Ctrl+Alt+H campaign jump is parked: direct
  `OpenLevel("MultiplayerMenu")` hangs on the loading screen, and
  `BP_MultiplayerGameInstance."Quit To Menu"(PC, 255)` from preparation does nothing.
- 0.8.0: Ctrl+Alt+H works. It loads `MultiplayerMenu` through the pause menu's own
  async loader (`Default__IGS_OpenLevel:OpenLevel(wco, "MultiplayerMenu", true, "")`
  then `:Activate()`); the lobby screen opens and Continue is pressed about 6 s after
  the key. Verified solo once.
- 0.8.2: that jump skipped the title screen's `CreateBaseSession` (no invites), so the
  mod calls `BP_MultiplayerGameInstance.CreateBaseSession` on arrival, then opens the
  lobby 3 s later (~9 s key to lobby). The mod no longer presses Play on the title
  screen. Note: the quickplay profile reset to a fresh save around 20:57 UTC during the
  0.6.x quit-to-menu tries (`QuickplaySlot.sav` 26 KB -> 2.9 KB); cause not pinned down,
  user declined a restore.
- 0.9.4: one key, no pause, invites work (verified solo, no Play at startup). Ctrl+Alt+H
  does the title screen's sign-in itself: `Default__LoginUserCallbackProxy:LoginUser(wco,
  PC, "", "", ""):Activate()`, then after 1.5 s the game-loader jump to `MultiplayerMenu`.
  On arrival: `NotifyPrivilegeCheckResult(0..2, true)` + `CreateBaseSession` on the game
  instance, then the lobby opens as soon as `UMG_MultiplayerHub_C:IsThisScreenOnTop()`
  (no fixed wait; "menu widget visible" fired too early in 0.9.1). Poll is 250 ms.

## MVP step 1 — save-bridge kill test: PASS via Route A (2026-11-30)

- New throwaway mod `mvp/RockayBridge` 0.1.2 (Ctrl+Alt+F5 state, Ctrl+Alt+F6 apply).
  F6 calls `BP_JobManagerComponent.ProcessReturnedFromFpsData` on the campaign's
  `CurrentJob` with a hand-built success payload (`MissionResult=2`, minimal
  shared data), then `BP_FinanceManagerComponent.MissionMoneyEarned(payout)`.
- Solo quickplay Gas Station win paid 34,849. In a fresh Baker's Battle run, F6
  in Gas Station preparation showed the stock success debrief, removed the job
  from the map, and set cash 135,000 → 167,749 (payout minus 2.1k costs). Cash,
  day and job state survived quit-to-menu and Continue; another job opens. Route B
  not needed.
- Learned: native `RegisterHook` on `IGS_MetaTransferHandler` hangs the game
  (0.1.0, removed). The handler ignores `MoneyCollected` (pays from loot maps).
  Quickplay clears its transfer data before the results screen, so the payout is
  read from `Mods/RockayBridge/payout.txt` for now.
- Next: Step 2 two-player loop; automate payout capture from the quickplay debrief.
- RockayBridge 0.2.2: no keys needed. BP hooks on the quickplay debrief capture the
  result (payout = ObjectiveValue + BonusCash, 35,684 verified), and opening the
  matching campaign job's preparation applies it (IDs matched by name: 17 of 28
  campaign jobs). Debriefs show 2 of 3 stars (bonus objective not passed through).

## Unreleased — fast MVP documentation reset (2026-11-30)

- Replaced the Phase 0 feasibility plan with a fast MVP plan in POC_PLAN.md:
  a one-day solo save-bridge kill test, then one two-player loop, then a decision.
- Loosened AGENTS.md: timeboxes, a two-attempt pivot rule, and permission to
  call functions, hook and edit saves on disposable backed-up careers.
- Slimmed README, HANDOFF, feasibility and blockers to the current state only.
- Archived the previous versions in `docs/archive/phase0-2026-11-30/`.
  No code, config or experiment reports changed.

## Unreleased — Campaign co-op feasibility

- Updated the standing development workflow to prioritize the next
  gameplay blocker, use timeboxed native experiments and batch guest tests.
- Recorded the maintainer’s observation that the same Gas Station job
  remains available. The next experiment focuses on host result availability.

- Combined campaign-selected private play and career return into one Gas
  Station playtest. The feasibility gate now ends at entry into a second
  campaign-selected mission after applying one real host result.
- Confirmed cooked native heist setup and result processing call sites.
  The result processor uses pending job and transfer state and can write to
  the campaign. Runtime result transport and application remain open.
- Verified the existing read-only `0.0.3-poc03.5` deployment for the
  combined playtest.

## Unreleased — quickplay configuration (`0.0.3-poc03.4`)

- Batch the native lobby definition and three configuration enums with
  metadata for five quickplay function candidates.
  Verified the private Downtown Canal variant and matched cooked flags.
  [003-B1 results](docs/experiments/003-quickplay-lobby-configuration-results.md)
- Verified standalone mode during ordinary campaign Gas Station gameplay.
  [003-A5 results](docs/experiments/003-gas-station-standalone-results.md)
- Verified a private native Gas Station win with two humans and return to
  Missions. [003-B2 results](docs/experiments/003-native-two-player-control-results.md)

## Unreleased — standalone world check (`0.0.3-poc03.3`)

- Add one guarded `IsStandalone` query after world qualification.
  Verified true at the main menu and false during solo private quickplay.
  [003-A4 results](docs/experiments/003-standalone-world-results.md)
- Observed an EOS driver in private quickplay Robbery and no valid driver in
  campaign Robbery. [003-A3 results](docs/experiments/003-active-world-network-results.md)

## Unreleased — active world network evidence (`0.0.3-poc03.2`)

- Use F9 to qualify the game's active world and sample its network driver and
  server-connection presence. Keep the probe read-only and free of hooks.
  [003-A3 procedure](docs/experiments/POC-03.md#003-a3--active-world-network-evidence)
- Verified launch metadata for five functions at the main menu and heist
  preparation. [003-A2 results](docs/experiments/003-campaign-launch-metadata-results.md)

## Unreleased — campaign launch metadata (`0.0.3-poc03.1`)

- Replace F9 script hook observation with a bounded function metadata capture
  after three quickplay hook removal requests failed across campaign travel.
  [003-A1 results](docs/experiments/003-campaign-launch-results.md)
- Accept .16 and .3.1 campaign logs in the snapshot exporter. Metadata captures
  use their own log markers. [003-A2](docs/experiments/POC-03.md#003-a2--campaign-launch-metadata)

## Unreleased — display crew candidates and mission tiles (`0.0.2-poc02.16`)

- Sample an owned widget's direct paperdoll reference after validating its
  world, class, mapping, uniqueness within the capture and matching character
  enum. Report whether the backlink was matched or unavailable.
- Emit `MISSION_TILE_JSON` for selected MoneyMaking jobs.
  [002-K](docs/testing/002-display-crew-mission-tile-results.md) verified the
  Strip Mall tile and repeated display IDs on the same slots. Fifteen installed
  hashes match and 382 Lua mocks pass.
- Export structured JSON from a local .16 log. Reject batches with conflicting
  selection, conflicting job samples or missing required data. Seven Python
  tests cover the exporter.
- Verified Ace's ID across slots 2 and 3. A local closed-save cross-check
  corroborated the crew ID and identified a candidate run counter scoped to
  the tested host profile and campaign mode.
  [002-K2](docs/testing/002-display-crew-slot-move-results.md), [002-S](docs/testing/002-saved-campaign-results.md).
- Verified the live Gas Station descriptor against the saved row and exact
  lobby counterpart. The PoC02 read-only data gate passes on Steam build
  25106786. The joined evidence records the differing bonus objective presets
  for PoC03. [002-L](docs/testing/002-gas-station-descriptor-results.md).
- Prepared the first PoC03 solo campaign launch trace using the installed
  observer. [003-A1](docs/experiments/POC-03.md).

## Unreleased — campaign paperdoll subclass (`0.0.2-poc02.15`)

- Qualify the observed campaign paperdoll subclass against its exact base.
  Check inherited field metadata on the declaring class before reading values.
  Fifteen installed hashes and 377 mocks pass.
  [002-J2](docs/testing/002-paperdoll-subclass-results.md) qualified the class
  and metadata. The backlink was unavailable.

## Unreleased — linked preparation paperdoll IDs (`0.0.2-poc02.14`)

- Sample the mapped paperdoll data for populated preparation slots. Require
  same-world actors, a matching slot backlink and a matching cached enum
  before logging the candidate generic ID.
- Supersede the actor character-data pointer route, which was absent in
  filled slots again during [002-I](docs/testing/002-mission-descriptor-results.md).
  Fifteen installed hashes and 374 mocks pass. [002-J](docs/testing/002-paperdoll-crew-results.md)
  reached the campaign subclass and stopped at the class guard.

## Unreleased — selected campaign mission descriptor (`0.0.2-poc02.13`)

- F8 emits a versioned JSON row for a selected ordinary MoneyMaking job with
  qualified definition, difficulty, AI tiers, wanted stars, intel and loot.
  The stage checks the selected flag on the same owned job. The F8 and F7
  stage counts stay at six and two, respectively.
- Retired live tracking of a career ID across captures after [002-H](docs/testing/002-career-revisit-results.md)
  observed a different ID after Continue.
- Fifteen installed hashes match and 372 Lua mocks pass.
  [002-I](docs/testing/002-mission-descriptor-results.md) verified the Strip
  Mall descriptor and cancellation control.

## Unreleased — career ID menu revisit (`0.0.2-poc02.12`)

- Record that both comparison caches have IDs different from the career ID.
- Compare one private in-process baseline after a no-campaign observation.
  Emit only status and release the baseline after comparison. Four new mocks
  pass. [002-H](docs/testing/002-career-revisit-results.md) observed a different
  ID after Continue.

## Unreleased — cached ID scope comparison (`0.0.2-poc02.11`)

- Record a filled career cache, matching slots and populated ID from 002-F.
- Compare the career ID to qualified account and quickplay cache values locally.
  Emit only match, difference or unavailability. Four added mocks pass.
  [002-G](docs/testing/002-id-scope-results.md) observed two differences.

## Unreleased — career cache qualification (`0.0.2-poc02.10`)

- Verify that the focused F7 path captures both preparation and map return.
  Record that both candidate character data pointers were unavailable.
- Replace the repeated F8 world context stage with an owned career cache
  probe. It logs only booleans for private fields. Six new mock cases pass.
  [002-F](docs/testing/002-career-cache-results.md) verified the cache and menu control.

## Unreleased — focused preparation capture (`0.0.2-poc02.9`)

- Add Ctrl+Alt+F7 to read preparation slots first and check the selected job
  after one one-second delay. F7 and the full F8 batch share a busy guard.
- Preserve evidence from the [two .8 attempts](docs/testing/002-character-ids-results.md),
  which recorded empty slots and busy requests.
  [002-E2](docs/testing/002-focused-character-ids-results.md) verified focused timing and cancellation.

## Unreleased — preparation character data (`0.0.2-poc02.8`)

- Record empty menu-slot tags during preparation. Replace tag sampling with
  guarded reads of raw character IDs from linked character data.
- Validate the slot backlink and reject a mismatch between the character enum
  and cached slot ID. [002-E](docs/testing/002-character-ids.md) remains pending.

## Unreleased — preparation character tags (`0.0.2-poc02.7`)

- Record filled and empty slot cache values and the generic archetype ambiguity.
- Sample the menu-slot actor's mapped character tag after class, ownership, world
  and reflected type checks. Four new mocks pass. [002-D](docs/testing/002-slot-tags-results.md)
  observed empty tags for both filled slots.

## Unreleased — owned preparation widget (`0.0.2-poc02.6`)

- Read the dedicated heister selection widget pointer after observations showed
  no valid `ActiveScreenWidget` value during preparation.
- Check widget and slot ownership before sampling and retain the raw cache values
  for state comparison. [002-C4](docs/testing/002-owned-selection-results.md) verified reads.

## Unreleased — preparation widget metaclasses (`0.0.2-poc02.5`)

- Use the cooked UMG metaclass on the menu, preparation and slot widget guards.
  Include the actual class on menu or slot mismatch.
- Preserve the [002-C2 results](docs/testing/002-preparation-retest-results.md).
  [002-C3](docs/testing/002-widget-metaclass-results.md) confirmed the menu class.

## Unreleased — preparation metadata cutoff fix (`0.0.2-poc02.4`)

- Keep the preparation metadata limits and stop each scan after the last
  required field qualifies. Two regression cases cover successful early stop
  and missing metadata at the original cap.
- Preserve the [002-C results](docs/testing/002-preparation-slots-results.md).
  [002-C2](docs/testing/002-preparation-retest-results.md) reached the menu class guard.

## Unreleased — active preparation slots (`0.0.2-poc02.3`)

- Record the verified roster count, the preparation count mismatch, and the
  selected Strip Mall Robbery definition and matching cooked quickplay row.
- Replace the F8 native lobby snapshot with a guarded read of four cached
  preparation slot IDs. Six new mock cases pass. The
  [002-C test](docs/testing/002-preparation-slots-results.md) stopped at the
  game-state field cap.

## Unreleased — campaign crew counts (`0.0.2-poc02.2`)

- Record repeatable day and balance values and a clean main-menu control.
  Visible progress was stable. Six changed save paths match the disabled control.
- Replace the crew and launch metadata stage with guarded lengths of
  `CrewHeisters` and `HeistersOnJob`. Five new mock cases pass. The
  [002-B runtime check](docs/testing/002-crew-counts-results.md) verified lengths.

## Unreleased — campaign day and balance (`0.0.2-poc02.1`)

- Add a read-only F8 stage for campaign day and balance. Qualify the game mode,
  owned components and scalar metadata before emitting a versioned log row.
- Retire the repeated launch metadata stage from the active batch. Preserve
  six stages and keep the .17 scripts available for rollback.
- Add 12 Lua mock cases. Verify the 15-script deployment and prepare the
  [002-A city-map test](docs/testing/002-day-balance.md). Runtime remains pending.

## Unreleased — reserved launch capture (.17)

- Record .16's two early snapshots and clean removal requests; FPS class remains
  absent and the StartMission snapshot was skipped by the cap.
- Reserve one preparation and one StartMission slot without adding work/budgets.
  Promote only waiting preparation captures; queue launch separately if preparation
  is running. Preserve cancellation, argument isolation and existing readers.
- Add five regression cases (314 total). Deploy fourteen verified files and preserve
  .16 rollback/log. Test 001-L5 confirms the reserved launch window, with both
  FPS fields absent and five removal requests returning without errors.
- Resolve exact campaign and quickplay definition rows from cooked mission
  tables offline. Prepare a menu-and-lobby check for the jewelry candidate.
- Record the exact jewelry lobby and campaign gas station reads, plus the
  gas station's stock quickplay counterpart. Confirm the same six save-file
  hash changes recur by path with the probe disabled, then restore activation.
- Identify Shops as the Gas Station selection route and capture the exact
  private lobby ID. Close POC 01 runtime access and record POC 02 day and
  balance candidates.

## Unreleased — event-triggered descriptor sampling (.16)

- Record .15 delivery of StartMission, LogStartFPSMission and LogStartQuickplayMission
  once each; both GameInstance helpers remain zero. Five removal requests, no
  errors/truncation; gameplay/no problems confirmed. Preserve actual callback
  evidence without inferring argument identity, stack nesting or FPS mapping.
- Queue guarded quickplay/GameInstance reads from those observed events using
  source strings only. Coalesce bursts, cap two natural windows, share one soft
  50 ms deadline per window, and cancel pending work before detach/rollback/errors.
- Keep callback arguments unread; reacquire roots only on the scheduled path.
  No additional hooks, game functions, timers, save writes or automatic replays.
- Add 25 mock cases (309 total). Deploy fourteen verified Lua files; retain .15
  rollback/log and fresh stable backup (117 files / 745,082 bytes / 13 .sav).
  Document 001-L4; event-timed native reads NOT_RUN.

## Unreleased — batched Blueprint launch helpers (.15)

- Record .14 script registration/removal request with zero callbacks during a
  maintainer-confirmed gameplay launch; no problems reported. Preserve negative
  evidence without claiming the function was unused or callback delivery proven.
- Expand opt-in F9 observation to five SDK-declared void Blueprint helpers.
  Preflight every target before registering any; collect independent metadata
  after a miss, reject native/delegate flags and roll back known partial setup.
- Keep callbacks argument-free with no UObject reads; cap total call output at
  eight rows and preserve capped per-target summaries. No auto-arm/rearm or
  native launch hook. Retain the .14 module inactive for rollback/mock coverage.
- Add 32 mock cases (284 total). Deploy thirteen verified Lua files, preserve
  .14 scripts/log and a stable verified save backup (116 files / 750,662 bytes /
  13 .sav), and document 001-L3. New runtime delivery NOT_RUN.

## Unreleased — count-only Blueprint host observer (.14)

- Add optional CTRL+ALT+F9 arm/detach for the observed HostFromLobby Blueprint
  event, guarded by exact metadata/flags. No argument/UObject reads in callbacks,
  game invocation, native launch hook, automatic registration or rearm.
- Cap output at eight calls plus one truncation marker. Request removal only
  outside callbacks; distinguish a detach request from confirmed detachment.
  Uncertain registration/removal fails clearly and requires restart.
- Refine source findings: native detachment maps IDs correctly; the separate
  reference cleanup comparison can retain Lua references. The new observer uses
  the serialized script dispatch/removal path instead.
- Add 22 mock cases (252 total), preserve the F8 batch and document 001-L2.
  Deploy twelve verified Lua files with the game closed, retain .13 rollback/log
  and a fresh verified backup (115 files / 755,901 bytes / 13 .sav). Runtime NOT_RUN.

## Unreleased — agent continuation policy

- Clarify autonomous continuation after local test handoffs in AGENTS.md and link
  it from the handoff guide. Keep existing safety, evidence and approval gates.

## Unreleased — launch observation prerequisites (.13)

- Record 001-L1 main-menu capture: six matched stages, zero diagnostic errors,
  four declaring owners/raw function flags observed in 3 ms. Hook API presence
  is observed, but callbacks/arguments/cleanup remain unexercised. Preserve log
  and eleven matching deployed hashes; no repeated capture or code change.

- Replace the empty menu descriptor stage with bounded declaring-owner/raw-flag
  inspection of four SDK-derived launch/mapping functions and hook API presence.
  Preserve the first five stages and all delays/budgets; no hooks or game calls.
- Record matching reference-source cleanup concerns and missing thread/argument
  contracts. Metadata outcomes always retain observer=BLOCKED.
- Add 33 mock cases, bringing eleven suites to 230 cases; update six-stage
  entrypoint coverage and document menu-only test 001-L1. Native reads NOT_RUN.
- Deploy eleven verified Lua files with the game closed. Preserve .12 scripts/log,
  unchanged binaries/settings/activation, and a stable hash-verified save backup
  (114 files / 762,170 bytes / 13 .sav). No game launch or save restoration.

## Unreleased — owned menu mission descriptor (.12)

- Replace the empty GameInstance stage with one bounded owned MissionData probe
  for FPS definition class, map, transfer map and meta-mission pointer. Keep six
  stages/delays/budgets; do not guess the descriptor's package or use offsets.
- Add 40 mock cases (197 total), schema/ownership/mapping/lifetime/ancestry/text
  guards and six-stage entrypoint replacement coverage. Downstream reads remain unexercised.
- Deploy ten hash-matched Lua files with game closed; retain .11 scripts/log and
  fresh verified save backup. EXE/framework/activation/settings unchanged.
- Document one-launch lobby/optional mission-info test 001-N3 with no mission
  replay. Mapping remains unproven; POC 01 PARTIAL / feasibility HOLD.
- Record both .12 captures: 12 stages/zero diagnostic errors, mission-info panel
  confirmed and no problems reported. Root MissionData has no valid object in
  either state; no downstream class/map reads. Preserve the third negative cache
  route and move next investigation to normal call-path observation contracts.

## Unreleased — GameInstance mission context (.11)

- Add a sixth bounded stage reading the SDK-generated CurrentMission UClass ID
  from a guarded GameInstance/mapped struct. Log FPS, campaign, other or null
  outcomes without getters, hooks or mutation. Returned ancestry remains unverified.
- Add 27 mock cases (157 total) and extend entrypoint dispatch coverage to six
  stages. Document one-launch native private lobby/gameplay/return test 001-N2.
- Record alternative descriptor owners and the continued absence of mapping call
  bodies. Preserve null FPS lobby finding; POC 01 PARTIAL / feasibility HOLD.
- Deploy nine verified Lua files with game closed; retain .10 rollback/log and
  fresh hash-verified save backup. No loader/settings/game binary changes.
- Record .11 native lobby/gameplay/post-failure menu captures: 18 stages, zero
  diagnostic errors, failed mission with one human confirmed. GameInstance ID
  absent throughout; post-failure LastPlayedMission populated while selected
  mission fields clear. No FPS descriptor/bridge/persistence gate passed.

## Unreleased — native descriptor probe (.10)

- Add a fifth bounded read-only stage for native quickplay mission objects,
  exact `FPSMission ID` and mapped lobby MissionID, guarded by reflected types
  and the observed GameState owner class. No game functions are invoked.
- Preserve the original four stages and per-stage limits; one key runs all five.
- Add 31 mock checks (130 total), including failure paths and entrypoint dispatch.
  Native descriptor behavior was initially NOT_RUN. Document one-launch test 001-N1,
  mapping declaration limits and the GameState ownership lead. Feasibility HOLD.
- Deploy .10 with game closed; verify eight hashes and unchanged build/framework,
  activation/settings. Retain .9 scripts/log locally.
- Record .10 runtime results: two complete five-stage captures, zero diagnostic
  errors; exact field spelling/types and GameState owner observed. Native lobby
  definition ID is WinterOps-Boat; FPSMission ID and LastPlayedMission are null.
  FPS mapping/hosting remain unverified; POC 01 PARTIAL / feasibility HOLD.

## Unreleased — 0.0.1-poc01 (2026-11-25)

- Adopted Phase 0 feasibility-first sequencing with a production approval gate.
- Added isolated POC 01 Lua runtime name inspection, explicit capability/error
  handling, bounded reads/output and a soft CPU budget with honest traversal limits.
- Added mock-only tests and installation, rollback, solo capture and evidence instructions.
- Inspected UE4SS-CB 3.0.1 Patch 4 archive layout/settings; no game compatibility claimed.
- Inspected installed Steam build 25106786 and recorded executable hash; no loader found.
- Maintainer confirmed vanilla main-menu startup; installed isolated UE4SS-CB loader
  with every bundled mod disabled. Verified 22 installed hashes and unchanged game executable.
- Observed loader-only menu run: runtime 3.0.1 Beta #0 d935b5b, engine detection
  4.27, event loop reached, no reported errors; actual UE4SS.log location recorded.
- Activated POC as sole enabled mod after backing up loader log/config; both Lua
  hashes match sources. First POC startup logged BOOT/READY and Lua 5.4 without reported errors; two partial menu scans completed with zero errors and 272/283 ms CPU. Recorded observed mission/crew/progression names without invocation. Campaign co-op unproven.

- Prepared 0.0.1-poc01.1 targeted metadata probe after broad-scan hiccups: 10 exact lookups, 32 fields per target, 160 total and soft 50 ms CPU budget. No UFunction calls or field-value reads. All 22 offline cases pass; runtime pending.

- Deployed metadata revision with game closed; verified all three Lua hashes, unchanged game executable and sole POC activation. Prior scripts/config/log retained locally for rollback.

- Recorded first targeted capture failure after one field; subsequent request correctly rejected, no hitch reported. Prepared 0.0.1-poc01.2 with nil callback continuation for a source-supported 3.0.1 iterator stack issue. Regression model fails before repair and all 22 cases pass after repair; native retest pending.

- Deployed 0.0.1-poc01.2 with game closed. All three Lua hashes match sources; game executable unchanged; failed revision/log retained for rollback. Runtime retest pending.

- Observed .2 reading 25 class fields in 2 ms CPU without hitch, then failing on unsupported UFunction property iteration. Added .3 guard with explicit skipped-field reporting; 23 mock cases pass. No game functions invoked.

- Deployed wrapper-aware 0.0.1-poc01.3, verified three Lua hashes and unchanged game executable; preserved previous revision/log. Runtime retest pending.

- Observed .3 completing configured menu capture: 10 lookups, 25 class fields, seven explicit function-field skips, zero errors and 4 ms CPU. All 25 declarations match prior run. Signature and campaign feasibility remain unverified.

- Prepared isolated bundled SDK export: only CTRL+H configured, POC/all other mods off, asset preloading off. Mock-checked callback routing and protected raw header directories with ignore rules; native export pending.

- Deployed SDK-only configuration with game closed: only CTRL+H binding/Keybinds enabled; POC disabled. Installed configuration hashes match stage, original settings/game executable unchanged, original configuration/log backed up. Export not yet run.

- SDK export succeeded (3,958 files, 9,458,280 bytes, 5.2967432 seconds); raw output retained locally and exporter disabled. Inspected typed mission/crew/framework/save declaration leads without invocation.
- Located Saved Games/CrimeBoss data and made a stable hash-matched local backup (93 files, including 13 .sav). Restoration/Cloud behavior unverified.
- Prepared .4 name-only instance probe from observed/SDK classes; 35 mock cases pass. No game fields or UFunctions accessed; menu runtime test pending.

- Deployed .4 instance probe with four source-matched Lua files, POC-only activation and unchanged game executable. Previous revision/log backed up. First menu instance test pending.

## Discovery update — 2026-11-26

- Confirmed build/executable and four installed Lua files unchanged. .4 menu instance capture found BP_MultiplayerGameInstance_C, main-menu game mode/state and menu controller, zero errors, 61 ms CPU; budget skipped remaining five queries. Preserved evidence and private-lobby reproduction steps; no code/budget change.

- Observed lobby UI transition to MultiplayerMenu/BP_GameMode_Menu_C; exact game-instance name unchanged, two candidates, zero errors, 57 ms reported clock time. Session hosting/joining unverified.
- Prepared .5 resumable target windows (at most 3 targets/press, unchanged 50 ms soft budget), numeric cursor only and per-query timings. 38 mock cases pass.
- Qualified historical cpu_ms labels: Lua os.clock uses C clock, whose MSVC implementation reports elapsed time; no CPU-profiling claim.

- Deployed .5 with game closed, verified four Lua hashes and unchanged game executable, retained prior scripts/log. First resumable lobby batch pending.

- .5 lobby batch completed full nine-target cycle with zero errors. Observed quickplay game state/job/crew, mission under QuickMissionsDatabase, and save/progression subsystem candidates. Recorded first-instance ownership limitation.
- Demonstrated identical game-instance full-name string recurring after confirmed restart; names are not persistent identity or lifetime proof.
- Refreshed save backup with game closed: 101 files / 735,334 bytes / 13 .sav; all copied hashes match stable source. Existing disposable campaign confirmed for next city-map capture; no code/game changes required.

- Captured all nine disposable city-map targets with zero errors. Observed MetaGameMode/campaign job-manager context, shared Quick-class crew component and database-owned META_Ambush candidate; no selected-mission claim.
- Implemented user-requested .6 one-press cycle: delayed bounded windows, busy guard through completion, nine-window/no-progress/error stops, aggregate final summary and stale-callback tokens. No raw object references retained across waits. All 49 mock cases pass; native delay test pending.

- Deployed .6 one-press capture with source-matched four Lua files and unchanged game executable. Prior revision/map log retained. Next validation requires one press at menu, not another manual multi-press map batch.

- Observed .6 native menu automatic cycle: exactly one request/final summary, nine indices once, three windows, zero errors, 123 ms reported work / 2,160 ms elapsed. Future captures require one key press per state.
- Maintainer confirms current-build unmodded heist/save-reload baseline. Added ordinary solo lifecycle instructions for existing disposable campaign; no code/config change needed.

- Recorded .6 solo turf-war preparation/gameplay/results/map-return captures: nine
  queries per state, zero errors; maintainer confirms win, no hitches or unexpected
  campaign changes. Preserved local evidence and documented owner ambiguity.
  Ordinary-heist diagnostics remain untested; POC 01 PARTIAL / feasibility HOLD.

- Recorded ordinary-heist loss/Baker death/campaign-end path: three complete .6
  nine-query cycles, zero errors, no other problems reported. No map return applies.
  Documented database mission mismatch and terminal MetaMenu ambiguity. Campaign
  finished; next action is offline ownership/property review, without replay or
  restoration. POC 01 remains PARTIAL / feasibility HOLD.

- Added/deployed .7 guarded owned-job probe after matching-source review: validate
  CurrentJob ObjectProperty and manager/outer/mission classes before one optional
  read. One key, soft budget, no retained wrappers or game UFunctions. Five installed
  Lua hashes match; executable/activation unchanged; .6 rollback backup retained.
  All 66 mocks pass; native test NOT_RUN. Next menu-only test, no new campaign.

- Observed .7 menu probe: CurrentJob/ObjectProperty, NO_MANAGER, 26 ms, no
  diagnostic errors. Instance ownership and property-value reads remain untested.
  Preserved local log and updated next gate: closed-game backup/fresh disposable
  campaign setup, no full heist replay or automatic restoration.

- Maintainer confirms .7 menu no problems, game closed, all saves disposable.
  Refreshed stable hash-matched backup (109 files / 825,250 bytes / 12 .sav) and
  prepared unchanged-probe map/preparation test. No restoration or full heist needed.

- Observed .7 owned CurrentJob through campaign-class manager/outer: null/invalid
  at map, META_MoneyMaking at preparation, 31/33 ms; no errors/hitches. Maintainer
  UI Polizei-Überfall / Geldmacher-Mission. Recorded exact-ID/authority limits and
  declared selection/ID property leads. Next cancellation-only capture, no launch.

- Observed CurrentJob retained after normal cancelled-map return, 32 ms, no
  errors/hitches; rejected pointer-presence-as-preparation assumption.
- Added/deployed .8 guarded bIsSelected BoolProperty read to test actual semantics.
  72 mock cases pass; five source-matched Lua files, EXE/activation unchanged,
  prior .7 Scripts/log/config backed up. Native flag read NOT_RUN; next two
  captures compare preparation/cancelled map without mission launch.

- Observed .8 bIsSelected true at preparation, false after normal cancellation,
  with CurrentJob name retained; 41/30 ms, no diagnostic errors. Documented narrow
  state correlation and unverified exact mission identity/authority. Next offline
  mission-ID/struct access review; no further capture or full heist requested now.

- Adopted maintainer-requested batching to reduce restart overhead. .9 runs owned
  state, crew/launch metadata, world context and MoneyMaking ID attempt with one
  key and automatic bounded stages; no reference retention between stages.
- Source-reviewed mapped struct indexing/ancestry checks; SDK locates MissionID
  base in PaybackDefinitions. No game getters, setters, launch or result calls.
  99 mocks pass; seven deployed Lua hashes match, EXE/activation unchanged, .8
  rollback retained. Native batch/ID NOT_RUN; one-launch multi-state test ready.

- Observed .9 three-state batch: 12 stages complete without diagnostic errors;
  guarded campaign ID BP_mm_PoliceRaid-Highway_Drugs_C read twice, selection true
  then false. Crew declarations and both launch symbols resolve; function field
  skips remain explicit. Private operation Operation Kälteschlag is distinct UI
  evidence, not verified campaign equivalence. Recorded soft-budget overshoot
  (context 61/59/59 ms) and FPS-descriptor/hosting limits; no code change.

- Added agent handoff with verified .9 state, remaining POC 01 gates, native
  descriptor/mapping leads, batching preference, local tool/evidence pointers and
  reproducible resume checks. No probe or game installation change.
