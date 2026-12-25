"""Game stage 1: cut playable clips out of the film's performance, in place, with their cloth folds.
Folds are stored in each vertex's own skinned frame (tangent, bitangent, normal), so they follow the body whatever pose the game blends.
-> work/game/clips.npz"""
import numpy as np, os, sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from scipy.spatial.transform import Rotation as Ro
B=os.path.dirname(os.path.abspath(__file__))+'/..'; W=B+'/work/'; C=np.load(W+'char.npz',allow_pickle=True); L=C; T=C['T']; D=C['D'].astype(np.float32); Q=C['Q'].astype(np.float32); P=C['P']; H=C['H']; BH=C['bindH'].astype(np.float32); nb=len(P); nm=[str(x) for x in C['names']]; norm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
hipL,hipR=nm.index('upperleg01.L'),nm.index('upperleg01.R'); hip=(Q[:,hipL]+Q[:,hipR])/2; S=lambda u:(lambda x:x*x*x*(10-15*x+6*x*x))(np.clip(u,0,1))
def at(A,t):      # linear sample of a (time, ...) array
    x=np.clip((np.atleast_1d(t)-T[0])*60,0,len(T)-1.001); i=x.astype(int); k=(x-i).reshape((-1,)+(1,)*(A.ndim-1)); return A[i]*(1-k)+A[i+1]*k
def orth(R): u,_,v=np.linalg.svd(R); return u@v
T0,TW=-5.568,1.176; Y=lambda t:np.interp(t,T,hip[:,1]); v=(Y(T0+TW)-Y(T0))/TW
def walk(n):      # one full stride; its end melts into the stride before, so it loops without a seam
    t=T0+TW*np.arange(n)/n; return t,S((np.arange(n)/n-.62)/.38)
def sway(c,a,n): return c+a*np.sin(2*np.pi*np.arange(n)/n),np.zeros(n)
KEYS=dict(walk=(walk(48),TW,1),idle=(sway(6.26,.19,24),3.8,1),aim=(sway(11.45,.42,24),3.4,1),raise_=((np.linspace(6.50,8.50,81),np.zeros(81)),2.0,0))
VAT=dict(walk=walk(32),idle=sway(6.26,.19,3),aim=sway(11.45,.42,3),raise_=(np.linspace(6.50,8.50,41),np.zeros(41)))
O={'walk_speed':v}
def pose(t,w,wk):
    d,q=at(D,t),at(Q,t)
    if wk: d2,q2=at(D,t-TW),at(Q,t-TW); q2=q2+[0,v*TW,0]; w=w[:,None,None]; q=q*(1-w)+q2*w; d=d*(1-w[...,None])+d2*w[...,None]
    d=orth(d); o=np.zeros((len(t),3)); 
    if wk: o[:,1]=Y(T0)+v*(t-T0); o[:,0]=hip[(T>T0)&(T<T0+TW),0].mean()
    else: o[:,:2]=[.026,.036]      # standing: the spot between the feet at rest
    return d,q-o[:,None]
for k,((t,w),dur,loop) in KEYS.items():
    d,q=pose(t,w,k=='walk'); R=np.zeros_like(d); p=np.zeros_like(q)
    for b in range(nb):
        a=P[b]
        if a<0: R[:,b],p[:,b]=d[:,b],q[:,b]
        else: R[:,b]=np.einsum('tji,tjk->tik',d[:,a],d[:,b]); p[:,b]=np.einsum('tji,tj->ti',d[:,a],q[:,b]-q[:,a])
    M=np.array([[1,0,0],[0,0,1],[0,-1,0]],float); qu=Ro.from_matrix((M@R.reshape(-1,3,3)@M.T)).as_quat().reshape(len(t),nb,4)
    for i in range(1,len(t)): f=(qu[i]*qu[i-1]).sum(-1)<0; qu[i][f]*=-1
    O[k+'/rot']=qu.astype(np.float32); O[k+'/pos']=(p@M.T).astype(np.float32); O[k+'/len']=np.array([dur,loop]); O[k+'/world']=np.concatenate([q[:,[nm.index('foot.L'),nm.index('foot.R'),nm.index('toe.L'),nm.index('toe.R'),nm.index('wrist.R')]]],1)
