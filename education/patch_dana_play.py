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
    # Resolve translated markup for the offline Persian edition before display.
    # This avoids reliance on an OS locale handshake for story text.
    dialog = root / "mods/glitch_dialog/api.lua"
    old = dialog.read_text(encoding="utf-8")
    new = old
    edits = [
        ('local F = minetest.formspec_escape',
         '''local function F(s)
    if minetest.is_singleplayer() then
        s = minetest.get_translated_string("fa", s)
    end
    return minetest.formspec_escape(s)
end'''),
        ('"position[0.5,0.95]"..\n\t\t"anchor[0.5,1]"..',
         '''"position[0.5,0.5]"..
        "anchor[0.5,0.5]"..
        "no_prepend[]bgcolor[#142D42;both;#0D213688]"..
        "style_type[label;textcolor=#F3F8FC]"..
        "style_type[textarea;textcolor=#F3F8FC;border=false]"..
        "style_type[button;bgcolor=#315F8A;textcolor=#FFFFFF;font=bold;border=true]"..'''),
        ('#00FF004F', '#25495F'),
        ('#00FF002F', '#203B50'),
    ]
    for before, after in edits:
        assert new.count(before) == 1, before
        new = new.replace(before, after, 1)
    planned = [(dialog, new)]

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
