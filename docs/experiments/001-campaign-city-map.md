# Test 001-C — Existing disposable campaign city-map candidates

- Date / revision: planned 2026-11-26; unchanged POC 0.0.1-poc01.5.
- Status: **PASS for configured .5 candidate cycle**; [city-map results](001-campaign-city-map-results.md). Steps below preserve the original manual reproduction. Future captures use the single-trigger .6 procedure in 001-one-press-cycle.md.
- Hypothesis: campaign city-map state exposes distinguishable world/controller and
  job/crew candidates; global first-mission results must be evaluated for actual context.
- Acceptance: complete configured target cycle or precise missing/absent/error findings,
  correct state labels, no diagnostic-attributable failure. This is not POC 02 state
  extraction or proof of campaign authority/hosting.
- Prerequisites: game closed before fresh launch; .5 only; existing campaign is
  maintainer-confirmed disposable. Refreshed 101-file save backup verified by hashes,
  restore/Cloud behavior still untested. No slot creation/overwrite or save restoration.

## Exact local steps

1. Launch through Steam. Use normal game UI to continue the **existing disposable
   campaign**. Do not start a new campaign or overwrite/abandon a valued slot.
2. Reach its stable city-map screen. Do not select/launch a mission, advance day,
   change roster or spend resources during this capture. Record which UI screen is
   actually available; if it loads directly into a mission or tutorial, report that
   state instead of forcing a transition or issuing commands.
3. While city map stays unchanged, press CTRL+ALT+F8 once, wait ten seconds, repeat
   four more times (five presses total). Fresh process resets scan/cycle/cursor to one.
4. Stay on city map and report completion, actual screen and any hitch/errors.
   Agent reads local log, checks complete_cycle and compares to lobby. Five presses
   may not finish a cycle if individual lookups are slower; do not invent absence.
5. Stop on errors/DISABLED, missing END, crash/freeze or hitch above one second.
   No extra presses or campaign changes after a stop condition.

Normal game loading/UI may autosave. Expected vanilla changes are not proof of probe
mutation; preserve differences for review. The probe reads only candidate names and
classes, never property values or game UFunctions. All wrappers remain callback-local.
If UI/world changes during a batch, report it; pages cannot be treated as one snapshot.

## Expected evidence and interpretation

- BOOT .5 mode=instances and INSTANCE_* records with indices/cycle/timing/errors.
- Compare game-mode/state/controller paths to menu and MultiplayerMenu baselines.
- Record job/crew manager candidate class and world/outer context; they may be
  different from quickplay managers, absent, or still a globally first stale candidate.
- Base-mission class/outer must not be assumed selected or campaign-owned.
  In lobby it was META_StoryMission under QuickMissionsDatabase. An identical result
  in campaign would motivate a narrower ownership-based query, not blind GetFullInfo calls.
- Names can repeat across processes; never use them as persistent IDs or survival proof.

Cleanup: remain at safe city-map UI until evidence reviewed, then exit normally when
requested. No experimental restore/result/save commits. Raw logs/backups stay local;
only sanitized minimal candidate evidence belongs in tracked documentation.
