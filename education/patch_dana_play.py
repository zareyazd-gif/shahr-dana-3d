"""Apply Dana opening-question and controlled ground-jump adapters to pinned Glitch."""
from pathlib import Path
import sys

def apply(root):
    changes = [
        ("mods/glitch_player/init.lua",
         '\t-- Disable jumping\n\tplayerphysics.add_physics_factor(player, "jump", "disable_jump", 0)',
         '\t-- Dana: limited normal jump; keep other physics factors and launchpads.\n\tplayerphysics.add_physics_factor(player, "jump", "disable_jump", 0.65)'),
        ("mods/glitch_dialog/init.lua",
         'dofile(minetest.get_modpath("glitch_dialog").."/nojump.lua")',
         '-- Dana supports ordinary jumping; do not register the obsolete no-jump popup.'),
        ("mods/glitch_dialog/register.lua",
         '\t\t\t\t\tglitch_ambience.set_ambience(player, "music_eerie_mausoleum")\n\t\t\t\tend\n\t\t\t\tglitch_logo.show_logo(player, after)',
         '\t\t\t\t\tglitch_ambience.set_ambience(player, "music_eerie_mausoleum")\n'
         '\t\t\t\t\t-- Dana: offer the first question after the opening logo finishes.\n'
         '\t\t\t\t\tif player and player:is_player() and dana_education and dana_education.on_intro_completed then\n'
         '\t\t\t\t\t\tpcall(dana_education.on_intro_completed, player)\n'
         '\t\t\t\t\tend\n'
         '\t\t\t\tend\n\t\t\t\tglitch_logo.show_logo(player, after)'),
    ]
    planned = []
    for rel, old, new in changes:
        path = root / rel
        source = path.read_text(encoding="utf-8")
        if source.count(old) != 1:
            raise ValueError(f"Unexpected pinned upstream anchor: {rel}")
        planned.append((path, source.replace(old, new, 1)))
    for path, source in planned:
        path.write_text(source, encoding="utf-8")
        print(path.relative_to(root))

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
