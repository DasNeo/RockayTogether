# Test 001-L5 results — StartMission window captured

- Date / revision: collected 2026-11-27, 0.0.1-poc01.17, no Git metadata.
- Actual result: **Pass for launch-slot admission, window execution and removal requests. FPS class unresolved.**
- Game and framework: Steam 25106786, UE4SS-CB Patch 4 d935b5b, UE4.27, Lua 5.4.
- Environment: one maintainer-run ordinary private multiplayer mission. The
  maintainer reported “armed”, “loaded” and “done”. Hitch and save comparisons
  were not supplied. No game process remained at collection.
- Setup and backup: [001-L5 instructions](001-priority-capture.md).
- Evidence: `.local/evidence/001-priority-capture-2026-11-27-UE4SS.log`, 36,607 bytes,
  SHA256 `1FC9669B7D1BA2648F477E9E40D3CC87FACB4BC9BA62BACFC994F56147E48A22`.
  Live log and preserved copy hashes agree before and after copying. Raw times
  below use the log's clock. The prior .16 baseline remains separately preserved.

## Capture and cleanup

.17 booted at raw 23:23:01. Five metadata checks and script registrations passed.
`SCRIPT_OBSERVER_ARMED targets=5` reported 21 ms. At raw 23:24:04,
`LogStartQuickplayMission` filled the preparation window. `LogStartFPSMission`
then logged `EVENT_CAPTURE_RESERVED`. Quickplay `StartMission` queued its own
window, which logged the exact StartMission source and `kind=launch` for window 2.

| Window / trigger | Quickplay | GameInstance | Window | Outcome |
|---|---:|---:|---:|---|
| 1 / LogStartQuickplayMission | 32 ms | 7 ms | 40 ms | PARTIAL. FPS field null/invalid, context NO_ID. |
| 2 / StartMission | 10 ms | 4 ms | 15 ms | PARTIAL. FPS field null/invalid, context NO_ID. |

Both windows qualified the quickplay manager under the multiplayer-menu
GameState and the GameInstance under the GameEngine. Both read the same
WinterOps-Vista lobby definition ID and distinct current/last mission objects
of type `META_StoryMission` under `QuickMissionsDatabase`. The lobby definition
ID supplies no FPS class or campaign mapping. `OBSERVED` for the quickplay
stage means the configured reads ran. Reported delay rounded to 0.0 ms in both
windows. The log establishes delivery and queued sampling order without resolving
engine call nesting, the exact sampling point inside launch, or the OS thread.

At raw 23:24:44, cancellation invalidated queued work and the framework logged
removal IDs 5 through 1. Three quickplay counts were one each. `HostFromLobby`
and `ServerTravelToMap` counts were zero. `DETACH_REQUESTED` reported zero
errors and `confirmed=false`. The final log has zero diagnostic errors,
late rows, truncation markers or framework Error/Fatal entries. Launch-first
and promotion remain mock-only. The run did not compare save state or exercise
the disabled-mod regression.

## Follow-up

The sampled launch boundary adds a concrete negative timing result for both
field paths. Leave those readers in place without replaying this mission for
the same reads. The [mission table review](001-mission-table-source-review.md)
records a separate data source and its current access dependency. POC 01 remains
PARTIAL and overall feasibility remains HOLD.
