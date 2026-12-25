"""Light picture, step 2: bake every lamp of a zone into four channels (one per lamp group), so lamps can flicker and die at almost no cost.
usage: h02_light.py [quality 0..1]   -> work/lite/light.npz
  map_<zone>  light texture of the large plain surfaces (sqrt coded RGBA8)      rect_<mesh>  where a mesh sits in it
  vc_<part>   the same per vertex for everything else
  vol_<zone>  light in the air for the characters (first-order harmonics)        cube_<zone>  what a puddle sees"""
import numpy as np, ctypes, json, os, sys, time; from scipy import ndimage as nd
B=os.path.dirname(os.path.abspath(__file__))+'/..'; O=B+'/work/lite/'; q=float(sys.argv[1]) if len(sys.argv)>1 else 1.; lib=(os.system(f'g++ -O3 -march=native -ffast-math -fopenmp -shared -fPIC -o {O}liblight.so {B}/blender/light.cpp'),ctypes.CDLL(O+'liblight.so'))[1]; f=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float)); M=json.load(open(B+'/shared/materials.json')); S=np.load(O+'station.npz'); parts=[tuple(map(str,p)) for p in S['parts']]
c=lambda d:float(np.cos(np.radians(d)))
# lamps: group, segment a, segment b, cone outer / inner, weight.  door lamp | tubes | yard lamp | sky (group 3 needs no lamp)
LAMPS=np.array([[0,.55,1.63,3.60,.55,1.63,3.60,c(80),c(62),1.],[1,.55,-4.15,2.85,.55,-2.95,2.85,c(89),c(60),1.],[1,.55,-11.1,2.89,.55,-9.9,2.89,c(89),c(60),.70],[2,-9.42,7.02,6.22,-9.42,7.02,6.22,c(86),c(70),1.]],np.float32)
tri=[];alb=[];own=[]
for i,(p,b,z,m,k) in enumerate(parts):
    if k in('leaf','glow') and not b.startswith('trunk'): continue
    V,T=S[p+'/V'],S[p+'/T']; tri.append(V[T].reshape(-1,9)); a=np.mean(M[m]['mean']) if m in M else .25; alb.append(np.full(len(T),a*(.85 if m in M and M[m]['kind']=='floor' else 1.),np.float32)); own.append(np.full(len(T),i))
tri=np.ascontiguousarray(np.concatenate(tri).astype(np.float32)); alb=np.concatenate(alb); own=np.concatenate(own); nT=len(tri)
g=np.cross(tri[:,3:6]-tri[:,:3],tri[:,6:9]-tri[:,:3]); g/=np.linalg.norm(g,axis=1,keepdims=True)+1e-20
def scene():      # loads tracer with the whole scene
    d=np.zeros(1,np.float32); z=np.zeros((1,3),np.float32); o=np.zeros((1,16),np.float32); lib.bake(nT,f(tri),f(alb),0,f(LAMPS),1,f(z),1,1,f(o),f(d),f(d.copy()))
def surf(P,N,rays,depth=4):
    P=np.ascontiguousarray(P,np.float32); N=np.ascontiguousarray(N,np.float32); n=len(P); D=np.zeros((n,4),np.float32); I=np.zeros((n,4),np.float32); b=np.zeros(n,np.float32); lib.surf(n,f(P),f(N),len(LAMPS),f(LAMPS),int(max(8,rays*q)),depth,f(D),f(I),f(b)); return D,I,b
def cast(P,D,tm,t=None):
    P=np.ascontiguousarray(P,np.float32); D=np.ascontiguousarray(D,np.float32); r=np.zeros(len(P),np.float32); h=np.zeros(len(P),np.int32); lib.cast(len(P),f(P),f(D),ctypes.c_float(tm),f(r),h.ctypes.data_as(ctypes.POINTER(ctypes.c_int))); return r,h
out={}; t0=time.time(); TX=.025
# ---- light textures: mesh -> (axis u, axis v, axis w, side the camera is on, atlas x, atlas y, transpose)
ATLAS={'peron':(1024,512,{'floor_platform':(1,0,2,1,0,0),'wall_right':(1,2,0,-1,0,236),'wall_front':(0,2,1,-1,694,0)}),
       'hall':(1024,704,{'floor_hall':(1,0,2,1,0,0),'hall_ceiling':(1,0,2,-1,490,0),'hall_right':(1,2,0,-1,0,330),'hall_left':(1,2,0,1,490,330),'hall_back':(0,2,1,-1,0,516),'hall_front_in':(0,2,1,1,330,516)})}
