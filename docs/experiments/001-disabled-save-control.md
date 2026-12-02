# Test 001-R1 — POC-disabled menu and save comparison

- Date / revision: prepared 2026-11-27, `.17` files installed with activation
  set to `RockayTogetherPOC01 : 0`.
- Actual result: **Complete.** Same six save paths changed with the probe
  disabled. [001-R1 results](001-disabled-save-control-results.md).
- Environment: Steam 25106786, UE4SS-CB d935b5b, solo, disposable campaign data.
- Purpose: compare game-managed save-file writes during the same ordinary UI
  flow as [001-N4](001-stock-pair-confirmation-results.md) with the probe disabled.
- Backup: `.local/backups/pre-disabled-control-2026-11-27/CrimeBoss/` contains
  122 files, 765,000 bytes and 13 `.sav` files. All source hashes remained
  stable during copy and matched the destination. The earlier baseline remains
  available. No save restoration is part of this test.
- Activation: sole POC entry changed from `1` to `0`, with no `enabled.txt`
  override. The original 285-byte `mods.txt` is hash-verified in
  `.local/deployments/poc01-before-disabled-control/`. Framework/settings and
  Lua files are those used in 001-N4.

## One launch

1. Launch through Steam. Open the same disposable Baker's Battle campaign and
   the gas station preparation from 001-N4, if available. Hold for 15 seconds
   and cancel preparation normally.
2. Return through the normal UI to ordinary multiplayer. Open a private jewelry
   lobby alone, if available. Hold for 15 seconds, leave and exit normally.
3. Keep F8/F9 untouched. Skip any unavailable state and report it. Do not
   advance the day, launch a mission, join a public session or retry a state.
4. Report **done**, which states were reached, visible progression differences
   and any problems. Stop on a crash, freeze, unexpected progress or Cloud
   conflict. Preserve the log and exit normally if possible.

The agent checks the fresh `<WIN64>\UE4SS.log` for framework initialization,
the disabled POC entry, absence of `[RTPOC01] BOOT` and errors, and preserves
it locally. Compare `.sav` counts, per-path hashes and timestamps to the
pre-control backup. Check which account, career and quickplay writes recur.
This control uses the current disposable state without a restore, so compare
which file families are written and the reported UI, with byte-for-byte parity
across both runs outside the acceptance criteria. A skipped state limits the
comparison. The run cannot prove the cause or semantics of every change.

After preserving the evidence with the game closed, restore the byte-identical
original `mods.txt` and verify the `: 1` activation and `.17` file hashes. The
pending descriptor check is [001-N5](001-gas-station-lobby.md). The campaign
gas station and jewelry lobby already have preserved evidence.
