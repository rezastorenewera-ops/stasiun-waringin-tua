#!/bin/bash
# tools/export_game.sh <Linux|Windows> <folder>   a folder that can be copied to a player's machine. linux/buat.sh and windows/buat.sh call this.
set -e; cd "$(dirname "$0")/.."; d=$(realpath -m "$2"); rm -rf "$d"; mkdir -p "$d"; e=$([ "$1" = Windows ] && echo .exe || echo .x86_64); v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)
xvfb-run -a godot --rendering-driver vulkan --audio-driver Dummy --path game --export-release "$1" "$d/StasiunWaringinTua$e" 2>&1 | grep -vE "^$|^\[|leaked|still in use|at: " | cut -c1-220 || true
[ -f "$d/StasiunWaringinTua$e" ] && [ -f "$d/StasiunWaringinTua.pck" ] || { echo "ekspor $1 gagal"; exit 1; }
sed "s/VERSI/$v/g" "${1,,}/BACA_DULU.txt" > "$d/BACA_DULU.txt"; ls -la "$d"
