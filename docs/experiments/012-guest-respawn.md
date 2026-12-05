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

(pending)
