# Test 001-T2 — Class metadata works; UFunction iterator unavailable

- Date / implementation: 2026-11-25; 0.0.1-poc01.2; no Git metadata.
- Game/framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment: solo main menu, POC only. No campaign navigation or save operations.
- Steps: launch repaired probe, press CTRL+ALT+F8 once, remain at menu.
- Expected result: metadata capture proceeds past first field after nil repair.
- Actual result: **Partial**. All three class lookups and 25 class fields succeeded;
  then lookup of GetId succeeded but its property iteration failed before a callback.
  Capture ended ERROR, found=4, fields=25, callbacks=25, errors=1, cpu_ms=2.0.
  Maintainer reports no hitch. Game subsequently closed for a guarded update.
- Evidence: `.local/evidence/001-metadata-nil-retest-UE4SS.log`, 27,610 bytes,
  SHA256 `8C32452DC5F849E98C0F4CFEA0822BCD1C5CCD10CCB3832ED5E7C5EEF133BA99`.
  Raw capture timestamp 18:35:51; timezone not established.
- Follow-up: revision 0.0.1-poc01.3 property-enumerates Class targets only and
  explicitly skips function fields. One menu retest pending. POC 01 stays PARTIAL.

## Observed schema metadata

`/Script/Common_Data.META_BaseMission`:

| Field | Base property type |
|---|---|
| OnMetaMissionExpired | MulticastInlineDelegateProperty |
| MissionOnTileInfo | StructProperty |
| m_Result | EnumProperty |
| m_AmbushResult | EnumProperty |
| m_TotalResult | EnumProperty |
| EntitlementTag | StructProperty |
| bCanExpire | BoolProperty |
| InitTime | FloatProperty |
| EndTime | FloatProperty |
| bIsSelected | BoolProperty |
| m_LobbyVisibilityType | EnumProperty |
| m_UserDifficulty | EnumProperty |

`/Script/CrimeBossMeta.IGS_CrewManagerBaseComponent`: OnManagerInitialized
(MulticastInlineDelegateProperty), bIsManagerDataDirty and bIsManagerInitialized
(both BoolProperty).

`/Script/BF_FrameworkBase.IGS_ProgressionManager`: CurrentLevel (IntProperty),
CurrentPoints (FloatProperty), ProgressToNextLevel (FloatProperty), PreviousPoints
(FloatProperty), PreviousLevel (IntProperty), PendingLevelUps (IntProperty),
ProgressionManagerData (ObjectProperty), OnProgressionDataChanged and OnInitialized
(MulticastInlineDelegateProperty), ProgressionCurveTable (ObjectProperty).

No field values, referenced types, enum definitions, active campaign objects,
ownership/lifetimes or result semantics were established. Level/points fields
strengthen the profile-progression lead, but do not establish its purpose. Do not
use ProcessMissionResult for campaign commits based on this metadata.

## Binding boundary and correction

Nil continuation now proceeds across all three classes, supporting the earlier
false-continuation repair for class iteration. The new failure begins only when
attempting ForEachProperty on a UFunction wrapper; error is again a function object.

Matching [LuaUFunction.hpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/include/LuaType/LuaUFunction.hpp)
and [LuaUFunction.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUFunction.cpp)
show the Lua wrapper derives from UObjectBase rather than Lua UStruct and does not
register ForEachProperty. Unreal's native inheritance does not prove Lua wrapper
capabilities. The initial probe incorrectly assumed it did. Revision .3 checks the
configured wrapper kind and never attempts field enumeration on Function targets.
It logs META_SKIP_FIELDS, counts skips and reports PARTIAL instead of fake completeness.

The 23-case mock suite now includes a UFunction-shaped target whose property iterator
throws if called; the probe must skip it with zero errors and no function invocation.
Native wrapper safety remains a runtime question; the regression models only the contract.

## Signature fallback lead — not yet executed

The inspected CB archive supplies GenerateSDK(). Matching upstream
[LuaMod.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/Mod/LuaMod.cpp)
routes it to working-directory/CXXHeaderDump. Matching
[UE4SSProgram.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/UE4SSProgram.cpp)
honors LoadAllAssetsBeforeGeneratingCXXHeaders and logs SDK generation time.
It also performs framework force-loaded-asset cleanup. No bulk export was run here.
Future menu-only export must keep asset preloading disabled, stay local, measure
cost and inspect only needed declarations. No full SDK should be tracked/uploaded.
This is a potential way to inspect typed function declarations without invoking them,
not evidence that the export is safe or complete on this installed build.

## Next test

Launch .3 at menu, press CTRL+ALT+F8 once, wait ten seconds, stay there. Expect
25 class field rows plus explicit skips for seven functions if all targets resolve,
META_END status=PARTIAL skipped=7 errors=0. This is a coverage limit, not failure.
Stop on errors, missing END, crash or hitch over one second; do not enter campaign yet.
