# Test 001-I1 — First instance-candidate menu capture

- Date / revision: 2026-11-26; 0.0.1-poc01.4; no Git metadata.
- Game/framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4;
  loader detects UE 4.27. Executable hash and four installed Lua hashes still match
  the prior baseline; no overnight build change observed.
- Environment: solo main menu. POC only; SDK exporter disabled.
- Preconditions: menu baseline, prior reflection evidence and local save backup.
  Backup copy was verified on 2026-11-25; restoration/Cloud handling remains untested.
- Steps: launch normally, reach menu, press CTRL+ALT+F8 once, remain at menu;
  maintainer reports completion. No separate hitch measurement supplied.
- Expected result: instance name/class candidates or explicit absences/errors,
  with soft budget and no retained UObject references or game field/function access.
- Actual result: **PARTIAL**; four exact class lookups/first-instance searches
  succeeded, then soft CPU budget stopped further queries. No missing classes,
  absent/invalid first results, default-name hints or errors among queried targets.
  `queried=4 found=4 absent=0 missing_classes=0 default_hints=0 truncated=true errors=0 cpu_ms=61.0`.
- Evidence: local `.local/evidence/001-instance-menu-2026-11-26-UE4SS.log`,
  24,803 bytes, SHA256
  `F54FB8AA5565214AB1144D7D74281C873845BCD739FF684E1DD6CFD1946B8A4E`.
  Raw log timestamp 13:36:26; timezone not established.
- Follow-up: compare normal native private-lobby state using unchanged probe;
  remain in lobby, without starting a mission. Report solo hosting/UI restrictions.

## Observed candidate classes

| Query | Returned instance class | Name context |
|---|---|---|
| IGS_GameInstanceFramework | BP_MultiplayerGameInstance_C | Engine/Transient.GameEngine |
| GameModeBase | BP_GameMode_MainMenu_C | MainMenu.PersistentLevel |
| GameStateBase | BP_GameState_MainMenu_C | MainMenu.PersistentLevel |
| PlayerController | BP_MenuController_C | MainMenu.PersistentLevel |

Exact returned class paths, minimal reflection evidence:

```text
/Game/00_Main/Core/BP_MultiplayerGameInstance.BP_MultiplayerGameInstance_C
/Game/00_Main/Core/GameModes/BP_GameMode_MainMenu.BP_GameMode_MainMenu_C
/Game/00_Main/Core/GameModes/BP_GameState_MainMenu.BP_GameState_MainMenu_C
/Game/00_Main/Core/UI/BP_MenuController.BP_MenuController_C
```

All returned class wrappers were BlueprintGeneratedClass and all name hints were
false. Full transient instance suffixes remain in local log; they are not stable IDs.
Names match the reported UI context, but authoritative world membership, local-player
ownership and lifetime are not independently established by FindFirstOf.

The game-instance candidate exists already in the main menu. This does not show
that a multiplayer session is active, nor that it can host a campaign. Class identity
alone is not a networking capability test.

Five configured queries did not run: job manager, crew manager, base mission,
save manager and progression manager. **No absence finding applies to these.**
The soft budget is checked before a class query and cannot preempt a native lookup;
61 ms total can exceed the 50 ms soft budget. No budget increase or code change
was made for this finding. Do not retry identical menu captures merely to collect
the same four candidates; private-lobby comparison can eliminate a different unknown.

## Next local capture — private lobby only

1. With this same game process, use normal game UI to create a private invite-only
   or friends-only lobby if it is available without a second human.
2. Stay in the lobby. Do not start a mission or join public matchmaking. If the UI
   requires a different step or cannot host solo, report the available choices;
   do not invent console commands or force a travel/session call.
3. Once UI is stable, focus game and press CTRL+ALT+F8 once. Wait ten seconds and
   report that the capture was in a private lobby, plus any hitch or error.
4. Agent compares object names/classes and counters to menu baseline. Missing END,
   DISABLED/error, crash or hitch over one second is a stop condition; no repeated keys.

Ordinary UI navigation may autosave settings/profile state; this is not a save
integrity test. No campaign data extraction, descriptor injection, travel mutation
or result processing is authorized by these diagnostic observations. Raw logs
stay local. Overall POC 01 remains PARTIAL; production gate remains HOLD.
