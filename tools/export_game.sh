#!/bin/bash
# tools/export_game.sh <Linux|Windows> <folder>   a folder that can be copied to a player's machine
set -e; cd "$(dirname "$0")/.."; d=$(realpath -m "$2"); rm -rf "$d"; mkdir -p "$d"; e=$([ "$1" = Windows ] && echo .exe || echo .x86_64)
xvfb-run -a godot --rendering-driver vulkan --audio-driver Dummy --path game --export-release "$1" "$d/StasiunWaringinTua$e" 2>&1 | grep -vE "^$|^\[|leaked|still in use|at: " | cut -c1-220; cp game/ui/BACA_DULU_$1.txt "$d/BACA_DULU.txt"; ls -la "$d"
