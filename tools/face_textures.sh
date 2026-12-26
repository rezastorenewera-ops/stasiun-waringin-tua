#!/bin/bash
# the face from blender/f01_face.py -> textures of the full picture (2048 is plenty at game distances; the raw character keeps 4096)
cd "$(dirname "$0")/.."; for k in col nrm orm; do convert work/face/face_$k.png -filter Lanczos -resize 2048x2048 PNG24:game/textures/face_$k.png; done; cp work/face/hair.png game/textures/hair_col.png
for k in col nrm orm; do [ -f game/textures/face_$k.png.import ] || sed "s/jacket_$k/face_$k/g; /^uid=/d; /^path/d; /^dest_files/d; /^metadata/,/}/d" game/textures/jacket_$k.png.import > game/textures/face_$k.png.import; done
[ -f game/textures/hair_col.png.import ] || sed "s/jacket_col/hair_col/g; /^uid=/d; /^path/d; /^dest_files/d; /^metadata/,/}/d; s/preserve_alpha_test_coverage=false/preserve_alpha_test_coverage=true/; s/alpha_test_threshold=0.5/alpha_test_threshold=0.34/" game/textures/jacket_col.png.import > game/textures/hair_col.png.import
