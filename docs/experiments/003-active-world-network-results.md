# Test 003-A3 results — Active world and network driver

- Collected 2026-11-28, `0.0.3-poc03.2`. No Git metadata.
- Steam build 25106786, UE4SS-CB Patch 4 d935b5b, Lua 5.4.
- Environment: one player, backed-up disposable campaign and private
  quickplay, three captures in one game process.
- Result: **Pass for the world and driver comparison.** The maintainer
  confirmed the campaign ended after the campaign sample.
- Reproduction: [003-A3](POC-03.md#003-a3--active-world-network-evidence).
- Evidence: `.local/evidence/003-active-world-network-2026-11-28-UE4SS.log`,
  25,790 bytes, SHA256
  `92D280B1D072E414E2018857618485E56C58BEE4A65CE80AD42440C6FFAC2CBD`.
  Two shared reads and the preserved copy matched.

| Maintainer-reported state | Qualified world | Driver | Server connection | Reported time |
|---|---|---|---|---|
| Main menu | `MainMenu` | Null or invalid | Unread | 7 ms |
| Campaign Robbery gameplay | `HubGenerator_Root` | Null or invalid | Unread | 6 ms |
| Private quickplay Robbery gameplay | `HubGenerator_Root` | `/Script/OnlineSubsystemEOS.NetDriverEOS` | Null or invalid | 8 ms |

All three batches completed with zero diagnostic or framework error
markers and zero hook registrations. The quickplay driver passed its base
class and world backlink guards. The world path appeared in both gameplay
samples. The comparison establishes a difference in normal launch behavior.
The exact mission definitions and network mode remain open for these samples.
Session settings, joinability and support for direct campaign hosting
require separate evidence.

## Save lifecycle

The pre-run backup had 13 `.sav` paths. The post-run backup had 12.
`CareerSlot_SaveName.sav` was absent after the run, while the `_old` file
remained and changed. Five files changed by hash across the account,
quickplay and previous career families. The bounded local [002-S reader](../testing/002-saved-campaign-results.md)
found a filled Day 1 career with `careerEnd.bIsPending=false` before the
run and a filled Day 1 `_old` archive with `careerEnd.bIsPending=true` after
the run. The account attempt counter stayed at 7. The maintainer confirmed
that Robbery ended Baker’s Battle and that leaving a campaign heist requires
finishing it or dying. The missing current career file and pending-end archive
are consistent with that confirmed terminal outcome. The exact terminal
mission outcome was not supplied.

The pre-run and post-run copies remain under `.local/backups/`. No save
restoration was performed. [003-A4](POC-03.md#003-a4--standalone-world-check)
starts at the main menu and does not require a fresh campaign.
