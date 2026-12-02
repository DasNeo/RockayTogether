# Test 001-S1 results — Flag changes after cancellation; pointer remains

- Date / revision: 2026-11-26; unchanged 0.0.1-poc01.8.
- Game / framework: Steam 25106786; UE4SS-CB 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment: solo disposable campaign, normal UI, POC only.
- Prerequisites: prior CurrentJob ownership/read observations and protected local
  save backups; all saves explicitly disposable. No restore or mission launch.
- Steps: [001-S1](001-selection-flag.md). Maintainer first confirms preparation
  capture, no problems; subsequently reports cancellation and return to map.
  Agent preserves first capture, then the extended log containing both.
- Expected result: guarded BoolProperty read in both states without assuming the
  value or whether cancellation clears CurrentJob.
- Actual result: **Pass for the two configured guarded flag reads**.
  Preparation: true / 41 ms. Cancelled map: false / 30 ms. Same CurrentJob,
  manager and outer full-name strings in both. No diagnostic errors or DISABLED
  events. Preparation has explicit no-problem confirmation; no separate hitch
  statement accompanies the second completion report. No new issue was reported.
- Evidence: local-only logs listed below. Raw timestamps have no established
  timezone. No raw headers, logs or saves added to tracked documentation.
- Follow-up: offline verification of mission-ID extraction via declared nested
  struct/class property, before implementing another read-only probe. No further
  repetition of this comparison or completed heist requested now.

| Confirmed state | Scan / raw timestamp | bIsSelected | CurrentJob | Reported ms |
|---|---|---|---|---|
| Preparation | 1 / 15:07:41 | true | META_MoneyMaking | 41 |
| Cancelled city map | 2 / 15:08:49 | false | Same full-name string | 30 |

The reflected field is `/Script/Common_Data.META_BaseMission.bIsSelected`,
BoolProperty. CurrentJob remains ObjectProperty on META_JobManagerComponent.
The probe's type/outer guards pass in both captures. The owned job is a
META_MoneyMaking under META_MissionsDatabase; no game UFunction is invoked.
This is a fresh .8 process, distinct from earlier .7 captures. Prior displayed
title/subtitle were Polizei-Überfall / Geldmacher-Mission; the .8 title was not
separately supplied, so exact same selected mission identity is not established.

## Evidence inventory

- Preparation-only `.local/evidence/001-selection-flag-2026-11-26-UE4SS.log`,
  24,582 bytes, SHA256
  `CFDF6525299709965E59C3413A0252BF8D45F6AB2E36BE5FC46CFA14D3BCCCB1`.
- Extended `.local/evidence/001-selection-flag-cancel-2026-11-26-UE4SS.log`,
  26,059 bytes, SHA256
  `918CF9BA549AD20EE61136C28322A8FA7B11E1CEC70695C5F0DF983A8C24AAE5`.

Extended log preserves the first log as its byte prefix. One BEGIN/END per scan,
two selection records (true then false), both final statuses OBSERVED. Both job
records are textually identical. Equality of names is not native pointer identity,
and Lua os.clock duration is not a measured frame hitch.

## Conclusion and limitations

Observed in this sequence: backing out retains the manager's job reference while
the job's selection flag becomes false. Pointer presence alone cannot identify
current preparation. Reading the flag provides additional state evidence, without
proving complete game semantics, active-world authority or permission to launch.
Do not generalize to all job subclasses, travel, other cancellation paths or builds.
Any later launch experiment must validate context/identity in addition to state.

Next ID lead: local SDK declares
UMETA_MoneyMaking::m_MoneyMakingMissionSave (FMETA_MoneyMakingMissionSave), whose
base FMETA_BaseMissionSave declares MissionID (TSubclassOf<UMETA_MissionID>).
Verify struct lookup/access, property types and wrapper lifetime before reading;
do not copy native offsets or call GetId merely because it exists in a dump.
This value has not been read. POC 02 remains NOT_RUN. Overall POC 01 PARTIAL /
feasibility HOLD; multiplayer launch/results/persistence and production unapproved.
