# AGENTS.md — Rockay Together

## Scope and mission

These instructions apply to the entire repository. Rockay Together is a proposed PC campaign co-op mod for Crime Boss: Rockay City (Steam, Windows). The objective is to let a host run a persistent Baker's Battle campaign with up to three friends, using native multiplayer missions wherever possible. Clients should be able to view the city map and vote on missions; the host owns the authoritative campaign state.

Read [the project roadmap](ROCKAY_TOGETHER_PLAN.md) for product requirements before implementing features. For feasibility work, read [the PoC milestones](POC_PLAN.md#experiment-sequence) for sequencing and [the handoff](docs/HANDOFF.md) for the current blocker and playtest. This file sets standing engineering and documentation policy. Ask the maintainer about material conflicts between requirements.

The maintainer is an experienced developer who wants the coding agent to implement the mod and will perform local game tests. A second player is available only occasionally. Optimize for offline and solo testing; batch multiplayer experiments. The project is intended for public release.

## Feasibility workflow

The current gate is one playable loop. The host selects a campaign job, hosts its verified counterpart in an Invite Only session, wins with one guest, returns to the original campaign, applies the actual host result once through a verified native handler, and starts a second campaign-selected job with the guest.

1. Use the existing code and evidence to pick the next blocked gameplay step. Keep passed experiments closed unless new evidence invalidates a result.
2. Try the smallest reversible experiment that can unblock that step. Write one hypothesis, one pass condition and a timebox. Reuse native private sessions and verified game handlers. A fixed mission mapping, manual transitions, guest reinvites and default multiplayer crew are acceptable for feasibility.
3. Continue in Lua. Investigate only the missing contract or behavior required by the next experiment. Use a solo run when it can answer the question and batch the checks that need a guest. Apply the pivot rule in [the PoC milestones](POC_PLAN.md#experiment-sequence).
4. After each experiment, record the gameplay demonstrated, the remaining blocker and the next actionable experiment. Record the build, evidence and any verified API details needed to reproduce the result.

Defer production architecture, UI, voting, persistent lobbies, campaign crew fidelity and broad edge-case coverage until the playable loop works. Introduce native C++ or ModKit/Blueprint work only when a specific blocker justifies it.

## Working rules

1. Inspect the workspace, Git status, existing code and relevant documentation before editing. Preserve unrelated user changes.
2. Prioritize the next capability on the playable loop. Keep changes focused, reversible and reviewable.
3. Verify API names, signatures, object ownership, thread requirements, game build and framework compatibility before integration. Never invent a game class, function, offset, RPC or console command. Unreal Engine conventions are hypotheses, not evidence of game behavior.
4. Use mock adapters and sanitized fixtures when game access is unavailable. Mark stubs explicitly; fail clearly rather than return fake success.
5. Run available checks and give exact local test instructions. Record actual results and update only the docs affected by the experiment or implementation.
6. Make reasonable reversible engineering decisions autonomously and document them. Ask the maintainer before destructive operations, external publication, expensive downloads, scope changes or irreversible save modifications.
7. Do not commit, push, publish releases, upload logs or install system-wide dependencies without authorization. Never bypass anti-cheat, access controls or platform restrictions.
8. Continue authorized PoC work across local test handoffs. When the maintainer reports a test complete (including "done"), inspect available evidence, update the findings, and proceed to the next safe, actionable investigation or implementation step without waiting for another "continue" request. A test result, progress report, documentation update or milestone checkpoint is not task completion. While a game test or approval is pending, continue independent authorized offline work. End the turn when the authorized scope is complete, every useful next step requires user input or an external change, or the maintainer asks to stop; identify the concrete dependency when work cannot proceed. Preserve the existing safety, evidence and approval gates.

## Architecture and coding conventions

Keep game-specific access in the existing modules during feasibility. Apply the production adapter and pure campaign logic design when production work is approved. Follow existing repository conventions. In Lua, use local variables, explicit module returns, small functions and four-space indentation. Keep game-thread work bounded and errors visible.

Suggested layout (adapt to existing files rather than restructuring gratuitously):

```text
AGENTS.md
ROCKAY_TOGETHER_PLAN.md
README.md
CHANGELOG.md
docs/
  architecture.md
  discovery.md
  compatibility.md
  development.md
  installation.md
  protocol.md
  test-matrix.md
  decisions/
  testing/
mod/RockayTogether/
  enabled.txt
  Scripts/
    main.lua
    diagnostics.lua
    core/
    adapters/
config/
tests/
tools/
native/                  # only when justified
modkit/                  # later; no proprietary assets
```

### Runtime integration

- Confirm UE4SS-CB API availability against the installed fork/version; upstream documentation alone does not prove compatibility.
- Run Unreal object access and mutations on the appropriate verified thread. Avoid unbounded per-frame work; diagnostics should be opt-in, bounded where possible, and clearly report cost/truncation.
- Validate object lifetime before access. Never retain raw UObject references across world travel without validated ownership/lifetime handling. Unregister hooks and callbacks where supported; avoid duplicate registration on reload.
- Isolate build-specific symbols in adapters and maintain a compatibility manifest. Unknown builds must disable mutating features; diagnostics may remain available if demonstrably safe.
- Prefer capability checks and verified reflected functions over native offsets. Any native hook needs documented build, signature, calling convention, lifecycle and failure behavior.

### Campaign and network invariants

- Host alone authorizes mission launch, campaign mutation, rewards, roster changes and save commits. Clients send intentions, not authoritative outcomes.
- Before applying a result, correlate the actual host payload to the original disposable career, pending job and one execution. Validate the build, owner, thread and data lifetime. Use verified native economics and document any temporary limits to crew consequences.
- Use private sessions, backed-up disposable profiles and a recoverable record for mutation experiments. Confirm backup restoration before the first campaign write. Record the attempt before applying a result. Stop on an uncertain commit and reconcile the save before considering another attempt.
- Stock quickplay may advance backed-up test profiles through the game's normal flow. Keep a record of observed changes and investigate anything unexpected.
- For production state transitions, authentication, voting, reconnect and recovery, use [the roadmap](ROCKAY_TOGETHER_PLAN.md) and [protocol notes](docs/protocol.md) once that work is approved.

## Documentation — mandatory deliverable

For the playable PoC, document just enough to reproduce the experiment, resume from the result and run it safely. Update the affected Markdown in the same change as verified findings, behavior or compatibility changes. Keep the experiment's setup, observed result, blocker and next action together. The documents below describe the eventual project documentation. Add or expand each when its subject enters scope.

| Document | Required contents |
|---|---|
| `README.md` | Purpose, actual status, supported versions, quick start, limitations, links to detailed docs |
| `ROCKAY_TOGETHER_PLAN.md` / `PLAN.md` | Milestones, scope and acceptance criteria; record approved changes |
| `docs/architecture.md` | Components, responsibilities, dependencies, data flow, lifecycle and state diagrams |
| `docs/discovery.md` | Evidence-backed game API inventory, experiments, unknowns and blockers |
| `docs/compatibility.md` | Steam build ID, game/framework/mod versions, capabilities, tested combinations and known failures |
| `docs/development.md` | Toolchain, repository conventions, build/lint/test commands, packaging and debugging |
| `docs/installation.md` | Verified installation, activation, configuration, update, uninstall, backup and log collection steps |
| `docs/protocol.md` | Versioned message schemas, authority, validation, state transitions, errors and reconnect semantics |
| `docs/test-matrix.md` | Scenarios, expected results, prerequisites, actual status and evidence references |
| `docs/testing/` | Reproducible local test instructions and sanitized experiment reports |
| `docs/decisions/` | ADRs for important architectural choices, alternatives, rationale and consequences |
| `CHANGELOG.md` | User-facing changes, fixes, compatibility and breaking changes under Unreleased/tagged versions |

### Evidence and discovery format

For each game API or behavior discovered, record:

```markdown
### <symbol or behavior>
- Status: Proposed / Observed / Verified / Refuted / Unknown
- Game build and framework version:
- Source: upstream documentation URL, local dump/log reference, or experiment ID
- Fully qualified symbol and signature (if known):
- Parameters / return values / ownership / thread / lifetime:
- Observation and reproduction steps:
- Limitations, confidence and next experiment:
```

Use Observed for a single runtime observation (e.g. a reflected symbol exists); Verified only for behavior demonstrated by a reproducible test in the stated environment. A symbol dump is not proof that invoking it is safe. Preserve negative findings and distinguish external documentation from local runtime evidence. Record dates and commit/build identifiers when available. Do not expose personal identifiers, secrets or proprietary dumps in tracked documentation.

### Code documentation

Document public module interfaces, parameter and return contracts, ownership/lifetime assumptions, error behavior and side effects. Explain why non-obvious hooks, guard clauses, timing choices and recovery logic exist. Prefer comments describing intent over restating syntax. Include runnable examples for public interfaces when practical. Keep diagrams, configuration examples and installation commands aligned with implementation; label illustrative snippets clearly.

### Test report template

```markdown
# Test <ID> — <scenario>
- Date / commit / mod version:
- Game build / UE4SS-CB version:
- Environment / player count:
- Prerequisites and backup instructions:
- Steps:
- Expected result:
- Actual result: Not run / Pass / Fail / Blocked
- Evidence: sanitized log or fixture reference
- Follow-up:
```

## Testing and verification

- Discover real repository build/test commands before invoking them; document exact reproducible commands once established. Do not invent a working test runner.
- During feasibility, run existing checks and add focused regressions for the changed path when needed. Add state-machine, voting, recovery and protocol tests when implementing those features.
- Use mocked game adapters offline; explicitly identify mock-only coverage. Add static/syntax checks compatible with the verified Lua runtime.
- Use solo tests for native payload capture and a controlled first result commit. Reserve two-player sessions for joining, cooperative gameplay and the end-to-end loop. Keep failure scenarios, multi-day and four-player validation in the production roadmap.
- For every local game experiment provide exact setup, safe test data, steps, expected output, log location (verified or explicitly unknown), stop conditions and cleanup. The maintainer performs these tests and supplies evidence.
- If tests cannot run, state why and what remains unverified. Never equate syntax success or mocked tests with in-game success.

## Security, privacy and release hygiene

Keep local logs, raw dumps, saves, game binaries, proprietary assets, credentials and machine-specific configuration out of Git and release archives. Use sanitized minimal fixtures. Diagnostic collection must be opt-in and local by default. Review dependencies and licenses; MIT for original code is only a proposed default. Verify current game/modding policies before distributing. Releases should have explicit compatibility, checksums, dependency attribution, clean install/uninstall instructions and known limitations. Never bundle third-party binaries or assets without permission.

## Reference material

Verify current availability and relevance before relying on these inherited project references:

- UE4SS-CB: https://modworkshop.net/mod/47749
- UE4SS source: https://github.com/UE4SS-RE/RE-UE4SS
- UE4SS docs: https://docs.ue4ss.com/
- Official ModKit: https://store.epicgames.com/p/crime-boss--modkit
- Modding hub: https://cbmodkit.ingamestudios.com/
- ModKit docs: https://igstudios.atlassian.net/wiki/spaces/CBMK/overview
- FModel: https://github.com/4sval/FModel
- Ghidra: https://ghidra-sre.org/

Do not treat the presence of a link as verification of its content or compatibility.

## Definition of done and handoff

Before concluding each task, review the diff and ensure the requested scope is implemented, tests/checks have been run where possible, docs and changelog are current, no sensitive/generated files are included, and unsupported features fail safely. Report:

- What changed and which milestone it advances.
- Files and documentation changed.
- Checks actually executed and their results.
- Assumptions, decisions, known limitations and unverified behavior.
- Exact next local test or next implementation step, if applicable.

Keep `docs/discovery.md` and the milestone status current so another coding session can resume without relying on chat history.

