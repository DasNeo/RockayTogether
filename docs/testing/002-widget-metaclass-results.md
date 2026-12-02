# Test 002-C3 results — Valid menu and unavailable active-screen pointer

- Date / revision: 2026-11-27, `0.0.2-poc02.5`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for menu class qualification.** The active-screen path
  supplied no valid widget in any of the four samples. Slot reads remain untested.
- Evidence: `.local/evidence/002-widget-metaclass-2026-11-27-UE4SS.log`,
  58,911 bytes, SHA256 `04237F914CF373694E47AFBEEAB2ECA0AD23DF5E8DF154307C87C63DC7F122FC`.
  The live and preserved hashes matched with the game closed.

All four six-stage batches completed without diagnostic or framework errors.
The plan ordered the map, empty preparation, filled preparation and map after
cancellation. The selection flag read false, true, true, false. All four
samples retained the observed Downtown Center Strip Mall definition. The
menu widget matched the exact cooked `WidgetBlueprintGeneratedClass`.

The probe qualified `ActiveScreenWidget` as `ObjectProperty` and found no
valid value in all four states. Each stage returned `NO_PREPARATION` with
`reason=no_active_screen` in 14–15 ms. This result describes the pointer
read. The middle captures still covered mission selection. The run produced
zero `PREP_SLOT` rows.

All 13 `.sav` paths remained present. Six hashes changed in the same account,
career and quickplay paths as the [disabled control](../experiments/001-disabled-save-control-results.md).
Save meanings and attribution remain unverified.

## Next route

The local `UMG_MetaMenuBase.hpp` declares a dedicated
`UMG_MetaMenu_HeisterSelection` pointer with the exact selection class type.
Revision .6 reads that property through the now-qualified menu. It validates
the widget outer and slot ownership. A hidden widget may retain cached values.
The test compares all four UI states and treats map values as cache observations.
[002-C4 results](002-owned-selection-results.md).
