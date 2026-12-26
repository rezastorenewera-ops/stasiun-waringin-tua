#!/bin/bash
# meshes -> buffers -> scenes of the light picture, stopping at the first failure.  usage: [LIGHT=1] lite_all.sh [tex]   (tex: small textures too; LIGHT: bake the lamps again, 0.12 for a quick look, 1 for good)
set -e; cd "$(dirname "$0")/.."; python3 blender/h01_meshes.py > work/lite/h01.log 2>&1 || { tail -5 work/lite/h01.log; exit 1; }
[ -z "$LIGHT" ] || python3 blender/h02_light.py $LIGHT > work/lite/h02.log 2>&1 || { tail -5 work/lite/h02.log; exit 1; }
python3 blender/h03_export.py $1 geo > work/lite/h03.log 2>&1 || { tail -5 work/lite/h03.log; exit 1; }
[ -n "$1" ] && timeout 250 godot --headless --path game --import > work/lite/import.log 2>&1
tools/build_lite.sh > work/lite/build.log 2>&1 || true; grep -E "SCRIPT ERROR|SHADER ERROR|Parse" work/lite/build.log && exit 1; grep -E "^pack|tris" work/lite/build.log | cut -c1-110; grep explorer work/lite/h01.log
