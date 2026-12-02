# Test 002-J results — Campaign paperdoll subclass

- Date / revision: 2026-11-27, `0.0.2-poc02.14`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Partial.** The map control passed. The first filled capture
  stopped at the exact paperdoll class guard.
- Evidence: `.local/evidence/002-paperdoll-crew-2026-11-27-UE4SS.log`, 31,715 bytes,
  SHA256 `49675D2791062ABF2D74C8A5B436FCEE09A11A10B5AB44DBB14F315FAB77C436`.
- Prerequisites and backup: [002-J procedure](002-paperdoll-crew.md).

| Request | State | Result |
|---|---|---|
| 1 | Full map | Four empty slots, selection false, both stages complete in 1,058 ms |
| 2 | Preparation | Slots `224, 3, 255, 255`; preparation stage stopped at the class guard in 12 ms |
| 3 | Full map | Request rejected after the previous batch disabled capture |
| 4 | Preparation | Request rejected after the previous batch disabled capture |

The first filled widget pointed to the live campaign class
`/Game/00_Main/Blueprints/PaperDolls/BP_MetaMenuPaperdollSlot.BP_MetaMenuPaperdollSlot_C`.
The local SDK declares it as a subclass of `BP_MenuPaperdollSlot_C`.
The guard stopped before checking the paperdoll's world, backlink or
`CurrentHeisterData`. It did not sample a generic ID for either slot.

All 13 save paths remained present. Six hashes changed in the account, career
and quickplay families, the same count and families as the
[disabled control](../experiments/001-disabled-save-control-results.md).

[002-J2](002-paperdoll-subclass.md) qualifies the observed subclass and applies
the inherited-field guards before attempting a candidate ID comparison.
