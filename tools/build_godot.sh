#!/bin/bash
cd "$(dirname "$0")/.."; timeout ${LIMIT:-600} xvfb-run -a godot --rendering-driver vulkan --audio-driver Dummy --path godot -s res://tools/build_scene.gd -- "$PWD/work/gd" 2>&1 | grep -vE "^$|eaked|~Dependency|resources still|at: (clear|cleanup)" 
