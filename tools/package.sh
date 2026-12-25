#!/bin/bash
# tools/package.sh OUTDIR   zips the Godot project (without its import cache) and the Blender scene with everything it links to
cd "$(dirname "$0")/.."; O=$(realpath -m "$1"); mkdir -p "$O"; R=$(basename "$PWD"); cd ..
rm -f "$O/stasiun_godot.zip" "$O/stasiun_blender.zip"
zip -q -r -6 "$O/stasiun_godot.zip" "$R/godot" "$R/README.md" -x "$R/godot/.godot/*" &
# same folder layout, so both archives can be unpacked on top of each other
zip -q -r -6 "$O/stasiun_blender.zip" "$R/blender" "$R/tools" "$R/shared" "$R/godot/textures" "$R/README.md" -x "*.blend1" "*/__pycache__/*" &
wait; for z in "$O"/stasiun_*.zip; do unzip -tq "$z" && ls -la "$z"; done
