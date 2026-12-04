"""Apply Dana opening-question and controlled ground-jump adapters to pinned Glitch."""
from pathlib import Path
import sys
import json
from dana_opening import OPENING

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
    opening_api = [
        ('local show_single_speech = function', '''local dana_opening_tree = "glitch:after_dump"
local dana_opening_sessions = {}

local function stop_dana_opening(name)
    local active = dana_opening_sessions[name]
    dana_opening_sessions[name] = nil
    if active and active.sound then minetest.sound_stop(active.sound) end
end

minetest.register_on_leaveplayer(function(player)
    stop_dana_opening(player:get_player_name())
end)

local show_single_speech = function'''),
        ('\tlocal speaker = glitch_dialog.registered_speakers[speech.speaker]', '''    if dialogtree_id == dana_opening_tree then
        buttons = "set_focus[dialog_continue]"..
            "button[0.5,6.5;5.25,0.7;dialog_continue;"..
            (dialogtree.speeches[speech_id + 1] and "ادامه داستان" or "تمرین اول").."]"..
            "button[6.25,6.5;5.25,0.7;dana_skip;شروع بازی]"
    end
\tlocal speaker = glitch_dialog.registered_speakers[speech.speaker]'''),
        ('\tminetest.show_formspec(player:get_player_name(), formname, form)', '''    local name = player:get_player_name()
    if dialogtree_id == dana_opening_tree then
        local active = dana_opening_sessions[name]
        if not active or active.form ~= formname then
            stop_dana_opening(name)
            dana_opening_sessions[name] = {
                form = formname,
                sound = minetest.sound_play("dana_intro_"..speech_id,
                    {to_player=name, gain=0.9, loop=false}),
            }
        end
    end
    minetest.show_formspec(name, formname, form)'''),
        ('\t-- Applies the speech options.', '''    if dialogtree_id == dana_opening_tree then
        local name = player:get_player_name()
        local active = dana_opening_sessions[name]
        if not active or active.form ~= formname then return true end
        if fields.dana_skip then
            stop_dana_opening(name)
            minetest.close_formspec(name, formname)
            glitch_ambience.set_ambience(player, "music_eerie_mausoleum")
            return true
        end
        if fields.dialog_continue then stop_dana_opening(name) end
    end

\t-- Applies the speech options.'''),
    ]
    for before, after in opening_api:
        assert new.count(before) == 1, before
        new = new.replace(before, after, 1)
    planned = [(dialog, new)]

    for rel, old, new in changes:
        path = root / rel
        source = path.read_text(encoding="utf-8")
        if source.count(old) != 1:
            raise ValueError(f"Unexpected pinned upstream anchor: {rel}")
        source = source.replace(old, new, 1)
        if rel == "mods/glitch_dialog/register.lua":
            start = source.index('glitch_dialog.register_dialogtree("glitch:after_dump", {')
            end = source.index('glitch_dialog.register_dialogtree("glitch:nojump",', start)
            opening = source[start:end]
            import re
            lines = iter(OPENING)
            opening, count = re.subn(r'\t\t\tspeaker = (?:PLA|INF),\n\t\t\ttext = S\([^\n]*\),',
                lambda match: '\t\t\tspeaker = "dana:opening",\n\t\t\ttext = ' +
                json.dumps(next(lines), ensure_ascii=False) + ',', opening)
            assert count == len(OPENING)
            speaker = ('glitch_dialog.register_speaker("dana:opening", {\n'
                       '    name = "روبات دانا", portrait = "dana_robot_face.png",\n'
                       '})\n\n')
            source = source[:start] + speaker + opening + source[end:]
        planned.append((path, source))
    for path, source in planned:
        path.write_text(source, encoding="utf-8")
        print(path.relative_to(root))

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
