# Rockay Together — Campaign Co-op Mod

**Status** — The MVP in [POC_PLAN.md](POC_PLAN.md) passed on 2026-11-30
([DECISION](docs/DECISION.md)); this roadmap now applies. Current work and its
order are tracked in [roadmap issue #14](https://github.com/DasNeo/RockayTogether/issues/14)
and [docs/HANDOFF.md](docs/HANDOFF.md). The previous version is
[archived](docs/archive/phase0-2026-11-30/ROCKAY_TOGETHER_PLAN.md).
**Target:** Crime Boss: Rockay City, Steam, Windows PC.

## 1. Project brief

Enable a player to host a persistent Baker's Battle roguelite campaign with up to three friends. Reuse native multiplayer gameplay and hosting wherever possible, while retaining original campaign progression. Clients should see the city map and vote on missions; the host retains authoritative control of the campaign.

### Confirmed requirements

- Developer is experienced; prefers implementation code to be written by the coding agent and tested locally.
- Steam edition on Windows.
- Public release intended; maintainable, versioned source and reproducible packaging.
- Two to four players; a second tester is available occasionally.
- Friends can view the city map and vote on missions.

### Proposed defaults (not yet explicitly approved)

- Host owns the campaign save and controls finances, crew, territory and day advancement.
- Host breaks voting ties and may override votes; one vote per connected player.
- Private friend/invite-only sessions; all participants install matching mod versions.
- Empty slots use AI; preserve original injuries, permadeath and campaign-ending rules.
- No dedicated server, host migration, public matchmaking or cross-platform support in the MVP.
- Support new and existing campaigns eventually; use disposable saves during development.
- Working title: Rockay Together. Proposed license: MIT for original code, subject to dependency and game terms review.

## 2. Production architecture

```mermaid
flowchart TD
    H[Host: original campaign UI] --> C[Campaign core / authoritative state machine]
    U[Clients: read-only city map and voting] <--> P[Campaign protocol]
    P <--> C
    C <--> A[Campaign adapter]
    C <--> M[Multiplayer adapter]
    A <--> G[Original campaign manager / saves]
    M <--> N[Native multiplayer lobby / mission]
    N <--> R[Mission result adapter]
    R --> C
    C <--> S[Journal / backups]
```

Prefer native listen-server sessions and replication if verified accessible. Keep the campaign on the host and use an adapter to launch an equivalent multiplayer mission from a campaign mission descriptor. Reuse original campaign result handlers rather than duplicating economic and progression rules. If world travel destroys campaign objects, investigate restoring the authoritative campaign from a checkpoint. Never retain raw Unreal object references across travel without validating lifetime.

A separate authenticated control channel is a fallback for map snapshots and voting only if native networking cannot carry custom messages. Do not implement it until discovery establishes the need. It must not expose public unauthenticated ports or transmit save files or secrets.

### Modules

| Module | Responsibility |
|---|---|
| Campaign adapter | Read campaign state, mission descriptors, roster and original progression APIs |
| Session adapter | Native lobby creation, invitations, joining, travel and reconnect |
| Mission bridge | Map campaign descriptor to native multiplayer mission and preserve correlation ID |
| Crew adapter | Map player identity to campaign crew and equipment; AI slots |
| Result processor | Validate authoritative results; apply once through original handlers |
| Save manager | Checkpoints, journal, recovery, compatibility and backups |
| Campaign core | State machine, authorization, versioned data model and orchestration |
| Protocol | Snapshots, votes, readiness and compatibility messages |
| UI | Host controls; read-only client map, mission list, voting and status |
| Diagnostics | Read-only discovery, lifecycle logging and compatibility probes |

### State machine

```text
IDLE -> CAMPAIGN_LOADED -> LOBBY_OPEN -> VOTING
 -> MISSION_PREPARING -> MISSION_RUNNING -> RESULTS_PENDING
 -> RESULTS_COMMITTED -> LOBBY_OPEN
```

Also model ABORTED, RECOVERY_REQUIRED and CAMPAIGN_ENDED. Reject invalid transitions; define behavior for cancellation, failed travel, client disconnect and host exit. Only the host commits results. Use campaign ID, mission execution ID and revision to correlate events and reject stale or duplicate requests. Do not automatically replay an ambiguous result after a crash: reconcile against persisted campaign state first.

### Logical protocol (proposed, not game APIs)

| Message | Direction |
|---|---|
| Handshake (protocol/build/mod version) | Both |
| CampaignSnapshot / CampaignDelta | Host to clients |
| VoteRequest / VoteResult | Host to clients |
| CastVote | Client to host |
| CrewAssignment / MissionPrepare | Host to clients |
| PlayerReady | Client to host |
| MissionResult / CampaignEnded | Host to clients |

Include schema version, session ID and revision as applicable. Validate sender identity, membership, payload size, message type and current phase; reject stale votes, invalid mission IDs and duplicate messages. Host never trusts client-submitted rewards. Reconnect receives a fresh snapshot. Start with full snapshots before implementing deltas.

## 3. Production implementation milestones

These are release targets. Current work is sequenced by GitHub issue (see [roadmap issue #14](https://github.com/DasNeo/RockayTogether/issues/14) and [docs/HANDOFF.md](docs/HANDOFF.md)).
[Phase 0 experiment sequence](docs/archive/phase0-2026-11-30/POC_PLAN.md#experiment-sequence)

| Version | Deliverable | Multiplayer tester |
|---|---|---|
| 0.0.1 | Read-only diagnostic mod; inventory runtime classes/functions | No |
| 0.0.2 | Extract campaign state and mission descriptors | No |
| 0.0.3 | Native private lobby and travel prototype | Validation |
| 0.0.4 | One campaign-selected heist launched in co-op | Yes |
| 0.0.5 | Campaign crew assignment, equipment and AI | Yes |
| 0.0.6 | Apply mission outcomes exactly once; preserve campaign rules | Validation |
| 0.0.7 | Checkpoints, save/resume, recovery | No for core tests |
| 0.0.8 | Read-only client map and snapshots | Validation |
| 0.0.9 | Mission voting, readiness, reconnect and compatibility | Validation |
| 0.1.0 | Public experimental alpha | Yes |
| 0.2.0 | Turf wars, special missions, DLC compatibility | Yes |
| 1.0.0 | Stable supported cooperative campaign | Yes |

### Production validation

1. Identify real campaign manager, mission descriptor, mission launch, result and save APIs through reflection and logs.
2. Establish whether the native multiplayer session can be created from campaign context, or whether a checkpoint-and-transition workflow is required.
3. Demonstrate one mission available in both modes with two human players, then return to the original campaign.
4. Demonstrate success and failure with correct campaign rewards and crew consequences, without touching ordinary multiplayer progression.
5. Demonstrate multiple missions, day advancement, save/reload and disconnect recovery.
6. Add client map and voting; validate the complete loop with two and four players before public alpha.

Do not build polished menus or speculative native hooks before gates 1–3. If a gate fails, document evidence and evaluate fallback before continuing.

## 4. Tools and setup

- [UE4SS-CB](https://modworkshop.net/mod/47749): game-specific runtime scripting framework; install first, following its current instructions.
- [UE4SS upstream](https://github.com/UE4SS-RE/RE-UE4SS) and [Lua API docs](https://docs.ue4ss.com/): reference; fork compatibility must be tested.
- [Official ModKit](https://store.epicgames.com/p/crime-boss--modkit), [modding hub](https://cbmodkit.ingamestudios.com/), [documentation](https://igstudios.atlassian.net/wiki/spaces/CBMK/overview): later for Blueprint/UI and content work; substantial storage requirement.
- [FModel](https://github.com/4sval/FModel): optional asset inspection.
- [Ghidra](https://ghidra-sre.org/), Visual Studio C++ tools: only if reflection/Blueprints insufficient and permitted.
- Git, Lua tooling, VS Code or preferred editor.

Links are carried forward from the planning conversation and have not been reverified for this handoff. Verify current releases, licenses, game version, anti-cheat/mod policy and installation layout before use. Do not bypass anti-cheat or access controls.

The prior investigation suggested that UE4SS-CB has special handling for map hosting because standard Unreal LoadMap behavior may differ. Treat this as a lead to verify against fork source/docs, not a proven hook contract.

## 5. Suggested repository layout

```text
RockayTogether/
├── README.md
├── PLAN.md
├── docs/
│   ├── discovery.md
│   ├── compatibility.md
│   └── test-matrix.md
├── mod/RockayTogether/
│   ├── enabled.txt
│   └── Scripts/
│       ├── main.lua
│       ├── diagnostics.lua
│       ├── core/
│       └── adapters/
├── config/
├── native/             # only if justified
├── modkit/             # later; no proprietary assets committed
├── tests/
├── tools/
└── .gitignore
```

Ignore local logs, dumps, saves, game binaries, secrets and generated proprietary assets. Keep sanitized discovery notes and minimal reproducible test fixtures. Isolate game-specific adapters from pure Lua state machine, protocol and voting logic so the latter can be tested without the game. Add a build/version compatibility manifest and fail closed on unrecognized game builds for mutating features.

## 6. Historical starting point

The original v0.0.1 diagnostic starter and test session 001 are in the
[archived roadmap](docs/archive/phase0-2026-11-30/ROCKAY_TOGETHER_PLAN.md).

## 7. MVP acceptance criteria

- [ ] Host creates a private campaign session; two players join reliably; later verify three and four players.
- [ ] Host selects a supported standard campaign heist.
- [ ] Players control assigned campaign crew; unused slots use AI where supported.
- [ ] Objectives, loot, extraction and success/failure synchronize through native gameplay.
- [ ] Campaign receives correct earnings, losses, injuries and death consequences; no duplicate payouts or normal multiplayer reward contamination.
- [ ] Group returns to lobby/campaign and can play another mission.
- [ ] Host can save, exit and resume on another day.
- [ ] Clients see an accurate read-only city map or fallback overview and vote on available missions.
- [ ] Invalid/stale votes, disconnects, incompatible versions and failed travel are handled safely.
- [ ] Unsupported missions are clearly marked and cannot accidentally launch through an invalid bridge.
- [ ] Installation, uninstall, known limitations, recovery and compatibility are documented.

## 8. Test and failure strategy

Use pure Lua unit tests for state transitions, voting, schema validation, duplicate results, journal recovery and adapter contracts. Use mock adapters and recorded sanitized fixtures. Batch real multiplayer tests when the second tester is available. Test single-player regression with mod disabled and enabled in diagnostic-only mode.

| Risk | Mitigation / fallback |
|---|---|
| Campaign rejects remote players | Use equivalent native multiplayer mission, if semantics can be preserved |
| State lost on travel | Checkpoint and restore; validate object lifetimes |
| Lobby destroyed on travel | Reconnect through native session flow; no assumption of seamless travel |
| Crew initialization differs | Verified adapter or limited supported crew mapping; do not silently change rules |
| Result handler inaccessible | Investigate permitted native integration; stop rather than fabricate payouts |
| Duplicate or interrupted commit | Execution ID, journal, pre-mission backup, reconcile against save; block ambiguous replay |
| Special missions incompatible | Explicit support allowlist; add per-mission adapters later |
| Game update breaks hooks | Build allowlist, capability probes, diagnostic-only fallback |
| Host exits mid-mission | Abort/recover from safe checkpoint; no host migration initially |
| Native custom RPC unavailable | Evaluate authenticated control-channel fallback for lobby/map/voting |

Public distribution: source repository, tagged releases, checksums, clean packaging, dependency attribution, compatibility matrix, opt-in diagnostic logs, no proprietary assets or executable redistribution. Verify modding policy and license obligations before publishing. Proposed distribution platforms: GitHub, ModWorkshop and Nexus Mods.

## 9. Current work

The current step is in [POC_PLAN.md](POC_PLAN.md) and
[the handoff](docs/HANDOFF.md). Rules for agents are in [AGENTS.md](AGENTS.md).
