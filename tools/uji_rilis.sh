#!/usr/bin/env bash
# Run after import. Use a private profile per scene, including for the title
# and chapter transitions, which read the non-test save on a real display.
set -euo pipefail
cd "$(dirname "$0")/.."
project=${PROJECT:-game}
reports=$(mktemp -d)
echo "Log uji tersimpan di $reports"
run_scene() {
    local scene=$1 bot=$2 name=$3
    shift 3
    local dir="$reports/$name"
    mkdir -p "$dir"
    local pacing=()
    # Playback bots advance their own simulation clock. Avoid catching up
    # hundreds of seconds of physics on the first frame after a long sweep.
    if [[ $name == pulih || $name == kamera || $name == gerak || $bot == tamat* ]]; then pacing=(--fixed-fps 60); fi
    local touch=0
    if [[ $name == sentuh || $name == pulih ]]; then touch=1; fi
    echo "Menguji $name"
    if ! XDG_DATA_HOME="$dir" SENTUH="$touch" timeout "${LIMIT:-650}" godot --headless \
        "${pacing[@]}" --path "$project" --rendering-method gl_compatibility "res://lite/$scene.tscn" \
        -- "$bot" "$@" >"$dir/log" 2>&1 ||
        ! grep -q 'SELESAI, gagal: 0' "$dir/log" ||
        grep -Eq 'GAGAL|ERROR:|leaked at exit' "$dir/log"; then
        tail -30 "$dir/log"
        return 1
    fi
    grep -c '^  ok' "$dir/log"
}
godot --headless --path "$project" -s res://tests/cek.gd
mkdir -p "$reports/muat"
XDG_DATA_HOME="$reports/muat" timeout "${LIMIT:-650}" godot --headless --fixed-fps 60 --path "$project" \
    --rendering-method gl_compatibility -s res://tests/muat.gd >"$reports/muat/log" 2>&1
grep 'SELESAI, gagal: 0' "$reports/muat/log"
if grep -E 'GAGAL|ERROR:|leaked at exit' "$reports/muat/log"; then exit 1; fi
run_scene main rilis simpan
run_scene main pulih pulih
run_scene main telepon telepon
run_scene main langkah langkah
run_scene main ruang ruang
run_scene main walkbot gerak
for mode in menu sentuh kamera; do run_scene main walkbot "$mode" "$mode"; done
run_scene main tamat bab1
run_scene bab2 tamat2 bab2
run_scene bab3 tamat3 bab3
run_scene bab3 tamat3 pilihan 4
run_scene buruk tamat4 buruk
run_scene penutup tamat4 penutup
run_story() {
    local dir="$reports/warisan"
    mkdir -p "$dir"
    XDG_DATA_HOME="$dir" timeout "${LIMIT:-650}" godot --headless --fixed-fps 60 --path "$project" \
        --rendering-method gl_compatibility -s res://tests/warisan.gd >"$dir/log" 2>&1
    grep "SELESAI, gagal: 0" "$dir/log"
    if grep -E "GAGAL|ERROR:|leaked at exit" "$dir/log"; then exit 1; fi
}
run_story
# Use a virtual display for the actual title, resume and chapter loading path.
mkdir -p "$reports/alih"
XDG_DATA_HOME="$reports/alih" timeout "${LIMIT:-650}" xvfb-run -a godot --path "$project" \
    --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 \
    -s res://tests/alih.gd >"$reports/alih/log" 2>&1
grep 'SELESAI, gagal: 0' "$reports/alih/log"
if grep -E 'GAGAL|ERROR:|leaked at exit' "$reports/alih/log"; then exit 1; fi
