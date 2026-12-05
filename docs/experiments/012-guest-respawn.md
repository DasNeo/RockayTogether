# 012 — Guest respawn in a bridged turf war

Issue #8. Timebox: 2 hours solo, then one guest check.

## Goal

In guest run 2 (011) a dead guest never respawned, while the host swapped into a soldier.
Find where the swap stops for a remote player and trigger it from the host.

**Pass:** a dead guest ends up controlling a living soldier and keeps playing.

## What the code shows

From the ModKit's editor DLLs (disassembled locally) and the UE4SS header dump:
- `APaybackGameModeBase::SwapToNextPlayer(Controller)` is `TryWarzoneSwap`: if the game state is a
  turf war and the level has a script manager, it calls the script manager's
  `OnWarzonePlayerSwapRequested(Controller)`. No local-or-remote check.
- `OnWarzonePlayerSwapRequested` and `AIGS_PlayerCharacter::SwapPlayerForBotWhileDead` are blueprint
  events: the native code only calls into a blueprint. No blueprint in the ModKit content implements
  them, so the deciding logic is only in the game's cooked content.
- Everything on the path is reflected, so Lua can hook and call it: game mode `SwapToNextPlayer`,
  `SwapPlayerFromDeadPlayer`, `SwitchToPlayerSpectating`; swapper (`GameMode.m_PlayerSwapper`)
  `ForceSwapToPawn`, `GetNextViableBotNumber`, `GetAliveBotByNumber`; character death-camera and
  spectating functions; controller `Server_PossessSpectatedBot`. Refusals are reported as
  `EIGS_PlayerSwapPreventedReason` (`SP_PlayerDead` 2, `SP_BotBusy` 11, ...).

Likely cause: whatever calls `SwapToNextPlayer` after a death only does so for the host's player.
No C++ needed unless the swap is called for the guest and still doesn't take.

## RockayBridge 0.17.0

- Trace: hooks on the functions above log `SWAP_TRACE <function> on=<object> arg1=... owner(ctrl=...
  local=true|false pawn=...)`, at most one line per function and object every 2 s.
- **Ctrl+Alt+G** (host, in the mission): for every remote player, `SwapToNextPlayer(guest)`; if the
  guest has no living pawn 2 s later, `m_PlayerSwapper:ForceSwapToPawn(guest, soldier)` with the
  first living AI pawn whose class name contains Soldier, Ally, Friend or Heister. Log `SWAP_GUEST`.
- **Ctrl+Alt+J**: lists every controller and its pawn (class, local, dead). Log `SWAP_DUMP`.

## Runs

1. Solo: bridged turf war, Ctrl+Alt+J once, then die once. The trace shows the host's own path.
2. Guest: the guest dies, wait a few seconds, then the host presses Ctrl+Alt+G.

## Results

### Run 1, solo (0.17.0): crash on death

- Ctrl+Alt+J worked (it only logs). Pawns in a turf war: the player is
  `BP_Gen_Thug_M_Haitian_MUT_Player_C` under `BP_PlayerController_C`; the player's soldiers are
  `BP_HeistersBackup_STD_M_Haitian_MUT_C` under `BP_HeistersBackup_Controller_C`; enemies
  `BP_Gangster_TRF_<gang>_*` under `BP_Gangster_Controller_C`. The game mode is `BP_GameMode_C`
  with its `Player Swapper` component.
- On death: `SWAP_TRACE SwitchToDeathCamera` for the host's pawn (local=true), then the game crashed.
- Likely cause: four hooked functions are blueprint events with no native body (no `exec` thunk in
  the editor DLLs): `OnWarzonePlayerSwapRequested`, `SwapPlayerForBotWhileDead`,
  `SwapPlayerWithBotController`, `SwapPlayer`. Guest run 2 (no hooks) had no crash on death.

0.17.1 hooks only native functions and the Ctrl+Alt+G fallback targets `HeistersBackup` pawns.

### Run 2, solo (0.17.1): same crash

`SWAP_TRACE SwitchToDeathCamera` for the host's pawn, then the crash. Still hooked: the character's
`SwitchToDeathCamera` (native event), `NotifyDeathCameraEnded`, `Server_HandleSpectating` (RPC),
`HandleSpectating`, and the controller's `Server_PossessSpectatedBot` (RPC) and
`TryPossessSpectatedBot`. 0.17.2 keeps only the host-side game mode and swapper hooks. If it still
crashes, the next run goes without any swap hooks (0.16.0 had none and no crash on death).

### Run 3, solo (0.17.2): crash, no trace line

Crash on death with only the game mode and swapper hooked, and no `SWAP_TRACE` line at all. All three
crashes were on the harbour turf war (Tile 24, `_H1S_`); guest run 2, where the host died without a
crash, was the canal one (Tile 6). 0.17.3 runs without any swap hooks to tell the two apart.

