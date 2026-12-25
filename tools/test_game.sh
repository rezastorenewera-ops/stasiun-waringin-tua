#!/bin/bash
# tools/test_game.sh [program]   the three parts of the bot at once (walk and light, camera, menu); without a program it tests the project itself
cd "$(dirname "$0")/.."; X=("${1:-godot}"); [ -z "$1" ] && X+=(--path game); t=$(mktemp -d); f=0
for k in "" kamera menu; do (timeout 110 "${X[@]}" --headless -- walkbot $k > $t/log_$k 2>&1; echo $? > $t/rc_$k) & done; wait
for k in "" kamera menu; do grep -E "^ +ok|GAGAL|SELESAI|SCRIPT ERROR|gd:" $t/log_$k | cut -c1-200; [ "$(cat $t/rc_$k)" = 0 ] || { echo "bagian '$k' keluar dengan $(cat $t/rc_$k)"; f=1; }; done; rm -r $t; exit $f
