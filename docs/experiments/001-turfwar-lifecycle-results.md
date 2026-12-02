# Test 001-T1 — Solo turf-war runtime lifecycle

- Date / revision: 2026-11-26; 0.0.1-poc01.6; no source revision during test.
- Game / framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment: one human, existing disposable campaign, POC-only activation.
- Prerequisites: maintainer-confirmed vanilla heist/save-reload baseline; local
  pre-campaign-002 backup has 101 hash-matched files including 13 .sav files.
  Restoration and Steam Cloud handling remain untested.
- Steps: follow the one-press procedure in
  [001-M1](001-campaign-mission-lifecycle.md), using a turf war instead of an
  ordinary heist. Capture stable preparation, safe gameplay, results and city-map
  return, once per state; wait 15 seconds after each key press.
- Expected result: four complete bounded query cycles, explicit candidate/absence
  results and no diagnostic errors. Do not invoke game functions or change saves.
- Actual result: **Pass for these four turf-war diagnostic captures only**.
  Maintainer confirms the state order above, a win, no hitches and no unexpected
  campaign changes. Ordinary-heist diagnostic coverage remains NOT_RUN.
- Evidence: local-only `.local/evidence/001-turfwar-lifecycle-2026-11-26-UE4SS.log`,
  49,249 bytes; SHA256
  `ECDCA68C1335FDAFC6CAF227AA37E262D9099D95FE4AD4FC706A1278B35B64DF`.
  The log also contains the preceding menu cycle 1. Raw timestamps below have no
  established timezone. No proprietary headers, raw logs or saves are tracked.

| Maintainer-labelled state | Cycle / raw time | Windows | Queried / found / absent | Errors | Work / elapsed ms |
|---|---|---|---|---|---|
| Preparation | 2 / 14:20:03–05 | 3 | 9 / 9 / 0 | 0 | 137 / 2149 |
| Gameplay | 3 / 14:20:41–44 | 4 | 9 / 6 / 3 | 0 | 243 / 3256 |
| Results | 4 / 14:22:37–39 | 3 | 9 / 9 / 0 | 0 | 160 / 2170 |
| City-map return | 5 / 14:22:58–14:23:00 | 3 | 9 / 9 / 0 | 0 | 154 / 2173 |

All cycles report COMPLETE, zero missing classes and zero default-object hints.
Each queries indices 1–9 exactly once. COMPLETE means configured query coverage,
not successful campaign integration. Timings are Lua os.clock durations; they are
not CPU utilization or measured frame hitches. Four gameplay windows reflect the
existing soft budget; no extra key press was needed.

## Observations and limits

Preparation uses MetaMenu with BP_MetaGameMode_C, BP_GameState_MetaMenu_C and
BP_MenuController_C. Gameplay uses HubGenerator_Root with BP_GameMode_C,
BP_GameState_C and BP_PlayerController_C. Results and return use MetaMenu again,
with different object-name suffixes. These names demonstrate changed candidate
contexts; they do not establish destruction, survival or authoritative ownership.

During gameplay, the first-candidate queries for IGS_JobManagerBaseComponent,
IGS_CrewManagerBaseComponent and META_BaseMission return no valid candidate.
All three resolve again at results/return. This does not prove every object of
those types is absent, nor that campaign state was lost during the mission.

The first crew candidate changes from BP_Quick_CrewManagerComponent_C under
MetaMenu game state in preparation to BP_CrewManagerComponent_C under MetaGameMode
after return. The first mission changes from META_StoryMission to META_TurfWar;
both are under the game instance's META_MissionsDatabase. Global first-instance
selection cannot identify the selected campaign job or its assigned crew.
Game-instance/save/progression names repeat, without proving object identity.

No field values, mission handlers, result handlers or save handlers were called.
Normal gameplay may autosave. The reported win and normal campaign behavior are
maintainer observations, not verified economic reconciliation or a reload test.
This test proves no multiplayer support, mission bridge or result integration.

## Follow-up

Keep POC 01 PARTIAL and feasibility HOLD. Next collect the ordinary-heist lifecycle
using the unchanged installed probe and the same one-press procedure. Report
outcome, skipped states, hitches and unexpected progression; preserve the log
before another launch. Stop on errors, a missing final summary, a freeze, a hitch
over one second or unexplained campaign changes. No save restoration or forced
transition is part of this experiment.

For later ownership inspection, the local SDK declares
`UMETA_JobManagerComponent::CurrentJob` as `UMETA_BaseMission*`, and
`UBP_JobManagerComponent_C` derives from that class. This is an **Observed
declaration lead**, not a tested property read. Verify reflected property type,
current owner, wrapper access and lifetime before reading it. Do not invoke
getters based on their names: declared GetAllJobParametersFromStorage includes
`bFlushAfterGet`. No invocation or field-read implementation is authorized by
the existence of a declaration alone.