### Run 4, solo (0.17.3): no crash

Same harbour turf war, no swap hooks: no crash on death. The host swapped into a soldier, and the
first-person arms were pink (so pink arms happen solo too, not only with a guest). Any of the swap-path hooks crashes the game
when the host dies, even the game mode's alone (probably UE4SS's hook on these native functions, not
the Lua callback, since no trace line was written in run 3). Tracing by hooks is dropped.

0.17.4: a hook-free pawn watch logs each player's pawn once a second when it changes
(`PAWN_WATCH ctrl=... local=... pawn=... class=... dead=...`). Ctrl+Alt+G and J are unchanged; they
call functions rather than hook them.

### Run 5, guest (0.17.4): Ctrl+Alt+G respawns the guest, but the game swaps the host

Harbour turf war (Tile 24), 20 soldiers, 12 enemies.

| Time (UTC) | Log | Seen in game |
|---|---|---|
| 15:39:14 | host pawn → new `..._Player_C_2147434624`; guest pawn unchanged | guest died; the **host** swapped, pink arms |
| 15:39:22 | Ctrl+Alt+G: `SwapToNextPlayer(guest)`, guest pawn → new `..._2147433708` within 1 s | guest got up where they died, same equipment, pink arms |
| 15:40:11 | Ctrl+Alt+G again: guest pawn unchanged | guest died a second time |
| 15:40:19 | both pawns nil | host couldn't move |

What it means:
- **The game's own swap after a death goes to the host's controller**, not the dead player's. The
  host loses a soldier and jumps into it whenever the guest dies.
- **`SwapToNextPlayer(guest controller)` works** for a remote player: the guest gets a new pawn.
  Whether that consumed a soldier, and where the pawn spawns, isn't clear yet (the guest saw no move).
- The second Ctrl+Alt+G did nothing and the mission ended in **defeat** 8 s later, after two guest
  deaths and their extra host swaps. Likely out of soldiers that can be swapped into
  (`Heisters.SpawnAmount` is 6 at a time; each guest death cost two swaps), not confirmed.
- `pawn_dead` uses `IsDead()`, which isn't available: every pawn shows dead=false.
- No ModKit blueprint calls `SwapToNextPlayer` or implements `OnWarzonePlayerSwapRequested`; the
  caller that picks the host is in cooked game content only. Hooks on the swap path crash the game.

Timebox reached.

### Cooked blueprints read with FModel

FModel (nov-2026 release, local under `.local/fmodel/`, UE4.27) with `ReadScriptData` on, exporting
blueprint bytecode to JSON. One pak (`pakchunk0-WindowsNoEditor.pak`, 102 config files) has encrypted
entries and FModel then refuses to load anything; no AES key was used. Instead FModel reads a local
folder of hard links to every other container (the IoStore `.utoc`/`.ucas` files are not encrypted).
Exports and the bytecode printer stay local.

The turf war's script manager is `SCM_WRZ_Attack` (`/Game/00_Main/Maps/SmallHits/WRZ_WarZone/`,
parent `SCM_WRZ_Base`); the hub level picks it per scenario. What it does:

- On the AI director's `OnPlayerSpawned` it sets `PlayerRef` to the new player character and binds
  `Swap On Death` to that pawn's `ObjectStatus.OnDeath` and `Swap On Downstate` to its
  `ObjectStatus.OnHealthStateChanged`. This happens for every player, so the guest's pawn is bound too.
- Neither handler gets the dying character. **`Swap On Death`** sets `SetIgnoreMoveInput(true)` on
  `GetLocalPlayerController()` (on the listen server, the host), waits 1 s and calls
  `GameMode.SwapToNextPlayer(GetLocalPlayerController())`. That is why a guest death swaps the host.
- **`Swap On Downstate`**: when the bound pawn's health state becomes downed, it calls
  `ScriptingCommandKill` on the local player's pawn, so a downed guest kills the host.
