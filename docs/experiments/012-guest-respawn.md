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

## Next step

Decide: read the cooked blueprint that picks the controller (needs FModel), or accept a manual or
automated Ctrl+Alt+G for the MVP and live with the host being swapped too.
