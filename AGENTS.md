# AGENTS.md — Rockay Together

Rockay Together is a campaign co-op mod idea for Crime Boss: Rockay City
(Steam, Windows): a host runs a Baker's Battle campaign and friends join its
jobs. The fast MVP in [POC_PLAN.md](POC_PLAN.md) passed; work now runs by
GitHub issue. Read [docs/HANDOFF.md](docs/HANDOFF.md) first; it says which
step is current.

The previous, stricter rules are archived in
[docs/archive/phase0-2026-11-30/AGENTS.md](docs/archive/phase0-2026-11-30/AGENTS.md).

## Who does what

The maintainer is an experienced developer who runs every game test. A
second player is only occasionally available, so do as much as possible
solo and batch the two-player checks into one session.

## How to work

1. **Start from the current step in docs/HANDOFF.md.** Pick the smallest
   experiment that answers its question. Write the goal, the pass condition
   and a time limit (default 2 hours) before starting.
2. **Prefer doing over observing.** Call game functions, hook them and edit
   disposable saves when that answers the question faster than more reads.
   Unreal and UE4SS conventions are reasonable guesses to try; record what
   actually worked.
3. **Pivot rule.** After two attempts without new useful information, change
   route. Do not respond to a dead end by adding more instrumentation,
   guards or mock tests.
4. **Stop at the timebox** and report: what happened, what it means for the
   MVP, and the next step. Ask the maintainer only when the next step needs a
   game test, a guest, or a scope change.
5. **Keep passed results closed.** Do not re-qualify things already shown to
   work unless they break.

## Out of scope until the MVP passes

Production architecture, UI, voting, persistent lobbies, campaign crew
fidelity, missions other than Gas Station, reconnect and edge cases,
hook-cleanup hardening, broad mock coverage and release packaging.

## Safety (the rules that stay)

- Only touch a **disposable career with a verified backup**. Restoring the
  backup is the normal way to undo an experiment.
- Use Invite Only sessions. Never bypass anti-cheat, access controls or
  platform restrictions.
- Keep raw logs, saves, SDK dumps and game binaries local and out of any
  shared or published material.
- Ask before destructive operations on non-disposable data, expensive
  downloads, publishing anything, or installing system-wide tools.

## Code

Lua under UE4SS-CB 3.0.1 Patch 4 (Lua 5.4). The existing read-only probe in
`poc/01_runtime_access/RockayTogetherPOC01/Scripts/` can be reused for
reads. Put MVP code in a new small mod folder rather than growing the probe.
Local variables, small functions, four-space indentation. Tests are
optional for throwaway experiment code; add them once something is kept.

## Git

Do feature work on its own branch, named after the issue
(`feature/<issue>-<slug>`, e.g. `feature/12-straight-back-to-campaign`), never
directly on `main`. Merge to `main` and push only when the maintainer says so.

## Documentation

Write one short note per experiment in `docs/experiments/` (goal, what
happened, next step) and update the "Current step" line in
[docs/HANDOFF.md](docs/HANDOFF.md). Add a changelog line when you ship a
new mod build. Do not restate status across README, feasibility, blockers
and plan files. `docs/discovery.md`, `docs/compatibility.md` and
`docs/installation.md` are reference material; update them only when a
fact there becomes wrong.

## Reference material

- UE4SS-CB: https://modworkshop.net/mod/47749
- UE4SS docs: https://docs.ue4ss.com/
- Official ModKit: https://store.epicgames.com/p/crime-boss--modkit
- ModKit docs: https://igstudios.atlassian.net/wiki/spaces/CBMK/overview
- FModel: https://github.com/4sval/FModel
