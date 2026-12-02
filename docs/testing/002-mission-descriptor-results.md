# Test 002-I results — Selected Strip Mall mission descriptor

- Date / revision: 2026-11-27, `0.0.2-poc02.13`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for the selected descriptor and cancellation control.**
- Evidence: `.local/evidence/002-mission-descriptor-2026-11-27-UE4SS.log`,
  48,576 bytes, SHA256 `6A4EBEC50AD0EA8BB2666026D79C65E93FDE7CE4E528213133BC1BFCAB8F92D0`.
- Prerequisites, steps and backup: [002-I procedure](002-mission-descriptor.md).

Preparation emitted one complete schema 1 JSON row. The definition ended in
`BP_mm_ROB_Multistore_DowntownCenter_MissionID_C`, matching the existing
[Strip Mall definition and cooked row](002-crew-counts-results.md).
The selection flag was true in the descriptor callback.

| Field | Observed value |
|---|---:|
| Scenario difficulty | 1 |
| User difficulty | 0 |
| Gangster tier | 128 |
| SWAT tier | 128 |
| Wanted stars | 0 |
| Intel multiplier | 1 |
| Selected loot tag | `null` |

The city map retained the same current job definition, with a false selection
flag. It emitted `MISSION_DESCRIPTOR_SKIPPED reason=job_not_selected` and no
descriptor row. Both batches returned day 1, balance 135000, crew length 5 and
on-job length 0. Preparation slots read `224, 3, 255, 255`. The map reset
all slots to `255`. Both character-data pointers were absent for both filled
slots, confirming the earlier negative result.

One boot and all twelve stages completed, with no diagnostic error or
busy request. The batches took 5,162 and 5,187 ms. Descriptor stages took
32 and 33 ms. No new UI difficulty or loot value was supplied. All 13 save
paths remained present. Six hashes changed across the current and previous
account, career and quickplay files, the same families and count observed
in the [disabled control](../experiments/001-disabled-save-control-results.md).

The result verifies this selection-gated read for the tested definition.
Enum meanings, mission location and launch compatibility remain open.
[002-J](002-paperdoll-crew.md) checks a different path for crew identity.
