# Test 001-O2 results — Owned job at map and preparation

- Date / revision: 2026-11-26; unchanged 0.0.1-poc01.7.
- Game / framework: Steam 25106786; UE4SS-CB d935b5b; Lua 5.4.
- Environment: fresh disposable campaign, solo, normal UI, POC only.
- Prerequisites: all saves confirmed disposable; stable hash-matched local backup
  pre-owned-job-003 (109 files / 825,250 bytes / 12 .sav). Restore/Cloud untested.
- Steps: [001-O2](001-owned-job-campaign.md); requested city map first, then
  ordinary-heist preparation, one key and 15-second wait at each; no launch.
- Expected result: guarded manager/outer and CurrentJob pointer or explicit
  null/invalid result; no UFunctions or mutation.
- Actual result: **Pass for configured guarded object-property access**. Two
  captures complete without diagnostic errors. Maintainer reports selected title
  `Polizei-Überfall`, subtitle `Geldmacher-Mission`, no hitches, all normal.
  State labels follow requested sequence and completion report; no independent
  UI instrumentation identifies those states.
- Evidence: local-only `.local/evidence/001-owned-job-campaign-2026-11-26-UE4SS.log`,
  25,137 bytes; SHA256
  `61B73AEAF112B52AD91AE160B75A42300BFCA1D609514F945BEF04F959D0BB68`.
  Raw timestamps 14:50:26 and 14:50:46; timezone unestablished.
- Follow-up: cancellation-only capture in [001-O3](001-owned-job-cancel.md),
  unchanged .7; then verify mission identity/selection metadata before a descriptor
  probe. No completed heist, multiplayer bridge or save restore.

| Capture | Guarded manager / outer | CurrentJob result | Reported ms |
|---|---|---|---|
| 1, requested map | BP_JobManagerComponent_C / BP_MetaGameMode_C | NO_CURRENT_JOB, null_or_invalid_property_result | 31 |
| 2, requested preparation | Same name strings and types | OBSERVED, META_MoneyMaking | 33 |

Both manager candidates pass IsA(META_JobManagerComponent), and immediate outers
pass IsA(META_BaseGameMode). Both have MetaMenu owning context. CurrentJob metadata
is ObjectProperty. The second pointer passes IsA(META_BaseMission); its actual
class is `/Script/Common_Data.META_MoneyMaking`, and its outer is
META_MissionsDatabase under BP_MultiplayerGameInstance_C. This is a property read
from a qualified manager, unlike the known unsuitable global first mission query.

`Geldmacher-Mission` is consistent with the MoneyMaking class name; this is an
inference from displayed subtype, not proof of exact mission ID or localization
mapping. `Polizei-Überfall` is the maintainer's UI title, not read from the object.
No GetMissionName/GetId/GetFullInfo UFunction was invoked. A database outer does
not by itself disqualify a job: the important difference is the owned pointer
relationship, whose authority still needs further testing.

One observation demonstrates GetOuter, IsA(UClass) and GetPropertyValue operating
through this guarded path in the installed fork. Null/invalid is not proven null
at the native pointer level. No hook, setter, result/save handler or mission launch
was requested. Durations are os.clock, not measured frame times. Names are not
persistent IDs; manager type/outer does not prove active-world authority. No
pointer is retained after either callback.

## Offline declaration leads, not runtime reads

Local Common_Data SDK declares UMETA_BaseMission::bIsSelected as bool,
UMETA_MoneyMaking::m_MoneyMakingMissionSave as FMETA_MoneyMakingMissionSave,
and its base FMETA_BaseMissionSave::MissionID as TSubclassOf<UMETA_MissionID>.
These may permit identity/selection inspection without invoking game getters.
Reflection and the fork's struct-wrapper access/lifetime must be verified first;
none of these values were read by .7. No offset from generated headers is used.

POC 01 remains PARTIAL; POC 02 descriptor extraction NOT_RUN; feasibility HOLD.
