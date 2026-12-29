#!/usr/bin/env bash
# Run after ketukan.sh, which shoots the common plates and the two desk inserts.
set -eu
cd "$(dirname "$0")/.."
work=$(realpath "${1:?Direktori render ketukan.sh}")
test -f "$work/master/21_101.jpg"
test "$(realpath "$work/game")" != "$PWD/game"
if [ "${2:-}" != mix ]; then
    cp promo/{ambang.gd,malam.gdshader,ketukan.gd} "$work/game/tests/"
    XDG_DATA_HOME="$work/data" xvfb-run -a -s "-screen 0 810x1440x24" godot --windowed \
        --path "$work/game" --resolution 810x1440 --rendering-method gl_compatibility \
        --audio-driver Dummy --fixed-fps 24 res://lite/main.tscn -- ambang "$work/master" 12 13 14 15
fi
# Dissolve the tungsten light into the wet platform. Drop power on knock three.
inkscape promo/ambang.svg -w 560 -o "$work/ambang.png"
ffmpeg -v error -y -filter_complex_threads 2 -framerate 24 -i "$work/master/09_%03d.jpg" \
    -loop 1 -framerate 24 -i "$work/ambang.png" -filter_complex "
    [0:v]scale=810:1440,format=yuv420p,eq=gamma=0.66:saturation=0.6,gblur=sigma=4[bg];
    [1:v]format=yuva420p,split[mark][b];
    [b]pad=810:1440:(ow-iw)/2:(oh-ih)/2:color=black@0,gblur=sigma=20,colorchannelmixer=aa=0.86[bloom];
    [bg][bloom]overlay=0:-40[plate];
    [plate][mark]overlay=(W-w)/2:(H-h)/2-40,eq=eval=frame:gamma='if(lt(n,3),0.56,if(between(n,12,14),0.68,1))':contrast='if(lt(n,3),0.84,1)',fade=out:s=37:n=3" \
    -frames:v 42 -threads 2 -q:v 1 -start_number 0 "$work/master/30_%03d.jpg"
python3 promo/ambang.py "$work/master" "$work/Prolog-Ambang-Interactive.mp4"
