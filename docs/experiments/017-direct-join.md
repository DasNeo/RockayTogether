# 017 — Direct join by the game's lobby code

Issue #5 (B3). Branch `feature/5-direct-join` (on top of `feature/12-guest-return`, PR #24).
Timebox 2 hours.

## Question

Can the guest land in the host's Invite Only lobby without a Steam invite, through the game's own
join-by-code?

The maintainer prefers a direct join. The game has one: lobbies carry an invite code
(`BP_GameState_QuickplayMenu_C.InviteCode`, mirrored on `BP_MultiplayerGameInstance_C`,
`GenerateInviteCode`, session key `InviteCode`), and the multiplayer menu has a code field
(`IGS_LobbyCodeWidget`) that joins a lobby by its code. The maintainer confirmed both in game. Only
the host shares the code, so a join with it stays within Invite Only. Joining a private Steam lobby
by ID without an invite would not, and is not attempted.

**Plan:** the host's companion reads the lobby's code and sends it through the relay; the guest's
companion hands it to RockayLiveSync, which joins through the same call the code field uses.

**Pass (this round, solo):** the probe logs the host's lobby code as shown on screen, and names the
function that runs when a code is submitted in the code field.

## Probe (RockayLiveSync 0.7.0-probe)

Ctrl+Shift+N logs the `InviteCode` of the game instance and the quickplay game state, every live
`IGS_LobbyCodeWidget` (class chain, `LobbyCode`, functions, outers up to the owning `UMG_` screen),
and hooks that screen's blueprint functions whose names contain code, join, lobby, session, invite,
confirm, submit or accept (`PROBE_FIRED` lines). Backup of the installed 0.6.2 `main.lua`:
`.local/backups/pre-017-direct-join-2026-12-06`.

## What happened

### Run 1: no probe output

Invite Only lobby code on screen: `BZGG9H` (six characters). Both key presses (15:44:50, 15:45:16)
were answered by RockayBridge's Ctrl+Alt+J (`SWAP_DUMP`), not the probe's Ctrl+Shift+J: with both mods
binding the same key, RockayBridge's handler took it despite different modifiers. The probe moved
to Ctrl+Shift+N, which no mod uses. RockayLiveSync's Ctrl+Shift+C (guest return) overlaps
RockayBridge's Ctrl+Alt+C the same way; it worked in 016 only with RockayBridge off.
