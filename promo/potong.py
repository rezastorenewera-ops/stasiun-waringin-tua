"""Assemble the Godot plates with the existing ambience, props and footsteps."""
from pathlib import Path
from subprocess import run
import sys

root = Path(__file__).resolve().parents[1]
frames = Path(sys.argv[1]).resolve()
output = Path(sys.argv[2]).resolve()
if not all((frames / f'{i:04d}.jpg').is_file() for i in range(690)):
    raise SystemExit("Incomplete plates")
cmd = ['ffmpeg','-loglevel','error','-n','-framerate','24','-i',str(frames/'%04d.jpg')]
layers = []

def cue(name, at, duration, db, fade_in=.025, fade_out=.12, offset=0):
    cmd.extend(['-ss',str(offset),'-t',str(duration),'-i',f'game/audio/{name}.wav'])
    i = len(layers)+1
    layers.append(f'[{i}:a]aresample=48000,aformat=channel_layouts=stereo,volume={db}dB,afade=in:d={fade_in},afade=out:st={duration-fade_out}:d={fade_out},adelay={round(at*1000)}:all=1[a{i}]')

cue('rain_yard',0,3.58,1,.32,.58,5)
cue('rain_inside',2.9,4.05,-7,.6,.46)
cue('ketuk',3.42,1.4,0)
cue('klakson',5.95,3.6,-7,.45,.72)
cue('kereta',6.15,5.48,-4,.66,1.24)
cue('rain_yard',6.23,12.65,-1,.42,1.04,1.8)
cue('rain_roof',10.45,8.2,-4,.91,.68,1)
for i, t in enumerate([10.95,11.5,12.04,12.6,13.14,13.7,14.24,14.8]):
    cue(f'step_wet_{i}',t,.42,-8,.01,.07)
cue('ketuk',15.56,1.4,-2)
cue('saklar',17.08,.25,-4)
cue('rain_inside',17.26,7.48,-6,.73,.27,2)
cue('telepon',18.44,4,-5)
cue('telepon',22.44,1.21,-6,.01,.075)
cue('telepon_angkat',23.65,.6,-3,.01,.16)
cue('rain_yard',24.93,3.82,-2,.39,.92,12)
cue('ketuk',26.34,1.4,-4)
mix = ''.join(f'[a{i+1}]' for i in range(len(layers)))
filters = ';'.join(layers+[mix+f'amix=inputs={len(layers)}:normalize=0:duration=longest,alimiter=limit=0.81:level=0:latency=1[mix]'])
video = ("scale=1080:1920:flags=lanczos:out_color_matrix=bt709,setsar=1,"
         "eq=contrast=1.015:saturation=0.91:gamma=1.075,fade=in:d=0.24,"
         "fade=out:st=24.47:d=0.28:enable='lt(t,24.75)',fade=in:st=24.75:d=0.56:enable='gte(t,24.75)',"
         "ass=promo/prolog.ass:fontsdir=game/ui/fonts,fade=out:st=28.15:d=0.60,format=yuv420p")
cmd.extend(['-filter_complex_threads','2','-filter_complex',filters,'-map','0:v','-map','[mix]','-vf',video,
            '-c:v','libx264','-threads','2','-preset','veryfast','-crf','16','-color_primaries','bt709',
            '-colorspace','bt709','-color_trc','bt709','-c:a','aac','-b:a','192k','-movflags','+faststart',
            '-metadata','title=Stasiun Waringin Tua — Prolog',str(output)])
run(cmd,cwd=root,check=True)
