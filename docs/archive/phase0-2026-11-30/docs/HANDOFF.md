# Rockay Together handoff

Updated 2026-11-30. **PoC01 and PoC02 passed on Steam build 25106786.**
The current goal is to apply the first mission’s result and get both players
into the next campaign-selected job.
[Feasibility](feasibility.md)

## Resume

1. Read [AGENTS.md](../AGENTS.md), [the roadmap](../ROCKAY_TOGETHER_PLAN.md)
   and [POC_PLAN.md](../POC_PLAN.md). POC_PLAN controls Phase 0 sequencing.
2. Qualify one host result in a solo Invite Only win. Sample
   `UIGS_MetaTransferHandler` at debrief and after returning to Missions.
   The campaign processor reads the pending job and transfer state and can
   save. Verify payload lifetime and campaign correlation before a write.
   [Cooked result evidence](experiments/003-campaign-quickplay-round-trip.md#offline-result-transport-check--2026-11-30)
3. The maintainer reports the same campaign Gas Station job remains available.
   The latest local log is the .3.4 two-player control. Capture the missing
   campaign selection, private play and Continue evidence during the next
   planned guest session. [003-B3 procedure and status](experiments/003-campaign-quickplay-round-trip.md)

The result-capture draft is preserved locally in
`.local/change-review/result-capture-draft-2026-11-30/`. It needs review
and testing before integration. The workspace and game use the .3.5 baseline.
A prior campaign test encountered hook removal errors. Keep hooks disabled
while cleanup is unresolved. [Blockers](blockers.md)

Ace's ID 2 matched across slots and the saved roster. The attempt counter
distinguished two runs in the tested profile. Campaign resume and crew
assignment still need validation. [PoC02 acceptance](experiments/POC-02.md#acceptance)

## Current setup

- Steam 25106786, UE4SS-CB 3.0.1 Patch 4 (d935b5b), Lua 5.4. The installed
  read-only probe is `0.0.3-poc03.5`. [Compatibility](compatibility.md)
- `<WIN64>` is `CrimeBoss\Binaries\Win64` inside the Steam game folder.
- Source lives in [POC scripts](../poc/01_runtime_access/RockayTogetherPOC01/Scripts/).
  Installed scripts are under `<WIN64>\Mods\RockayTogetherPOC01\Scripts`.
  Check the 16 installed hashes against `.local/deployments/poc03-launch-context-installed.json`.
- Preserve `<WIN64>\UE4SS.log` before relaunch. The save root is
  `%USERPROFILE%\Saved Games\CrimeBoss`. The verified pre-003-B3 save backup
  is `.local/backups/pre-poc03-launch-context-2026-11-30/`.
  Keep raw logs, saves and SDK dumps local. [Installation and rollback](installation.md)

## Checks and testing

The maintainer runs game tests. Batch compatible solo checks and reserve
multiplayer sessions for tests that need a second human. Keep probes
read-only and verify wrapper, owner, thread and lifetime contracts before
adding calls or hooks. [Discovery](discovery.md)

```powershell
$runtime = Get-Content .local/handoff-runtime.json -Raw | ConvertFrom-Json
& $runtime.python -B tools/test_poc01.py
& $runtime.python -B -m unittest discover -s tests -p test_poc02_snapshots.py
```

Source baseline is 412 Lua mocks and eight Python tests. Export and evidence
commands are in [development](development.md). This workspace has no Git
metadata.
