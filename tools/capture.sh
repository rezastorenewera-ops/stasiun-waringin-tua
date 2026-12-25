#!/bin/bash
# tools/capture.sh FIRST LAST SUB OUTDIR RAWDIR [scale=..]   render frames through the engine, develop them as they arrive
cd "$(dirname "$0")/.."; F=$1; L=$2; N=$3; O=$4; R=$5; shift 5; mkdir -p "$O" "$R"
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver vulkan --audio-driver Dummy -- capture $F $L $N "$R" "$@" > "$O/engine_$F.log" 2>&1 &
python3 tools/develop.py "$R" "$O" $N $L; wait; echo CAPTURED $F $L
