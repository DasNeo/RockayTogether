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
- The app starts and shows its window. Not yet tried against the game.

## Next

1. Solo game check (guest side): game open on the campaign map, run a second companion instance as
   host against a copy of another career folder, confirm the mirror runs and `ack.txt` says ok.
2. Host side check: finish a job and see the career sent once (not several times per save).
3. Friend session 1: real two-PC run (needs a forwarded port or a VPN such as Tailscale).

Open: the army counts (`edited.txt`) still don't come from the host; the guest's own save is
untouched only if the game is closed before Restore (the app refuses otherwise).
