"""Assemble audited game candidate and verify unchanged upstream assets."""
import hashlib, subprocess, sys
from pathlib import Path
from rtl.prepare_smoke_game import *  # executes existing exact game integration
# The imported assembly is intentionally identical to the successful desktop smoke.
allowed = {
    "mods/glitch_sky/init.lua", "mods/glitch_levels/levels.lua",
    "mods/glitch_ambience/init.lua",
    "mods/glitch_entities/level.lua", "mods/glitch_levels/gateways.lua",
    "mods/glitch_levels/api.lua", "mods/glitch_player/init.lua",
    "mods/glitch_dialog/init.lua", "mods/glitch_dialog/register.lua",
    "mods/glitch_dialog/api.lua",
    "mods/glitch_nodes/init.lua", "mods/glitch_inventory_formspec/init.lua",
}
def git(*args):
    return subprocess.check_output(["git","-C",str(game),*args])
changed=set(git("diff","--name-only","-z").decode().strip("\0").split("\0"))
assert changed==allowed,(changed-allowed,allowed-changed)
tracked=git("ls-files","-z").decode().strip("\0").split("\0")
for name in tracked:
    assert (game/name).is_file(),name
locales=list(game.glob("mods/*/locale/*.fa.tr"))
assert len(locales)==13, len(locales)
for path in locales:
    assert path.stat().st_size>0,path
subprocess.run(["git","-C",str(game),"diff","--check"],check=True)
for path in changed:
    subprocess.run(["luac5.1","-p",str(game/path)],check=True)
for path in (game/"mods/dana_education").rglob("*.lua"):
    subprocess.run(["luac5.1","-p",str(path)],check=True)
print("PASS: exact twelve modified upstream files, thirteen Persian catalogs, original tracked files preserved")
