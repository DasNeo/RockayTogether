# Test 001-T1 — Targeted metadata iterator failure

- Date / commit / mod version: 2026-11-25; no Git metadata; 0.0.1-poc01.1.
- Game / framework: Steam 25106786; UE4SS-CB runtime 3.0.1 Beta #0 d935b5b; Lua 5.4.
- Environment / player count: solo main menu, only POC enabled.
- Preconditions: prior vanilla/loader/menu scans; metadata-only probe; no campaign
  navigation or mutation requested. No save restoration involved.
- Steps: launch, reach menu, press CTRL+ALT+F8. A later press was rejected because
  the first capture disabled itself. Maintainer reports "no hitch" and later closes game.
- Expected result: metadata capture covers configured targets within limits.
- Actual result: **Fail for full metadata capture**; first lookup/field succeeded,
  then iterator returned an error object of Lua type function. Probe logged ERROR
  and disabled subsequent requests. No crash or hitch reported.
- Evidence: raw `.local/evidence/001-targeted-metadata-failure-UE4SS.log`,
  23,896 bytes, SHA256
  `110647837670264F0010D045CD903BF7ED533B8603E0451C8A7EEF2DD69AC774`.
- Follow-up: 0.0.1-poc01.2 replaces false continuation with nil. Regression model
  fails against prior code and passes after change. Runtime retest required.

Sanitized relevant output (raw timestamps; timezone not established):

```text
18:29:42 BOOT version=0.0.1-poc01.1 mode=metadata lua=Lua 5.4
18:30:13 META_TARGET path=Class /Script/Common_Data.META_BaseMission
18:30:13 META_FIELD owner=/Script/Common_Data.META_BaseMission name=OnMetaMissionExpired base_type=MulticastInlineDelegateProperty
18:30:13 META_END scan=1 status=ERROR found=1 missing=0 fields=1 callbacks=1 truncated=false errors=1 cpu_ms=0.0
18:30:29 DISABLED metadata request rejected; restart after evidence review
```

Error detail was a Lua function object's string representation with a transient
address; raw value remains local. No actionable message or traceback was supplied.
Reported 0.0 ms reflects clock resolution/rounding, not zero execution cost.
Class lookup and first field name/type are Observed, not verified full enumeration.
Unvisited targets remain untested; none is inferred missing.

## Source-supported cause hypothesis and narrow repair

Upstream [LuaUStruct.cpp at d935b5b](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/UE4SS/src/LuaType/LuaUStruct.cpp)
tests a callback boolean using get_bool(2), then discards index 2 on continuation.
Matching [LuaMadeSimple.cpp](https://github.com/UE4SS-RE/RE-UE4SS/blob/d935b5b/deps/first/LuaMadeSimple/src/LuaMadeSimple.cpp)
shows get_bool removes its stack item. A false result therefore enters a second
removal at the same index. Nil continuation skips boolean consumption and matches
the CB archive example's default return. True remains the early-stop result.

Inference: this stack handling explains the failure immediately after our callback
returns false. The banner commit matches the reviewed upstream commit, but fork
binary differences are not excluded. Runtime confirmation of the repair is required;
this is not proof that every iteration failure has the same cause.

No framework binary, native offsets, keybind, targets, limits, scheduling path,
property getters or game logic changed. The only capture behavior change is nil
continuation; BOOT version becomes 0.0.1-poc01.2. All 22 offline cases pass with a
mock iterator that rejects false continuation. The model does not exercise native
Lua stack operations and does not prove installed-fork safety.

Retry: deploy only with game closed; launch menu, press CTRL+ALT+F8 once, wait ten
seconds, stay at menu and report any hitch. Preserve META_* lines and errors.
Stop on ERROR/DISABLED, missing END or instability. Do not enter a campaign yet.
Rollback: disable POC with game closed or restore locally backed-up prior scripts.
