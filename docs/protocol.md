# Protocol

Updated 2026-12-06. Two small protocols exist, both from experiment 014
([014](experiments/014-companion.md)). Neither is versioned yet; host and guests
must run the same companion build. The roadmap's snapshots, votes and lifecycle
are still future requirements.

## Companion host ↔ guest (TCP)

Direct TCP, no relay. The host listens on a chosen port and accepts up to three
guests (`HostLink.MaxGuests`). Every frame is one type byte, a little-endian
int32 payload length (at most 8 MiB), then the payload
(`companion/src/RockayCompanion.Core/Net/Frame.cs`).

| Type | Byte | Direction | Payload |
|---|---|---|---|
| Hello | 1 | guest → host | session code, UTF-8; must be the first frame |
| Welcome | 2 | host → guest | empty; the guest is accepted |
| Reject | 3 | host → guest | reason, UTF-8 (wrong code, session full); the host then closes |
| Career | 4 | host → guest | the host's `CareerSlot_SaveName.sav` bytes |

After Welcome the host sends the latest career at once, then again whenever the
career file's hash changes (1 s debounce).

## Companion ↔ RockayLiveSync (files)

Under `<WIN64>\Mods\RockayLiveSync\`, each written atomically:

- `edited.sav` (companion): the career the F12 full mirror installs.
- `companion\command.txt` (companion): `seq=<unix ms>` and `op=mirror`, one
  `key=value` per line.
- `companion\ack.txt` (mod): `seq=<seq>` and `ok=true|false`.

The mod polls `command.txt` every second, treats the seq present at boot as
done, and runs a new mirror once the campaign map has been up for 5 s. With the
game closed the companion skips the bridge and writes the career straight into
the save slot.

## Phase 0 probe log (history)

Phase 0 / POC 01 had no network protocol; the rest of this file describes the
read-only probe's local diagnostic log.

Current diagnostic log version: POC `0.0.1-poc01`, prefix `[RTPOC01]`.
`BOOT` identifies version/Lua; `READY` confirms registration; `QUEUED` confirms
request only; `BEGIN scan=N` starts capture; `NAME kind=... path=...` lists candidate
paths; `END` includes counters, CPU cost and `COMPLETE`, `PARTIAL` or `ERROR`.
COMPLETE means only that this loaded-object name traversal exhausted no configured
budget/quota and skipped no prefix window. It does not mean POC PASS, full reflection,
properties inspected, or absence of unloaded classes. `DISABLED` requires exit/review;
`BUSY` rejects duplicate queueing. `matched_callbacks` is not a unique inventory count
when output quotas are exceeded; only emitted paths are deduplicated.

Targeted metadata revision `0.0.1-poc01.1` retains the log prefix but uses META_QUEUED, META_BEGIN, META_TARGET, META_FIELD, META_MISSING, META_ERROR and META_END. META_END COMPLETE covers only the configured targets and base metadata, never full signatures or POC acceptance. PARTIAL means a missing target or budget/truncation; ERROR disables further requests. This remains local diagnostics, not a network protocol.

Revision 0.0.1-poc01.3 adds META_SKIP_FIELDS and `skipped` in META_END. Function wrapper fields are not inspected; skips force PARTIAL even when every lookup resolves and no errors occur.

Revision .4 emits INSTANCE_QUEUED/BEGIN, INSTANCE_CANDIDATE, INSTANCE_ABSENT, INSTANCE_MISSING_CLASS, INSTANCE_ERROR and INSTANCE_END. Summary includes queried/found/absent/missing/default hints, truncation, errors and CPU time. COMPLETE covers configured searches only. Default hints/missing classes/budget yield PARTIAL; error disables requests. These are local candidate names, never network IDs.

Revision .5 adds cycle/first_index/max_targets/timing to INSTANCE_BEGIN, INSTANCE_QUERY per completed target, and complete_cycle/next_index/reason to INSTANCE_END. Complete cycle is list traversal, not atomic state or POC acceptance. cpu_ms retains its historical label; timing=lua_os_clock qualifies its meaning on Windows.

Revision .6 adds INSTANCE_CYCLE_BEGIN and INSTANCE_CYCLE_END. Final summary aggregates windows/targets/queried/found/absent/missing/default hints/errors, work_ms and reported_elapsed_ms, with completion/error reason. Window PARTIAL records are normal during a cycle. Cycle COMPLETE is configured query coverage only, never POC acceptance or active campaign authority. One explicit request runs one cycle; repeated keys remain BUSY until final summary.

Log parsers must match the event immediately after `[RTPOC01]`. Bare INSTANCE_CYCLE_END substring matching also catches READY text that mentions the marker and would falsely count an extra event.
