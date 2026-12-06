# Rockay Together

A campaign co-op mod idea for Crime Boss: Rockay City (Steam, Windows): a host
plays a Baker's Battle campaign and friends join its jobs.

**Status (2026-11-30): unproven.** Campaign missions run standalone, so the
plan is to play each job's stock multiplayer counterpart together and bridge
the result back into the host's campaign. Whether the campaign accepts a
bridged result is the open question.

**Next:** a one-day solo kill test that injects a Gas Station result into a
disposable campaign. [MVP plan](POC_PLAN.md)

## Docs

- [MVP plan](POC_PLAN.md): the current question, steps, timeboxes and pivot rules
- [Handoff](docs/HANDOFF.md): current step and setup for a new session
- [Agent rules](AGENTS.md)
- [Product roadmap](ROCKAY_TOGETHER_PLAN.md): only after the MVP passes
- Reference: [installation](docs/installation.md), [compatibility](docs/compatibility.md),
  [discovery](docs/discovery.md), [development](docs/development.md)
- History: [Phase 0 archive](docs/archive/phase0-2026-11-30/ARCHIVE.md),
  [changelog](CHANGELOG.md), experiment reports in `docs/experiments/` and `docs/testing/`

## Setup in brief

Steam build 25106786, UE4SS-CB 3.0.1 Patch 4 (d935b5b), Lua 5.4. The installed
read-only probe is `0.0.3-poc03.5`. Details in [installation](docs/installation.md).

## License

The original code and docs are under the [MIT License](LICENSE). Crime Boss:
Rockay City and its assets, names and mission identifiers belong to their
owners and are not covered by it; this is an unofficial fan project. UE4SS
and other dependencies keep their own licenses.

No packaged release yet. Keep raw logs, saves and dumps local.
