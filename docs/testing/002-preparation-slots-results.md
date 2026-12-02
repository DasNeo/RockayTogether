# Test 002-C results — Preparation scan reaches field cap

- Date / revision: 2026-11-27, `0.0.2-poc02.3`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Partial.** The game-state field qualified. The probe reached
  the field cap before reading that field, so slot values remain untested.
- Evidence: `.local/evidence/002-preparation-slots-2026-11-27-UE4SS.log`,
  49,720 bytes, SHA256 `63A290DB1651B3482928BD989DFD230455AD4FC62517FE565BF70188F67A42B5`.
  The live and preserved hashes matched with the game closed.

## Observations

The maintainer reported Strip Mall Robbery, Baker in slot 1, Ace in slot 2 and
slots 3 and 4 empty. Three six-stage batches completed with no diagnostic or
framework error markers. `bIsSelected` went false, true, false. All three
samples retained the Downtown Center Strip Mall definition. It remains
populated after cancellation.

Each preparation stage found the game state's `Meta Menu Base` as an
`ObjectProperty`, then returned `PARTIAL` with
`gamestate_field_limit_or_soft_budget` after 17, 16 and 15 ms. Since all three
finished well within 50 ms, the field cap explains the cutoff. The local SDK
declares 69 data fields on this Blueprint. The scan continued across unrelated
fields after qualifying the only requested property. No active screen or slot
values were sampled. The first and last map captures did not exercise the
screen guard.

All 13 `.sav` paths remained present. Six hashes changed in the same account,
career and quickplay paths seen in the
[disabled-probe run](../experiments/001-disabled-save-control-results.md).
This shows a matching path pattern. Save contents and attribution remain open.

## Correction and retest

`0.0.2-poc02.4` stops each preparation metadata scan when all requested names
have qualified. The original field limits and soft time limit still apply if a
required field is missing or late. The mock suite covers both cases.
[002-C2 results](002-preparation-retest-results.md).
