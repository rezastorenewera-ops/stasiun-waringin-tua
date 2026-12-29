#!/usr/bin/env bash
# Run from an imported Godot project copy, isolated from exports and saves.
set -euo pipefail
cd "$(dirname "$0")/.."
r=$(realpath "${1:?Masukkan direktori kerja berisi game/ yang sudah diimpor}")
test -f "$r/game/.godot/uid_cache.bin"
test "$(realpath "$r/game")" != "$PWD/game"
mkdir -p "$r"/{master,textures,data}
export XDG_DATA_HOME="$r/data"
cp promo/ketukan.gd "$r/game/tests/"
shoot() {
    xvfb-run -a -s "-screen 0 720x1280x24" godot --windowed --path "$r/game" --resolution 630x1120 \
        --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 24 \
        res://lite/main.tscn -- ketukan "$r/master" "$@"
}
shoot 0 1
shoot 4 6 7 8 9 10
shoot 11

# Render the printed artwork onto the surfaces of the desk scene.
echo "<fontconfig><include>/etc/fonts/fonts.conf</include><dir>$PWD/promo/properti</dir></fontconfig>" >"$r/font.conf"
for a in yasin karcis pesan; do
    FONTCONFIG_FILE="$r/font.conf" inkscape "promo/properti/$a.svg" -o "$r/textures/$a.png"
    convert "$r/textures/$a.png" -depth 8 "rgb:$r/textures/$a.rgb"
done
convert game/lite/textures/wood_table_worn_a.png -depth 8 "rgb:$r/textures/kayu.rgb"
bin=$(mktemp)
trap 'unlink "$bin"' EXIT
g++ -std=c++17 -O3 -ffast-math promo/meja.cpp -o "$bin"
insert() {
    (cd "$r" && "$bin" "$1" "$2") | ffmpeg -v error -y -threads 1 -f rawvideo -s 810x1440 -pix_fmt rgb24 \
        -framerate 24 -i - -q:v 1 -threads 1 -start_number 0 "$r/master/2${1}_%03d.jpg"
}
insert 0 83
insert 1 102
python3 promo/sunting.py "$r/master" "$r/Prolog-Tiga-Ketukan.mp4"
