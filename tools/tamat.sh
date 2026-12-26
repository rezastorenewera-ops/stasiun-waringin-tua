#!/bin/bash
# tools/tamat.sh [program]   plays chapter one from the first step to the last word: its parts at the same time, each from the checkpoint before it
cd "$(dirname "$0")/.."; X=("${1:-godot}"); [ -z "$1" ] && X+=(--path game); t=$(mktemp -d); f=0; P=(${PARTS:-1 2 3 4 tangkap})
for k in "${P[@]}"; do (HOME_="$t/$k"; mkdir -p $HOME_; XDG_DATA_HOME=$HOME_ timeout ${LIMIT:-110} "${X[@]}" --headless --rendering-method gl_compatibility res://lite/${SCENE:-main}.tscn -- ${BOT:-tamat} $k > $t/log_$k 2>&1; echo $? > $t/rc_$k) & done; wait
for k in "${P[@]}"; do echo "== bagian $k"; grep -E "^ |SELESAI|SCRIPT ERROR|gd:[0-9]" $t/log_$k | grep -v "RID alloc" | cut -c1-330; [ "$(cat $t/rc_$k)" = 0 ] || { echo "bagian '$k' keluar dengan $(cat $t/rc_$k)"; f=1; }; grep -q "SCRIPT ERROR" $t/log_$k && f=1; done; rm -r $t; exit $f
