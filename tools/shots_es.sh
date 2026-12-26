#!/bin/bash
# tools/shots_es.sh <folder> <names...>   like shots.sh, but with the phone's own copy of the game (ASTC/ETC2) and an OpenGL ES driver; needs UJI=1 android/buat.sh release impor first
cd "$(dirname "$0")/.."; d=$(realpath -m "$1"); shift; mkdir -p "$d"; R=${RES:-1280x720}; SENTUH=1 timeout ${LIMIT:-280} xvfb-run -a -s "-screen 0 ${R}x24" godot --rendering-method gl_compatibility --rendering-driver opengl3_es --audio-driver Dummy --path work/android/game res://lite/main.tscn --resolution $R -- shots "$d" "$@" 2>&1 | grep -E "ERROR|SCRIPT|gambar|at: .*gd"
