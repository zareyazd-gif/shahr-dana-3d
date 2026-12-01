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
