#!/bin/bash
# buffers from blender/h03_export.py -> scenes of the light picture (run tools/build_game.sh first: people, clips and collision come from there)
cd "$(dirname "$0")/.."; timeout ${LIMIT:-150} xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy --path game -s res://tools/build_lite.gd -- "$PWD/work/lite" 2>&1 | grep -vE "^$|eaked|~Dependency|resources still|at: (clear|cleanup)"