# ---- folds
from g01_clips_util import tangents
def skin(V,N,Tg,BI,BW,d,q):
    A=np.einsum('nk,nkij->nij',BW,d[BI]); return np.einsum('nk,nki->ni',BW,np.einsum('nkij,nkj->nki',d[BI],V[:,None]-BH[BI])+q[BI]),norm(np.einsum('nij,nj->ni',A,N)),norm(np.einsum('nij,nj->ni',A,Tg))
arm=[i for i,n in enumerate(nm) if n.split('-')[0].rstrip('12345').split('.')[0].startswith(('clavicle','shoulder','upperarm','lowerarm','wrist','finger','metacarpal'))]; G=['jacket','pants','strap']; base=0; rng=[]; cols={k:[] for k in VAT}
for n in G: t,h=tangents(L[n+'/V'].astype(float),norm(L[n+'/N'].astype(float)),L[n+'/UV'].astype(float),L[n+'/T']); O[n+'/TAN']=np.c_[t,h].astype(np.float32)
for g in G:
    V,N=L[g+'/V'].astype(np.float32),norm(L[g+'/N'].astype(np.float32)); tg=O[g+'/TAN'][:,:3]; hd=O[g+'/TAN'][:,3:]; i4,w4=L[g+'/BI'],L[g+'/BW'].astype(np.float32); i8,w8=i4,w4; sim=L[g+'/SIM'].astype(int); OF=C[g+'/OFF'][:,sim].astype(np.float32); OC=C[g+'/OCT'][:,sim].astype(np.float32); z=1-abs(OC).sum(-1); neg=z<0; xy=(1-abs(OC[...,::-1]))*np.where(OC>=0,1,-1); NN=norm(np.dstack([np.where(neg[...,None],xy,OC),z]))
    O[g+'/ID']=np.arange(base,base+len(V)); O[g+'/ARM']=(np.isin(i4,arm)*w4).sum(1); base+=len(V)
    for k,(t,w) in VAT.items():
        res=[]
        for ti,wi in zip(t,w):
            acc=0
            for tt,ww in ((ti,1-wi),(ti-TW,wi)):
                if ww<1e-4: continue
                d,q=orth(at(D,tt)[0]),at(Q,tt)[0]; p8,_,_=skin(V,N,tg,i8,w8,d,q); p4,n4,t4=skin(V,N,tg,i4,w4,d,q); t4=norm(t4-n4*(t4*n4).sum(1,keepdims=True)); b4=np.cross(n4,t4)*hd; o=p8+at(OF,tt)[0]-p4; m=norm(at(NN,tt)[0]); F=np.stack([t4,b4,n4],1); acc=acc+ww*np.c_[np.einsum('nij,nj->ni',F,o),np.einsum('nij,nj->ni',F,m)]
            res.append(acc)
        cols[k].append(np.array(res,np.float32))
row=0; fr=[]
for k in VAT: a=np.concatenate(cols[k],1); O[k+'/vat']=np.array([row,len(a)]); row+=len(a); fr.append(a)
A=np.concatenate(fr); A[...,3:]=norm(A[...,3:]); O['vat']=A; O['names']=np.array(nm); O['parents']=P; O['H']=H; O['bindH']=C['bindH']; np.savez(W+'game/clips.npz',**O); f=O['walk/world']
print('walk %.4f m/s, vat'%v,A.shape,'largest fold mm %.0f, 99.9%% %.0f'%(np.linalg.norm(A[...,:3],axis=-1).max()*1e3,np.quantile(np.linalg.norm(A[...,:3],axis=-1),.999)*1e3)); 
# does the planted foot really move backwards at exactly the walking speed?
for j,s in ((0,'left'),(1,'right')):
    y,z=f[:,j,1],f[:,j,2]; dy=(np.roll(y,-1)-y)/(TW/48); st=z<z.min()+.006; print(s,'flat-foot frames',int(st.sum()),'slip mm/s max %.0f'%(abs(dy[st]+v).max()*1e3)); 
print('loop seam: largest bone step at the join %.1f mm, elsewhere %.1f mm'%(np.linalg.norm(f[0]-f[-1],axis=-1).max()*1e3,np.linalg.norm(np.diff(f,axis=0),axis=-1).max()*1e3))
