"""Cut at native 24 fps. No motion interpolation. Audio comes from game/audio."""
from pathlib import Path
from subprocess import run
import sys

root = Path(__file__).resolve().parents[1]
frames, output = [Path(a).resolve() for a in sys.argv[1:3]]
# Shot, in, length, exposure and chroma. None = held black.
edit = [
    (0, 6, 36, 1.13, .76), (1, 0, 66, 1.09, .83),
    (20, 0, 83, 1, .82), (21, 0, 102, 1, .81),
    (4, 0, 48, 1.08, .74), (6, 0, 60, 1.16, .89),
    (10, 0, 22, 1.07, .62), (11, 0, 54, 1.02, .58),
    (7, 0, 42, 1.14, .80), (None, 0, 8, 1, 1),
    (8, 2, 10, 1.10, .72), (None, 0, 12, 1, 1),
    (9, 0, 68, .72, .67)
]
fps = 24
end = sum(s[2] for s in edit)/fps
cmd = ['ffmpeg','-loglevel','error','-y']
chains = []
for i,(shot,start,n,gamma,sat) in enumerate(edit):
    if shot is None:
        chains.append(f'color=c=0x030405:s=810x1440:r=24,trim=end_frame={n},setsar=1[v{i}]')
        continue
    for k in range(start,start+n):
        if not (frames / f'{shot:02d}_{k:03d}.jpg').exists():
            raise FileNotFoundError((shot,k))
    cmd.extend(['-threads','1','-framerate','24','-start_number',str(start),'-i',str(frames/f'{shot:02d}_%03d.jpg')])
    idx = sum(a[0] is not None for a in edit[:i])
    effect = ''
    if shot==21: effect=',fade=in:d=0.26,fade=out:st=3.97:d=0.28'
    if shot==20: effect=',fade=out:st=3.12:d=0.34'
    if shot==4: effect=',fade=in:d=0.30'
    if shot==9: effect=',fade=in:d=0.45,fade=out:st=2.12:d=0.70'
    if shot==0: effect=',fade=in:d=0.13'
    chains.append(f'[{idx}:v]trim=end_frame={n},setpts=PTS-STARTPTS,scale=810:1440:flags=lanczos:in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,setsar=1,eq=gamma={gamma}:saturation={sat}{effect}[v{i}]')
picture = ''.join(f'[v{i}]' for i in range(len(edit)))+f'concat=n={len(edit)}:v=1:a=0'
chains += [picture+',fps=24,split[clean][light]',
           '[light]scale=270:480,gblur=sigma=4,scale=810:1440[soft]',
           "[clean][soft]blend=all_expr='A*0.89+B*0.11',scale=1080:1920:flags=lanczos,ass=promo/ketukan.ass:fontsdir=game/ui/fonts,noise=c0s=4:c0f=t+u,format=yuv420p[picture]"]
tracks = []
first_audio = sum(a[0] is not None for a in edit)
def cue(name,t,duration,gain,attack=.012,release=.12,offset=0,fx=''):
    i = len(tracks)
    cmd.extend(['-ss',str(offset),'-t',str(duration),'-i',f'game/audio/{name}.wav' if name != 'peron_malam' else 'game/audio/peron_malam.ogg'])
    chains.append(f'[{first_audio+i}:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,{fx}volume={gain}dB,afade=in:d={attack},afade=out:st={duration-release:.4f}:d={release},adelay={round(t*1000)}:all=1[a{i}]')
    tracks.append(f'[a{i}]')

def knocks(t, gain, through_phone=False):
    # Body, short transients, and the tail reflected off the station wall.
    band = 'highpass=f=240,lowpass=f=2100,' if through_phone else 'lowpass=f=1900,'
    echo = 'aecho=0.85:0.94:58|107|164|260:0.30|0.18|0.11|0.08,'
    cue('ketuk',t,1.4,gain-10,.002,.1,fx='asetrate=23900,aresample=48000,'+band+echo)
    for j,offset in enumerate([0,.38,1.31]):
        vol = gain + [0,-1.5,1][j]
        cue('step_kayu_2',t+offset,.30,vol+5,.002,.07,fx=band+echo)
        cue('his_step_1',t+offset,.27,vol-4,.001,.06,fx=band+echo)
        if not through_phone: cue('thud',t+offset,.46,vol-7,.001,.2)

