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

## Next step

Co-op defence at the next guest session, together with the 0.18.2 host-freeze check: the defence script
kills the local player when anyone is downed, so a downed guest might kill the host.
