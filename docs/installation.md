# Installation and rollback — Steam / Windows

Updated 2026-12-06.

## MVP mods and companion (current)

Close the game and back up the saves
(`%USERPROFILE%\Saved Games\CrimeBoss\Steam\Saved\SaveGames`) first.

1. UE4SS-CB 3.0.1 Patch 4 must be installed in `<WIN64>`
   (`steamapps\common\CrimeBossRockayCity\CrimeBoss\Binaries\Win64`).
2. Copy each mod folder from `mvp/` to `<WIN64>\Mods\`, keeping its `Scripts\`
   folder: `RockayBridge` (host), `RockayLiveSync` (guest; the host may also
   run it), `RockayStoryProbe` (experiments only).
3. Enable each with a `<ModName> : 1` line in `<WIN64>\Mods\mods.txt`.
4. Start the game and check `<WIN64>\UE4SS.log` for each mod's `BOOT` line
   with the expected version.
5. Companion: build it with `dotnet build companion/RockayCompanion.slnx`
   (.NET 10 SDK) and run `RockayCompanion.exe` from the app's output folder.
   The guest's RockayLiveSync folder defaults to the Steam path above.

### Guest PC (a friend, no .NET SDK)

1. Steps 1–4 above with only `RockayLiveSync` (0.5.0 or later).
2. Either download `RockayCompanion.exe` and `RockayTogether-mods.zip` from a GitHub release
   (made by the manual **Publish** workflow: Actions > Publish > Run workflow; the tag defaults to vYYYY.MM.DD.N), or
   the host runs `.\tools\publish-companion.ps1` and sends the friend
   `.local\companion-publish\RockayCompanion.exe` (about 10 MB) privately. The
   friend installs the [.NET 10 Desktop Runtime (x64)](https://dotnet.microsoft.com/download/dotnet/10.0)
   once. `-SelfContained` makes an exe that needs no runtime, at roughly 140 MB.
3. Network: **Online** (the default) needs nothing: the host presses Start and
   reads out the code, guests enter it. Both connect out to the relay over
   HTTPS. **Direct** is for the same network or Tailscale:
   on Start, the host's log lists the addresses guests can use (LAN,
   Tailscale, public). Over the internet either both PCs join the same
   [Tailscale](https://tailscale.com/) network and the guest uses the host's
   100.x address, or the host forwards TCP port 27777 on the router and gives
   the guest the public IP. Windows asks the host once to allow the companion
   through the firewall; allow it.

### Relay (maintainer, once)

The relay runs on the maintainer's PC behind a Cloudflare Tunnel: `cloudflared` connects out to
Cloudflare, which gives the relay a public HTTPS address. No port forwarding, works behind DS-Lite.
The relay is only reachable while that PC runs it.

1. Install `cloudflared` once: `winget install Cloudflare.cloudflared`, then open a new console.
2. Run `.	oolsun-relay-tunnel.ps1`. It publishes the relay, starts it in its own window on
   `http://127.0.0.1:5238`, then opens a **quick tunnel** and prints an
   `https://<words>.trycloudflare.com` address. Ctrl+C stops the tunnel and the relay.
3. Put that address into the companion (Settings > Relay address) on the host and every guest.
   A quick tunnel gets a new address on every start and needs no Cloudflare account.
4. Wait a few seconds after the address appears before the first use: a lookup made before
   Cloudflare publishes the name gets cached as "no such host" by some routers (seen on a
   FritzBox) for a while.

A fixed address needs a free Cloudflare account and a domain on Cloudflare DNS:
`cloudflared tunnel login`, `cloudflared tunnel create relay`,
`cloudflared tunnel route dns relay relay.<your-domain>`, then
`.	oolsun-relay-tunnel.ps1 -TunnelName relay`; the relay address is
`https://relay.<your-domain>`, and it can become the companion's default.

For a test on one PC without the tunnel, set the relay address to `http://127.0.0.1:5238` and run
`dotnet RockayCompanion.Relay.dll --urls http://127.0.0.1:5238` in `.local/relay-publish`.

