#!/bin/bash
# SCENE=buruk tools/putar.sh <folder> <scene or -> <seconds,...> [width x height]    photographs of a scene that plays by itself (game/tests/putar.gd)
cd "$(dirname "$0")/.."; mkdir -p "$1"; D=$(mktemp -d); XDG_DATA_HOME=$D timeout ${LIMIT:-110} xvfb-run -a -s "-screen 0 ${4:-1000x562}x24" godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution ${4:-1000x562} --path game res://lite/${SCENE:-main}.tscn -- putar "$(realpath "$1")" "$2" "$3" > "$1/log" 2>&1; rm -r "$D"
grep -hE "ERROR|gd:[0-9]" "$1/log" | grep -vE "V-Sync|RID alloc|resources still" | sort | uniq -c | head -8 | cut -c1-240
