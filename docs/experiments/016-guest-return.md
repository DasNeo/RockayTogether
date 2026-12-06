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
