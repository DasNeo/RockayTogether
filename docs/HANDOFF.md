# Rockay Together handoff

Updated 2026-12-05.

**Current step:** issue #8, turf wars ([010](experiments/010-turf-wars.md), RockayBridge 0.18.9): a turf war won in a quickplay lobby applies (the tile changes hands),
and with [011](experiments/011-turf-start-data.md) the fight works too: patching the start
struct's tiers and gang in place at level load spawns enemies, allies and the captain. The values now
come from the campaign (gang, tiers) and the soldier screen (soldiers, enemies); the mission matches the
screen, and the bridge charges the sending cost and keeps the sent soldiers busy. RockayBridge 0.15.3
does all of it from Ctrl+Alt+H on the soldier screen (round 10 passed; the map follows the mission ID). The first guest run found that no guest could join a
Ctrl+Alt+H lobby (missing `?listen`, fixed in 0.16.0; press Play once after starting the game). Guest run 2 passed: the guest joined and the turf war played; a dead guest never respawns and respawned arms are pink (native warzone swap). Next: [012](experiments/012-guest-respawn.md), guest respawn: Ctrl+Alt+G respawns the guest. FModel shows why the game swaps the host: the turf war's script manager (`SCM_WRZ_Attack`) binds every player's death and downed events but always swaps (or kills) the local player. RockayBridge 0.18.2 works around it without hooks: on a guest death it hides the script manager for 1.8 s, then swaps the guest itself. Guest run passed with 0.18.1 (five guest deaths, host never moved); 0.18.2 also lifts the host's short freeze, to check at the next guest session. Open: pink arms after a swap, slight lag. [013](experiments/013-turf-defence.md): turf-war defence passed solo and with a guest; a guest attack crashed on a stale cached controller, fixed in RockayBridge 0.18.3 (retest: guest respawned with their loadout, no host freeze, but the host stayed invulnerable: the attack script's 2 s spawn protection only clears the last spawned player; confirmed with 0.18.5's log and Ctrl+Alt+V; RockayBridge 0.18.7 clears it together with the game's own clear: guest run passed). The 5 s fallback stays although it also overrides the script's end-of-mission protection. Open: the host takes an ally's weapons on respawn while the guest keeps their loadout (parked in #8: reading a soldier's weapons from Lua failed twice, 0.18.8/0.18.9). Open in #8: pink arms, slight lag, turf-war cost vs vanilla, unmapped jobs.
Issue #3, companion ([014](experiments/014-companion.md), `companion/` WPF app + RockayLiveSync 0.5.0, branch `feature/3-companion`):
direct TCP host → guest career transport, guest swap journal and restore, file bridge into the F12 mirror.
Up to three guests. Passes offline (17 tests, Lua loop under stubs); next is the solo game check on the guest side.
Issue #2, guest mirror ([009](experiments/009-full-mirror.md), `mvp/RockayLiveSync` 0.4.4, merged in PR #17):
a whole swapped career mirrors in place (Ctrl+Shift+F12): cash, jobs, day, crew, stash, tiles,
turf wars, heat, army and goals. Open: running story plotlines are unverified, and the army
counts must come from the host.
Issue #1 is done as far as testable (RockayBridge 0.12.0, [008](experiments/008-story-results.md)).
MVP passed (Steps 1-2), see [DECISION.md](DECISION.md). The campaign map updates live without a reload ([006](experiments/006-live-map-refresh.md), `mvp/RockayLiveSync` 0.3.0); 009 extends it to the other managers. Story missions
work solo through the same bridge ([004 results](experiments/004-story-missions-results.md));
next is a 4-heister story job with a guest. Bridge mod: `mvp/RockayBridge` 0.18.9 (Ctrl+Alt+H host, also on a turf war's soldier screen; C back to campaign);
story probe: `mvp/RockayStoryProbe` 0.4.0 (Ctrl+Alt+F7/F10/F11, F5 turf patch variant).
Saves are unencrypted zlib-compressed JSON with no account binding found
([005](experiments/005-save-portability.md)); an edited, re-encoded career
loads in game. Guest copy test pending.
ModKit research (menus, save reload, story graphs): [modkit-campaign-coop.md](modkit-campaign-coop.md).
What is left for seamless co-op, with a suggested order and open decisions:
[roadmap issue #14](https://github.com/DasNeo/RockayTogether/issues/14).

## Resume

1. Read [POC_PLAN.md](../POC_PLAN.md) and [AGENTS.md](../AGENTS.md).
2. Read the latest note in `docs/experiments/` and continue from its next step.

## Setup

- Steam 25106786, UE4SS-CB 3.0.1 Patch 4 (d935b5b), Lua 5.4.
- `<WIN64>` is `CrimeBoss\Binaries\Win64` inside the Steam game folder.
  Mods live in `<WIN64>\Mods\`; the log is `<WIN64>\UE4SS.log`.
- Installed read-only probe: `0.0.3-poc03.5`, source in
  [poc/01_runtime_access](../poc/01_runtime_access/RockayTogetherPOC01/Scripts/).
  Ctrl+Alt+F8 captures campaign preparation; Ctrl+Alt+F9 captures the
  quickplay lobby.
- Saves: `%USERPROFILE%\Saved Games\CrimeBoss`. Verified backup with one
  pending Gas Station job: `.local/backups/pre-poc03-launch-context-2026-11-30/`.
  Restore it to reset an experiment.
- Gas Station IDs: campaign `BP_mm_ROB_GasStation_DowntownCenter_MissionID_C`,
  quickplay `BP_Quick_mm_ROB_GasStation_DowntownCenter_1_MissionID_C`
  (Missions → Small Jobs → Shops).
- Known issue: script hooks registered before campaign travel failed to
  unregister. Register hooks after travel, or accept it for the MVP.

## Checks

```powershell
$runtime = Get-Content .local/handoff-runtime.json -Raw | ConvertFrom-Json
& $runtime.python -B tools/test_poc01.py
```

Optional for experiment code. See [development](development.md).
