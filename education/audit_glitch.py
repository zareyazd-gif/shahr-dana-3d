"""Read-only inventory of pinned Glitch integration points, no patching."""
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
mods = root / "mods"
assert mods.is_dir()
print("MOD DIRECTORIES")
for path in sorted(mods.iterdir()):
    if path.is_dir():
        print(path.name)
print("\nWORLD AND MAP DATA")
for path in sorted(root.rglob("*")):
    if path.is_file() and (path.suffix in {".mts", ".we", ".schem", ".sqlite"} or
        re.search(r"sector|level|world|mapgen", path.name, re.I)):
        print(path.relative_to(root))
print("\nLUA EVENT CANDIDATES")
pattern = re.compile(
    r"register_on_(?:dieplayer|respawnplayer|punchnode|dignode)|"
    r"on_(?:rightclick|punch|step|death)|"
    r"\b(?:treasure|collectible|collect|gate|portal|sector|respawn|checkpoint|lose|death|gem|fragment|unlock)\w*",
    re.I,
)
files = sorted(mods.rglob("*.lua"))
assert files, "No Lua modules found"
for path in files:
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    hits = [i for i,line in enumerate(lines) if pattern.search(line)]
    if not hits:
        continue
    print(f"\n--- {path.relative_to(root)} ({len(hits)} matching lines) ---")
    # Keep bounded source excerpts with line numbers, enough to identify actual hooks.
    chosen = set()
    for i in hits[:28]:
        chosen.update(range(max(0,i-2),min(len(lines),i+3)))
    for i in sorted(chosen):
        print(f"{i+1}: {lines[i][:350]}")
print("\nAudit only: no upstream files modified.")

# Device-trial diagnostics: exact source, not assumptions about the map.
print("\nDEVICE TRIAL: MAPGEN AND LOCALIZATION")
print((root / "game.conf").read_text(encoding="utf-8"))
for path in sorted(mods.rglob("*.lua")):
    lines = path.read_text(encoding="utf-8").splitlines()
    hits = [i for i,line in enumerate(lines) if re.search(r"mapgen_|singlenode|set_mapgen_setting",line)]
    if hits:
        print(path.relative_to(root))
        for i in hits:
            print(f"{i+1}: {lines[i]}")
for rel in ("mods/glitch_dialog/init.lua", "mods/glitch_dialog/register.lua",
            "mods/glitch_inventory_formspec/init.lua", "mods/glitch_npcs/init.lua"):
    path = root / rel
    if path.is_file():
        print(f"\n--- DEVICE SOURCE {rel} ---")
        lines = path.read_text(encoding="utf-8").splitlines()
        for i,line in enumerate(lines[:180]):
            print(f"{i+1}: {line}")
print("\nTRANSLATION TEMPLATES")
for p in sorted(mods.rglob("*.pot")):
    print(p.relative_to(root))
    if "glitch_dialog" in p.parts or "glitch_inventory_formspec" in p.parts:
        print(p.read_text(encoding="utf-8")[:18000])
