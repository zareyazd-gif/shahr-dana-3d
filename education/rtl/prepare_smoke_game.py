"""Assemble a disposable desktop Glitch test candidate, no release modifications."""
import sys,shutil
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from patch_glitch_events import apply as events
from patch_dana_play import apply as play
from patch_glitch_locale import apply as locale
engine=Path(sys.argv[1])
game=engine/"games/glitch"
events(game); play(game); locale(game)
p=game/"mods/glitch_nodes/init.lua"
s=p.read_text()
a='minetest.register_alias("mapgen_stone", "glitch_nodes:solid_flat")'
assert s.count(a)==1 and "mapgen_water_source" not in s
p.write_text(s.replace(a,a+'\nminetest.register_alias("mapgen_water_source", "air")\nminetest.register_alias("mapgen_river_water_source", "air")'))
p=game/"mods/glitch_inventory_formspec/init.lua"
s=p.read_text(); a="y = math.max(y, 3)"
assert s.count(a)==1
p.write_text(s.replace(a,'y = math.max(y, 5)\n\t\t\t\tform = form .. "button[0.25,2.85;2.5,0.8;dana_practice;تمرین درس‌ها]button[0.25,3.8;2.5,0.8;dana_robot;روبات دانا]"'))
shutil.copytree("education/mods/dana_education",game/"mods/dana_education")
