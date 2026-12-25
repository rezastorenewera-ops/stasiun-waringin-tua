#!/bin/bash
# after changing the performance: coat simulation -> character package -> beam hits -> camera -> engine data
cd "$(dirname "$0")/.."; python3 blender/s05_cloth.py jacket | tail -1 && python3 blender/s10_character.py | tail -1 && python3 blender/s12b_rainmap.py | tail -1; python3 blender/s14_camera.py | tail -1; python3 blender/s15_export_godot.py | cut -c1-60; tools/build_godot.sh | grep -E "ERROR|SCRIPT|save"; echo MOTIONDONE
