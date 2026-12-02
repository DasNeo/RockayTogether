# 005 — Is the campaign save encrypted or tied to one account?

2026-12-01. Offline, no game run. Timebox 1 hour.

## Question

Can a host's campaign save be loaded on another PC or Steam account (for the
read-only mirror idea)? Pass: we know the file format, which file holds the
campaign, and whether anything in it binds it to an account.

## What was inspected

Copies of the `.sav` files from `.local/backups/pre-hostkey-2026-11-30/`
(stable, hash-verified backup), plus `metaPersistentId` values from every other
backup in `.local/backups/`. The live `Saved Games\CrimeBoss` folder was only
listed, never opened or written. uesave and Python are not installed, so the
decoding used Node's built-in zlib; the helper is `tools/save-decode.js`.

## Findings

**Not encrypted. Just compressed JSON in a GVAS wrapper.**

1. Every `.sav` is a standard UE 4.27 GVAS file (`GVAS` magic, engine string
   `IGS-4.27Plus`). Its data is `SaveDataCompressedBuffer` (`ArrayProperty`
   of bytes), followed by two plain counters, `SaveCounter` and `LoadCounter`
   (`UInt32Property`), then the usual `None` terminator.
2. That buffer is a 4-byte uncompressed size followed by a plain zlib stream
   (`78 9C`). It inflates to an exact size match; nothing trails it.
3. The inflated data is a 4-byte length prefix plus one UTF-8 JSON document.
   It is readable and editable with any JSON tool.

**Which file holds what** (all in `Saved Games\CrimeBoss\Steam\Saved\SaveGames\`):

| File | Class | Content |
|---|---|---|
| `CareerSlot_SaveName.sav` | `IGS_PaybackSaveGameCareer` | The roguelite campaign: crew, jobs on map, city tiles, turf war, finances, heat, statistics, planning board (~87 KB JSON) |
| `AccountSlot.sav` | `IGS_PaybackSaveGameAccount` | Account-wide progress: unlocks, achievements, codex, settings flags, `activeCampaign` (mode + difficulty), cached player name, analytics/location fields |
| `QuickplaySlot.sav` | `IGS_PaybackSaveGameQuickplay` | Quickplay loadouts and progress |
| `*_old.sav` | same | The game's own previous-write copy |
| `Backup/PatchBackup/*` | same | Game's own copies from version migrations |

**Nothing ties the career to an account.**

- No SteamID64 anywhere (searched raw and inflated bytes for `7656119…` and
  for 64-bit values in the SteamID range), no `steam` string, no account,
  owner, device or platform field in the career JSON.
- The save folder path has no per-user component (`...\CrimeBoss\Steam\...`),
  so a second Steam account on the same PC would already see the same files.
- No checksum or signature. The only opaque field is `metaPersistentId`
  (32 hex chars, from the base `FIGS_SaveData_Base`). It is different in every
  file and changes on most saves of the same career, and it is not an
  MD5/SHA1/SHA256 of the JSON. It looks like a per-write revision ID, not an
  account key or integrity check. Unknown whether the game compares it with
  anything on load; it is the one thing the live test should watch.
- Account-ish data (cached Steam display name, analytics ID, coarse location,
  `blockedPlayerHolders`) lives only in `AccountSlot.sav`, which should not be
  copied to a guest. Those values are personal and stay out of this repo.

## What it means for the MVP

A career save very likely moves to another account by copying the single
`CareerSlot_SaveName.sav`. For a mirror we may not even need file copying: the
host can send the career JSON (inflated ~87 KB, ~12 KB compressed) and the
guest can display or write it.

Risks to check live: whether "Continue campaign" also depends on the guest's
own `AccountSlot.sav` (`activeCampaign`), whether `metaPersistentId` is
checked, and Steam Cloud syncing the copied file into the guest's cloud.

## Cheapest live test (guest, ~10 minutes)

1. Guest closes the game and makes a full copy of their own
   `%USERPROFILE%\Saved Games\CrimeBoss` folder.
2. Copy only the host's `CareerSlot_SaveName.sav` over theirs (keep their
   `AccountSlot.sav`). Also delete or replace their `CareerSlot_SaveName_old.sav`
   so the game cannot fall back to it.
3. Start the game and open the campaign.

Pass: the guest sees the host's day, cash, crew and city map. If the guest has
no active campaign, also note whether Continue is offered; if not, repeat with
the host's career on a guest who has a campaign in progress. Restore the guest's
folder afterwards (Steam Cloud may upload the swapped file in between, which
the restore then overwrites).

A solo shortcut on this PC: edit a harmless value (for example cash) in a copy
of the disposable career with `tools/save-decode.js` plus a re-encoder, swap it
in, and see if the game accepts it. That tests "no integrity check" without a
guest, but not the account question.

## Local edit test (prepared 2026-12-01)

Goal: does the game load a career we decoded, changed and re-encoded? Pass:
the campaign opens on day 2 with cash 1,234,567 (was 169,140).

- Fresh backup of the whole save root, game closed:
  `.local/backups/pre-save-edit-2026-12-01/` (151 files, SHA-256 manifest
  matches the live folder).
- `tools/save-encode.js` rebuilds a `.sav` from JSON using the original as a
  header template. A no-change round trip changes only the two size fields;
  the inflated payload is byte-identical (zlib bytes differ, which is expected).
- Edited file: `.local/save-edit-2026-12-01/CareerSlot_SaveName.sav`, only
  `financeManagerData.balance` changed.
- `tools/save-edit-test.ps1 -Install` copies it over both the career file and
  its `_old` copy (so a rejected file cannot quietly fall back to the
  original); `-Restore` puts all six slot files back from the backup.

Result (2026-12-01, maintainer): **pass.** The game loaded the edited career
and showed 1.23M cash. So there is no hidden integrity check on the career
payload, `metaPersistentId` is not validated against content, and our
decode/encode round trip produces files the game accepts. (The script needed
`-ExecutionPolicy Bypass` to run.) Restore with `-Restore` when done.

## Next step

Run the guest test in the next two-player session. If it passes, the mirror can
ship the career JSON instead of reading live game objects.
