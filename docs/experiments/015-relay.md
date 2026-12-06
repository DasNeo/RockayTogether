# 015 — Relay: co-op without port forwarding

Issue #3 (A2). Branch `feature/3-relay` (on top of `feature/3-companion`, PR #20).

## Goal

Players join with a session code only: no IP address, no port forwarding, no VPN. Direct TCP
(014) needs the host to accept incoming connections, which fails behind most home routers and
always behind DS-Lite / carrier-grade NAT. Decision (maintainer, 2026-12-06): a relay that
everyone connects **out** to, built with SignalR on ASP.NET Core. Direct TCP stays as an option
(LAN, Tailscale). Hosting: Azure F1 was planned, but the subscription needs pay-as-you-go after the
30-day trial; the maintainer decided to test locally first and pick a host later.

**Pass:** host and guest on different networks, both with default router settings, play the
014 loop through the relay.

## What was built

- `companion/src/RockayCompanion.Relay` (relay 0.1.0): one hub at `/session`.
  - `CreateSession` returns an 8-character code (31-letter alphabet, about 40 bits).
  - `JoinSession(code)` accepts up to three guests and tells the host, which then sends that
    guest its latest career (`SendCareerTo`).
  - `SendCareer` forwards to the session's guests. Only the host may send.
  - When the host leaves, the session closes and its guests are told.
  - Limits: 200 sessions, 1 MB per career, 30 connects per IP and minute, a connection is closed
    after 5 wrong codes.
  - Nothing is stored; careers pass through memory only and are not logged.
- Companion 0.3.0: `IHostChannel` / `IGuestChannel` with the direct TCP links and the relay
  clients behind them. The window gets **Online** (default) / **Direct**. Online hides address
  and port, and the host's code comes from the relay. The relay address is under Settings,
  default `https://rockay-together-relay.azurewebsites.net`. The swap journal, the game bridge and
  RockayLiveSync are unchanged.
- `tools/deploy-relay.ps1`: creates the resource group, F1 Linux plan and web app (.NET 10,
  WebSockets on, HTTPS only), publishes and deploys, then checks the status page.

## What happened (offline)

- 44 tests pass, 10 of them against the real relay in-process on a local port: code format,
  three guests with late join, typed codes (lower case, dash, spaces), wrong code, fourth guest,
  host leaving, guest leaving, non-host sending, code guessing, session limit.
- The published relay runs as a process; `/` answers and `/session/negotiate` works.

## What happened (game, solo, local relay)

Relay 0.1.0 in its own console on `http://127.0.0.1:5238`, companion 0.3.0 with **Online** and that
relay address, both copies on one PC: host on the fake host folder (150 / 96 soldiers, 1.18M), guest
on the real career (25 / 25, 179,030). Passed:

- The guest joined by code and the map mirrored live: 1.18M and 150 / 96 (`F12 army counts sent
  150/96`).
- A host-side change (`career-2m.sav`) went through the relay and showed 2.18M and 25 / 25.
- Host stopped first, then the guest; after quitting the game the guest's own career was back, hash
  for hash against the companion's backup, and the swap journal was gone.

The maintainer also closed the guest window mid-session and rejoined: the game log shows a second
150/96 mirror at the rejoin. The journal from the first join stayed active while the game ran, so
the backup was not overwritten and the final restore still gave back the guest's own career.

## Cloudflare Tunnel (2026-12-06)

Hosting decision (maintainer): run the relay on the maintainer's PC behind a Cloudflare Tunnel.
GitHub Pages was ruled out (static files only).

- Relay 0.1.1 takes the client IP from `X-Forwarded-For` when the request comes from a loopback
  proxy (`cloudflared`), so the 30-connects-per-minute limit stays per player instead of one
  shared bucket. Test added (45 pass).
- `tools/run-relay-tunnel.ps1`: publishes and starts the relay, then a quick tunnel or a named one.
- `cloudflared` 2026.12.0 installed via winget.
- Check through a quick tunnel (`*.trycloudflare.com`, Frankfurt edge), relay clients from this PC:
  code, lower-case join, late-join career (600 KB) and a live career (900 KB) arrived byte for byte,
  2.3 s in all.
- Snag: the first lookup of the new name came before Cloudflare had published it; the FritzBox
  cached "no such host" for the IPv4 record while 1.1.1.1 answered. A fresh tunnel, used a few
  seconds later, resolved fine.

## Friend run (2026-12-06): passed

Two PCs on different networks, default router settings, relay on the maintainer's PC behind a
quick tunnel (`tools/run-relay-tunnel.ps1`, Frankfurt edge). Host on the maintainer's real career,
guest a friend with companion 0.3.0 (published exe) and RockayLiveSync 0.5.0. Reported by the
maintainer as passed, step for step:

- The guest joined by code; the guest's map mirrored the host's career live, chip 1/3 guests.
- Host side with a real job: after the job, one "Career changed" and one "Sent career … to 1
  guest(s)", and the guest's map updated.
- Host stopped first, the guest was told the session ended; after Stop and quitting the game the
  guest's own career was restored.

This meets the pass condition above and closes the two points moved here from PR #20.

## Next

1. Optional: a fixed relay address (a domain on Cloudflare plus the dashboard tunnel
   `rockaytogether`, already created), then make it the companion's default. Until then the host
   sends the quick-tunnel address with the code.
2. Back to the roadmap (issue #14) for what comes after the campaign map sync.
