# Test 001-L — Loader-only main-menu startup

- Date / commit / mod version: 2026-11-25; no Git metadata; POC disabled during run.
- Game build / UE4SS-CB version: Steam 25106786, distribution 3.0.1 Patch 4;
  runtime identifies itself as `v3.0.1 Beta #0`, Git `d935b5b`.
- Environment / player count: Windows / Steam, solo main menu; no session joined.
- Prerequisites and backup instructions: vanilla main-menu startup confirmed;
  fresh loader installation with all 10 bundled mods disabled, GUI/hot reload off.
  No campaign operations requested. Save backup/restore remains unverified.
- Steps: launch normally through Steam, reach menu, exit; maintainer replied done.
  Agent read the resulting local log and preserved it before activating the POC.
- Expected result: loader initialization and event loop, no enabled utility mods
  or fatal errors, menu/exit remains functional.
- Actual result: **Pass for this single loader-only startup**. Log detects UE 4.27,
  reports successful pattern scan, constructs 23/23 framework-required objects,
  reports all bundled mods disabled, and reaches the event loop. No standalone
  error/warning/failed/fatal/exception entries found. No running game remained.
- Evidence: raw log retained locally as `.local/evidence/001-loader-only-UE4SS.log`,
  22,850 bytes, SHA256
  `45B20B895E65E0DA10CF949EE71F60ECEA858E5872E9ACB2486F9E56176EFBAD`.
  Observed path: `<GAME>/CrimeBoss/Binaries/Win64/UE4SS.log`.
- Follow-up: POC files installed and hashes checked; only `RockayTogetherPOC01 : 1`
  enabled. Confirm BOOT/READY and two menu scans before campaign investigation.

Sanitized excerpts (timestamps preserved exactly as logged; timezone not established):

```text
[2026-11-25 18:15:51] UE4SS - v3.0.1 Beta #0 - Git SHA #d935b5b
[2026-11-25 18:15:51] UE4SS Build Configuration: Game__Shipping__Win64 (MSVC)
[2026-11-25 18:15:51] [PS] Found EngineVersion: 4.27
[2026-11-25 18:15:51] PS scan successful
[2026-11-25 18:15:54] Constructed 23 of 23 objects
[2026-11-25 18:15:54] Mod 'CheatManagerEnablerMod' disabled in mods.txt.
[2026-11-25 18:15:54] Mod 'Keybinds' disabled in mods.txt.
[2026-11-25 18:15:54] Event loop start
```

This report does not verify Lua scripting, scheduling/thread safety, object-name
reads, campaign state, multiplayer hosting, save integrity or persistent co-op.
Framework-required object construction is not evidence of campaign API availability.
