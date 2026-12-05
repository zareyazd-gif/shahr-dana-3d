#!/usr/bin/env bash
# Run a disposable local game in Xvfb. No user worlds and no APK.
set -euo pipefail
engine="$(realpath "$1")"
proof="$(realpath "$2")"
world="$(mktemp -d)"
# Preserve diagnostics before the disposable world is removed, even on failure.
cleanup() {
    for f in "$world"/dana-*; do
        [ -f "$f" ] && cp "$f" "$proof/" || true
    done
    if [ -n "${pid:-}" ]; then kill "$pid" 2>/dev/null || true; fi
    rm -rf "$world"
}
trap cleanup EXIT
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
keymap_aux1 = KEY_KEY_E
free_move = false
fast_move = false
EOF
export LIBGL_ALWAYS_SOFTWARE=true
timeout 215 "$engine/bin/luanti" --config "$world/client.conf" --go --world "$world" --gameid glitch --logfile "$proof/game.log" >"$proof/console.log" 2>&1 &
pid=$!
find_window() {
    # The client window title can be the game name or a localized title.
    # Locate the actual luanti process started by timeout, not a title guess.
    client_pid="$(pgrep -P "$pid" -x luanti | head -n1 || true)"
    {
        echo "timeout pid=$pid client pid=$client_pid"
        xdotool search --onlyvisible --name '.*' getwindowname %@ || true
    } >>"$proof/jump-window-diagnostics.txt" 2>&1
    win=""
    if [ -n "$client_pid" ]; then
        win="$(xdotool search --onlyvisible --pid "$client_pid" | tail -n1 || true)"
    fi
    if [ -z "$win" ]; then
        win="$(xdotool search --onlyvisible --name 'Luanti|Glitch|Minetest|شهر دانا' | tail -n1 || true)"
    fi
    if [ -z "$win" ]; then
        echo "Cannot locate game window; see jump-window-diagnostics.txt" >&2
        exit 1
    fi
    echo "Selected window=$win" >>"$proof/jump-window-diagnostics.txt"
    xdotool getwindowname "$win" >>"$proof/jump-window-diagnostics.txt" || true
    xdotool windowfocus --sync "$win"
}
for i in $(seq 1 200); do
    for step in $(seq 1 7); do
        if [ -f "$world/dana-intro-step-$step" ] && [ ! -f "$world/dana-intro-click-$step" ]; then
            find_window
            sleep 0.6
            import -window root "$proof/intro-$step.png"
            # Continue button is focused by the original formspec.
            xdotool key Return
            touch "$world/dana-intro-click-$step"
            break
        fi
    done
    if [ -f "$world/dana-question-ready" ] && [ ! -f "$proof/question.png" ]; then
        import -window root "$proof/question.png"
    fi
    if [ -f "$world/dana-guide-ready" ] && [ ! -f "$proof/guide.png" ]; then
        import -window root "$proof/guide.png"
    fi
    if [ -f "$world/dana-jump-input-ready" ] && [ ! -f "$world/dana-jump-key-sent" ]; then
        find_window
        xdotool keydown space
        sleep 0.35
        xdotool keyup space
        touch "$world/dana-jump-key-sent"
    fi
    for attempt in gate-one-blocked gate-one-pass gate-two-blocked gate-two-pass; do
        if [ -f "$world/dana-$attempt-ready" ] && [ ! -f "$world/dana-$attempt-key-sent" ]; then
            find_window
            xdotool keydown e
            sleep 1.35
            xdotool keyup e
            touch "$world/dana-$attempt-key-sent"
        fi
    done
    for scene in forest mountains; do
        if [ -f "$world/dana-$scene-ready" ] && [ ! -f "$proof/$scene.png" ]; then
            import -window root "$proof/$scene.png"
        fi
    done
    if ! kill -0 "$pid" 2>/dev/null; then break; fi
    sleep 1
done
wait "$pid"
test -f "$world/dana-smoke-pass"
test -f "$world/dana-jump-factor-pass"
test -f "$world/dana-jump-motion-pass"
cp "$world/dana-jump-motion.txt" "$proof/jump-motion.txt"
test -f "$world/dana-intro-callback-pass"
for step in $(seq 1 7); do test -s "$proof/intro-$step.png"; done
test -f "$world/dana-question-emitted"
test -s "$proof/question.png"
test -s "$proof/guide.png"
for gate in one two; do
    test -f "$world/dana-gate-$gate-blocked"
    test -f "$world/dana-gate-$gate-passed"
done
test -s "$proof/forest.png"
test -s "$proof/mountains.png"
# Keep the world and reopen it in a fresh client process.
timeout 45 "$engine/bin/luanti" --config "$world/client.conf" --go --world "$world" --gameid glitch --logfile "$proof/restart.log" >"$proof/restart-console.log" 2>&1
test -f "$world/dana-restart-progress-pass"
echo "PASS: actual Glitch singleplayer, robot entity, real keyboard jump and landing, seven natural intro UI steps, actual question and guide formspec; screenshots need visual review."
