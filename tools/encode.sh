#!/bin/bash
# tools/encode.sh FRAMEDIR OUT.mp4 [CRF]   930 developed frames + the soundtrack -> 1080p30 H.264, true peak held under -1 dB
cd "$(dirname "$0")/.."; mkdir -p "$(dirname "$2")"
nice -n 5 ffmpeg -hide_banner -loglevel error -y -framerate 30 -i "$1/f%04d.png" -i godot/audio/stasiun_mix.wav -t 31 \
 -vf "scale=in_range=full:out_range=tv:out_color_matrix=bt709:flags=accurate_rnd+full_chroma_int,format=yuv420p" -c:v libx264 -preset slow -crf ${3:-15} -profile:v high -level 4.2 \
 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv -af "volume=-1.6dB" -c:a aac -b:a 256k -movflags +faststart "$2"
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,nb_frames,duration,bit_rate -of csv=p=0 "$2"
