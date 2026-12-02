# Mission descriptor source review after 001-L5

- Date: 2026-11-27. Offline review of Steam 25106786 cooked packages, the local
  SDK and the d935b5b upstream UE4SS reference. No new runtime experiment.
- Question: Can a mission definition row supply an FPS class when the quickplay
  manager and GameInstance fields are empty at the sampled launch boundary?
- Status: **Read-only offline mapping observed. Live selection and launch
  authority remain open.**

## Declaration evidence

`Common_Data.hpp` declares `UIGS_Common_DataDevSettings_Missions` with
`MissionsDataTable`, `MetaMissionsDataTable` and `QuickMissionsDataTable`, each
typed `TSoftObjectPtr<UDataTable>`. These are names of settings fields. The
export does not contain their configured asset paths or the row types of the
referenced tables. The SDK also declares `UMETA_MissionsDatabase` and
`UQuickMissionsDatabase` as separate `UGameInstanceSubsystem` classes. Both
declare `GetFPSMissionInfoBP(TSubclassOf<UMETA_MissionID>, bool&)` returning
`FMETA_FPSMissionInfo`. The function bodies and the connection between those
subsystems and particular tables are absent from the declaration export.

The earlier [SDK review](001-sdk-results.md) established the shape
`FMETA_MissionDatabase.MissionInfo.FPSMissionInfo.FPSMissionID`. Its sibling
`ID` field at the row root is typed `TSubclassOf<UMETA_MissionID>`, while the
nested FPS class is typed `TSubclassOf<UIGS_BaseMissionObject>`. That defines a
specific candidate mapping to look for in each table. It does not establish
that the sampled lobby or campaign definition is present or supported across
both modes. `Engine.hpp` declares `UDataTable.RowStruct` as `UScriptStruct*`.
The generated `UDataTable` declaration supplies no reflected row storage field.

## Access decision

