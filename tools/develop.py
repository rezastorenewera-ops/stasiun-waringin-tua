"""average captured sub-frames in linear light, add film grain, write PNGs, delete the raws. args: rawdir outdir sub [watch_last_frame]"""
import sys,os,time,glob; import numpy as np, cv2
R,O,n=sys.argv[1],sys.argv[2],int(sys.argv[3]); last=int(sys.argv[4]) if len(sys.argv)>4 else None; os.makedirs(O,exist_ok=True); W,H=1920,1080
x=np.arange(256)/255.; L=np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4).astype(np.float32)
def dev(f,ps):
    a=np.zeros((H,W,3),np.float32)
    for p in ps: a+=L[np.fromfile(p,np.uint8).reshape(H,W,3)]
    a/=n; s=np.where(a<=.0031308,a*12.92,1.055*np.maximum(a,1e-8)**(1/2.4)-.055); lu=(s@np.array([.2126,.7152,.0722],np.float32))[...,None]; r=np.random.default_rng(1000+f); g=r.standard_normal((H,W,1)).astype(np.float32); g=.72*g+.55*cv2.GaussianBlur(g,(0,0),.8)[...,None]*1.6; c=r.standard_normal((H,W,3)).astype(np.float32)*.25
    s=s+(g+c)*.0085*(.35+.65*np.clip((.75-lu)/.7,0,1)); cv2.imwrite(f'{O}/part_{f:04d}.png',np.clip(s*255+.5,0,255).astype(np.uint8)[...,::-1],[16,1]); os.replace(f'{O}/part_{f:04d}.png',f'{O}/f{f:04d}.png');      # never leaves a half-written frame behind
    [os.remove(p) for p in ps]
t0=time.time(); idle=0
while True:
    d={}; [d.setdefault(int(os.path.basename(p)[1:5]),[]).append(p) for p in glob.glob(R+'/f*.rgb')]; k=[f for f in sorted(d) if len(d[f])==n]
    for f in k: dev(f,sorted(d[f]))
    if last is None or os.path.exists(f'{O}/f{last:04d}.png') or idle>2400: break
    idle=0 if k else idle+1; time.sleep(.5)
print('developed',len(glob.glob(O+'/f*.png')),'frames',f'{time.time()-t0:.0f}s')
