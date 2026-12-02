# Test 001-S1 — Read selection flag before and after cancellation

- Date / revision: prepared/deployed/tested 2026-11-26; .8.
- Status: configured flag reads passed, true at preparation then false at cancelled
  map; [results](001-selection-flag-results.md). Authority/identity unverified.
  Five installed Lua hashes match source; original EXE/activation unchanged.
  Previous .7 Scripts/log/config retained in local pre-selection-flag backup.
- Environment: Steam 25106786; UE4SS-CB d935b5b; Lua 5.4; solo disposable campaign.
- Objective: test whether declared bIsSelected changes between preparation and
  cancelled map, since CurrentJob remains populated. Do not assume flag semantics.
- Evidence: local SDK declares UMETA_BaseMission::bIsSelected as bool. Matching
  [UObject implementation](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUObject.cpp)
  push_boolproperty get branch reads reflected bit mask/byte offset and returns
  a Lua boolean; it does not invoke a game getter. Source behavior is not native
  test evidence for the installed fork.
- Implementation: extend .7 after its existing owned pointer/type guards. Inspect
  META_BaseMission metadata for bIsSelected/BoolProperty, revalidate job, then read
  GetPropertyValue("bIsSelected"). Reject missing/wrong metadata and non-boolean
  results; log true/false without changing state. Up to 32 metadata reads per
  class (manager and base mission, at most 64 total), unchanged soft 50 ms budget.
  No offsets, setters, UFunctions, loops across jobs or retained wrappers.
- Offline checks: 72 mock cases pass, including both boolean values, missing/wrong
  flag metadata, non-boolean return and thrown read. Native flag reads now observed in the linked result report.
- Backup: existing save backups retained; previous .7 scripts/log/config preserved
  on deployment. All saves explicitly disposable. Restore/Cloud untested.

## Steps — two captures, no heist

1. Launch and continue the same disposable campaign. Select Polizei-Überfall /
   Geldmacher-Mission if still available; otherwise note actual title/subtitle.
   Stop at stable preparation. Do not launch or complete a mission.
2. Press CTRL+ALT+F8 once, wait 15 seconds without changing UI. Label `prep`.
3. Cancel normally to stable city map. Press key once, wait 15 seconds. Label `cancel-map`.
4. Report both captures, actual mission title/subtitle, skipped states and any
   hitches/problems. Leave game open for local UE4SS.log collection before restart.

Expected startup BOOT .8 mode=owned_job. A valid owned job produces
OWNED_FIELD bIsSelected/BoolProperty, OWNED_SELECTION value=true or false, and
OWNED_END. Either value or no change is evidence; do not force a desired value.
NO_CURRENT_JOB remains acceptable when no valid job exists, with no flag read.
PARTIAL explicitly reports budget; do not repeat keys to force completion.

Stop on OWNED_ERROR/DISABLED, missing OWNED_END after 15 seconds, crash/freeze,
hitch over one second or unexpected progression. Do not retry, force travel or
restore. If mission/preparation is unavailable, report and skip rather than play
a full mission. Normal UI may autosave; probe requests no game mutation.

Cleanup: exit before updates; disable POC in mods.txt or restore .7 Scripts from
local pre-selection-flag rollback directory, main.lua last. No save restoration.
After results, decide whether selection flag helps; exact mission ID and native
hosting path still need investigation. POC 01 PARTIAL / feasibility HOLD.
