#!/bin/bash
# tools/build_dunia.sh <world> <chapter> <shader variant>    buffers of blender/h10_dunia.py -> res://lite/<world>.tscn, res://lite/bab<chapter>.tscn (run tools/build_lite.sh first)
cd "$(dirname "$0")/.."; B() { timeout ${LIMIT:-150} xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy --path game -s res://tools/build_dunia.gd -- "$@" 2>&1 | grep -vE "^$|eaked|~Dependency|resources still|at: (clear|cleanup)|V-Sync|Godot Engine|OpenGL API"; }
B varian "$1" "$2" "$3"; B "$PWD/work/dunia/$1" "$1" "$2" "$3"
