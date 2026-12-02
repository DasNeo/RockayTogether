# Test 001-M1 results — Ordinary heist loss and campaign end

- Date / revision: 2026-11-26; 0.0.1-poc01.6; no code/configuration change.
- Game / framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment / player count: existing disposable campaign, solo, POC only.
- Prerequisites: maintainer-confirmed vanilla heist/save-reload baseline and local
  pre-campaign-002 backup (101 hash-matched files, 13 .sav). Restoration/Cloud
  behavior remains untested. The campaign used for this test is now finished.
- Steps: follow [001-M1](001-campaign-mission-lifecycle.md), capture preparation,
  safe gameplay and results/campaign-end screen with one key per state; do not
  manufacture map return after campaign end.
- Expected result: bounded query cycles, explicit errors/absence and observation
  of the actual terminal path. A heist win is not required for runtime inspection.
- Actual result: **Pass for three name-query captures; terminal path observed**.
  Maintainer confirms order, heist loss, Baker death and campaign finished; no
  map return, no other problems or hitches. Campaign-end status is reported by
  the maintainer, not extracted from a reflected status field.
- Evidence: local-only `.local/evidence/001-heist-loss-2026-11-26-UE4SS.log`,
  65,642 bytes, SHA256
  `95D69A2501F51999504F993B3AE6C70164C28C360872107F95E7F70E2AEB8060`.
  Cycles 1–5 are earlier menu/turf-war observations; this test is cycles 6–8.
  Raw timestamps below have no established timezone.

| Confirmed state | Cycle / raw timestamp | Windows | Queried / found / absent | Errors | Work / elapsed ms |
|---|---|---|---|---|---|
| Preparation | 6 / 14:33:52–56 | 4 | 9 / 9 / 0 | 0 | 301 / 3313 |
| Gameplay | 7 / 14:34:30–33 | 4 | 9 / 6 / 3 | 0 | 260 / 3269 |
| Results / campaign end | 8 / 14:36:47–49 | 3 | 9 / 9 / 0 | 0 | 173 / 2180 |
| City-map return | Not applicable: campaign ended | — | — | — | — |

Each cycle queries indices 1–9 exactly once and reports COMPLETE, zero missing
classes and zero default hints. COMPLETE is query coverage only. Lua os.clock
durations are not frame-time measurements or CPU utilization. No UObject reference
is retained between windows, and no game handler or property value is accessed.

## Observations

Preparation has MetaMenu game-mode/state context and a campaign-class crew
component under BP_MetaGameMode_C. The globally first META_BaseMission candidate
is **META_TurfWar under META_MissionsDatabase**, although the maintainer selected
an ordinary heist. This directly demonstrates that this query cannot be used to
identify the selected mission. Do not infer heist metadata from this candidate.

Gameplay has HubGenerator_Root, BP_GameMode_C, BP_GameState_C and
BP_PlayerController_C, as in the preceding turf war. First queries for job manager,
crew manager and base mission return no valid candidate. This does not establish
that all campaign objects disappear or that state is lost.

The terminal capture again has MetaMenu/BP_MetaGameMode_C and
BP_GameState_MetaMenu_C, with a Quick-class crew component under game state and
META_StoryMission under META_MissionsDatabase. The controller query returns
BP_PlayerController_C with a MetaMenu owning path, whereas preparation returned
BP_MenuController_C. This global candidate alone cannot establish active local
controller, possession, stale-object status or survival through travel. Game-instance,
save-manager and progression-manager name strings repeat without proving identity.

The MetaMenu context at campaign end does not mean a usable campaign city map
returned. Terminal state must be distinguished through verified state evidence,
not map/class names alone. Baker's death and campaign end must not be silently
treated as a recoverable mission loss by a future bridge. No death interception,
forced return or automatic backup restore was attempted.

## Limits and next step

POC 01 remains PARTIAL; overall feasibility HOLD. Ordinary-heist gameplay and its
terminal results path now have runtime query coverage. A nonterminal ordinary-heist
return, explicit disabled-mod regression and multiplayer mission inspection remain
unverified. No two-human bridge, reward reconciliation or persistence test passed.

Next perform offline source/SDK review for current job-manager ownership and the
declared UMETA_JobManagerComponent::CurrentJob object property. Verify reflection,
wrapper access and lifetime before implementing a minimal read-only value probe.
Do not repeat broad name captures merely to fill a return row. No new campaign,
save restoration or repeat heist is requested now. Before a future campaign probe,
identify fresh disposable data and take a new closed-game backup; the previous
campaign is finished. Restoration requires a separate explicit, controlled test.
