"""Stage 16: small procedural textures: rain beads, flashlight cookie, value noise, leaf-shaped grain."""
import numpy as np, cv2, os; O=os.path.dirname(os.path.abspath(__file__))+'/../godot/textures/'; r=np.random.default_rng(7)
N=1024; h=np.zeros((N,N),np.float32)          # tileable beads, 0.30 m per tile
for _ in range(2600):
    c=r.integers(0,N,2); rad=float(np.clip(r.lognormal(np.log(3.0),.42),1.6,10)); k=int(rad)+1; y,x=np.mgrid[-k:k+1,-k:k+1]; g=np.sqrt(np.clip(1-(x*x+(y*.86)**2)/rad**2,0,1))*rad*.5; iy=(c[0]+np.arange(-k,k+1))%N; ix=(c[1]+np.arange(-k,k+1))%N; h[np.ix_(iy,ix)]=np.maximum(h[np.ix_(iy,ix)],g)
gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2; gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2; n=np.stack([-gx,gy,np.ones_like(gx)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); m=cv2.GaussianBlur((h>0).astype(np.float32),(0,0),.7); cv2.imwrite(O+'beads.png',(np.dstack([m,n[...,1]*.5+.5,n[...,0]*.5+.5])*255).astype(np.uint8))      # RG normal, B mask
def per(f,seed):      # periodic value noise
    q=np.random.default_rng(seed).random((f,f)).astype(np.float32); q=np.pad(q,((2,2),(2,2)),mode='wrap'); s=N//f; a=cv2.resize(q,((f+4)*s,(f+4)*s),interpolation=cv2.INTER_CUBIC); return a[2*s:2*s+N,2*s:2*s+N]
def fbm(f,seed): a=sum(per(f*2**k,seed+k)*.5**k for k in range(6)); return np.clip((a-a.mean())/(a.std()*5)+.5,0,1)
cv2.imwrite(O+'noise.png',(np.dstack([fbm(4,1),fbm(4,20),fbm(8,40)])*255).astype(np.uint8))
Q=1024; y,x=np.mgrid[0:Q,0:Q]; rr=np.hypot(x-Q/2+.5,y-Q/2+.5)/(Q/2); th=np.arctan2(y-Q/2,x-Q/2)      # flashlight cookie: hot spot, corona, bezel-notched spill
hot=np.exp(-(rr/.135)**2.6); cor=.30*np.exp(-(rr/.30)**2); spill=.062*(1-.45*rr)*(1/(1+np.exp((rr-(.935-.018*(np.abs(((th/(2*np.pi)*8)%1)-.5)<.2)))/.010))); ring=.05*np.exp(-((rr-.185)/.018)**2)+.018*np.exp(-((rr-.40)/.03)**2); a=hot+cor+spill+ring; a*=1+.05*(fbm(8,60)-.5)*2; a/=a.max(); tint=np.stack([1-.05*np.clip(rr,0,1),.985-.0*rr,.93+.07*np.clip(rr*1.4,0,1)],-1)
c=np.clip(a[...,None]*tint,0,1)**(1/2.2); c=(c*255+r.random((Q,Q,1))-.5).clip(0,255).astype(np.uint8); cv2.imwrite(O+'torch_cookie.png',c[...,::-1])
