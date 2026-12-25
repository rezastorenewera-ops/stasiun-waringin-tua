#!/bin/bash
# buffers from blender/g05_export.py -> scenes of the game
cd "$(dirname "$0")/.."; timeout ${LIMIT:-500} xvfb-run -a godot --rendering-driver vulkan --audio-driver Dummy --path game -s res://tools/build.gd -- "$PWD/work/game" 2>&1 | grep -vE "^$|eaked|~Dependency|resources still|at: (clear|cleanup)"
