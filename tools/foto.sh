#!/bin/bash
# [SCENE=bab2] tools/foto.sh <folder> <list.json> [width x height] [parts]    pictures of chosen moments of the light picture (game/tests/foto.gd), in parts at once
cd "$(dirname "$0")/.."; mkdir -p "$1"; n=${4:-3}; for k in $(seq 0 $((n-1))); do timeout 110 xvfb-run -a -s "-screen 0 ${3:-1200x540}x24" godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution ${3:-1200x540} --path game res://lite/${SCENE:-main}.tscn -- foto "$(realpath "$1")" "$(realpath "$2")" $k $n > "$1/log_$k" 2>&1 & done; wait
grep -hE "ERROR|gd:[0-9]" "$1"/log_* | grep -v "V-Sync" | sort | uniq -c | head -12 | cut -c1-240
