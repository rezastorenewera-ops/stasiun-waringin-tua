#!/bin/bash
# tools/record.sh <folder> - [frames]   records the played stretch in game/tests/clip.gd: three parts side by side, then the sound
cd "$(dirname "$0")/.."; V=$(realpath -m "$1"); N=${3:-345}; W=${W:-1280}; H=${H:-720}; rm -rf "$V"; mkdir -p "$V"/{a,b,c,s}; P="$V/proj"; mkdir -p "$P"
# the movie writer takes its size from the project, so each size gets a project folder of links with its own override
proj(){ mkdir -p "$P/$1"; for f in game/* game/.godot; do ln -sfn "$PWD/$f" "$P/$1/$(basename "$f")"; done; printf '[display]\nwindow/size/viewport_width=%d\nwindow/size/viewport_height=%d\nwindow/size/mode=0\n' $2 $3 > "$P/$1/override.cfg"; }
proj v $W $H; proj s 320 180
seg(){ xvfb-run -a -s "-screen 0 ${5}x24" godot --rendering-driver vulkan --audio-driver Dummy --path "$P/$4" --resolution $5 --write-movie "$V/$1/f.png" --fixed-fps 24 -- clip $2 $3 > "$V/$1.log" 2>&1; }
A=$((N/3)); B=$((2*N/3)); seg a 0 $A v ${W}x$H & seg b $((A+1)) $B v ${W}x$H & seg c $((B+1)) $N v ${W}x$H & wait; seg s 0 $N s 320x180
ls "$V"/{a,b,c,s} | grep -c png
