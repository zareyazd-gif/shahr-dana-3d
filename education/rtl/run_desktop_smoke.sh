#!/usr/bin/env bash
# Run a disposable local game in Xvfb. No user worlds and no APK.
set -euo pipefail
engine="$(realpath "$1")"
proof="$(realpath "$2")"
world="$(mktemp -d)"
trap 'rm -rf "$world"' EXIT
mkdir -p "$world/worldmods/dana_smoke" "$proof"
cp education/rtl/smoke_worldmod.lua "$world/worldmods/dana_smoke/init.lua"
printf 'name = dana_smoke\ndepends = dana_education\n' > "$world/worldmods/dana_smoke/mod.conf"
printf 'gameid = glitch\nbackend = sqlite3\nplayer_backend = sqlite3\nmod_storage_backend = sqlite3\nload_mod_dana_smoke = true\n' > "$world/world.mt"
font=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
cat > "$world/client.conf" <<EOF
screen_w = 1100
screen_h = 700
fullscreen = false
video_driver = opengl
fps_max = 15
language = fa
font_path = $font
font_path_bold = $font
mono_font_path = $font
enable_sound = false
enable_clouds = false
enable_particles = false
keymap_jump = SYSTEM_SCANCODE_44
free_move = false
fast_move = false
EOF
export LIBGL_ALWAYS_SOFTWARE=true
timeout 165 "$engine/bin/luanti" --config "$world/client.conf" --go --world "$world" --gameid glitch --logfile "$proof/game.log" >"$proof/console.log" 2>&1 &
pid=$!
for i in $(seq 1 155); do
    if [ -f "$world/dana-question-ready" ] && [ ! -f "$proof/question.png" ]; then
        import -window root "$proof/question.png"
    fi
    if [ -f "$world/dana-guide-ready" ] && [ ! -f "$proof/guide.png" ]; then
        import -window root "$proof/guide.png"
    fi
    if [ -f "$world/dana-jump-input-ready" ] && [ ! -f "$world/dana-jump-key-sent" ]; then
        win="$(xdotool search --onlyvisible --name 'Luanti' | tail -n1)"
        test -n "$win"
        xdotool windowfocus --sync "$win"
        xdotool keydown space
        sleep 0.35
        xdotool keyup space
        touch "$world/dana-jump-key-sent"
    fi
    if ! kill -0 "$pid" 2>/dev/null; then break; fi
    sleep 1
done
wait "$pid"
test -f "$world/dana-smoke-pass"
test -f "$world/dana-jump-factor-pass"
test -f "$world/dana-jump-motion-pass"
cp "$world/dana-jump-motion.txt" "$proof/jump-motion.txt"
test -f "$world/dana-intro-callback-pass"
test -s "$proof/question.png"
test -s "$proof/guide.png"
echo "PASS: actual Glitch singleplayer, robot entity, real keyboard jump and landing, actual logo callback and guide formspec; screenshots need visual review."
