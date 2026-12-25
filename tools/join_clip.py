"""tools/join_clip.py <folder from record.sh> <out.mp4>   joins the three parts where their pictures match, and adds the sound"""
import sys,glob,os,subprocess,numpy as np; from PIL import Image
S,out=sys.argv[1].rstrip('/')+'/',sys.argv[2]; P={k:sorted(glob.glob(S+k+'/*.png'))[:-1] for k in 'abc'}      # the engine writes its last picture twice
L=lambda f:np.asarray(Image.open(f).convert('L').resize((320,180),Image.BOX),float); d=lambda f,g:float(np.abs(L(f)-L(g)).mean())
seq=P['a'][1:]
for k in 'bc':
    e=[d(seq[-1],f) for f in P[k][5:14]]; j=5+int(np.argmin(e)); print(k,'cocok di frame',j,'selisih',np.round(e,2).tolist()); n=len(seq); seq+=P[k][j+1:]; s=[round(d(seq[i],seq[i-1]),2) for i in range(n-3,n+4)]; print('  gerak antar-frame di sambungan',s)
O=S+'all/'; os.makedirs(O,exist_ok=True); [os.remove(f) for f in glob.glob(O+'*')]; [os.symlink(f,O+f'{i:05d}.png') for i,f in enumerate(seq)]; print(len(seq),'frame')
subprocess.run(['ffmpeg','-v','error','-y','-framerate','24','-i',O+'%05d.png','-ss','0.0416667','-i',S+'s/f.wav','-map','0:v','-map','1:a','-af','alimiter=limit=0.89','-c:v','libx264','-preset','slow','-crf','16','-pix_fmt','yuv420p','-movflags','+faststart','-c:a','aac','-b:a','192k','-shortest',out],check=True)
