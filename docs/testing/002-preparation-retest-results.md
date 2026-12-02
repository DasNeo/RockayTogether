# Test 002-C2 results — Menu widget class guard

- Date / revision: 2026-11-27, `0.0.2-poc02.4`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Partial.** The first map batch read the menu pointer and
  stopped at its class guard. Three later requests were rejected by the
  disabled batch. No active screen or slot values were sampled.
- Evidence: `.local/evidence/002-preparation-retest-2026-11-27-UE4SS.log`,
  32,405 bytes, SHA256 `77A40DE6E597918037482B20510651712330CD725D519392A1180B76A08DDD54`.
  The live and preserved hashes matched with the game closed.

The city-map preparation stage finished in 18 ms. It qualified `Meta Menu Base`
as `ObjectProperty` and returned `ERROR` with `preparation menu class mismatch`.
The valid pointer reached the exact class guard. The prior 64-field cutoff
did not recur. All six stages entered and exited once. No framework Error or
Fatal marker appeared. The guard did not log the actual runtime class in .4,
so the reason for the full-name mismatch remains a runtime hypothesis.

All 13 `.sav` paths remained present. Six hashes changed in the same account,
career and quickplay paths as the [disabled control](../experiments/001-disabled-save-control-results.md).
No save content or progression comparison was supplied for this attempt.

## Cooked class export check

The [existing local IoStore reader](../experiments/001-mission-table-source-review.md)
was limited to four package headers. Each header contained the matching `_C`
export. The local global script-object index resolved the export class imports.

| Generated class export | Cooked metaclass |
|---|---|
| `BP_GameState_MetaMenu_C` | `/Script/Engine.BlueprintGeneratedClass` |
| `UMG_MetaMenuBase_C` | `/Script/UMG.WidgetBlueprintGeneratedClass` |
| `UMG_MetaMenu_HeisterSelection_C` | `/Script/UMG.WidgetBlueprintGeneratedClass` |
| `UMG_PlayerSlotWidget_C` | `/Script/UMG.WidgetBlueprintGeneratedClass` |

The `.3` and `.4` guards expected the Engine metaclass for all four classes.
The `.5` guard expects the UMG metaclass for each widget and keeps the exact
package and object paths. A menu or slot mismatch now reports the actual
class. [002-C3](002-widget-metaclass-results.md) confirmed the menu widget
class and found no valid active-screen pointer.
