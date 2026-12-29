#!/usr/bin/env bash
# Render the vertical cover directly from the station scene in an imported copy.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(realpath "${1:?Direktori kerja berisi salinan game/ yang sudah diimpor}")
test -f "$work/game/.godot/uid_cache.bin"
test "$(realpath "$work/game")" != "$PWD/game"
mkdir -p "$work/data" "$work/sampul"
cp promo/{sampul,ketukan}.gd "$work/game/tests/"
XDG_DATA_HOME="$work/data" xvfb-run -a -s "-screen 0 1080x1920x24" godot --windowed \
    --path "$work/game" --resolution 1080x1920 --rendering-method gl_compatibility \
    --audio-driver Dummy --fixed-fps 24 res://lite/main.tscn -- sampul "$work/sampul"
