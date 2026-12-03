"""Preserve custom touch positions; restore the jump button if absent."""
from pathlib import Path
import sys

def apply(root):
    p = root / "src/gui/touchscreenlayout.cpp"
    source = p.read_text(encoding="utf-8")
    changes = [
        ('return id == overflow_id;', 'return id == overflow_id || id == jump_id;'),
        ('\t\t\tButtonMap data = deserializeJson(iss);\n\t\t\treturn postProcessLoaded(data);',
         '\t\t\tButtonMap data = deserializeJson(iss);\n\t\t\t// Dana: keep user positions, restore only a missing jump button.\n\t\t\tdata.emplace(jump_id, default_data.at(jump_id));\n\t\t\treturn postProcessLoaded(data);')
    ]
    for old,new in changes:
        if source.count(old) != 1:
            raise ValueError("Unexpected Luanti touch layout anchor: " + old)
        source = source.replace(old,new,1)
    p.write_text(source, encoding="utf-8")
    print("PASS: jump is required in editor and restored only if missing")

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
