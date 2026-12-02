"""Run the Lua mock suite using a workspace-local Lupa install; no game access."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / ".local" / "python"))
try:
    from lupa.lua54 import LuaRuntime
except ImportError:
    raise SystemExit("Missing local Lupa: follow docs/development.md, or run tests/poc01_spec.lua with Lua 5.4.")
import os

os.chdir(root)
lua = LuaRuntime()
print("Offline runtime:", lua.eval("_VERSION"), flush=True)
lua.execute((root / "tests" / "poc01_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "metadata_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "instances_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "autocycle_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "owned_job_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "batch_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "identity_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "quickplay_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "mission_context_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "menu_descriptor_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "launch_contract_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "host_observer_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "script_observer_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "event_capture_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "campaign_state_spec.lua").read_text(encoding="utf-8"))
lua.execute((root / "tests" / "world_network_spec.lua").read_text(encoding="utf-8"))
