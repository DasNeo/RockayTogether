# 013 — Turf-war defence through the bridge

Issue #8. Timebox: 2 hours solo, then one guest check.

## Goal

Every bridged turf war so far was an attack. Find out whether a defence (a rival attacks one of your
tiles) can be hosted with Ctrl+Alt+H, plays in the quickplay lobby and applies to the campaign.

**Pass:** a defence hosted from the campaign plays solo with the campaign's numbers, and winning it
keeps the tile in the campaign.

## What we know

- The game has six defence missions, `BP_generic_TerritoryRivalDefense_Prototype_<map>_MissionID`
  (BEA, CAN, CEN, H1S, H2S, HIG), next to the attack ones. The restored pre-012 save (day 1) has none on
  the map: a defence appears only once a rival attacks one of your tiles.
- In the vanilla campaign you defend as Touchdown and lose if you die (maintainer).
- The defence script manager `SCM_WRZ_Defense` (FModel, 012) swaps a dead player through their own
  controller, so the 012 host-swap bug doesn't happen there; its downed handler still kills the local
  player (the host). Solo that is the normal "die and lose".
- The bridge has a defence branch it has never run: `turf_capture` takes the soldier and enemy numbers
  from the soldier screen (`UMG_MetaMenu_SendHoodlums_C`) and writes `MetaData.SmallHit.WZD.*` for any
  turf war whose type isn't 1 (attack). If a defence has no soldier screen, Ctrl+Alt+H stops with
  `HOST_ABORT turf war: open the turf war's soldier screen`.
- On apply the bridge sets the soldiers on the job and calls `PayMoneyForTurfWar(type)`, written for
  attacks.

## Run (solo)

1. Play the disposable career (pre-012 save) until a rival attacks one of your tiles. Back up that
   state before starting the defence.
2. Open the defence. Note what the game shows (soldier screen? Touchdown fixed?). If there is a soldier
   screen, set the soldiers and press Ctrl+Alt+H there; otherwise press Ctrl+Alt+H on whatever
   preparation screen the defence has.
3. Play it in the lobby. Note who you play as, whether soldiers and enemies spawn, and what happens on
   death.
4. Win if possible, then back to the campaign: does the tile stay yours, are soldiers and cash right?

Look at the log for `TURF_CAPTURE` / `HOST_ABORT`, `TURF_PATCH`, `TURF_META ...WZD...`, `APPLY_*`.

## Results

**Solo run (RockayBridge 0.18.2, day 2, rival attack on Tile5 / CAN): passed.**

- The defence opens the same soldier screen as an attack. Ctrl+Alt+H there worked:
  `TURF_CAPTURE tile=MetaMenu.CityMap.Tile5 soldiers=12 enemies=25`, wanted
  `BP_generic_TerritoryRivalDefense_Prototype_CAN_MissionID_C` (`BP_WarzoneDefenseMissionObject_C`,
  `Mission.SmallHit.WarzoneDefense.Prototype`). The lobby took the campaign defence ID.
- At level load the bridge patched the start data (canal, `HubVariant=3`) and wrote
  `MetaData.SmallHit.WZD.Heisters.Amount=12`, `Enemy.Amount=25`, `Enemy.SpawnAmount=8`,
  `Heisters.SpawnAmount=6`. Soldiers and enemies spawned.
- In the lobby you play the heister picked in the lobby, not Touchdown. Dying downs you and allies can
  revive you, so the vanilla "die and lose" doesn't apply here.
- Won in 53 s (`QP_RESULT result=2 payout=0`). Back on the map the apply ran: `TURF_SOLDIERS set=12`,
  `TURF_PAY job_type=7 ok=true`, cash 179,030 → 173,940 (−5,090). The tile stays Baker's.

Open questions (not blocking):

- `PayMoneyForTurfWar` on a defence: −5,090 was charged. Vanilla may charge the same for sending
  soldiers to a defence; check against a vanilla defence some time.
- Soldiers are set to the 12 sent; whether vanilla returns survivors differently is not checked.

**Guest session (same day, same save):**

- Run 1, co-op defence (0.18.2, Tile5 / CAN, 15 soldiers): passed. A downed guest can be revived and
  nothing happens to the host. Once the guest has no lives left they stay dead and spectate; the guard
  fired on that death (`SCM_WRZ_Defense`, cleared and restored, swap did nothing), no host freeze. Won;
  apply set 15 soldiers, cash 179,030 → 172,960 (−6,070); the tile stays Baker's.
- Run 2, attack (0.18.2, Tile24 / H1S): crashed about a second after both players spawned. The crash
  report has an access violation in UE4SS `UObjectBase::IsA`, called from Lua: the guard's 2 s cache
  (0.18.1) kept controllers, and the guest's lobby controller was destroyed when they finished
  loading. 0.18.3 keeps object paths and looks them up (`StaticFindObject`) on each check.
