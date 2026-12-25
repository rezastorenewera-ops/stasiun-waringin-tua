#!/bin/bash
# tools/shots.sh <folder> <names...>   stills of the game at set places
cd "$(dirname "$0")/.."; d=$(realpath -m "$1"); shift; mkdir -p "$d"; R=${RES:-1280x720}; timeout ${LIMIT:-280} xvfb-run -a -s "-screen 0 ${R}x24" godot --rendering-driver vulkan --audio-driver Dummy --path game --resolution $R -- shots "$d" "$@" 2>&1 | grep -E "ERROR|SCRIPT|gambar|at: .*gd"
