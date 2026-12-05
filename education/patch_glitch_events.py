"""Connect educational events and the first-gate pilot to pinned Glitch."""
import sys
from pathlib import Path

# Only verified anchors from the pinned upstream audit. No change to original
# collision, rewards, required electrons or restart decisions.
def hook(kind, expression, indent):
    return (
        indent + "-- Optional Dana event; never block original gameplay.\n"
        + indent + "if dana_education and dana_education.offer_event then\n"
        + indent + "\tpcall(dana_education.offer_event, player, " + repr(kind) + ", " + expression + ")\n"
        + indent + "end\n"
    )

def apply(root):
    changes = [
        ("mods/glitch_entities/level.lua",
         "\tentity.object:remove()\nend",
         "\tentity.object:remove()\n" + hook("treasure", "entity._identifier", "\t") + "end"),
        ("mods/glitch_levels/gateways.lua",
         "\t\t\t\t\t\tglitch_levels.move_to_level(player, dest_level, dest_spawn_no)\n",
         "\t\t\t\t\t\tglitch_levels.move_to_level(player, dest_level, dest_spawn_no)\n" +
         hook("gate", 'current_level .. "," .. tostring(gateway_no)', "\t\t\t\t\t\t")),
        ("mods/glitch_levels/api.lua",
         "glitch_levels.restart_level = function(player, restart_extra_callback, restart_extra_callback_param, spawn_no)\n\tglitch_entities.lose_temp_electrons(player)\n\tlocal current_level = glitch_levels.get_current_level(player)\n",
         "glitch_levels.restart_level = function(player, restart_extra_callback, restart_extra_callback_param, spawn_no)\n\tglitch_entities.lose_temp_electrons(player)\n\tlocal current_level = glitch_levels.get_current_level(player)\n" +
         hook("loss", "current_level", "\t")),
    ]
    planned = []
    for rel, anchor, replacement in changes:
        path = root / rel
        text = path.read_text(encoding="utf-8")
        # The remove/end pair occurs in other entity handlers as well.
        # Restrict the treasure anchor to the audited collection function.
        if rel == "mods/glitch_entities/level.lua":
            start = "local collect_electron = function(player, entity)\n"
            if text.count(start) != 1:
                raise ValueError("Unexpected collect_electron declaration")
            pos = text.index(start)
            end = text.index("\nend", pos) + len("\nend")
            section = text[pos:end]
            if section.count(anchor) != 1 or "Optional Dana event;" in text:
                raise ValueError("Unexpected collect_electron body")
            planned.append((path, text[:pos] + section.replace(anchor,replacement,1) + text[end:]))
            continue
        if "Optional Dana event;" in text or text.count(anchor) != 1:
            raise ValueError(f"Unexpected or already patched upstream structure: {rel}")
        updated = text.replace(anchor,replacement,1)
        if rel == "mods/glitch_levels/gateways.lua":
            gate = "\t\t\t\t\tif can_use then\n"
            assert updated.count(gate) == 1
            updated = updated.replace(gate,
                "\t\t\t\t\tif can_use and dana_education and dana_education.can_use_pilot_gate and " +
                "not dana_education.can_use_pilot_gate(player, current_level, gateway_no) then\n" +
                "\t\t\t\t\t\t-- Dana is showing the remaining questions.\n" +
                "\t\t\t\t\telseif can_use then\n", 1)
        planned.append((path, updated))
    for path,text in planned:
        path.write_text(text,encoding="utf-8")
        print(path.relative_to(root))

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
