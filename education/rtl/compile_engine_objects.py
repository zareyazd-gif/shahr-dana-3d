#!/usr/bin/env python3
"""Compile the four changed engine translation units, not an app or APK."""
import json, pathlib, shlex, subprocess, sys
build = pathlib.Path(sys.argv[1]).resolve()
wanted = {
    "src/irrlicht_changes/CGUITTFont.cpp",
    "irr/src/CGUIEditBox.cpp",
    "src/gui/guiFormSpecMenu.cpp",
    "src/gui/touchscreenlayout.cpp",
}
entries = json.loads((build / "compile_commands.json").read_text())
targets = {}
for entry in entries:
    path = pathlib.Path(entry["file"]).as_posix()
    for name in wanted:
        if path.endswith("/" + name):
            args = entry.get("arguments") or shlex.split(entry["command"])
            output = pathlib.Path(entry.get("output") or args[args.index("-o") + 1])
            if output.is_absolute():
                output = output.relative_to(build)
            if name in targets:
                raise RuntimeError(f"Ambiguous object target: {name}")
            targets[name] = output.as_posix()
if targets.keys() != wanted:
    raise RuntimeError(f"Missing source targets: {wanted - targets.keys()}")
for name, target in sorted(targets.items()):
    print(f"Compiling {name}: {target}", flush=True)
subprocess.run(["ninja", "-C", str(build), "-j2", *targets.values()], check=True)
for target in targets.values():
    assert (build / target).stat().st_size > 0
print("PASS: four patched engine translation units compiled; no executable or APK requested.")
