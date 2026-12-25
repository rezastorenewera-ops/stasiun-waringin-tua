"""Stage 12b: rain occlusion. For every point of the z=0 plane, the height at which a slanted raindrop heading there first hits something (so rain falls through the holes in the canopy only).
Also gathers where drops land (splashes), where the canopy edge drips, and the flashlight's hit point over time for its bounce light."""
import numpy as np, ctypes, json, os; from scipy import ndimage as nd
B=os.path.dirname(os.path.abspath(__file__))+'/..'; S=np.load(B+'/work/station.npz'); tri=[];tag=[]
for k,(n,c,m) in enumerate(S['parts']):
    if c=='dynamic': continue
    V,T=S[n+'/V'],S[n+'/T']; tri.append(V[T].reshape(-1,9)); tag.append(np.full(len(T),k))
tri=np.ascontiguousarray(np.concatenate(tri).astype(np.float32)); tag=np.concatenate(tag); lib=ctypes.CDLL(B+'/work/libgi.so'); f=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float)); ip=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_int)); lib.setup(len(tri),f(tri))
def cast(O,D,tm=200.):
    O=np.ascontiguousarray(O,np.float32); D=np.ascontiguousarray(np.broadcast_to(D,O.shape),np.float32); t=np.zeros(len(O),np.float32); h=np.zeros(len(O),np.int32); lib.cast(len(O),f(O),f(D),ctypes.c_float(tm),f(t),ip(h)); return t,h
RD=np.array([.085,-.06,-1.]); RD/=np.linalg.norm(RD); lo,hi=np.array([-18.,-16.]),np.array([8.,24.]); N=np.array([832,1280]); xs=lo[0]+(np.arange(N[0])+.5)/N[0]*(hi-lo)[0]; ys=lo[1]+(np.arange(N[1])+.5)/N[1]*(hi-lo)[1]; X,Y=np.meshgrid(xs,ys); P0=np.stack([X.ravel(),Y.ravel(),0*X.ravel()],1); top=12.; O=P0-RD*(top/-RD[2]); t,h=cast(O,RD); z=np.where(t>0,top+RD[2]*t,-3.).reshape(X.shape)
z.astype(np.float32).tofile(B+'/godot/assets/rain_height.bin'); expo=(np.abs(z)<.12).astype(np.float32); print('open floor share on platform',expo[(X>-2.4)&(X<5)&(Y>-14)&(Y<2)].mean().round(3)); wetm=nd.gaussian_filter(expo,(9,9)); 
import cv2; cv2.imwrite('/tmp/w/rainmap.png',(np.clip((z+1.5)/6,0,1)*255).astype(np.uint8)[::-1])
# splash points: random landings with surface normal up, near the action
r=np.random.default_rng(2); m=(X>-7)&(X<5.5)&(Y>-7)&(Y<6)&(z>-1.4)&(z<3.6); yy,xx=np.where(m); w=np.where(np.abs(z[yy,xx])<.15,1.6,np.where(z[yy,xx]>1,.8,1.)); i=r.choice(len(yy),9000,p=w/w.sum()); px=np.stack([xs[xx[i]],ys[yy[i]]],1)+r.uniform(-.015,.015,(9000,2)); zz=z[yy[i],xx[i]]; sp=np.c_[px+RD[:2]*(zz/RD[2])[:,None],zz]
r2=np.random.default_rng(12); m=(X>-7)&(X<5.5)&(Y>-15.2)&(Y<=-7)&(z>-1.4)&(z<3.6); yy,xx=np.where(m); w=np.where(np.abs(z[yy,xx])<.15,1.6,np.where(z[yy,xx]>1,.8,1.)); i=r2.choice(len(yy),5600,p=w/w.sum()); px=np.stack([xs[xx[i]],ys[yy[i]]],1)+r2.uniform(-.015,.015,(5600,2)); zz=z[yy[i],xx[i]]; sp=np.r_[sp,np.c_[px+RD[:2]*(zz/RD[2])[:,None],zz]]      # the platform behind, for the walk in
# canopy drips: lowest edge points of canopy sheets
drip=[]
for n,c,mm in S['parts']:
    if n.startswith('canopy_sheets'):
        V,T=S[n+'/V'],S[n+'/T']; key=np.round(V*500).astype(int); _,inv=np.unique(key,axis=0,return_inverse=True); VV=np.zeros((inv.max()+1,3)); VV[inv]=V; T=inv[T]; e=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1); u,cn=np.unique(e,axis=0,return_counts=True); b=VV[np.unique(u[cn==1])]; drip.append(b)
d=np.concatenate(drip); t,_=cast(d-[0,0,.02],np.array([0,0,-1.])); fl=d[:,2]-.02-t; ok=(t>1.8)&(d[:,1]>-7)&(d[:,1]<3)&(np.abs(fl)<.2); far=(t>1.8)&(d[:,1]>-15)&(d[:,1]<=-7)&(np.abs(fl)<.2); df=d[far]; d=d[ok]; i=r.permutation(len(d))[:90]; d=np.r_[d[i],df[r2.permutation(len(df))[:60]]]; print('drip points',len(d),'splash points',len(sp))
# flashlight: exposure of the lens axis on the scene
A=np.load(B+'/work/char.npz'); ax,tl=A['axis'],A['tail']; t,h=cast(tl+ax*.16,ax); hit=tl+ax*(.16+np.maximum(t,0))[:,None]; n_=np.cross(tri[h][:,3:6]-tri[h][:,:3],tri[h][:,6:9]-tri[h][:,:3]); n_/=np.linalg.norm(n_,axis=1,keepdims=True)+1e-9; n_*=-np.sign((n_*ax).sum(1,keepdims=True)); hit=nd.gaussian_filter1d(hit+n_*.35,5,axis=0)
np.savez(B+'/work/rain.npz',splash=sp,drip=d,beamhit=hit,beamdist=t,RD=RD,lo=lo,hi=hi,N=N); T=A['T']; [print(f't={q:.2f} beam hits',hit[np.argmin(abs(T-q))].round(2),'dist %.1f'%t[np.argmin(abs(T-q))]) for q in (7.95,8.6,9.25,10.0,10.6,11.9)]
