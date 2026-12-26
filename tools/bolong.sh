#!/bin/bash
# [SCENE=bab3] tools/bolong.sh <folder> [metres between places] [parts]    looks for holes in the world everywhere the player can stand (game/tests/bolong.gd)
cd "$(dirname "$0")/.."; mkdir -p "$1"; n=${3:-4}; for k in $(seq 0 $((n-1))); do timeout ${LIMIT:-170} xvfb-run -a -s "-screen 0 400x300x24" godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --resolution 192x88 --path game res://lite/${SCENE:-main}.tscn -- bolong "$(realpath "$1")" $k $n ${2:-1.5} > "$1/log_$k" 2>&1 & done; wait
grep -hE "ERROR|gd:[0-9]" "$1"/log_* | grep -v "V-Sync" | sort | uniq -c | head -6 | cut -c1-240; grep -h "bisa diinjak\|SELESAI\|jalan keluar" "$1"/log_*; grep -h "^bolong" "$1"/log_* | sort -k2 -rn -t' ' | head -${TOP:-25}
