# Test 001-I2 — Native private-lobby UI capture

- Date / revision: 2026-11-26; 0.0.1-poc01.4; Steam 25106786; UE4SS-CB
  3.0.1 Beta #0 d935b5b; Lua 5.4; same process as menu capture 001-I1.
- Preconditions: POC only, normal UI private invite/friends-only lobby requested;
  no mission launch or public matchmaking. Saved Games backup exists; restore untested.
- Steps: maintainer navigates to lobby through normal UI, presses CTRL+ALT+F8 once,
  reports "done lobby", and later confirms game closed for diagnostic update.
- Expected result: candidate/summary output and comparison to menu, no mutation.
- Actual result: **PARTIAL**; two candidates found, zero errors, truncated by soft
  budget. `queried=2 found=2 absent=0 missing_classes=0 default_hints=0 truncated=true errors=0 cpu_ms=57.0`.
  No separate hitch measurement supplied. Seven configured targets were unqueried,
  not absent. No extra broad scan or raised budget used.
- Evidence: `.local/evidence/001-instance-lobby-2026-11-26-UE4SS.log`, 25,818 bytes,
  SHA256 `473D9CF12FDB89C71A9EAFEF8A3C31027F091FABC130DF8E0BB3116AFA847200`.
  Raw capture timestamp 13:41:25; timezone not established.
- Follow-up: .5 resumable target windows avoid starving later classes; runtime pending.

## Comparison with menu

| Query | Main menu | Reported private-lobby UI |
|---|---|---|
| IGS_GameInstanceFramework | BP_MultiplayerGameInstance_C, Engine/Transient.GameEngine | Exact same full instance-name string |
| GameModeBase | BP_GameMode_MainMenu_C, MainMenu.PersistentLevel | BP_GameMode_Menu_C, MultiplayerMenu.PersistentLevel |
| GameStateBase / PlayerController | Menu candidates observed | Not queried before budget stop |
| Job/crew/mission/save/progression | Not queried | Not queried |

Observed new class path:
`/Game/00_Main/Core/GameModes/BP_GameMode_Menu.BP_GameMode_Menu_C`.
Observed world-name context:
`/Game/00_Main/Maps/Menu/Levels/MultiplayerMenu.MultiplayerMenu:PersistentLevel`.

The recorded game-instance name string persisted across this UI transition. This
does not prove pointer identity, lifetime guarantees or survival through mission
travel. Names are not stable IDs and no UObject reference was held across captures.

The maintainer reached a private-lobby UI alone. Actual session creation/visibility,
server role, remote joining and replication remain unverified. A multiplayer frontend
world can exist before actual network hosting; this observation does not decide that.
No equivalent campaign-derived mission was hosted and no campaign results applied.

## Timing qualification

Historical `cpu_ms` is the diagnostic field name, based on Lua os.clock. It is not
a reliable CPU-profiling claim on this Windows/MSVC runtime. Standard
[Lua os_clock](https://www.lua.org/source/5.4/loslib.c.html) calls C clock();
[Microsoft CRT clock](https://learn.microsoft.com/en-us/cpp/c-runtime-library/reference/clock?view=msvc-170)
reports elapsed wall time rather than ISO C CPU time. Installed clock implementation
has not been independently instrumented. Treat all earlier values as reported clock
durations, not CPU utilization or high-resolution frame measurements. Preserve raw
field names for evidence compatibility; .5 adds timing=lua_os_clock.