- `OnWarzonePlayerSwapRequested(Controller)` itself is fine: it takes a random pawn from
  `SCA Allied Thugs.Current Characters`, removes it from the list, `m_PlayerSwapper.ForceSwapToPawn`
  the given controller into it and plays the respawn line. With the list empty it sets `Wipe Out`, plays
  the lose outro and the mission is lost. So Ctrl+Alt+G was a real swap into a random allied soldier;
  each guest death in run 5 cost two soldiers (the host's swap plus ours).
- The defence variant (`SCM_WRZ_Defense`) uses the dead character's own controller for the swap; only
  its downed handler kills the local player too. The player character's own death path
  (`BP_PlayerCharacter_SK2`, `Server_PossessSpectatedBot`, `SwapPlayerFromDeadPlayer`) also uses the
  pawn's own controller.

The SCM is written for one local player. Nothing in it can be changed from data; the fix has to stop
those two bound handlers from firing for the guest's pawn and do the guest's swap ourselves.

## RockayBridge 0.18.0: guest guard

UE4SS-CB 3.0.1 has no Lua API for multicast delegates (only internal C++ wrappers), so option 1 below
can't unbind the SCM directly. Another lever, no hooks: `SwapToNextPlayer` only acts when
`UIGS_BadFlyGameplayStatics::GetScriptManager` finds a script manager, and that reads the persistent
level's level script actor property `ScriptManagerInstance` (reflected, so Lua can set it).

- A 100 ms loop on the host watches remote players' pawns. Dead now comes from
  `ObjectStatus.R_IsDead` (replicated; `IsDead()` wasn't callable).
- When a guest's pawn dies: clear `ScriptManagerInstance` (log `GUARD guest died ... cleared=`), so the
  SCM's `SwapToNextPlayer(host)` 1 s later finds no script manager and does nothing.
- After 1.8 s: restore it (`GUARD restored=`), `ResetIgnoreMoveInput` on the host, then
  `SwapToNextPlayer(guest)` (`GUARD after swap ...`).
- **Ctrl+Alt+K** (solo test): arms the same guard for the host's own next death. If it works, the host is
  swapped about 2 s after dying by the bridge instead of 1 s by the game, and only one soldier is used.

Risks: anything else that asks for the script manager during those 1.8 s gets none (an enemy killed in
that window might not count); if the host also dies in the window, the host isn't swapped.

### Test

1. Solo, harbour or canal turf war started with Ctrl+Alt+H as before: Ctrl+Alt+K, then die once.
   Pass: `GUARD guest died ... cleared=true now=nil`, the host is swapped about 2 s after death, the
   soldier counter drops by one, no crash.
2. Guest run: the guest dies (twice if possible). Pass: the host is not moved, the guest gets a
   soldier, the counter drops by one per death, no defeat while soldiers remain.

### Solo test (0.18.0): passed, but laggy

Harbour turf war. Ctrl+Alt+K, then death: `GUARD ... cleared=true now=nil` at the death, `GUARD
restored=true` 2 s later, and the bridge's `SwapToNextPlayer` put the host into a new soldier pawn. No
crash. The game was very laggy: the 100 ms guard loop ran two `FindAllOf` scans each tick. 0.18.1
caches the game mode and controllers every 2 s and checks every 200 ms (the game's swap comes 1 s
after the death, so there's still margin); the pawn watch uses the same cache.

### Solo test (0.18.1)

Respawn worked again (bridge swap ~2 s after death), arms still pink. FPS looked fine (Steam counter)
but the game still felt a bit laggy: no frame-rate drop, so more likely short hitches, for example
the 2 s object scan or the older 250 ms loop's file reads. Not chased further for now.

### Guest run (0.18.1): passed

Harbour turf war (Tile 24), 20 soldiers, 12 enemies, two players. The guest died five times; each
time the log shows `GUARD guest died ... cleared=true`, `restored=true` 2 s later and a new guest pawn,
while the host's pawn never changed. The mission ended normally (`QP_RESULT result=2 humans=2`).
**The pass condition is met**: a dead guest ends up in a living soldier and keeps playing, and the host
is no longer moved.

One issue: the host was frozen from each guest death until the guest respawned. The SCM's
`SetIgnoreMoveInput(true)` on the host runs at the death; the bridge only reset it at the end of the
window. 0.18.2 resets it as soon as the guard has cleared the script manager (and again at restore),
so the host should be frozen for at most about 0.2 s.

Still open, outside this experiment: pink first-person arms after any swap, a slight lag in turf wars
with the bridge (FPS fine).

## Next step

Check 0.18.2 at the next guest session (host not frozen). Experiment 012 is otherwise done. If clearing the property doesn't hold or crashes, fall back to options 2 or 3.

Earlier options, cheapest first:

1. **Lua, unbind for the guest.** When the guest's pawn spawns (the pawn watch sees it), remove the
   SCM's two bindings from that pawn's `ObjectStatus.OnDeath` / `OnHealthStateChanged`, then on the
   guest's death call `SwapToNextPlayer(guest controller)` (what Ctrl+Alt+G already does). Needs a solo
   check that UE4SS-CB 3.0.1 Lua can read and edit a multicast delegate; clearing it entirely would also
   drop the game's own bindings, so only the SCM's two entries may go.
2. **UE4SS C++ mod.** Replace `Swap On Death` / `Swap On Downstate` on `SCM_WRZ_Attack_C` with a native
   function that does nothing for a pawn not controlled by the local player. More work and more crash
   risk (UE4SS hooks on the swap path already crashed).
3. **Accept it for the MVP**: automate Ctrl+Alt+G and live with the host jumping into a soldier (and
   being killed when the guest is downed). Soldiers run out twice as fast.
