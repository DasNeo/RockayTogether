# Test 002-B results — Owned campaign crew counts

- Date / revision: 2026-11-27, `0.0.2-poc02.2`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB 3.0.1 Patch 4/d935b5b, Lua 5.4, one local player.
- Setup: the [002-B procedure](002-crew-counts.md) and its verified backup.
- Actual result: **Pass for guarded array lengths. The preparation selection
  comparison refutes `HeistersOnJob` as a count of the visible picks.**
- Evidence: `.local/evidence/002-crew-counts-2026-11-27-UE4SS.log`,
  42,046 bytes, SHA256 `6627BD1B81C9F7CE5FA10DBF5F87F34F4599B59645DEEF5FFD2883477EB63869`.
  The source and copied log hashes matched with the game closed.

Both six-stage batches completed with no diagnostic error or framework Error/Fatal
marker. Each crew stage took 13 ms. Both returned `CrewHeisters=5` and
`HeistersOnJob=0`. Both JSON rows returned day `1` and balance `135000`.
The maintainer reported Day 1, Team 5/5, Army 30/30 and Cash 135k. The roster
length matches the Team numerator for this campaign. Team capacity and Army
remain UI-only. The preparation UI showed Baker and Ace selected while
`HeistersOnJob` was zero. The runtime assignment timing remains unknown.

The city-map sample retained the prior Gas Station definition with `bIsSelected=false`.
Strip Mall Robbery preparation changed the flag to `true` and returned
`BP_mm_ROB_Multistore_DowntownCenter_MissionID_C`. The exact definition joins
the cooked `Multistore-Center` row. Offline quickplay row
`mm_ROB_Multistore_DowntownCenter` has the same scenario
`Mission.SmallHit.Robbery.Multistore` and FPS class `BP_RobberyStoreMissionObject_C`.
Quickplay also has a Downtown Canal variant with that scenario and class.
No quickplay selection or launch took place in this experiment.
[Cooked row method](../experiments/001-mission-table-source-review.md).

All 13 `.sav` paths remained present. Six changed SHA256, the current and
previous account, career and quickplay files, as in the
[disabled-probe control](../experiments/001-disabled-save-control-results.md).
No save content was decoded. No separate hitch measurement was reported.

Follow-up: compare active preparation slot cache values to the displayed crew
in [002-C](002-preparation-slots.md).
