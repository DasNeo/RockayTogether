# Protocol status

Phase 0 / POC 01 implements **no network protocol**, RPC, endpoint or authoritative
campaign state machine. No protocol version or message schema has been selected.
The roadmap's snapshots, votes and lifecycle are future requirements, not runtime APIs.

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