Azure (optional; the subscription needs pay-as-you-go after the trial): install the Azure CLI (`winget install Microsoft.AzureCLI`), run `az login`,
then `.\tools\deploy-relay.ps1`. It creates an App Service Free (F1) Linux app,
deploys the relay and prints its status page. Redeploy with `-SkipCreate`. If
the app name is taken, pass `-AppName <name>` and set the companion's relay
address (Settings) to `https://<name>.azurewebsites.net`.

Rollback: set the mod's line to `: 0` (or delete its folder) and restore the
save backup. The companion's Restore button (or its next start, after a crash)
puts the guest's own career back; close the game first.

## Phase 0 probe (history)

The rest of this file records how the read-only probe was installed.

**Last probe update** — `0.0.3-poc03.5` was installed with **sixteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. Source and installed hashes match
`.local/deployments/poc03-launch-context-installed.json`. F8 captures the
campaign selection. F9 captures lobby configuration and can report private
lobby launch context. [003-B3 playtest](experiments/003-campaign-quickplay-round-trip.md)

To roll back with the game closed, restore `quickplay.lua` and then
`main.lua` from `.local/deployments/poc03-before-launch-context/Scripts/`
and verify the .3.4 manifest. To deactivate, set
`RockayTogetherPOC01 : 0` in `Mods\mods.txt` with the game closed.

