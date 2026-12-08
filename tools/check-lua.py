"""Compile-check the mods' Lua scripts with Lua 5.4 (Lupa), without running them.

Run: <python> -B tools/check-lua.py   (Lupa lives in .local/python; see .local/handoff-runtime.json)
"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / ".local" / "python"))

from lupa import lua54  # noqa: E402

lua = lua54.LuaRuntime()
check = lua.eval('function(src, name) local fn, err = load(src, "=" .. name) return err end')

failed = 0
for path in sorted(ROOT.glob("mvp/*/Scripts/*.lua")):
    err = check(path.read_text(encoding="utf-8"), path.relative_to(ROOT).as_posix())
    if err:
        failed += 1
        print("FAIL", err)
    else:
        print("ok  ", path.relative_to(ROOT).as_posix())
print(lua.eval("_VERSION"))
sys.exit(1 if failed else 0)
