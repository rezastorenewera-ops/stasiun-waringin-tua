#!/bin/bash
# rebuild the coat end to end: pattern -> simulation -> UV -> paint -> character package
cd "$(dirname "$0")/.."; python3 blender/s04_garments.py jacket 2>&1 | grep -E "quadri|Error" ; python3 blender/s05_cloth.py jacket && python3 blender/s09_garment_uv.py jacket && python3 blender/s09b_garment_paint.py jacket 4096 && python3 blender/s10_character.py; echo CHARDONE
