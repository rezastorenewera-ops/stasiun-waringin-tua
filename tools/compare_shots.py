"""tools/compare_shots.py <folder a> <folder b> <out.png>   the same stills from two builds: numbers, and a sheet a | b | difference x6"""
import sys,glob,os,numpy as np; from PIL import Image
a,b,o=sys.argv[1:4]; N=sorted(os.path.basename(f) for f in glob.glob(a+'/*.png') if os.path.exists(b+'/'+os.path.basename(f))); S=Image.new('RGB',(1920,360*len(N)))
for k,n in enumerate(N):
    p,q=[Image.open(d+'/'+n).convert('RGB') for d in(a,b)]; x,y=np.asarray(p,float),np.asarray(q,float); e=np.abs(x-y); print('%-12s PSNR %.1f dB  rata2 %.2f/255  piksel beda >12: %.2f %%'%(n,10*np.log10(65025/max((e**2).mean(),1e-9)),e.mean(),100*(e.max(2)>12).mean()))
    for j,i in enumerate((p,q,Image.fromarray(np.clip(e*6,0,255).astype(np.uint8)))): S.paste(i.resize((640,360)),(640*j,360*k))
S.save(o)