- Run 2 retest (0.18.3): no crash. The guest died, came back as a soldier with their own loadout,
  the host didn't freeze or take damage (`GUARD guest died` → `restored` → `after swap` with a new
  pawn). Won (`result=2`, two humans); apply set 10 soldiers, `TURF_PAY job_type=1`, cash
  172,960 → 155,760 (−17,200). This also closes the 0.18.2 freeze check from 012.
- But the host took no damage after the guest died (maintainer). FModel: `SCM_WRZ_Attack`'s
  `PlayerSpawned` sets its single `PlayerRef` to the new player, calls
  `ScriptingCommandSetInvunurable(PlayerRef, true)`, waits 2 s (a Delay node that a second spawn
  doesn't restart) and then sets `PlayerRef` back to vulnerable. When two players spawn within 2 s
  (mission start with a guest, or a respawn), only the last one is cleared; the other stays
  invulnerable. It's not certain when the host became invulnerable (from the start or at the guest's
  respawn). RockayBridge 0.18.4: in turf wars the pawn watch logs `INVULN on` when a player's
  `ObjectStatus:IsScriptInvulnerable()` is true and clears it with `ServerSetScriptInvulnerable(false)`
  once it has held over 5 s (`INVULN cleared`).
- Guest run on 0.18.4: host invulnerable from the start, no `INVULN` line: `IsScriptInvulnerable()`
  can't be called from Lua. 0.18.5 logged the properties: both players spawn with
  `ObjectStatus.ScriptInvulnerable=true`; the guest's goes false after 2 s, the host's stays true.
  Ctrl+Alt+V (`ServerSetScriptInvulnerable(false)`) cleared it and the host took damage again
  (maintainer). So it's from mission start, not the respawn. 0.18.6 reads the property and clears it
  automatically after 5 s. 0.18.7 follows the game instead: when the game clears one player
  (`INVULN game cleared`), the bridge clears the others from the same spawn window
  (`INVULN cleared with the game`), so the host loses it about when the guest does; 5 s stays as
  fallback.
- Guest run on 0.18.7: passed. Both players went on at spawn; the game cleared the guest after 2 s and
  the bridge cleared the host in the same second (`INVULN cleared with the game`); the host took
  damage. Later 2 s windows (guest respawn, host swap after death) were cleared by the game itself.
  Won with two players.
- Side effect: near the end the 5 s fallback fired twice: once on the host alone (18:29:20) and once
  on both players (18:29:30, ten seconds before the win). Those look like the script's own deliberate
  protection (it has a path that makes the local pawn invulnerable), so the fallback may be undoing
  intended invulnerability. No harm this run (mission won).
- Loadout on respawn: the guest keeps their own loadout (swapped by the bridge through
  `SwapToNextPlayer`), while the host, swapped by the game, takes the ally's weapons. Both go through
  `OnWarzonePlayerSwapRequested` → `ForceSwapToPawn`; why they differ is not checked. Noted for #8.
- Goal (maintainer): whoever dies takes an ally's loadout. 0.18.8: before the bridge swaps a dead
  guest it reads every living allied soldier's weapons (`IGS_PaybackGameplayStatics.
  GetPlayerLoadoutFromAICharacter`, out params passed as tables, logged as `LOADOUT read`); 1.5 s after
  the swap it gives the guest the loadout of the soldier that disappeared (else a random ally's) with
  `OverridePlayerInventory` and logs the guest's weapons before and 2 s after (`LOADOUT guest`).
- Guest run on 0.18.8: the guest kept their loadout. Every `GetPlayerLoadoutFromAICharacter` call
  failed (`ok=false`, error value is a function), so nothing was recorded. The UE4SS docs don't say how
  out parameters are passed. 0.18.9 adds a solo probe (Ctrl+Alt+L in an attack): five call shapes on
  one allied soldier, the soldier's weapon/loadout properties, then `OverridePlayerInventory` on the
  host (`LPROBE` lines).
- Solo probe on 0.18.9: nothing changed in game. Of the five call shapes only passing the soldier as
  `{ ai }` (the C++ reference parameter) ran without an error, but the four out tables stayed empty and
  nothing was returned; maybe the soldier arrived as null. The property listing printed nothing. Two
  attempts without a working read: stop this route (pivot rule). Untried: read the guest pawn's
  weapons on the server right after the swap (`PlayerMetaTransferComponent:InventoryToLoadout()`,
  which returns a struct instead of out params) to see whether the game gives the guest the
  soldier's weapons and the guest's client overrides them later.
- Parked in #8 (maintainer).

## Next step

Spawn invulnerability fixed in 0.18.7. The 5 s fallback stays (maintainer's call: no performance cost; revisit if an end-of-mission problem shows up). Otherwise defence and attack both work solo and with a guest through the bridge. Open in #8, not blocking:
pink arms (baseline against the vanilla game), slight lag, whether the bridge's turf-war charge matches
vanilla, and the 185 unmapped jobs.
