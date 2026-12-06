# 015 — Relay: co-op without port forwarding

Issue #3 (A2). Branch `feature/3-relay` (on top of `feature/3-companion`, PR #20).

## Goal

Players join with a session code only: no IP address, no port forwarding, no VPN. Direct TCP
(014) needs the host to accept incoming connections, which fails behind most home routers and
always behind DS-Lite / carrier-grade NAT. Decision (maintainer, 2026-12-06): a relay that
everyone connects **out** to, built with SignalR on ASP.NET Core, hosted on Azure App Service
Free tier. Direct TCP stays as an option (LAN, Tailscale).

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

## Next

1. Maintainer: install the Azure CLI, `az login`, run `tools/deploy-relay.ps1`.
2. Solo check through the deployed relay: the 014 setup (host and guest copies on one PC, fake
   host folder) with **Online** selected.
3. Friend session: two PCs on different networks, Online, no router changes.

Free tier: the app sleeps when idle (first connect can take tens of seconds), and has daily CPU
and traffic quotas; fine for testing, revisit before handing the companion to other players.
