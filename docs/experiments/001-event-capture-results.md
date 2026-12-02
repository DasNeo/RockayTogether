# Test 001-L4 results — Early snapshots complete; StartMission slot missed

- Date / revision: captured 2026-11-27; 0.0.1-poc01.16; no Git metadata.
- Actual result: **Pass for deferred reads/removal requests; descriptor incomplete.**
- Environment: Steam 25106786 candidate; UE4SS-CB d935b5b / engine 4.27; Lua 5.4.
- Maintainer reported "loaded" and then completion after detach/normal-exit
  instructions. No explicit hitch/save comparison supplied for this run.
- Setup / backups: [001-L4](001-event-capture.md). No agent game launch/restore.
- Evidence: `.local/evidence/001-event-capture-2026-11-27-UE4SS.log`, 36,516 bytes,
  SHA256 `396C4FE2FFA55326161404AF094E10F599853AA5B21E99CD58698F5FAF496974`.
  Stable double-read and saved-copy hash verified. Fourteen deployed hashes match
  at collection. Raw log date/time is retained without assigning a timezone.

## Observed windows and results

All five guards/script registrations pass; ARMED reports 21 ms. Three quickplay
helpers deliver once, as before. GameInstance helpers stay zero. At raw 23:08:54,
LogStartQuickplayMission queues/runs window 1, then LogStartFPSMission queues/runs
window 2. Both readers run in each window. Queue delay rounds to 0.0 ms; it is not
proof of inline execution or zero real delay. No inline-adapter rejection occurs.

| Window / trigger | Quickplay ms | Context ms | Window ms | Result |
|---|---:|---:|---:|---|
| 1 / LogStartQuickplayMission | 31 | 7 | 38 | PARTIAL; FPS field null, GameInstance NO_ID |
| 2 / LogStartFPSMission | 18 | 4 | 22 | PARTIAL; same absence |

The qualified manager remains under MultiplayerMenu/BP_GameState_QuickplayMenu_C.
CurrentMission and LastPlayedMission are distinct META_StoryMission objects under
QuickMissionsDatabase. FPSMission ID is null/invalid in both samples. Mapped lobby
MissionID is a PaybackDefinitions.META_MissionID subclass with definition path:

```text
/Game/00_Main/Maps/MapDatabase/Quickplay/MissionIDs/Contracts/BP_Quick_ops_WinterOps-Vista_MissionID.BP_Quick_ops_WinterOps-Vista_MissionID_C
```

This differs from earlier Boat samples; it is a definition ID, not an FPS class,
campaign execution ID or verified localized title mapping. The guarded GameEngine
GameInstance root/mapped struct returns NO_ID twice. No FPS class/ancestry obtained.

## Priority gap and detach

The subsequent StartMission delivery hits EVENT_CAPTURE_LIMIT because both
windows were consumed by preparatory log helpers. Its post-event queued state
was **NOT_EXERCISED**. The cap behaved as implemented; allocating both slots to
earlier events missed the most useful observed boundary. It is incorrect to
describe this as sampling state after StartMission or as exhausting that route.

At raw 23:10:07, cancellation invalidates pending work, framework removal IDs
5..1 are processed, and summaries match the three delivered calls. DETACH_REQUESTED
reports errors=0, confirmed=false, restart_required=false. No observer/native
Error/Fatal entries or late callbacks appear. Cancellation after completed reads
does not prove cancellation during real native work; removal remains a request,
not proof that a future invocation could never reach a callback.

## Next correction

Keep the two-window/soft 50 ms bounds and existing readers. Reserve at most one
window for preparation and one for StartMission. Further early log helpers must
not spend the launch slot. If StartMission arrives before a queued preparation
window begins, promote that window to launch; if it arrives during a running
preparation window, queue a distinct launch window. Late preparatory events after
the launch slot is consumed must not schedule more reads. Preserve cancellation,
no borrowed data, stale callback guards and all failure paths.

309 mocks remain the .16 baseline. No descriptor mapping, native launch invocation,
campaign authority/persistence or co-op gate passed. POC 01 PARTIAL / overall HOLD.
