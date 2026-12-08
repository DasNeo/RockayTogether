# 016 — Guest return: debrief straight back to the host's campaign

Issue #12 (B1, guest part). Branch `feature/12-guest-return`. Timebox 2 hours.

## Question

Can the guest go from a quickplay debrief straight to the campaign map, showing the host's
career, without the main menu and Continue?

**Pass:** with a companion guest session running, the guest presses Continue on a quickplay
debrief and lands on the campaign map with the host's career (the fake host's 1.18M and
150 / 96 in the solo test). Without a guest session the debrief's Continue behaves as before.
After Stop and quitting the game, the guest's own career comes back.

## Change

- Companion 0.4.0: a guest session writes `RockayLiveSync\companion\session.txt` (`role=guest`)
  after backing up the guest's career, and removes it on Stop (and on start, when no swap is
  active, in case a crash left it). 46 tests.
- RockayLiveSync 0.6.0: hooks `UMG_MultiplayerMenuBase_C:OnContinueFromDebriefScreen`, registered
  once when the menu blueprint is loaded. With `role=guest` it copies `edited.sav` (the host's
  latest career) into both slot files, covers the screen, clears the save cache and opens
  `MetaMenu?resume_career=1`, as RockayBridge returns the host (007). Ctrl+Shift+C does the same
  by hand. A host career that arrives later is mirrored on the map as before.

## Solo test

One PC, two companion copies (Direct, 127.0.0.1), host on the fake host folder (150 / 96,
1,179,030), guest on the real career. RockayBridge is off for the test (its `wanted.txt` still
held an armed turf-war job). Backup: `.local/backups/pre-016-guest-return-2026-12-06` (saves
with `SHA256SUMS`, the installed RockayLiveSync `main.lua` 0.5.0 and `mods.txt`).

## What happened

### Run 1 (0.6.0): FAIL, load dropped

Mirror on join as before (1.18M, 150/96). Quickplay job from the main menu, won with
RockayStoryProbe, Continue on the debrief at 16:15:08: `RETURN_BEGIN debrief Continue`, `SWAP`, `RETURN
loading MetaMenu?resume_career=1`, no errors. On screen: the level-up screen, then the normal Play
menu; the campaign never loaded. With RockayBridge the maintainer sees the return take over from
the level-up screen, land on the map and show the level-up there. The code is the same as
RockayBridge 0.11.2, so the stock close seems to have dropped a load started inside the hook. Own
career restored afterwards (hashes match the companion backup), marker removed.

0.6.1: cover at once, load after 1.5 s (RockayBridge 0.11.0 waited 1.3 s and worked), check for the
campaign map 10 s later and load once more if it is not up (`RETURN_OK` / `RETURN_RETRY`).

### Run 2 (0.6.1): FAIL, Ctrl+Shift+C worked

Continue at 16:21:32: load at +1.5 s, retry at +11.5 s, both without an error and without effect.
Ctrl+Shift+C at 16:21:59 (+27 s) loaded the campaign (`RETURN_OK` 10 s later). The load call works
once the game has settled. Guess: the first live `PlayerController` is still the heist's for a
while, and a latent `OpenLevel` on a world that is going away does nothing. Own career restored
(hashes match).

0.6.2: the load uses the menu widget whose Continue was pressed as its world context (else the
newest player controller), and repeats every 5 s while the last load's context is still alive and
the map is not up (at most 6 loads, 90 s). Each attempt logs its context and the live player
controllers.

### Run 3 (0.6.2): PASS (solo)

Continue at 16:28:15, first load at 16:28:17 through the menu widget, `RETURN_OK on the campaign map
after 1 load(s)` at 16:28:22; the maintainer was on the map 1–2 s after the load screen, no key
pressed. The log names the cause: the multiplayer menu level has two player controllers,
`BP_PlayerController_C` (found first) and `BP_MenuController_C`. 0.6.0 and 0.6.1 handed the load
to the first one, which apparently does not drive the menu, so the load was dropped; by the time
of Ctrl+Shift+C in run 2 it was gone. RockayBridge uses the same lookup and works, presumably
because the order differs after a heist hosted with Ctrl+Alt+H; left as is while it works.

After Stop and quitting, the guest's own career was restored (hashes match the companion backup),
the journal and the session marker are gone. RockayBridge is back on; its `wanted.txt` was
disarmed (`swapped=1`, original in the backup folder).

## Next

The real case in the next friend session: the guest joins the host's lobby as a client, both play
the heist, and the guest's Continue lands on the host's campaign with the result (the host's
return applies it, the companion sends the new career, the guest mirrors it).