**Prior update** — `0.0.3-poc03.4` was installed with **sixteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc03-quickplay-configuration-installed.json`. The update
changes `quickplay.lua`, `launch_contract.lua` and `main.lua`. The game,
framework, settings and activation hashes match the previous deployment.
The backup contains 143 files, including 13 `.sav` files. F9 now captures
lobby configuration and function metadata.
[003-B1 procedure](experiments/POC-03.md#003-b1--native-quickplay-lobby-configuration)

For rollback, close the game and restore `quickplay.lua` and
`launch_contract.lua` followed by `main.lua` from
`.local/deployments/poc03-before-quickplay-configuration/`. Verify the
.3.3 hashes before restart.

**Prior update** — `0.0.3-poc03.3` was installed with **sixteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc03-standalone-installed.json`. The update changes
`world_network.lua` and `main.lua`. The game, framework, settings and
activation hashes match. The post-A3 backup contains 140 files, including
12 `.sav` files. [003-A4 procedure](experiments/POC-03.md#003-a4--standalone-world-check)

For rollback, close the game and restore `world_network.lua` followed by
`main.lua` from `.local/deployments/poc03-before-standalone/`. Verify the
.3.2 installation hashes before restart.

**Prior update** — `0.0.3-poc03.2` was installed with **sixteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc03-world-network-installed.json`. The installation adds
`world_network.lua` and updates `main.lua`. The game, framework, settings
and activation hashes match the prior setup. The fresh backup has 140 files,
including 13 `.sav` files. F9 captures the local world and network driver
evidence. [003-A3 procedure](experiments/POC-03.md#003-a3--active-world-network-evidence)

For rollback, close the game, restore `main.lua` from
`.local/deployments/poc03-before-world-network/` and remove only the added
`world_network.lua` from the installed Scripts folder. Confirm the fifteen
.3.1 script hashes before restarting.

**Prior update** — `0.0.3-poc03.1` was installed with **fifteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc03-campaign-launch-metadata-installed.json`. Only
`launch_contract.lua` and `main.lua` changed in the installation. The game,
framework, settings and activation hashes stayed the same. F9 now captures
metadata after the [003-A1 cleanup failures](experiments/003-campaign-launch-results.md).
The fresh backup contains 139 files and 13 `.sav` files.
[003-A2 procedure](experiments/POC-03.md#003-a2--campaign-launch-metadata)

For script rollback, close the game and restore `launch_contract.lua` and then
`main.lua` from `.local/deployments/poc03-before-campaign-launch-metadata/`.
Leave F9 unused on the restored .16. For deactivation, set
`RockayTogetherPOC01 : 0` in `Mods\mods.txt` with the game closed.

**Prior update** — `0.0.2-poc02.16` was installed with **fifteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-display-crew-mission-tile-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .15
scripts and 002-J2 log are in `.local/deployments/poc02-before-display-crew-mission-tile/`.
The verified backup has 135 files, 764,311 bytes and 13 `.sav` files.
[002-K](testing/002-display-crew-mission-tile-results.md) verified the tile.
[002-K2](testing/002-display-crew-slot-move-results.md) verified Ace across slots.
[002-L](testing/002-gas-station-descriptor-results.md) verified the Gas Station
descriptor on the same scripts. To restore .15, close the game
and restore `Scripts\campaign_state.lua` and `Scripts\identity.lua`, then
`Scripts\main.lua`, from the rollback directory.

**Prior update** — `0.0.2-poc02.15` was installed with **fifteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-paperdoll-subclass-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .14
scripts and 002-J log are in `.local/deployments/poc02-before-paperdoll-subclass/`.
The verified backup has 134 files, 764,166 bytes and 13 `.sav` files.
[002-J2](testing/002-paperdoll-subclass-results.md) qualified inherited metadata
and found the backlink unavailable. To restore .14, close the game
and restore `Scripts\campaign_state.lua`, then `Scripts\main.lua`, from the
rollback directory.

**Prior update** — `0.0.2-poc02.14` was installed with **fifteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-paperdoll-crew-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .13
scripts and 002-I log are in `.local/deployments/poc02-before-paperdoll-crew/`.
The verified backup has 133 files, 763,994 bytes and 13 `.sav` files.
[002-J](testing/002-paperdoll-crew-results.md) reached the campaign class guard.
To restore .13, close the game
and restore `Scripts\campaign_state.lua`, then `Scripts\main.lua`, from the
rollback directory.

**Prior update** — `0.0.2-poc02.13` was installed with **fifteen** Lua files
in `Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-mission-descriptor-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .12
scripts and 002-H log are in `.local/deployments/poc02-before-mission-descriptor/`.
The verified backup has 132 files, 763,833 bytes and 13 `.sav` files.
[002-I](testing/002-mission-descriptor-results.md) verified the selected mission
descriptor. To restore .12, close the game
and restore `Scripts\identity.lua` and `Scripts\owned_job.lua`, then
`Scripts\main.lua`, from the rollback directory.

**Prior update:** `0.0.2-poc02.12` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-career-revisit-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .11
scripts and 002-G log are in `.local/deployments/poc02-before-career-revisit/`.
The verified backup has 131 files, 763,657 bytes and 13 `.sav` files.
[002-H](testing/002-career-revisit-results.md) found the ID changed after Continue. To restore .11, close the game and
restore `Scripts\campaign_state.lua` first, then `Scripts\main.lua`, from the rollback directory.

**Prior update:** `0.0.2-poc02.11` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-id-scope-installed.json`. The executable, framework,
settings and activation matched before and after deployment. The .10 scripts
and 002-F log are in `.local/deployments/poc02-before-id-scope/`.
The verified backup has 137 files, 764,624 bytes and 13 `.sav` files.
[002-G](testing/002-id-scope-results.md) found two different cache IDs. To restore .10, close the game and restore
`Scripts\campaign_state.lua` first, then `Scripts\main.lua`, from the rollback directory.

**Prior update:** `0.0.2-poc02.10` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-career-cache-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .9
scripts and 002-E2 log are in `.local/deployments/poc02-before-career-cache/`.
The verified backup has 136 files, 764,493 bytes and 13 `.sav` files.
[002-F](testing/002-career-cache-results.md) verified the career cache. To restore .9, close
the game and restore `Scripts\campaign_state.lua` first, then `Scripts\main.lua`,
from the rollback directory.

**Prior update:** `0.0.2-poc02.9` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-focused-character-ids-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .8
scripts and latest 002-E log are in `.local/deployments/poc02-before-focused-character-ids/`.
The verified backup has 135 files, 764,376 bytes and 13 `.sav` files.
[002-E2](testing/002-focused-character-ids-results.md) verified Ctrl+Alt+F7. Ctrl+Alt+F8 runs the
full batch. To restore .8, close the game and restore `Scripts\batch.lua` first,
then `Scripts\main.lua`, from the rollback directory.

**Prior update:** `0.0.2-poc02.8` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-character-ids-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .7
scripts and 002-D log are in `.local/deployments/poc02-before-character-ids/`.
The verified backup has 133 files, 764,124 bytes and 13 `.sav` files.
The first 002-E attempt recorded only empty slots. Its retest has a fresh
verified backup of 134 files, 764,257 bytes and 13 `.sav` files.
[002-E](testing/002-character-ids-results.md) recorded empty slots on both attempts.
To restore .7, close the game and
restore `Scripts\campaign_state.lua` first, then `Scripts\main.lua`, from
the rollback directory.

**Prior update:** `0.0.2-poc02.7` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-slot-tags-installed.json`. The executable, framework,
settings and activation matched before and after deployment. The .6 scripts
and 002-C4 log are in `.local/deployments/poc02-before-slot-tags/`.
The verified backup has 132 files, 764,455 bytes and 13 `.sav` files.
[002-D](testing/002-slot-tags-results.md) observed empty tags. To restore .6, close the game and
restore `Scripts\campaign_state.lua` first, then `Scripts\main.lua`, from
the rollback directory.

**Prior update:** `0.0.2-poc02.6` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-owned-selection-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .5
scripts and 002-C3 log are in `.local/deployments/poc02-before-owned-selection/`.
The verified backup has 131 files, 764,827 bytes and 13 `.sav` files.
[002-C4](testing/002-owned-selection-results.md) verified the slot cache.
To restore .5, close the game
and restore `Scripts\campaign_state.lua` first, then `Scripts\main.lua`, from
the rollback directory.

**Prior update:** `0.0.2-poc02.5` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-widget-metaclass-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .4
scripts and 002-C2 log are in `.local/deployments/poc02-before-widget-metaclass/`.
The verified backup has 130 files, 765,197 bytes and 13 `.sav` files.
[002-C3](testing/002-widget-metaclass-results.md) qualified the menu class.
To restore .4, close the game
and restore `Scripts\campaign_state.lua` first, then `Scripts\main.lua`, from
the rollback directory.

**Prior update:** `0.0.2-poc02.4` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-preparation-retest-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .3
scripts and 002-C log are in `.local/deployments/poc02-before-preparation-retest/`.
The latest verified backup has 129 files, 765,499 bytes and 13 `.sav` files.
[002-C2](testing/002-preparation-retest-results.md) reached the menu class guard.
To restore .3, close the game
and restore `Scripts\campaign_state.lua` first, then `Scripts\main.lua`, from
the .3 rollback directory.

**Prior update:** `0.0.2-poc02.3` was installed with **fifteen** Lua files in
`Mods\RockayTogetherPOC01\Scripts`. The manifest is
`.local/deployments/poc02-preparation-slots-installed.json`. The executable,
framework, settings and activation matched before and after deployment. The .2
scripts and 002-B log are in `.local/deployments/poc02-before-preparation-slots/`.
The latest verified backup has 128 files, 765,397 bytes and 13 `.sav` files.
[002-C](testing/002-preparation-slots-results.md) stopped at the metadata cap.
To restore .2, close the game and
restore `.2` `Scripts\campaign_state.lua` first, then `Scripts\main.lua`, from
the rollback directory.

**Prior update:** `0.0.2-poc02.2` was installed with **fifteen** Lua files in
the existing `Mods\RockayTogetherPOC01\Scripts` folder. The current manifest is
`.local/deployments/poc02-crew-counts-installed.json`. The executable, framework,
settings and activation hashes match before and after deployment. The .1 scripts,
activation copy and 002-A log are in `.local/deployments/poc02-before-crew-counts/`.
The fresh backup has 127 files, 765,301 bytes and 13 `.sav` files with matching
fingerprints. [002-B](testing/002-crew-counts-results.md) verified both lengths. To restore .1, close the
game and restore `Scripts\campaign_state.lua` first, then `Scripts\main.lua`,
from the `.1` rollback directory. Keep saves and logs local.

**Prior update:** `0.0.2-poc02.1` was installed with **fifteen** Lua files in
the existing `Mods\RockayTogetherPOC01\Scripts` folder. The executable, framework,
settings and activation hashes matched before and after deployment. The .17
scripts, activation copy and final log are preserved in
`.local/deployments/poc02-before-day-balance/`. The current manifest is
`.local/deployments/poc02-day-balance-installed.json`. The fresh backup has
126 files, 765,590 bytes and 13 `.sav` files with matching fingerprints.
[Test 002-A](testing/002-day-balance-results.md) verified the scalar reads. To restore .17,
close the game and restore `Scripts\main.lua` from the .17 rollback directory.
The restored entrypoint does not load `campaign_state.lua`. Save restoration
is untested and unnecessary for script rollback.

**POC 01 baseline:** .17 was installed using the same **fourteen** Lua files.
Hashes verified; EXE/framework/settings/activation unchanged. .16 scripts/final
log/mods.txt: `.local/deployments/poc01-before-priority-capture/`. Fresh stable
backup before 001-L5: 118 files / 739,438 bytes / 13 .sav. The completed
[001-L5 log](experiments/001-priority-capture-results.md) is preserved. A fresh
120-file hash-verified backup preceded [001-N4](experiments/001-stock-pair-confirmation-results.md).
The original `mods.txt` was restored after [001-R1](experiments/001-disabled-save-control-results.md).
The 122-file control backup is retained. A verified 125-file backup preceded
the successful [001-N5](experiments/001-gas-station-lobby-results.md) capture.
Save restoration remains untested.
Rollback with game closed restores .16 Scripts, main.lua last; no module deletion.

**Prior update:** .16 is installed using all **fourteen** Scripts/*.lua files.
Fourteen source/install/manifest hashes match; EXE/framework/activation/settings
unchanged. .15 Scripts/mods.txt and preserved 001-L3 log are under
`.local/deployments/poc01-before-event-capture/`. Fresh stable verified backup:
117 files / 745,082 bytes / 13 .sav; restoration untested. F9 arms the existing
five counters plus bounded queued snapshots; no automatic registration or direct
argument reads. New event-timed behavior NOT_RUN; follow [001-L4](experiments/001-event-capture.md).
Rollback with game closed: restore .15 Scripts, main.lua last, then remove only
event_capture.lua. Exit normally after capture/detach; preserve log before relaunch.

**Prior update:** .15 is installed using all **thirteen** Scripts/*.lua files.
Thirteen source/install/manifest hashes match; EXE/framework/activation/settings
unchanged. .14 Scripts/mods.txt and its preserved 001-L2 log are under
`.local/deployments/poc01-before-script-observer/`. Fresh stable hash-matched
backup: 116 files / 750,662 bytes / 13 .sav; restoration untested. F9 now controls
five script helpers; it still does not auto-arm. Runtime delivery NOT_RUN; next
[001-L3](experiments/001-script-observer.md). Rollback with game closed: restore
.14 Scripts, main.lua last, then remove only script_observer.lua. No save restore.

**Prior update:** .14 is installed using all **twelve** Scripts/*.lua files.
Twelve source/install/manifest hashes match, EXE/framework/settings/activation
unchanged. .13 rollback and preserved 001-L1 log are under
`.local/deployments/poc01-before-host-observer/`. Fresh backup: 115 files /
755,901 bytes / 13 .sav, stable and hash-matched; restoration untested.
Next: [001-L2](experiments/001-host-observer.md). F9 is opt-in arm/detach for a
count-only Blueprint observer; F8 retains the batch. Runtime hook NOT_RUN.
Rollback with game closed: restore .13 Scripts, main.lua last, then remove only
host_observer.lua. Do not hot reload or automatically restore saves.

**Prior update:** .13 is installed using all **eleven** Scripts/*.lua files.
Eleven source/install/manifest hashes match, with game/framework/settings and
activation unchanged. Prior .12 scripts/log/mods.txt are retained under
`.local/deployments/poc01-before-launch-contract/`. A fresh save backup has 114
hash-matched files / 762,170 bytes / 13 .sav; restoration remains untested.
The [001-L1 capture](experiments/001-launch-contract-results.md) now observes all
four launch owners/raw flags, six stages/zero diagnostic errors. No repeat capture
or restart requested; hook/argument behavior remains unexercised. For rollback restore .12
Scripts with main.lua last, then remove only launch_contract.lua while game is
closed. Historical file counts/BOOT examples below describe prior revisions.

Prepared 2026-11-25 for UE4SS-CB **3.0.1 Patch 4**. Archive layout and settings
have been inspected. The loader installation below was executed and all 22 staged
file hashes were checked. Vanilla main-menu startup is confirmed by the maintainer.
One loader-only main-menu run completed and its log reached the event loop without
reported errors. The POC activation steps have now been executed; its startup and
scan checks remain pending. Steam build 25106786 and the executable location below
are confirmed. The procedure below also documents fresh installation/rollback.
No production mod, co-op feature or supported game build is available.

## 1. Establish the game and save baseline

1. Install the Steam edition normally. In Steam → Library → Crime Boss →
   Properties → Installed Files → Browse, record the game root locally. Under it,
   locate `CrimeBoss\Binaries\Win64` and confirm the actual game executable exists.
   Do not install into the root launcher directory. If this layout differs, stop
   and return a sanitized file listing; do not guess another injection location.
2. Record game version, Steam build ID, Windows version and executable filename.
   Find the matching `appmanifest_*.acf` in that Steam library's `steamapps` folder
   by its `installdir` value. Return only appid/name/buildid/installdir fields;
   omit LastOwner/account fields. The matching manifest was not available here.
   Compute executable hash locally with `Get-FileHash -LiteralPath '<exe>' -Algorithm SHA256`.
3. Before creating a test campaign, locate existing campaign **and profile** save
   roots. Their authoritative locations are currently unknown. Candidate locations
   to inspect manually are `<game root>\CrimeBoss\Saved\SaveGames`,
   `%LOCALAPPDATA%\CrimeBoss\Saved\SaveGames`, and Steam's per-account userdata
   for the identified appid. These are search leads, not verified save paths.
   The default residual install folder has a Saved/SaveGames directory, which is
   not proof it is the active save root. Keep account IDs and real paths private.
4. Exit the game and let Steam finish synchronization. Copy every relevant existing
   save/profile directory to a dated backup outside the game and repository.
   Compare file counts and hashes with the source; never overwrite the source to
   test restoration now. If Steam Cloud is enabled, record its state and ensure
   synchronization will not replace the backup or experimental files. Do not delete
   remote saves or accept ambiguous Cloud conflict dialogs.
5. Use a new disposable campaign; never select a valued campaign for experiments.
   If save isolation/backups cannot be established, limit testing to the main menu.
   Verify actual restore with the game/Cloud closed before any later write experiment.
6. With no framework/mods, record startup/menu behavior. On disposable data only,
   establish a vanilla campaign mission → results → save/reload baseline. Ordinary
   private lobby creation may be tested solo if supported. Record any standard
   game/profile progression; the diagnostic cannot prevent vanilla autosaves.

## 2. Install only the candidate framework

1. Download UE4SS-CB from [the distribution](https://modworkshop.net/mod/47749).
   Expected label: **3.0.1 Patch 4**. Record archive name/hash. The inspected hash is
   in [compatibility](compatibility.md). If the version/hash changes, inspect and
   record the changed layout/settings before using these instructions.
2. Exit the game. If a loader/proxy is already present (`dwmapi.dll`, `UE4SS.dll`,
   `xinput1_3.dll`, or `ue4ss/`), stop and inventory it; do not overwrite or mix
   loaders. The archive changelog warns old xinput loaders can crash newer installs.
3. Extract this archive into the confirmed `CrimeBoss\Binaries\Win64` directory.
   The inspected archive has this **flat** layout:

   ```text
   CrimeBoss/Binaries/Win64/
     <actual game executable>
     dwmapi.dll
     UE4SS.dll
     UE4SS-settings.ini
     Mods/
       mods.txt
       ...bundled utility mod directories...
   ```

   Do not add an extra `ue4ss/` directory for this archive. Leave README/changelog
   in place or retain them with your downloaded archive for dependency instructions.
4. Back up supplied `Mods/mods.txt` outside the active Mods folder. For the first
   loader-only run, edit every supplied `: 1` entry to `: 0`. Confirm there are no
   other user mods or `enabled.txt` markers. In the inspected archive the entries are:

   ```text
   CheatManagerEnablerMod : 0
   ActorDumperMod : 0
   ConsoleCommandsMod : 0
   ConsoleEnablerMod : 0
   SplitScreenMod : 0
   LineTraceMod : 0
   BPModLoaderMod : 0
   BPML_GenericFunctions : 0
   jsbLuaProfilerMod : 0
   Keybinds : 0
   ```

5. Keep supplied `ConsoleEnabled`, `GuiConsoleEnabled`, `GuiConsoleVisible`,
   `EnableHotReloadSystem`, `LoadAllAssetsBeforeDumpingObjects` and
   `LoadAllAssetsBeforeGeneratingCXXHeaders` at **0**. Keep engine-version overrides
   blank. Do not change hooks/offsets or enable console/cheat utilities for this POC.
6. Launch normally through Steam; stay in menu. Locate the newly created UE4SS log
   and confirm a loader initialization banner with no fatal errors. Its location
   was observed on build 25106786 as `CrimeBoss\Binaries\Win64\UE4SS.log`, beside
   `UE4SS.dll`. For a changed framework/layout, inspect newly modified logs if absent.
   A missing log or loader crash is a stop condition; return evidence and do not
   try arbitrary hook/settings fixes. Exit and preserve the log before next launch.

## 3. Activate the isolated POC

1. With the game closed, copy this repository folder:
   `poc\01_runtime_access\RockayTogetherPOC01` into the verified `Win64\Mods`.
   Confirm exactly `Mods\RockayTogetherPOC01\Scripts\main.lua` and
   `Scripts\runtime_access.lua`; no doubled folder nesting. Copy no `.local/` files.
2. Add exactly one line to `Mods/mods.txt`:

   ```text
   RockayTogetherPOC01 : 1
   ```

   No `enabled.txt` is needed for this explicit activation. Leave built-in utility
   mods disabled. Record source hashes, for example from this repository root:

   ```powershell
   Get-FileHash poc/01_runtime_access/RockayTogetherPOC01/Scripts/*.lua -Algorithm SHA256
   ```

3. Launch, remain at main menu, and inspect the framework log:

   ```text
   [RTPOC01] BOOT version=0.0.1-poc01 lua=<actual version>
   [RTPOC01] READY CTRL+ALT+F8 scans names only; native traversal has no hard time bound
   ```

   `BOOT` alone is not success; `DISABLED` reports a missing capability or conflict.
4. With game focused and no travel/loading active, press **CTRL+ALT+F8 once**.
   Expect `QUEUED`, `BEGIN scan=1`, up to 240 `NAME` rows and one `END` summary.
   Record wall-clock hitch and `cpu_ms`. `PARTIAL` is valid probe output but incomplete
   evidence; no listed name is proof of safe invocation. Never press repeatedly.
5. If `QUEUED` lacks `BEGIN/END` after 10 seconds in a responsive menu, do not retry;
   exit and return the log. A native stall may prevent logging the end marker.
   Stop at any crash, freeze, input issue, error, unexpected save/profile change,
   or visible hitch over one second. Do not continue to campaign captures after that.
6. Follow [session 001](experiments/POC-01.md) for the staged solo captures.

## 4. Update, deactivate and uninstall

Exit the whole game before changing files; do not hot reload. For a POC update,
back up its two Lua files, replace those only and record hashes. For deactivation,
set `RockayTogetherPOC01 : 0` and restart. Check there is no enabled.txt override
and no new BOOT marker in the fresh run. Remove only its directory when uninstalled.

To remove a freshly installed framework, close the game, preserve logs and remove
only files listed in that downloaded archive that you added; restore any backed-up
configuration. If other mods/loader files predated the experiment, restore their
known prior setup instead of deleting shared directories. Do not remove game files
or saves. Launch vanilla and verify behavior. A launcher file verification is not
a substitute for removing added proxy DLLs.

POC 01 has no mod-generated save writes to undo. If game/profile state is unexpected,
stop and preserve evidence. Any save restoration must use the verified backup roots
with game/Cloud synchronization stopped; do not blindly overwrite a live save.

## Current targeted revision

The installed entrypoint was updated to 0.0.1-poc01.1 after broad menu captures. Copy all **three** Lua files from Scripts, including metadata.lua. The former two-file instructions and BOOT/READY examples above describe the original probe. Current BOOT identifies `0.0.1-poc01.1 mode=metadata`; READY describes targeted metadata. CTRL+ALT+F8 now emits META_* rows rather than NAME rows. Follow [targeted run instructions](experiments/001-targeted-metadata.md); use menu only until reviewed.

Targeted repair revision: 0.0.1-poc01.2 replaces 0.0.1-poc01.1 after the first metadata capture failed. Same key and limits. BOOT must identify 0.0.1-poc01.2 for the retest. Close game before updating; do not hot reload or keep retrying a disabled probe.

## Temporary SDK export mode

For [test 001-S](experiments/001-sdk-declarations.md), only Keybinds is enabled and its configuration contains only CXXHeaderGenerator (CTRL+H). POC .3 is disabled for this run. Previous activation/script/settings and log are backed up before deployment. No other utility, console, asset preloading or hot reload is enabled. Press CTRL+H once at menu; keep raw generated headers local; restore prior activation with game closed after collection.

## Observed save root and instance revision

On this installation, saves/configuration are under `%USERPROFILE%\Saved Games\CrimeBoss`; 13 .sav files were observed there. Install-folder SaveGames contains only steam_autocloud.vdf and is insufficient for backup. A local pre-campaign-001 backup copies all 93 files and matches every source hash; no restore was attempted. Cloud/slot mapping remains unverified.

Current prepared revision .4 adds instances.lua (four Lua files total). CTRL+ALT+F8 now requests instance names/classes, not static field metadata. Expect BOOT .4 mode=instances and INSTANCE_* output. SDK-only mode is finished and disabled. Follow experiments/001-instance-candidates.md for the first menu test.

## Resumable instance revision .5

Same four Lua files and CTRL+ALT+F8 key. main.lua and instances.lua change; each press resumes numeric cursor with fresh object lookups, at most three targets and unchanged soft budget. Follow experiments/001-resumable-instances.md; maintain same private-lobby UI during batch. Timing qualification is documented in 001-I2.

Latest protection snapshot: `.local/backups/pre-campaign-002-2026-11-26/CrimeBoss/` (101 files / 735,334 bytes, including 13 .sav); all source/copy hashes matched while game closed. No restoration performed. The next test continues the maintainer-confirmed existing disposable campaign; do not create or overwrite slots.

## Current single-trigger .6 procedure

Future captures require **one CTRL+ALT+F8 press**, then 15 seconds with UI unchanged. The automatic chain preserves per-window limits and stops after one cycle. Earlier multi-press steps are historical .4/.5 reproductions. BOOT must identify .6; inspect final INSTANCE_CYCLE_END, not just an intermediate window END. Initial native timer smoke test is menu only; city-map evidence already collected. No hot reload; game closed before installation/update.

Owned-job .7 rollback: with game closed, restore the four .6 Lua files from local
`.local/deployments/poc01-before-owned-job/Scripts/` into the installed Scripts
folder and remove only the added owned_job.lua if desired. Restore main.lua last.
Or disable RockayTogetherPOC01 in Mods/mods.txt. No save restoration is involved.
Deployment manifest: `.local/deployments/poc01-owned-job-installed.json`. Prior
scripts/log/activation are preserved under the rollback directory.
