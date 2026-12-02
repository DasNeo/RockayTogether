# Test 002-F results — Career cache presence and slot match

- Date / revision: 2026-11-27, `0.0.2-poc02.10`. No Git metadata.
- Environment: Steam 25106786, UE4SS-CB d935b5b, Lua 5.4, one local player.
- Actual result: **Pass for cache qualification and the menu control.**
  The campaign cache was filled, its slot matched, and the ID field was populated.
- Evidence: `.local/evidence/002-career-cache-2026-11-27-UE4SS.log`,
  37,167 bytes, SHA256 `ACD8A0D5C9C9DF955DA03F4B01A9F6AA19A8B82D18937644F10B3E1F9005EDEA`.

All 12 stage pairs and both batches completed. No busy, diagnostic error or
framework Error/Fatal marker appeared. The fresh menu reported `NO_CAMPAIGN`
and emitted no career JSON. The map qualified `OwningGameInstance`, the owned
save manager, `CachedCareerSave` and the mapped `SaveData_Career` struct.
The stage took 18 ms at the menu and 22 ms on the map. The map row was:

```json
{"schema":1,"filled":true,"configured_slot_present":true,"cached_slot_present":true,"slot_match":true,"persistent_id_present":true}
```

The log emitted no raw save identifier strings. The slot comparison and ID
presence are observations in one process and one campaign. Lifetime, freshness
and identity scope remain open. All 13 `.sav` paths remained present. Six
hashes changed at the same paths as the
[disabled control](../experiments/001-disabled-save-control-results.md).
Save semantics and attribution remain unverified.

Follow-up: compare `MetaPersistentId` across the career, account and quickplay
caches in the same qualified save manager. [002-G results](002-id-scope-results.md).
