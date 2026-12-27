#!/bin/bash
# tools/export_game.sh <Linux|Windows> <folder>   a folder that can be copied to a player's machine. linux/buat.sh and windows/buat.sh call this.
set -e; cd "$(dirname "$0")/.."; d=$(realpath -m "$2"); rm -rf "$d"; mkdir -p "$d"; e=$([ "$1" = Windows ] && echo .exe || echo .x86_64); v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)
project=game
if [ "${RINGAN:-0}" = 1 ]; then
    # Share the OpenGL story and the desktop texture cache of the Android staging project.
    project=work/android/game
    UJI= android/buat.sh release impor
    cp game/ui/icon.ico "$project/ui/"
    sed -i 's@user://mesin.cfg@user://mesin_ringan.cfg@' "$project/project.godot"
fi
godot --headless --path "$project" --export-release "$1" "$d/StasiunWaringinTua$e"
[ -f "$d/StasiunWaringinTua$e" ] && [ -f "$d/StasiunWaringinTua.pck" ] || { echo "ekspor $1 gagal"; exit 1; }
if [ "${RINGAN:-0}" = 1 ]; then
    echo "Edisi cerita lengkap (OpenGL). Paket ini hanya menyediakan mode ringan." > "$d/BACA_DULU.txt"
    sed -e "s/VERSI/$v/g" -e '/^Mode Sangat Rendah/,/^$/d' -e '/^Butuh Windows/,+1d' "${1,,}/BACA_DULU.txt" >> "$d/BACA_DULU.txt"
else
    sed "s/VERSI/$v/g" "${1,,}/BACA_DULU.txt" > "$d/BACA_DULU.txt"
fi
ls -la "$d"
