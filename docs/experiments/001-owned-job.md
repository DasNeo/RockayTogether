# Test 001-O1 — Guarded owned-job property probe

- Date / revision: prepared 2026-11-26; 0.0.1-poc01.7.
- Status: **PARTIAL**; menu metadata/no-manager path passed,
  [results](001-owned-job-menu-results.md). Map/preparation owner/value path subsequently observed;
  [001-O2 results](001-owned-job-campaign-results.md).
  .7 deployed with five source-matched Lua hashes,
  original executable and activation unchanged. Previous .6 Scripts/log/config
  backed up locally. All 66 offline mock cases pass, including 17 new guard tests.
- Environment: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Objective: test reflected CurrentJob availability, candidate manager/outer types
  and a read-only object-pointer read, without invoking game UFunctions.
- Scope: POC 01 access investigation. A candidate property is not selected-mission
  authority, hosting support or a completed campaign descriptor.

## Evidence behind implementation

Local SDK declarations identify UMETA_JobManagerComponent::CurrentJob as
UMETA_BaseMission*, UBP_JobManagerComponent_C as its derived class, and
AMETA_BaseGameMode as a campaign game-mode class. Earlier runtime names identify
the manager as a child of BP_MetaGameMode_C. Global first META_BaseMission is
known unsuitable: ordinary-heist preparation returned META_TurfWar.

Matching upstream commit d935b5b exposes GetOuter, IsA(UClass), and
GetPropertyValue(string). GetOuter wraps the native outer; GetPropertyValue uses
Operation::Get with reflected property lookup. The ObjectProperty get branch
wraps the pointed object; it does not call a game UFunction. Sources:
[UObject bindings](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/include/LuaType/LuaUObject.hpp),
[type checks and property handling](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUObject.cpp).
This verifies reference-source semantics, not installed-fork runtime safety.

The probe uses three exact class lookups, at most 32 metadata reads and one
FindFirstOf("META_JobManagerComponent") query. It validates exact class lookup
names, CurrentJob's ObjectProperty metadata, manager IsA, non-default names and
the immediate outer's IsA(META_BaseGameMode). Only then may it read CurrentJob.
An invalid/null result is explicit; a valid result must IsA(META_BaseMission).
All wrappers remain local to one scheduled callback. Soft 50 ms os.clock budget
stops further stages but cannot interrupt a native lookup. No timer, polling,
game getters, setters, hooks, array traversal, result/save calls or network work.
The installed entrypoint retains the existing dependency checks; ExecuteWithDelay
is checked but is not used by this mode. Legacy .6 code remains for rollback.

Owner type qualifies a candidate only. This probe does not prove current-world
authority and does not scan alternate managers when the first candidate fails.
Errors disable retries until restart. No fallback attempts a game getter.

## First local test — menu only

The previous disposable campaign is finished. Do not create a new campaign,
restore saves, start a mission or revisit a valued slot for this test.

1. With .7 deployed and game initially closed, launch normally to a stable main menu.
2. Press CTRL+ALT+F8 **once**. Leave the menu unchanged for 15 seconds.
3. Report done and any hitch/error. Leave the game open until the agent preserves
   `<GAME>/CrimeBoss/Binaries/Win64/UE4SS.log` before another launch overwrites it.

Expected startup: BOOT version=0.0.1-poc01.7 mode=owned_job, then READY.
Expected capture: OWNED_BEGIN, OWNED_FIELD CurrentJob/ObjectProperty, OWNED_END.
At a clean menu, NO_MANAGER is an acceptable observation, not a failed campaign
read. A surviving candidate may instead produce NO_CURRENT_JOB or OBSERVED; do
not infer an active campaign from it. PARTIAL explicitly reports the soft budget.
OWNED_END replaces INSTANCE_CYCLE_END for this mode; one key still completes the
configured attempt without manual paging.

Stop on OWNED_ERROR/DISABLED, a missing OWNED_END after 15 seconds, crash/freeze,
hitch over one second or unexpected profile/campaign behavior. Do not repeat keys
or force transitions; report and preserve evidence. Lua pcall cannot catch native
access violations. Ordinary game startup may still write normal profile data.

## Cleanup and subsequent gate

Exit before updates. Disable RockayTogetherPOC01 in Mods/mods.txt for a diagnostic
regression, or restore the local .6 Scripts backup to return to name-only mode.
Do not mix .7 entrypoint with an absent owned_job.lua. Restore no saves as part of
probe rollback. Local deployment manifest records all five Lua hashes.

Only after menu evidence review, identify fresh disposable campaign data and make
a new closed-game backup. A later map/preparation property test must compare an
explicitly selected mission with the owned pointer; null/stale candidates remain
useful findings. No full heist replay is requested solely for this property test.

Actual runtime result: menu CurrentJob/ObjectProperty and NO_MANAGER, 26 ms,
no diagnostic errors. That menu run did not reach owner/value read; later campaign
run did (linked above). Overall POC 01 PARTIAL /
feasibility HOLD; production unapproved.
