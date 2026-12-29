"""Ambang Interactive, Tiga Ketukan. Numbered shots are 24 fps, including black."""
from pathlib import Path
from subprocess import run
import sys

root = Path(__file__).resolve().parents[1]
frames, output = [Path(a).resolve() for a in sys.argv[1:3]]
# Shot, in, length, gamma, saturation, optical treatment.
edit = [
    (30, 0, 42, .92, .92, ''),
    (None, 0, 6, 1, 1, ''),
    (13, 0, 48, 1.12, .79, ',fade=in:d=0.16'),
    (20, 0, 83, 1.01, .82, ',fade=out:st=3.2:d=0.25'),
    (1, 20, 46, 1.12, .83, ',fade=in:d=0.18'),
    (4, 0, 48, 1.04, .77, ''),
    (6, 0, 60, 1.19, .84, ''),
    (12, 3, 40, .93, .58, ',vignette=PI/4'),
    (21, 11, 90, 1, .84, ',fade=in:d=0.15'),
    (10, 0, 22, 1.08, .65, ''),
    (11, 0, 48, 1.08, .63, ''),
    (14, 0, 35, .82, .55, ',vignette=PI/4,fade=out:st=1.04:d=0.44'),
    (15, 1, 15, 1.09, .79, ',format=gbrp,rgbashift=rh=4:bh=-5:rv=-3:bv=4,format=yuv420p,tmix=frames=2:weights=1 4,vignette=PI/5'),
    (None, 0, 17, 1, 1, ''),
    (9, 0, 68, .72, .75, ',fade=in:d=0.36,fade=out:st=2.21:d=0.58'),
]

def picture(dest):
    cmd = ['ffmpeg','-loglevel','error','-y']
    chains = []
    idx = 0
    for i,(shot,start,n,gamma,sat,fx) in enumerate(edit):
        if shot is None:
            chains.append(f'color=c=0x030405:s=810x1440:r=24,trim=end_frame={n},setsar=1[v{i}]')
            continue
        for k in range(start,start+n):
            if not (frames / f'{shot:02d}_{k:03d}.jpg').exists():
                raise FileNotFoundError((shot,k))
        cmd.extend(['-threads','1','-framerate','24','-start_number',str(start),'-i',str(frames/f'{shot:02d}_%03d.jpg')])
        chains.append(f'[{idx}:v]trim=end_frame={n},setpts=PTS-STARTPTS,scale=810:1440:flags=lanczos:in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,setsar=1,eq=gamma={gamma}:saturation={sat}{fx}[v{i}]')
        idx += 1
    shots = ''.join(f'[v{i}]' for i in range(len(edit)))+f'concat=n={len(edit)}:v=1:a=0'
    chains += [shots+',fps=24,split[clean][light]',
               '[light]scale=270:480,gblur=sigma=4,scale=810:1440[soft]',
               "[clean][soft]blend=all_mode=normal:all_opacity=0.88,scale=1080:1920:flags=lanczos,ass=promo/ambang.ass:fontsdir=game/ui/fonts,noise=c0s=3:c0f=t+u,format=yuv420p[picture]"]
    cmd.extend(['-filter_complex_threads','2','-filter_complex',';'.join(chains),'-map','[picture]','-c:v','libx264','-threads','2','-preset','veryfast','-crf','16','-color_primaries','bt709','-colorspace','bt709','-color_trc','bt709',str(dest)])
    run(cmd,cwd=root,check=True)

silent = output.with_suffix('.silent.mp4')
if len(sys.argv) < 4:
    picture(silent)

# All stems come from the game. Times in seconds, except for the frame-locked cuts.
end = sum(s[2] for s in edit)/24
hit = 568/24
cmd = ['ffmpeg','-loglevel','error','-y','-i',str(silent)]
tracks = []
chains = []

def cue(name,t,duration,gain,attack=.008,release=.14,offset=0,fx='',rate=1.0,pan=0):
    i = len(tracks)+1
    source = 'peron_malam.ogg' if name=='peron_malam' else name+'.wav'
    cmd.extend(['-ss',str(offset),'-t',str(duration*rate),'-i','game/audio/'+source])
    left, right = 1-max(pan,0), 1+min(pan,0)
    filters = [
        f'[{i}:a]aresample=48000', 'aformat=sample_fmts=fltp:channel_layouts=stereo',
        f'asetrate={round(48000*rate)}','aresample=48000',
        f'pan=stereo|c0={left}*c0|c1={right}*c1',f'volume={gain}dB',
        f'afade=in:d={attack}',f'afade=out:st={duration-release:.4f}:d={release}',
        fx, f'adelay={round(t*48000)}S:all=1[a{i}]']
    chains.append(','.join(x for x in filters if x))
    tracks.append(f'[a{i}]')

hall = 'aecho=0.88:0.92:53|93|143|207|309|440:0.29|0.22|0.16|0.12|0.08|0.05'
def knock(t,db=0,pan=0,phone=False):
    space = ('highpass=f=300,lowpass=f=2250,' if phone else 'lowpass=f=1900,')+hall
    cue('step_kayu_2',t,.4,db+5,.001,.1,fx=space,rate=.8,pan=pan)
    cue('his_step_1',t,.32,db,.001,.12,fx=space,pan=pan)
    if not phone:
        cue('thud',t,.58,db-8,.001,.32,rate=.91,pan=pan)
        cue('gebrak',t,.42,db-9,.001,.31,fx=space,rate=1.29,pan=pan)