# Let the first knocks be heard through the rain, not at the walking tempo.
cue('peron_malam',0,15.32,-1,.15,1.1)
cue('rain_yard',0,4.5,-3,.07,.55,6.0)
cue('rain_roof',0,4.28,-4,.08,.44,1)
knocks(.15,0)
cue('dread',0,7.85,-11,.4,1.28,2.5)
for i,t in enumerate([.32,.90,1.53,2.08,2.65,3.19,3.72]):
    cue(f'step_wet_{i}',t,.42,-10 if i<2 else -7,.004,.10)
cue('room_air',3.82,8.51,1,.47,.65)
cue('kertas',4.11,.55,-2)
cue('rain_yard',4.05,7.52,-10,.36,.77,1.7,'lowpass=f=890,')
cue('bow',4.27,7.46,-9,1.0,1.2,6)
cue('kertas',7.43,.55,1,.018,.08)
cue('petir',7.71,4.65,-13,.17,1.0,.12,'lowpass=f=780,')
cue('breath_0',11.23,.54,-8)
cue('rain_roof',11.68,4.85,-4,.51,.54,4)
knocks(12.16,1)
cue('dread',12.67,4.74,-4,.74,.54,9)
cue('his_drag',13.89,.54,-5)
cue('padam',15.16,1.66,-7,.002,.32,fx='lowpass=f=1460,')
cue('filament',15.57,.85,-7)
# Telephone leads the office cut. Cut the bell as the receiver leaves its cradle.
cue('telepon',16.078,1.087,-8,.009,.032,fx='lowpass=f=5700,')
cue('telepon_angkat',17.133,.6,2,.003,.17)
cue('rain_roof',16.38,3.11,-8,.22,.46,5,'lowpass=f=1400,')
cue('telepon_suara',17.55,1.1,-12,.14,.18,.5,'highpass=f=260,lowpass=f=1700,')
knocks(17.74,0,True)
cue('dia_napas',19.42,1.48,-6,.08,.18)
cue('rem',19.42,1.94,-10,.49,.06,2.16)
cue('peron_malam',18.56,6.89,-3,.64,.55,32)
cue('kopling',21.703,1.71,-5,.002,.28)
cue('dia_tangkap',21.715,1.44,-8,.002,.53)
cue('kereta',21.96,3.45,-4,.43,.54,.31)
cue('klakson',22.32,3.11,-17,.30,.73,0,'lowpass=f=1900,')
cue('rain_yard',22.48,end-22.48,-1,.52,.39,4)
chains.append(''.join(tracks)+f'amix=inputs={len(tracks)}:normalize=0:duration=longest,highpass=f=38,volume=3.8dB,alimiter=limit=0.82:level=0:latency=1[mix]')
cmd.extend(['-filter_complex_threads','2','-filter_complex',';'.join(chains),'-map','[picture]','-map','[mix]','-c:v','libx264','-threads','2','-preset','veryfast','-crf','16','-color_primaries','bt709','-colorspace','bt709','-color_trc','bt709','-c:a','aac','-ar','48000','-b:a','192k','-movflags','+faststart','-metadata','title=Stasiun Waringin Tua — Tiga Ketukan',str(output)])
if len(sys.argv) == 4:
    # Keep a previously approved picture stream intact during a sound-only pass.
    audio = cmd[cmd.index('-ss'):cmd.index('-filter_complex_threads')]
    af = ';'.join(chains[len(edit)+3:])
    for i in range(len(tracks)):
        af = af.replace(f'[{first_audio+i}:a]', f'[{1+i}:a]')
    cmd = ['ffmpeg','-loglevel','error','-y','-i',str(Path(sys.argv[3]).resolve()),*audio,
           '-filter_complex',af,'-map','0:v','-map','[mix]','-c:v','copy',
           *cmd[cmd.index('-c:a'):]]
run(cmd,cwd=root,check=True)