The pinned [property registry](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/UE4SSProgram.cpp#L847-L874)
registers `SoftClassProperty` and omits `SoftObjectProperty`. The pinned
[property handler](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUObject.cpp#L1174-L1195)
rejects a property type without a registered handler. Those are upstream
source findings. The installed fork has not exercised these value reads, so
there is no basis for adding a soft object read or substituting a soft class
wrapper. The SDK declarations also do not qualify table row UFunctions or
either database getter for invocation.

The official ModKit guide documents `DT_ModMissionsDatabase` as the extension
target for **custom** entries of type `IGS_ModMissionRow`. This is a useful
distinction when searching for the stock row schema above. The guide supplies
no stock table identity or row data for the sampled IDs.
[INGAME Studios mission setup guide](https://igstudios.atlassian.net/wiki/spaces/CBMK/pages/3903619886/Missions%2B-%2BMod%2Bsetup).

## Cooked table evidence

All 18 local version-3 IoStore TOCs report no encryption. Seventeen have
directory indexes. A read-only check using Python 3.14's standard library traversed those
indexes, then read only selected Zlib package exports and their dependency
headers. Tagged rows parse to exact export boundaries. The global loader
script index resolves `RowStruct` to `/Script/Common_Data.META_MissionDatabase`.
The aggregate exports resolve to `CompositeDataTable` and the leaf exports to
`DataTable`. Package-import references are matched to actual dependency exports
by UE4 `GlobalImportIndex`. Names in a package name map alone were insufficient.
[TOC format](https://github.com/FabianFG/CUE4Parse/blob/master/CUE4Parse/UE4/IO/Objects/FIoStoreTocResource.cs), [tag format](https://github.com/FabianFG/CUE4Parse/blob/master/CUE4Parse/UE4/Assets/Objects/FPropertyTag.cs), [UE4 package imports](https://github.com/FabianFG/CUE4Parse/blob/master/CUE4Parse/UE4/Assets/IoPackage.cs).

| Aggregate path | Rows | Checked against |
|---|---:|---|
| `/Game/CrimeBossMeta/Resources/MetaMissions/DT_MetaMissionsDatabase` | 599 | `DT_meta_SpecificMoneyMakingMissions` for Police Raid, jewelry and gas station |
| `/Game/00_Main/Maps/MapDatabase/Quickplay/DT_Quick_AllMissionsDatabase` | 85 | `DT_Quick_MoneyMakingMissions` for WinterOps-Vista, jewelry and gas station |

| Row | Resolved FPS export | Scenario |
|---|---|---|
| Campaign `PoliceRaid-Highway_Drugs` | `BP_RobberyStoreMissionObject_C` | `Mission.SmallHit.Robbery.PoliceRaid` |
| Quickplay `mm_OPS_WinterOps-Vista` | `BP_WinterOps_MissionObject_C` | `Mission.MediumHeist.WinterOps.Basic_StartVista` |
| Campaign `ops_ColdStrike-Vista` | `BP_WinterOps_MissionObject_C` | `Mission.MediumHeist.WinterOps.Basic_StartVista` |
| Campaign `Jewelry-Default_Jewelry` and quickplay `mm_JWL_JewelryMoneyMaker_Default` | `BP_JewelryMoneyMaker_MissionObject_C` | `Mission.SmallHit.JewelryMoneyMaker.Default` |
| Campaign `GasStation-Center_Any` and quickplay `mm_ROB_GasStation_DowntownCenter` | `BP_RobberyStoreMissionObject_C` | `Mission.SmallHit.Robbery.Cheap_GasStation` |

The first two row IDs resolve to the exact class paths previously observed in
[campaign 001-B1](001-batched-runtime-results.md) and [lobby 001-L5](001-priority-capture-results.md).
They have different FPS classes. Fourteen quickplay rows share Police Raid's
FPS class, and zero share its scenario. Class equality alone would select the
wrong job. The offline ColdStrike match shares class and scenario with the
observed WinterOps-Vista lobby. Its campaign subtype is `BigHeist` compared to
quickplay `MoneyMaking`, and its objective preset differs. Leave it out of the
first ordinary-heist confirmation. Cooked parent imports resolve to
`IGS_SmallHitMissionObject` for Police Raid and jewelry and `IGS_BigHeistMissionObject`
for WinterOps. The SDK declares both parents derived from `IGS_BaseMissionObject`.

The jewelry pair shares `MoneyMaking`, `Sunset`, `Ocean1Side_Beach`, no
serialized parameters, and the supported loot tag `Loot.Item.Luxury.Jewelry`.
The campaign and quickplay bonus-objective presets differ even for this pair.
Twenty-two static ordinary row pairs met the same selected field, loot and
empty-parameter comparison. Availability, generated parameters, objectives,
session authority and equivalence still need runtime evidence. Use the
[001-N4 result](001-stock-pair-confirmation-results.md) confirms the jewelry
lobby ID and supplies a live campaign gas station ID. Both sides of the gas
station match the same class, scenario and selected parameters in the cooked
rows, including morning lighting, `AllRandom` backdrop and the same three loot
tags. Their bonus-objective presets differ. The expected lobby class path is
`/Game/00_Main/Maps/MapDatabase/Quickplay/MissionIDs/Moneymaking/BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID.BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID_C`.
That exact lobby definition was captured through Shops in [001-N5](001-gas-station-lobby-results.md).

## Strip Mall Downtown Center

The live [002-K](../testing/002-display-crew-mission-tile-results.md) definition
resolves to `Multistore-Center` in the cooked campaign table. Adjusting the
same reader's dependency resolution set to include these three definitions
and their FPS class resolved all paths on Steam build 25106786. All three
rows share `BP_RobberyStoreMissionObject_C`, scenario
`Mission.SmallHit.Robbery.Multistore`, morning lighting, an empty cooked
parameter map and an empty cooked supported-loot list.

| Table row | Stealth mode | Backdrop |
|---|---|---|
| `Multistore-Center` | `NotAvailable` | `AllRandom` |
| `mm_ROB_Multistore_DowntownCenter` | `Supported` | `AllRandom` |
| `mm_ROB_Multistore_DowntownCanal` | `Supported` | `CanalMiddle` |

The Downtown Center quickplay definition has class suffix
`BP_Quick_mm_ROB_Multistore_DowntownCenter_1_MissionID_C`. This identifies
the candidate for an exact lobby comparison. Runtime ruleset selection and
generated values remain open. The live career probe did not read the runtime
`Parameters` map.

## Reproduction

Run `& '<PYTHON_EXE>' .local/source-review/001-stock-mission-rows.py '<GAME>'`
at the repository root. The scratch reader is local and version-specific. It
prints selected identifiers and normalized metadata, and writes no packages or
game data. No asset export, framework change, ModKit download or F9 replay was
needed. A malformed TOC, export boundary or reflected row tag fails the check.
