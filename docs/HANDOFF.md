# Rockay Together handoff

Updated 2026-12-08. The MVP passed (Steps 1–3 of [POC_PLAN.md](../POC_PLAN.md),
see [DECISION.md](DECISION.md)); work now runs by GitHub issue.

**Current step:** issue #5, direct join by the game's lobby code ([017](experiments/017-direct-join.md),
branch `feature/5-direct-join`): the game instance's `JoinServerByInviteCode` searches by code from Lua, campaign map
included (run 6 passed). RockayLiveSync 0.7.5-probe also joins a found session; run 7 needs a live
code from a second player and goes into the friend session. Issues #2
(story mirror, PR #26), #3 and #12 are done; 0.6.3's story mirror and the guest return still need the
friend session, batched with the first live-code join.

## By issue

- **#3, companion** ([014](experiments/014-companion.md)): `companion/` WPF app (0.1.0) and
  RockayLiveSync 0.5.0. Direct TCP host → guest career transport (up to three guests), guest
  swap journal and restore, file bridge into the F12 mirror. 18 tests; the solo guest-side
  game check passed (cash mirrored live twice, soldier counts from the host in 0.2.0, own
  career restored hash for hash). Next: host
  side with a real job, then a two-PC run.
- **#8, turf wars** ([010](experiments/010-turf-wars.md) to [013](experiments/013-turf-defence.md),
  RockayBridge 0.18.9): attack and defence work solo and with a guest. Ctrl+Alt+H on the
  soldier screen launches the lobby; the start data (gang, tiers, soldiers, enemies) comes from
  the campaign and is patched at level load; the bridge charges the sending cost. Guest deaths
  respawn the guest (0.18.2+), and spawn invulnerability is cleared (0.18.7, 5 s fallback kept).
  Open, not blocking: the host takes an ally's weapons on respawn (reading a soldier's weapons
  from Lua failed in 0.18.8 and 0.18.9, parked), pink arms after a swap, slight lag, turf-war
  cost vs vanilla, 185 unmapped jobs.
- **#2, guest mirror** ([009](experiments/009-full-mirror.md), merged in PR #17;
  [018](experiments/018-story-mirror.md), branch `feature/2-story-mirror`): Ctrl+Shift+F12
  mirrors a whole swapped career in place: cash, jobs, day, crew, stash, tiles, turf wars, heat,
  army, goals, story graphs and plotlines, and statistics (018 found with 0.5.5-story, merged into
  RockayLiveSync 0.6.3; 0.6.3 itself is not game-tested yet). Open: the army counts must come
  from the host.
- **#1, story missions** ([004](experiments/004-story-missions-results.md),
  [008](experiments/008-story-results.md)): done as far as testable. Untested: a 4-heister story
  job with a guest.
- Saves are unencrypted zlib-compressed JSON with no account binding found
  ([005](experiments/005-save-portability.md)); an edited, re-encoded career loads in game.

What is left for seamless co-op, with a suggested order and open decisions:
[roadmap issue #14](https://github.com/DasNeo/RockayTogether/issues/14). ModKit research
(menus, save reload, story graphs): [modkit-campaign-coop.md](modkit-campaign-coop.md).

## Resume

1. Read this file and [AGENTS.md](../AGENTS.md).
2. Read the latest note in `docs/experiments/` and continue from its next step.

## Setup

- Steam 25106786, UE4SS-CB 3.0.1 Patch 4 (d935b5b), Lua 5.4.
- `<WIN64>` is `CrimeBoss\Binaries\Win64` inside the Steam game folder
  (`steamapps\common\CrimeBossRockayCity`). Mods live in `<WIN64>\Mods\`; the log is
  `<WIN64>\UE4SS.log`. Install steps: [installation](installation.md).
- Mods:
  - `mvp/RockayBridge` 0.18.9 (host): Ctrl+Alt+H hosts the matching quickplay lobby, also on
    a turf war's soldier screen; C goes back to the campaign.
  - `mvp/RockayLiveSync` 0.7.5-probe (guest, branch `feature/5-direct-join`; 0.6.3 on main): Ctrl+Shift+F12 full mirror, story included since 0.6.3; Ctrl+Shift+N lobby-code probe, Ctrl+Shift+B join by code through the game instance; runs it on its own when the
    companion asks; returns the guest from the debrief to the host's campaign (Ctrl+Shift+C).
  - `mvp/RockayStoryProbe` 0.4.0: Ctrl+Alt+F7/F10/F11, F5 turf patch variant.
  - `poc/01_runtime_access` `0.0.3-poc03.5`: Phase 0 read-only probe (Ctrl+Alt+F8 campaign
    preparation, Ctrl+Alt+F9 quickplay lobby). Reuse for reads only.
- Saves: `%USERPROFILE%\Saved Games\CrimeBoss\Steam\Saved\SaveGames`. Backups are in
  `.local/backups/`, one folder per experiment; the `post-012-*` ones carry `SHA256SUMS`.
  Make a fresh backup before each experiment and restore it to reset.
- Gas Station IDs: campaign `BP_mm_ROB_GasStation_DowntownCenter_MissionID_C`,
  quickplay `BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID_C`
  (Missions → Small Jobs → Shops).
- Known issue: BP hooks re-register after map reloads and stack up (RockayBridge debounces).

## Checks

```powershell
dotnet test companion/RockayCompanion.slnx
```

```powershell
$runtime = Get-Content .local/handoff-runtime.json -Raw | ConvertFrom-Json
& $runtime.python -B tools/test_poc01.py
```

```powershell
$runtime = Get-Content .local/handoff-runtime.json -Raw | ConvertFrom-Json
& $runtime.python -B tools/check-lua.py
```

The second runs the Phase 0 probe's mocks; the third compile-checks the mod scripts (run it before
every install). Tests are optional for experiment code. See
[development](development.md).
