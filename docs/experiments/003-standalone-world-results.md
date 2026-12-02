# Test 003-A4 results — Standalone world query

- Collected 2026-11-28, `0.0.3-poc03.3`. No Git metadata.
- Steam 25106786, UE4SS-CB Patch 4 d935b5b, Lua 5.4.
- Environment: one local player, main menu and a private quickplay Robbery
  in the same process. No campaign was started.
- Result: **Pass for the two runtime controls.** The qualified read
  returned both boolean values in the intended UI states.
- Procedure: [003-A4](POC-03.md#003-a4--standalone-world-check).
- Evidence: `.local/evidence/003-standalone-world-2026-11-28-UE4SS.log`,
  25,152 bytes, SHA256
  `AE6C29CA62D558083C4EB4C8539C1AA3B7FB3651C9A18085C2F70C78009755CC`.
  Two shared reads and the preserved copy matched.

| State | Qualified world | Driver | `IsStandalone` | Reported time |
|---|---|---|---|---|
| Main menu | `MainMenu` | Null or invalid | `true` | 13 ms |
| Private quickplay Robbery | `HubGenerator_Root` | `NetDriverEOS` | `false` | 7 ms |

Both batches completed with zero diagnostic or framework error markers
and zero script hook registrations. Quickplay also reproduced the
world-qualified EOS driver and null or invalid server connection from
[003-A3](003-active-world-network-results.md).

The query distinguishes standalone from networked play. It leaves the
specific server or client role and remote joinability open. The A3 campaign
sample measured driver presence. The ended career prevented a direct
campaign query in A4. A fresh disposable career is required for that
sample. [UE4.27 network modes](https://dev.epicgames.com/documentation/en-us/unreal-engine/networking-overview?application_version=4.27)

The pre- and post-run save trees each contained the same twelve `.sav` paths.
Four hashes changed in current and previous account and quickplay files.
The archived career file matched its backup. These are path and byte
observations.
