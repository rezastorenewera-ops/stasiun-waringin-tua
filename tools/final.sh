#!/bin/bash
# tools/final.sh OUTDIR RAWROOT [SUB] [FIRST LAST]   the delivered clip: 930 frames (or a range), 1080p, 180-degree shutter from SUB jittered engine frames; two halves in parallel
cd "$(dirname "$0")/.."; N=${3:-6}; F=${4:-0}; L=${5:-929}; M=$(((F+L)/2)); tools/capture.sh $F $M $N "$1" "$2/a$F" & tools/capture.sh $((M+1)) $L $N "$1" "$2/b$F" & wait; ls "$1"/f*.png | wc -l; echo FINALDONE