pend=[]
for z,(W_,H_,R) in ATLAS.items():
    for b,(u,v,w,sd,ax,ay) in R.items():
        i=[k for k,p in enumerate(parts) if p[1]==b][0]; V=S[parts[i][0]+'/V']; lo,hi=V.min(0),V.max(0); nu,nv=int(np.ceil((hi[u]-lo[u])/TX))+1,int(np.ceil((hi[v]-lo[v])/TX))+1; assert ax+nu<=W_ and ay+nv<=H_,(b,nu,nv)
        U,Vv=np.meshgrid(lo[u]+(np.arange(nu)+.5)*TX,lo[v]+(np.arange(nv)+.5)*TX); P=np.zeros((nu*nv,3),np.float32); P[:,u]=np.minimum(U.ravel(),hi[u]-1e-3); P[:,v]=np.minimum(Vv.ravel(),hi[v]-1e-3); P[:,w]=(hi if sd>0 else lo)[w]+sd*.02; d=np.zeros_like(P); d[:,w]=-sd
        sel=own==i; one=np.ascontiguousarray(tri[sel]); lib.setup(len(one),f(one)); r,h=cast(P,d,.6); ok=r>=0; n=np.where(ok[:,None],g[sel][np.maximum(h,0)],0); n*=np.sign((n*-d).sum(1,keepdims=True)); P[ok]+=d[ok]*r[ok,None]; pend.append((z,b,ax,ay,nu,nv,P+n*.006,n,ok)); out['rect_'+b]=np.array([u,v,lo[u],lo[v],TX,ax,ay,W_,H_])
scene(); img={z:np.zeros((h,w,4),np.float32) for z,(w,h,_) in ATLAS.items()}
for z,b,ax,ay,nu,nv,P,n,ok in pend:
    D,I,bad=surf(P[ok],n[ok],56); E=np.zeros((nv*nu,8),np.float32); w=np.zeros(nv*nu,np.float32); E[ok]=np.c_[D,I]; w[ok]=bad<.35; E=(E*w[:,None]).reshape(nv,nu,8); w=w.reshape(nv,nu)
    if w.min()==0: ix=nd.distance_transform_edt(w==0,return_distances=False,return_indices=True); E=E[tuple(ix)]
    E[...,4:]=nd.median_filter(E[...,4:],(3,3,1)); E[...,4:]=nd.gaussian_filter(E[...,4:],(2.2,2.2,0)); E[...,:4]=nd.gaussian_filter(E[...,:4],(.6,.6,0)); img[z][ay:ay+nv,ax:ax+nu]=E[...,:4]+E[...,4:]
    for e in range(1,4):      # bleed so filtering never reaches black
        for s in ((slice(ay+nv-1+e,ay+nv+e),slice(ax,ax+nu),slice(ay+nv-1,ay+nv),slice(ax,ax+nu)),(slice(ay,ay+nv),slice(ax+nu-1+e,ax+nu+e),slice(ay,ay+nv),slice(ax+nu-1,ax+nu))):
            t=img[z][s[0],s[1]]
            if t.size: t[...]=img[z][s[2],s[3]]
print('textures %.0f s'%(time.time()-t0)); t0=time.time()
# ---- per vertex
P=[];N=[];seg=[]
for p,b,z,m,k in parts:
    if k in('map','glow'): continue
    V,n,T=S[p+'/V'],S[p+'/N'].copy(),S[p+'/T']; ce=V[T].mean(1); a=np.zeros_like(V); w=np.zeros(len(V)); [(np.add.at(a,T[:,j],ce),np.add.at(w,T[:,j],1)) for j in range(3)]; a/=np.maximum(w,1)[:,None]; d=a-V; d*=np.minimum(1,.05/(np.linalg.norm(d,axis=1,keepdims=True)+1e-9)); 
    if k=='leaf': n[:]=0
    P.append(V+d+n*.010); N.append(n); seg.append((p,len(V),T))
