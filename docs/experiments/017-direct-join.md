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

### Run 2 (0.7.0-probe, Ctrl+Shift+N): PASS for the probe

- Lobby code on screen `3YHFMT`; the probe read `InviteCode=3YHFMT` from both
  `BP_MultiplayerGameInstance_C` and `BP_GameState_QuickplayMenu_C`. The host's code is readable.
- The code field is `UMG_LobbyCodeWidget_C` (`IGS_LobbyCodeWidget`, property `LobbyCode`, functions
  `SetChars`, `ClearAllChars`, `RebuildChars`, `OnCodeTextChanged`) in `UMG_LobbyCodeScreen_C`, which
  belongs to the game instance and exists before the screen is opened.
- Confirm with the old code `BZGG9H` ran `IsCodeCompleted`, `SetSearchingLobbyState`,
  `TryJoinServerWithLobbyCode`, and 4 s later `OnSessionNotFound` (that lobby was gone). A live code
  would go on to `OnSessionFound` and `JoinToLobby`.

0.7.1-probe: Ctrl+Shift+B logs the parameters of those functions, writes the code from
`companionjoin-test.txt` (`BZGG9H`, stale on purpose) into the field and calls
`TryJoinServerWithLobbyCode` without opening the screen. `OnSessionNotFound` then shows the scripted
call reaches the search, solo.

### Run 3 (0.7.1-probe): not run, script did not load

`luaL_loadfile` rejected `main.lua:847` (an invalid `j` escape in a log string), so the mod never
started and both Ctrl+Shift+B presses did nothing. Fixed; `tools/check-lua.py` now compile-checks
every mod script with Lua 5.4 (Lupa from `.local/python`) and caught the old file.

### Run 4 (0.7.1-probe): call runs, no search; no screen on the map

- Play menu: the field took `BZGG9H` (`LobbyCode`), `TryJoinServerWithLobbyCode` ran, but neither
  `SetSearchingLobbyState` nor a search result followed (the manual confirm ran both). All the screen
  and field functions take no parameters. Calling `IsCodeCompleted` from Lua errored (it likely
  returns through an out parameter). Guess: the join reads the field's displayed characters, which
  stayed empty.
- Campaign map: no `UMG_LobbyCodeScreen_C` exists, so the guest has to reach the multiplayer menu
  before joining by code.

0.7.2-probe: Ctrl+Shift+B also calls `SetChars` and `RebuildChars`, logs what the field shows and the
field's and screen's code/char/text properties, then calls the screen's `OnJoin` (the confirm
handler).

### Run 5 setup (0.7.3-probe, 2026-12-08)

Main (0.6.3, story mirror) merged into the branch; 0.7.3-probe is 0.7.2-probe on top of it, so the
installed guest mod no longer lacks 018's story steps. Installed in the game; backup of the
installed 0.7.2-probe `main.lua` and the saves (`SHA256SUMS`): `.local/backups/pre-017-run5-2026-12-08`.

### Run 5 result (0.7.3-probe, 21:50 and 21:52): FAIL, one crash

- Play menu, screen closed: the field took `BZGG9H`, `SetChars` errored (it takes something the
  probe does not pass), `RebuildChars` ran, then `IsCodeCompleted`, `TryJoinServerWithLobbyCode`,
  `OnJoin`; no `SetSearchingLobbyState`, no search result. Same as run 4.
- Code screen open (after a restart): same sequence, followed by about 20 ubergraph calls in 2 s
  and still no search. A second Ctrl+Shift+B crashed the game while it logged the field's
  `LobbyCodeCharItems`. Likely cause: `RebuildChars` ran with `MaxCodeLength` 0 and left the
  field's char items invalid.

Two attempts at driving the screen gave no search, so the route changes (pivot rule).

## Route 2: the game instance's own search

FModel's export of `BP_MultiplayerGameInstance` (local, `.local/fmodel/app/Output`) has the
bytecode. `JoinServerByInviteCode(InviteCode: FString)` on the game instance waits 0.2 s, runs
`FindSessionsAdvanced` (50 results) filtered by the code (search key 16) and the project version,
and handles the result in `OnSuccess_35ABB…`/`OnFailure_35ABB…`. With at least one session it
broadcasts `OnInviteCodeSessionFound(Session, IsModded)`, otherwise
`OnInviteCodeSessionNotFound`; the code screen listens to those. A Steam invite joins through
`OnSessionInviteAccepted` → `CheckMissionAndTryToJoin(SearchResult)` and `Join Server`.

### Run 6 setup (0.7.4-probe)

Ctrl+Shift+B no longer touches the screen: it hooks those game instance functions
(`JOINGI_FIRED`, with the result count) and calls `JoinServerByInviteCode` with the code from
`join-test.txt` (still the stale `BZGG9H`).

**Steps (solo):** press Ctrl+Shift+B once on the Play menu (screen closed), once more with the
code screen open, and once on the campaign map. One press per place; restart only if it crashes.

**Pass:** each press logs `JOINGI_FIRED JoinServerByInviteCode`, then `OnSuccess` with
`results=0` or `OnFailure`: the search runs from Lua, without the screen. With the screen open,
its `OnSessionNotFound` should fire too. Then the friend run checks a live code, and whether the
found session joins without the screen (on the campaign map there is none).

### Run 6 result (0.7.4-probe, 22:00): PASS

Three presses, all with the stale code: Play menu (code screen object present), code screen open,
campaign map (no code screen). Each logged `JoinServerByInviteCode`, then 4–5 s later
`OnSuccess … results=0`. Nothing showed on screen, as expected. The code screen's own
`OnSessionNotFound` did not fire, so it listens only to searches it started itself. **The lobby
search by code runs from Lua anywhere, without the screen, the campaign map included.**

### Run 7 setup (0.7.5-probe): live code, needs a second player

When a Ctrl+Shift+B search finds a session, the mod calls `CheckMissionAndTryToJoin(result 1)`
inside the `OnSuccess` hook (the Steam invite's path), or `Join Server(controller, result 1)` if that
call errors. A search the game's own screen starts is left alone.

**Steps:** the friend (no mods needed) hosts an Invite Only lobby and reads out its code. Write
`code=<CODE>` into `Mods\RockayLiveSync\companion\join-test.txt`, then press Ctrl+Shift+B on the
campaign map (and, if that fails, on the Play menu).

**Pass:** you land in the friend's lobby without a Steam invite. The log shows `results=1`,
`JOINTEST result 1 = …` and which join call ran. **If the result can't be passed** (a call error on
the struct), the next route is to let the code screen do the found → join step.
