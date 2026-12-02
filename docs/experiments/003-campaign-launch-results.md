# Test 003-A1 results — Gas Station campaign launch

- Date / revision: 2026-11-27, `0.0.2-poc02.16`. No Git metadata.
- Game / framework: Steam 25106786, UE4SS-CB 3.0.1 Patch 4 d935b5b, Lua 5.4.
- Environment: one local player, disposable campaign, verified 138-file backup.
- Actual result: **Partial.** Normal gameplay. Zero watched callbacks.
  Three removal requests failed.
- Setup: [003-A1 procedure](POC-03.md#003-a1--gas-station-campaign-launch-trace).
- Evidence: `.local/evidence/003-gas-station-campaign-launch-2026-11-27-UE4SS.log`,
  41,536 bytes, SHA256
  `F368CB1D201D7BAB8F7F66D7ADF06CA003E48580EC571A756AE0E8CB3356186C`.
  Two shared reads and the preserved copy matched.

All five hooks armed at the main menu in 19 ms reported. One six-stage
preparation batch completed in 5,193 ms and exported a selected snapshot.
The definition, tile, difficulty, tiers, wanted stars, intel and loot matched
002-L. Day 1 and balance 135000 matched. Two slots were occupied, with cache
IDs 224 and 3. The second returned display ID 2 with an unavailable backlink.

The maintainer confirmed normal gameplay and the opening objective “Go to
the Truck.” Bonus-objective text and a hitch measurement were unavailable.
At detach, all five counters were zero with no queued event window. In the
earlier private launch, all three quickplay helpers delivered once. The
campaign call path, network authority and remote joining remain open.
[Private launch comparison](001-priority-capture-results.md)

After campaign travel, all three quickplay manager removal requests failed.
The framework logged removal for GameInstance IDs 2 and 1. The probe reported
`errors=3 confirmed=false restart_required=true`. The Lua error values were
functions and supplied no readable failure message. The maintainer exited.
The probe had invalidated further event work before requesting cleanup.

The pinned reference resolves the UFunction by path on every removal.
A lookup failure after travel could explain the selective errors. The
function availability and exact error path in the installed fork are unknown.
[Pinned UE4SS removal source](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/Mod/LuaMod.cpp#L1230-L1308)

All thirteen save paths remained. Six hashes changed in the current and
previous account, career and quickplay families. The same paths changed in
the disabled control. The cause and save semantics remain open.
[Disabled control](001-disabled-save-control-results.md)

Continue approach A with [003-A2](POC-03.md#003-a2--campaign-launch-metadata).
Keep the observer out of runtime while cleanup is unresolved.
