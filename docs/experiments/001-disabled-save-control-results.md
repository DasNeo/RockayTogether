# Test 001-R1 results — Save writes recur with the probe disabled

- Date: collected 2026-11-27, Steam 25106786, UE4SS-CB d935b5b.
- Actual result: **Pass for POC-disabled startup and save-family comparison.**
  The maintainer reported “done”. Exact states, progression differences and
  hitch observations were not separately supplied for this run.
- Prerequisites: [001-R1 setup](001-disabled-save-control.md) and its verified
  pre-control save/profile backup. The game process was closed at collection.
- Evidence: `.local/evidence/001-disabled-save-control-2026-11-27-UE4SS.log`,
  22,920 bytes, SHA256 `0452381D91EFD28088FA378059F28F24F0637A825F3C5BDEC85C33764BC3ACE4`.
  Live and preserved hashes agreed before and after copying.

The framework reports the POC disabled and reaches `Event loop start` once.
No `[RTPOC01]` rows or framework Error/Fatal entries appear. The log does not
identify campaign preparation or lobby selection with the probe disabled.

All 13 `.sav` paths remained present. Seven were byte-identical. Six changed
SHA256, with the same current/previous account, career and quickplay paths as
in [001-N4](001-stock-pair-confirmation-results.md). The byte counts in this
control changed from 8,707 to 8,706 for account, 12,646 to 12,650 for career and
26,259 to 26,274 for quickplay. No `.sav` paths were added or removed.

The same path-level write pattern occurs without the diagnostic running. File
content semantics, exact equivalence of interactive steps and attribution of
individual differences remain open. With no save restoration involved, the
control does not compare the two runs from identical starting state.

The original `mods.txt` was restored byte-for-byte with POC activation `: 1`.
All fourteen source/install hashes match and there is no `enabled.txt` override.
The next [gas station lobby check](001-gas-station-lobby.md) has a fresh stable
backup of 123 files, 765,205 bytes and 13 `.sav` files. POC 01 remains PARTIAL
and feasibility HOLD.
