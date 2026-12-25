#!/bin/bash
# tools/shot.sh OUTDIR t... [scale=.5] [warm=6] [Node:prop=value]   quick look at single moments through the real engine
D=$1; shift; mkdir -p "$D"; cd "$(dirname "$0")/.."
timeout ${LIMIT:-110} xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver vulkan --audio-driver Dummy -- stills "$D" "$@" 2>&1 | grep -vE "^$|Leaked|~Dependency|Godot Engine|Vulkan 1" 
