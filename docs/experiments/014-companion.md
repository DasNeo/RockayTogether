# 014 — Minimal companion (host → guest career, guest swap and restore)

Issue #3 (A2, A4). Timebox: one solo session to build, then one game check per side.

## Goal

A small Windows app that sends the host's career to the guest after every change and keeps the
guest's own career safe. Transport decision (maintainer, 2026-12-06): **direct TCP**, no relay, no
Steam networking. UI: WPF, MVVM (CommunityToolkit.Mvvm), MaterialDesignThemes.

**Pass:** on one PC with two save folders, a change to the host's career file reaches the guest's
slot, and the guest's own career comes back afterwards. In game: the guest's map mirrors the host's
career without manual file copies.

## What was built

`companion/` (.NET 10, `RockayCompanion.slnx`):

- `RockayCompanion.Core`: `FrameCodec` (type byte + int32 length), `HostLink` (listens, up to three guests (a heist holds four players), each with its own send lock,
  session code checked first, sends the latest career on connect and on every change),
  `GuestLink`, `CareerWatcher` (watches `CareerSlot_SaveName.sav`, 1 s debounce, sends only when
  the hash changes), `SwapJournal` (backs up both career files, journal written last, hash-checked
  restore, survives a crash), `GameBridge` (hands the career to the mod).
- `RockayCompanion`: one window, Host / Join, port, session code, folders, Start / Stop / Restore,
  log. Stopping restores the guest career once the game is closed; a journal left by a crash is
  restored on the next start.

Guest delivery: with the game **closed** the career goes straight into both slot files, so Continue
loads it. With the game **open** the companion writes `Mods\RockayLiveSync\edited.sav` and
`companion\command.txt` (`seq`, `op=mirror`). **RockayLiveSync 0.5.0** reads that every second and
runs the F12 full mirror once the campaign map has been up for 5 s, then writes
`companion\ack.txt` (`seq`, `ok`). F12 now returns false on its early aborts so `ok` is honest.

## What happened (offline)

- 17 xunit tests pass, including the solo one-PC test from issue #3 (host save folder → watcher →
  TCP on loopback → guest slot → restore), three guests receiving every career, a fourth refused, a
  leaving guest not affecting the others, wrong code rejected, damaged backup not
  restored.
- The Lua bridge loop, run under Lupa with stubbed UE4SS globals: the seq present at boot is
  skipped, a new seq waits for the map and 5 s, runs once, acks; an aborted mirror acks `ok=false`.
- The app starts and shows its window.

## What happened (game, solo, 2026-12-06) — passed

Setup: game on the campaign map (day 2, cash 179,030), RockayLiveSync 0.5.0. Companion copy 1 as
host on `.local/014-fake-host/SaveGames` (same career, cash 1,179,030); copy 2 as guest on the real
save folder, both over 127.0.0.1.

- First try: copy 1 (host) crashed the moment the guest joined. WPF's "ItemsControl is
  inconsistent with its items source": the window scrolled the log list to a new line before the
  ListBox had seen it. Fixed by deferring the scroll (`fc8d4f0`). The same run showed that both
  copies shared one save folder through `settings.json` (now per mode) and that a restore went to
  whatever folder the window showed (the journal now records its folder). The guest had backed up
  but received nothing, so the real saves were untouched.
- Retry: the guest received the career and the mirror ran; **cash showed 1.18M in game** without a
  reload.
- Live update: copying a 2,179,030-cash career into the host folder sent the career **once** and
  the game showed **2.18M**.
- Restore: Stop on the guest, then quitting the game restored the guest's career. Both career
  files match the companion's backup hash for hash, and the career decodes to day 2, cash 179,030.
  (A comparison with the pre-test backup fails for all six slots: the game rewrites career,
  account and quickplay on Continue and on quit. The companion's own backup, taken at Join, is
  the right reference.)

## Open points from PR #20 (2026-12-06)

- **Army counts:** the guest now reads `playerManagerData.army` / `availableArmy` from the
  received career and writes them to `edited.txt` before asking for the mirror. A C# decoder
  (`CareerSave`) follows the save's layout: the byte array starts with an int32 uncompressed
  length, then the zlib stream. A first version scanned for a zlib header and hit a false match in
  one backup. Checked against 15 real career backups, which give the same values as
  `tools/save-decode.js`, including 25/5, 16/7 and 19/6.
  **Game check passed** (14:27, published 0.2.0 exe, both copies on one PC): fake host career
  with 150 soldiers / 96 available; the guest logged "Soldiers from the host: 150 (available 96)",
  RockayLiveSync logged `F12 army counts sent 150/96` and the top bar showed it without a reload
  (the guest's own career has 25/25). The two runs before this fix had sent the stale hand-written
  30/30 from `edited.txt`. Restore matched the companion's backup hash for hash (25/25, 179,030).
  The host's address line showed `192.168.178.21 (LAN)` only, so a friend outside the house
  needs Tailscale or a forwarded port 27777.
- **Two-PC prep:** the host log lists LAN / Tailscale / public addresses on Start;
  `tools/publish-companion.ps1` builds a 10 MB single exe for the guest (needs the .NET 10
  Desktop Runtime); guest setup is in `docs/installation.md`.

## Next

1. Host side with a real job: one "Career changed"/"Sent career" per save.
2. Friend session 1: real two-PC run, and the guest's return to the map (#12).

Open: the army counts (`edited.txt`) still don't come from the host; the guest's own save is
untouched only if the game is closed before Restore (the app refuses otherwise).
