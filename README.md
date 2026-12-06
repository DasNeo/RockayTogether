# Rockay Together

A campaign co-op mod for Crime Boss: Rockay City (Steam, Windows): a host
plays a Baker's Battle campaign and friends join its jobs.

**Status: the MVP passed (2026-11-30).** The campaign accepts the result of a
job played in a stock Invite Only quickplay lobby, so co-op means playing each
job's multiplayer counterpart together and bridging the result back into the
host's campaign ([decision](docs/DECISION.md)). Work now runs by GitHub issue;
the current step is in the [handoff](docs/HANDOFF.md).

## What is here

- `mvp/RockayBridge`: host-side UE4SS mod. Launches the matching quickplay
  lobby from the campaign and applies the result (money jobs, story jobs,
  turf wars).
- `mvp/RockayLiveSync`: guest-side UE4SS mod. Mirrors the host's career on
  the guest's campaign map without a reload.
- `mvp/RockayStoryProbe`: experiment probe for story missions.
- `companion/`: Windows app (WPF) that sends the host's career to the guests
  and restores each guest's own career afterwards.
- `poc/01_runtime_access`: the Phase 0 read-only probe, kept for reads.

## Docs

- [Handoff](docs/HANDOFF.md): current step and setup for a new session
- [Agent rules](AGENTS.md) and the [MVP plan](POC_PLAN.md) (done)
- [Product roadmap](ROCKAY_TOGETHER_PLAN.md) and
  [roadmap issue #14](https://github.com/DasNeo/RockayTogether/issues/14)
- Reference: [installation](docs/installation.md), [compatibility](docs/compatibility.md),
  [discovery](docs/discovery.md), [development](docs/development.md),
  [ModKit research](docs/modkit-campaign-coop.md)
- History: [Phase 0 archive](docs/archive/phase0-2026-11-30/ARCHIVE.md),
  [changelog](CHANGELOG.md), experiment notes in `docs/experiments/` and `docs/testing/`

## Setup in brief

Steam build 25106786, UE4SS-CB 3.0.1 Patch 4 (d935b5b), Lua 5.4. Details in
[installation](docs/installation.md).

## License

The original code and docs are under the [MIT License](LICENSE). Crime Boss:
Rockay City and its assets, names and mission identifiers belong to their
owners and are not covered by it; this is an unofficial fan project. UE4SS
and the companion's NuGet packages keep their own licenses.

No packaged release yet. Keep raw logs, saves and dumps local.
