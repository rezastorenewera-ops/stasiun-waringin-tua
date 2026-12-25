#!/bin/bash
# the game uses the film's own textures and shaders: copy them over (git stores identical files once)
cd "$(dirname "$0")/.."; mkdir -p game/textures game/shaders game/assets
cp -u godot/textures/*.png godot/textures/*.jpg godot/textures/*.import game/textures/; cp -u godot/assets/rain_height.bin game/assets/
for s in chr_flat chr_gear drip glow leaf mist rain sign splash torch_glass beam world_flat world_floor world_floor_indoor world_solid world_wall grade; do cp -u godot/shaders/$s.gdshader godot/shaders/$s.gdshader.uid game/shaders/ 2>/dev/null || cp -u godot/shaders/$s.gdshader game/shaders/; done
# colour maps: BC7, a quarter of the memory; measured against the originals by game/tools/check_bc7.gd
sed -i 's#^compress/mode=0#compress/mode=2#; s#^compress/high_quality=false#compress/high_quality=true#' game/textures/*_col.{png,jpg}.import
# sizes that are not a multiple of four would be stretched first: these stay as they are
python3 - <<'P'
import glob; from PIL import Image
for f in glob.glob('game/textures/*_col.png')+glob.glob('game/textures/*_col.jpg'):
    if any(x%4 for x in Image.open(f).size): p=f+'.import'; s=open(p).read(); open(p,'w').write(s.replace('compress/mode=2','compress/mode=0').replace('high_quality=true','high_quality=false')); print('lossless',f)
P