D,I,bad=surf(np.concatenate(P),np.concatenate(N),64); E=D+I; j=0; vc={}
from scipy.spatial import cKDTree
for p,nv,T in seg:
    e=E[j:j+nv]; b=bad[j:j+nv]>.25; V=S[p+'/V']
    if b.any() and (~b).any(): e=e.copy(); _,ix=cKDTree(V[~b]).query(V[b],k=min(3,int((~b).sum()))); e[b]=e[~b][ix].reshape(int(b.sum()),-1,4).mean(1)
    vc[p]=e; j+=nv
print('vertices %d in %.0f s, buried %.1f %%'%(len(E),time.time()-t0,100*(bad>.25).mean())); t0=time.time()
# ---- air
VOL={'peron':((-4.6,-15.,.06),(5.4,2.07,4.9),.27),'hall':((-1.43,2.47,.06),(6.5,14.1,4.42),.27)}
for z,(lo,hi,h) in VOL.items():
    n=np.ceil((np.array(hi)-lo)/h).astype(int)+1; X=np.stack(np.meshgrid(*[np.linspace(lo[k],hi[k],n[k]) for k in range(3)],indexing='ij'),-1).reshape(-1,3).astype(np.float32); o=np.zeros((len(X),16),np.float32); bk=np.zeros(len(X),np.float32); ds=np.zeros(len(X),np.float32)
    lib.bake(nT,f(tri),f(alb),len(LAMPS),f(LAMPS),len(X),f(X),int(160*max(q,.3)),4,f(o),f(bk),f(ds)); a=np.zeros_like(o); lib.air(len(X),f(X),len(LAMPS),f(LAMPS),f(a)); bad=(bk>.22).reshape(*n); G=o.reshape(*n,4,4); A=a.reshape(*n,4,4)
    if bad.any(): ix=nd.distance_transform_edt(bad,return_distances=False,return_indices=True); G=G[tuple(ix)]; A=A[tuple(ix)]
    out['vol_'+z]=(nd.gaussian_filter(G,(.7,.7,.7,0,0))+A).transpose(3,2,1,0,4).astype(np.float16); out['box_'+z]=np.array([lo,hi],np.float32)
print('air %.0f s'%(time.time()-t0)); t0=time.time()
# ---- reflections
EYE={'peron':(.55,-3.2,1.55),'hall':(2.4,7.6,1.6)}; scene(); CN=128
for z,e in EYE.items():
    s=(np.arange(CN)+.5)/CN*2-1; a,b=np.meshgrid(s,s); o=np.ones_like(a); F=[(o,-b,-a),(-o,-b,a),(a,o,b),(a,-o,-b),(a,-b,o),(-a,-b,-o)]      # engine axes, usual cube order +x -x +y -y +z -z
    d=np.stack([np.stack(x,-1) for x in F]).reshape(-1,3); d/=np.linalg.norm(d,axis=1,keepdims=True); ds=np.stack([d[:,0],-d[:,2],d[:,1]],1).astype(np.float32); r,h=cast(np.tile(np.float32(e),(len(ds),1)),ds,120.); ok=r>=0; n=g[np.maximum(h,0)]; n=n*-np.sign((n*ds).sum(1,keepdims=True)); X=np.float32(e)+ds*r[:,None]+n*.006; E=np.zeros((len(ds),4),np.float32); D,I,_=surf(X[ok],n[ok],36,3); E[ok]=(D+I)*alb[h[ok]][:,None]; E[~ok,3]=np.where(ds[~ok,2]>-.05,.35+.65*np.maximum(0,ds[~ok,2]),0); out['cube_'+z]=E.reshape(6,CN,CN,4)
print('reflections %.0f s'%(time.time()-t0))
for z in img: out['map_'+z]=img[z]
for p in vc: out['vc_'+p]=vc[p]
np.savez(O+'light.npz',**out); pr=lambda a:np.round(np.quantile(a.reshape(-1,4),[.5,.99,1],axis=0),4).tolist(); [print(k,out[k].shape,pr(out[k])) for k in out if k[:4] in('map_','cube')]; print('vert',pr(np.concatenate(list(vc.values()))))
