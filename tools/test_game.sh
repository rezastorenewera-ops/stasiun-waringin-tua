#!/bin/bash
# tools/test_game.sh [program]   the three parts of the bot at once (walk and light, camera, menu); without a program it tests the project itself; LITE=1 tests the light picture's scene and the touch controls
cd "$(dirname "$0")/.."; X=("${1:-godot}"); [ -z "$1" ] && X+=(--path game); X+=(--rendering-method $([ -n "$LITE" ] && echo gl_compatibility || echo forward_plus)); t=$(mktemp -d); f=0
P=("" kamera menu); [ -n "$LITE" ] && P+=(sentuh)
for k in "${P[@]}"; do ([ "$k" = sentuh ] && export SENTUH=1; timeout 110 "${X[@]}" --headless $([ -n "$LITE" ] && echo res://lite/main.tscn || echo res://core/main.tscn) -- walkbot $k > $t/log_$k 2>&1; echo $? > $t/rc_$k) & done; wait
for k in "${P[@]}"; do grep -E "^ +ok|GAGAL|SELESAI|SCRIPT ERROR|gd:" $t/log_$k | cut -c1-200; [ "$(cat $t/rc_$k)" = 0 ] || { echo "bagian '$k' keluar dengan $(cat $t/rc_$k)"; f=1; }; grep -q "SCRIPT ERROR" $t/log_$k && f=1; done; rm -r $t; exit $f
