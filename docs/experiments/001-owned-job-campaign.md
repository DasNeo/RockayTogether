# Test 001-O2 — Fresh disposable campaign job pointer

- Date / revision: planned 2026-11-26; unchanged installed 0.0.1-poc01.7.
- Status: **Configured guarded access passed**; [results](001-owned-job-campaign-results.md).
  Two captures: null/invalid then META_MoneyMaking, no errors/hitches. Exact
  mission identity and selection authority remain unverified.
- Environment: Steam 25106786; UE4SS-CB d935b5b; solo, normal campaign UI.
- Objective: observe candidate owned CurrentJob on city map and preparation;
  compare with the explicitly selected ordinary heist. Do not complete a mission.
- Authorization: maintainer confirms fresh disposable campaign creation is safe
  and that no existing save is valued. Preserve backups regardless. No automated
  restore or direct save modification is part of this test.
- Backup: with game closed, copied Saved Games/CrimeBoss to local-only
  `.local/backups/pre-owned-job-003-2026-11-26/CrimeBoss`; 109 files / 825,250 bytes /
  12 .sav files. Source before/after and destination hashes all match; local
  manifest.json retained. Restoration/Cloud behavior untested. Earlier backups
  remain separate; no assertion about the cause of file-count changes.

## Steps

1. Launch game normally and start a fresh disposable campaign through normal UI.
   Reach a stable city map. If a mandatory mission prevents reaching the map,
   report that limitation before playing it solely for this test.
2. Press CTRL+ALT+F8 once at city map; leave UI unchanged for 15 seconds. Label
   this capture `map`. Do not press extra keys if no manager/job is found.
3. Select an ordinary heist through normal UI. Note its displayed mission title.
   On a stable preparation/crew screen, press CTRL+ALT+F8 once and wait 15 seconds.
   Label this capture `prep`. Do not launch the heist. If selection requires direct
   launch with no preparation screen, skip this capture and report it.
4. Leave game open. Report `map done, prep done`, selected title, any skipped
   screen and any hitch/error/unexpected behavior. Agent collects local UE4SS.log
   before another launch. No manual dump export or log upload is needed.

## Expected output and stop conditions

Each request ends at OWNED_END. OWNED_FIELD validates CurrentJob/ObjectProperty.
If a manager exists and passes class/outer guards, OWNED_MANAGER logs its owning
context. OBSERVED includes OWNED_JOB and possibly OWNED_JOB_OUTER; NO_CURRENT_JOB
is a valid null/invalid result, not fabricated success. NO_MANAGER and PARTIAL
are useful limitations. Do not repeat requests simply to force a non-null result.
Neither pointer name nor owner type proves selected mission identity without
further verified descriptor inspection. This remains POC 01, not full POC 02.

Stop on OWNED_ERROR/DISABLED, no final OWNED_END after 15 seconds, freeze/crash,
hitch over one second or unexpected campaign/profile behavior. Do not force travel,
restore saves or retry keys after a stop. Report last successful state.

Normal campaign creation/selection may autosave. Probe performs only guarded
read access; no game UFunctions, setters, rewards or save handlers. Cleanup: exit
before changing/rolling back probe; no save restore required. Code rollback and
deactivation are in [001-O1](001-owned-job.md).

Actual result: second capture reads META_MoneyMaking through qualified manager/outer;
maintainer reports Polizei-Überfall / Geldmacher-Mission, no hitches, all normal.
See result report for limits. Next cancellation-only capture; no full mission or
new code required. POC 01 PARTIAL / feasibility HOLD.
