# POC 02 — Campaign data access

- Status: **Pass for the tested read-only data path** on Steam 25106786 and
  UE4SS-CB d935b5b. See the [acceptance](#acceptance) below. Day/balance and
  crew lengths were verified before [002-C](../testing/002-preparation-slots-results.md)
  found the root property and stopped at the cap before reading it.
  [002-C2](../testing/002-preparation-retest-results.md) reached the menu
  class guard. [002-C3](../testing/002-widget-metaclass-results.md) verified
  the corrected menu class. [002-C4](../testing/002-owned-selection-results.md)
  verified owned slot cache reads. [002-D](../testing/002-slot-tags-results.md)
  observed empty tags for both filled slots. `0.0.2-poc02.8` adds candidate
  generic character IDs for [002-E](../testing/002-character-ids.md). The
  [two .8 attempts](../testing/002-character-ids-results.md) had four empty
  slots and overlapping requests. The .9 focused [002-E2 capture](../testing/002-focused-character-ids-results.md)
  verified the filled cache and cancellation reset. The candidate character
  pointers were absent. [002-F](../testing/002-career-cache-results.md) verified
  the filled career cache. [002-G](../testing/002-id-scope-results.md) found
  different account and quickplay values. [002-H](../testing/002-career-revisit-results.md)
  found the career ID changed after Continue. [002-I](../testing/002-mission-descriptor-results.md)
  verified the selected Strip Mall definition and parameter fields. The
  descriptor was withheld after cancellation. [002-J](../testing/002-paperdoll-crew-results.md)
  found the campaign-specific paperdoll actor class.
  [002-J2](../testing/002-paperdoll-subclass-results.md) qualified its ancestry
  and field metadata. Backlinks were unavailable. Revision .16 samples the
  direct UI cache and selected mission tile.
  [002-K](../testing/002-display-crew-mission-tile-results.md) verified both
  reads and detected a mixed fourth capture. The offline exporter suppresses
  mixed snapshots. [002-K2](../testing/002-display-crew-slot-move-results.md)
  verified cross-slot repeatability for Ace. [002-S](../testing/002-saved-campaign-results.md)
  corroborated the crew value and found a profile-local run counter candidate.
  [002-L](../testing/002-gas-station-descriptor-results.md) matched the live
  Gas Station descriptor to the saved row and exact stock lobby counterpart.
- Prerequisite: [POC 01](POC-01.md) demonstrated guarded access to the campaign
  selected job and native lobby definitions. The [gas station pair](001-gas-station-lobby-results.md)
  is available as a known input for comparing future live descriptors.
- Acceptance: repeated read-only structured snapshots identify a standard
  mission, campaign and crew with sufficient launch parameters. See [POC_PLAN](../archive/phase0-2026-11-30/POC_PLAN.md#poc-02--campaign-data-access).

## Acceptance

| Requirement | Verified evidence and scope |
|---|---|
| Repeatable structured snapshots | F8 exports day, balance, crew lengths, career cache checks, mission, tile and preparation slots. Two filled Strip Mall snapshots agreed. The exporter excluded a mixed batch. [002-K](../testing/002-display-crew-mission-tile-results.md) |
| Campaign identity | Eight copies of the tested host's current Day 1 run shared attempt count 6 and the prior Day 5 run had 5. Use this as profile-, slot- and mode-scoped evidence. Automatic resume and reset behavior remain open. [002-S](../testing/002-saved-campaign-results.md) |
| Crew identity | Baker and Ace were visible in the repeated Strip Mall captures. Ace's per-campaign ID 2 followed him from slot 2 to 3 and matches the saved roster. The Gas Station capture had empty slots. Actual assignment in a multiplayer mission remains open. [002-K2](../testing/002-display-crew-slot-move-results.md), [002-S](../testing/002-saved-campaign-results.md) |
| One stock mission with inputs for a launch attempt | Gas Station's live definition, tile, difficulty and loot match its saved row. Its empty saved parameter map, exact private-lobby counterpart, shared FPS class and scenario give one candidate for the next experiment. Bonus objective presets differ. [002-L](../testing/002-gas-station-descriptor-results.md), [001-N5](001-gas-station-lobby-results.md) |

The data gate covers one host profile and ordinary MoneyMaking missions on
the stated build. City-map completeness, equipment mapping, the live
parameter-map interface and account/career reconciliation remain open.
The PoC03 launch trace starts with the native campaign hosting path in the
plan. Actual launch authority, objectives, human join and campaign survival
are later gates. Use the [002-L evidence join](../testing/002-gas-station-descriptor-results.md)
as the input reference.

## First read-only slice

Use the observed campaign `BP_MetaGameMode_C` under `MetaMenu:PersistentLevel`
as a candidate root. The local SDK declares both components directly on that
game mode. The local cooked directory lists both component packages under
`/Game/CrimeBossMeta/Core/MainMenu/Managers/`.

| Declared owning property | Candidate field and declaring class | Expected wrapper |
|---|---|---|
| `BP_DailyManagerComponent` | `BP_DailyManagerComponent_C.CurrentDay` | `IntProperty` |
| `BP_FinanceManagerComponent` | `UMETA_FinancialManagerComponent.Balance`, inherited by `BP_FinanceManagerComponent_C` | `IntProperty` |

The first F8 stage checks one candidate against the observed `MetaMenu` instance
path and exact game mode class. It checks each `ObjectProperty` before reading
the owned component pointer. Before a scalar read it requires the exact component
class, a valid outer with the same full name as the root, and `IntProperty` metadata
on the declaring class. Finance also requires ancestry from the exact reflected
base class. The statistics manager has a separate `CurrentDay` declaration.
All wrappers are callback-local. The stage has a soft 50 ms budget, a 64-field
root limit and a 32-field limit per scalar class. Missing fields are reported.
Type or ownership mismatches block further batch reads.

One local JSON row with `schema`, `day` and `balance` is emitted when both
signed 32-bit integers qualify within budget. This narrow snapshot has no stable
campaign identity. Test 002-A checks a fresh main menu and two stable map samples.
The existing F8 batch still captures selected mission identity separately. It
does not join independently timed diagnostics into the JSON row.

002-A verified the guarded scalar path on two stable city-map samples. The
fresh menu produced no campaign data. Both snapshots matched Day 1 and Cash
135k to the displayed precision. Save identity and the full campaign snapshot
remain open. Use the guarded selected ID and stock row to anchor later snapshots.

## Crew count slice

`BP_MetaGameMode.hpp` declares `BP_CrewManagerComponent` on the same candidate
root. `BP_CrewManagerComponent.hpp` declares `UBP_CrewManagerComponent_C` as a
subclass of `UMETA_CrewManagerComponent`. `CrimeBossMeta.hpp` declares
`CrewHeisters` and `HeistersOnJob` as `TArray<UMETA_Character*>` on the native
base. The cooked directory resolves the Blueprint under
`/Game/CrimeBossMeta/Core/MainMenu/Managers/`. POC 01 observed the array metadata.

Stage three now qualifies the owned pointer, outer, class and ancestry before
reading either `ArrayProperty`. It validates the wrapper and calls only
`GetArrayNum()`. Pinned upstream 3.0.1 source shows that count reads the length
directly. Numeric indexing can resize an array, and `ForEach` carries a
lifetime warning. The count probe uses neither interface. The wrappers stay
callback-local and the stage retains its own soft 50 ms budget.
[002-B](../testing/002-crew-counts-results.md) verified both lengths. The
roster length was five. The on-job length stayed zero with two selected heisters.
Team capacity and Army remain open.
[Prior field capture](001-batched-runtime-results.md),
[pinned array binding](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaTArray.cpp).

## Preparation slot slice

The SDK declares `BP_GameState_MetaMenu_C.Meta Menu Base`,
`UMG_MetaMenuBase_C.ActiveScreenWidget`, and four fixed `PlayerSlotWidget` fields
on `UMG_MetaMenu_HeisterSelection_C`. Each `UMG_PlayerSlotWidget_C` declares
`CachedCharacterID` as `EIGS_CharacterID`. The pinned `EnumProperty` read pushes
a byte value and creates a Lua enum lookup table. The diagnostic logs only the
raw value. All four Blueprint packages resolve in the local cooked directory.

`SelectedCharacters` is a map on the preparation widget. The pinned upstream
property registry has no MapProperty handler. The new stage uses the fixed slot
pointers and checks exact classes, world context, slot ownership, reflection
types and lifetime. It creates no widget, invokes no game UFunction and probes
no collection elements. A slot value is a UI cache sample with unknown
correspondence to player identity, loadout or the final launch roster.
[Pinned enum binding](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/LuaType/LuaUObject.cpp#L863-L890),
[property registry](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b23bac03b65c14ae38382b02007204cc2e/UE4SS/src/UE4SSProgram.cpp#L850-L874).

The first attempt exhausted the 64-field cap on the larger game-state class
after finding its only requested property. The revised stage exits each metadata
scan after its last required field. Existing caps still bound failed lookups.
The second attempt read the menu pointer and hit the class guard. Cooked export
headers identify `WidgetBlueprintGeneratedClass` for the menu, selection and
slot widgets. The updated guard uses that exact metaclass and package path.

002-C3 reached `ActiveScreenWidget` but found no valid pointer in any of
four captures, including both preparation samples. The new route uses
`UMG_MetaMenuBase_C.UMG_MetaMenu_HeisterSelection`, a separately declared
object pointer. It checks the widget outer against the same menu directly
or via a single `WidgetTree`. The same ownership check applies to the four slot
widgets. The stage reads cache values even when the menu hides the widget so
the map controls can measure whether cache values persist.

002-C4 observed filled values `224, 3, 255, 255` and empty values in the other
two samples. The SDK assigns `3` to a generic gangster archetype. The .7 probe
qualifies `UMG_PlayerSlotWidget_C.MenuSlot` and the exact `BP_MenuSlot_C` class
in the same world. It samples mapped `SelectedCharTag.TagName` for populated
cache slots. A tag is candidate identity evidence. Stable generic instance
identity, loadout and final launch assignment remain unverified.

002-D qualified the menu-slot actors and read `SelectedCharTag.TagName=None`
for both filled slots. The .8 probe checks `CharData` and `SelectedCharData`
as separate candidates. Each must lead to the exact cooked `UCharacterData_C`
and link back to the same slot via `CurrentSlot`. The probe validates
`MetaCharacter` ancestry and the mapped `m_CharacterInfo`. It reads
`UniqGenericId` only when the struct `ID` matches the cached enum. No pointer
or name becomes persistent identity. The empty-tag route remains in the .7
rollback and evidence.

The focused capture retains the same character guards and puts the slot stage
first. The selection flag follows in a separate callback after one second.
The shared batch guard rejects overlap between the F7 and F8 shortcuts.

The .14 preparation stage uses the widget's `PaperdollSlot` instead of the
two absent character-data pointers. The paperdoll must belong to the same
world and link back to the widget's `MenuSlot`. Only a mapped
`CurrentHeisterData` with a matching character enum provides a candidate
`UniqGenericId`. Empty slots skip this route.
The first runtime test stopped on `BP_MetaMenuPaperdollSlot_C`. The .15 probe
qualifies that class against the exact base and reads the inherited fields
from its instance.
Both .15 filled captures found the backlink unavailable. Revision .16 samples
the direct widget reference with the existing world, class and enum guards.
It rejects aliasing across filled widgets and marks the backlink in each
candidate row. The full batch also adds a separately qualified mission tile
row alongside the existing selected mission descriptor.

## Career cache slice

The local SDK declares the chain `UWorld.OwningGameInstance`,
`UIGS_SaveManager.CachedCareerSave`, and `UIGS_PaybackSaveGameCareer.SaveData_Career`.
The probe starts from the exact campaign game state. It compares the manager's
outer to the world-owned instance and checks the cache class and struct mapping.
The mapped career struct contributes `bIsFilled`, `SaveSlot` and inherited
`MetaPersistentId`. Only presence and slot equality are logged. The cross-cache
comparison found different values. The .12 same-process test kept one qualified
ID in Lua memory, then compares against the next qualified cache after the
game state is absent at the menu. It releases the baseline after comparison.
The value differed after Continue. All comparisons in the current batch are
callback-local. The offline account and career comparison found a separate
attempt counter that stayed stable across the current run and differed in
the prior one. Full lifecycle and live read authority remain open.