cue('rain_yard',0,1.63,-3,.06,.07,4.1)
cue('saklar',.025,.45,-6,.001,.25,rate=.79)
knock(.12,1,-.36)
knock(.496,0,.15)
knock(1.57,2)
cue('padam',1.565,1.8,-5,.002,.62,rate=.81)
cue('rain_roof',1.96,2.33,-2,.11,.31,5.4,pan=-.33)
cue('rain_yard',1.92,6.1,-4,.24,2.07,3.1,pan=.28)
cue('peron_malam',1.86,11.02,1,.43,.36,2.21)
cue('dread',1.99,10.78,-8,.8,1.1,1.9)
cue('kertas',3.908,.62,1,.02,.17,rate=.81)
cue('room_air',4.08,3.42,-1,.19,.33)
cue('bow',5.35,7.22,-6,.87,1.01,5.5,pan=.38)
cue('petir',7.35,4.03,-12,.05,1.9,fx='lowpass=f=970')
cue('rain_yard',7.22,6.7,-3,.36,.53,6.8)
for i in range(4):
    cue(f'step_wet_{i+3}',7.49+.56*i,.45,-5,.003,.1,pan=.15*i-.31)
knock(9.69,0,.45)
knock(10.07,-1,.18)
knock(11.372,1,-.19)
cue('his_drag',11.52,.8,-7,rate=.65,pan=-.48)
cue('padam',12.57,1.3,-6,.002,.49)
cue('filament',13.05,.63,-12)
# The ring is distant at first. It returns in the middle of the note.
bell = 'highpass=f=280,lowpass=f=2700,'+hall
cue('telepon',13.39,1.4,-9,.018,.22,fx=bell,rate=.63,pan=.35)
cue('telepon',15.04,.52,-11,.011,.05,fx=bell,rate=.63,pan=.35)
cue('rain_roof',13.6,7.9,-7,.36,1.2,8,fx='lowpass=f=1700',pan=-.38)
cue('peron_malam',13.59,8.31,-1,.56,.91,27.8)
cue('kertas',15.49,.59,1,rate=.86)
cue('bow',15.58,4.46,-2,.95,.24,8.2,rate=.77)
cue('telepon',18.585,1.353,-7,.02,.035,fx='lowpass=f=2500',rate=.63)
cue('telepon_angkat',19.93,.49,-11,.001,.26,fx='lowpass=f=1600',rate=.56)
cue('saklar',19.921,.32,-4,.001,.21,rate=.64,pan=.16)
cue('step_kayu_2',19.965,.3,-2,.001,.15,fx='highpass=f=140',rate=1.08,pan=-.23)
cue('telepon_suara',20.14,.68,-11,.07,.17,.14,'highpass=f=310,lowpass=f=1500',pan=-.47)
knock(20.69,2,-.43,True)
knock(21.066,1,-.27,True)
cue('dia_napas',21.26,1.76,-11,.19,.33,fx='lowpass=f=1960',rate=.81,pan=.45)
cue('room_air',20.11,3.54,-12,.1,.77)
# Hold back the expected last knock. Cut straight into the rush, then the echo.
knock(hit,1)
cue('gebrak',hit,1.99,0,.001,.81,fx=hall,rate=.81)
cue('dia_tangkap',hit,.95,-3,.002,.59,fx='lowpass=f=5400,'+hall)
cue('kopling',hit+.011,.65,-3,.002,.33,.16,'lowpass=f=4100,'+hall,.62,-.53)
cue('klakson',hit+.012,.81,-15,.011,.48,.41,'highpass=f=110,'+hall,.69,.24)
cue('rem',hit+.037,.89,-3,.025,.44,2.08,'lowpass=f=5400,'+hall,.73,.45)
cue('his_drag',hit+.108,.51,-3,.015,.32,fx=hall,rate=.78)
cue('padam',hit+.61,2.25,-5,.002,.61,rate=.67)
cue('peron_malam',24.63,end-24.63,1,.4,.6,39.7)
cue('rain_yard',24.88,end-24.88,-1,.34,.45,12.13)
cue('telepon_putus',25.16,1.78,-10,.03,.39,fx='lowpass=f=1220,'+hall,rate=.88,pan=-.32)

chains.append(''.join(tracks)+f'amix=inputs={len(tracks)}:normalize=0:duration=longest,highpass=f=36,volume=5dB,alimiter=limit=0.79:level=0:latency=1,atrim=duration={end}[mix]')
cmd.extend(['-filter_complex_threads','2','-filter_complex',';'.join(chains),'-map','0:v','-map','[mix]','-c:v','copy','-c:a','aac','-ar','48000','-b:a','224k','-movflags','+faststart','-metadata','title=Stasiun Waringin Tua — Tiga Ketukan','-metadata','artist=Ambang Interactive',str(output)])
run(cmd,cwd=root,check=True)
