"""Stage 5: simulate a garment over the whole performance with Blender's cloth solver (60 Hz) against the skinned body.
usage: s05_cloth.py jacket|pants [frames]   -> work/sim_<garment>.npy  (frames at T>=0, 60 Hz), work/bind_<garment>.npz"""
import sys,os,time; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__))]
import numpy as np; from rig import *; from scipy.spatial import cKDTree; import scipy.sparse as sp
G=sys.argv[1]; LIM=int(sys.argv[2]) if len(sys.argv)>2 else None
R=Rig(); A=np.load(WORK+'/anim.npz'); D=A['D'].astype(float); Q=A['Q'].astype(float); T=A['T']; g=np.load(WORK+f'/g_{G}.npz'); V0,F=g[G+'V'],g[G+'F']; ix=R.ix
def adj(F,n):
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,3]],F[:,[3,0]]]); a=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)); a=((a+a.T)>0).astype(float); return sp.diags(1/np.asarray(a.sum(1)).ravel())@a
L=adj(F,len(V0))
def transfer(V,mask,it=12):
    idx=np.where(mask)[0]; d,i=cKDTree(R.V[idx]).query(V,k=8); w=1/(d+1e-3)**2; w/=w.sum(1,keepdims=True); W=np.einsum('nk,nkb->nb',w,R.W[idx][i])
    for _ in range(it): W=.5*W+.5*(L@W)
    return W/W.sum(1,keepdims=True)
hand=R.W[:,[i for i,n in enumerate(R.names) if n[:6] in('finger','metaca','wrist.')]].sum(1); foot=R.W[:,[i for i,n in enumerate(R.names) if n[:4] in('foot','toe.')]].sum(1)
W=transfer(V0,(hand<.5) if G=='jacket' else np.ones(len(R.V),bool)); pin=np.zeros(len(V0)); base=V0.copy(); d,ni=cKDTree(R.V).query(V0); tri=np.concatenate([R.F[:,[0,1,2]],R.F[:,[0,2,3]]])
n=np.cross(R.V[tri[:,1]]-R.V[tri[:,0]],R.V[tri[:,2]]-R.V[tri[:,0]]); VN=np.zeros_like(R.V); [np.add.at(VN,tri[:,k],n) for k in range(3)]; VN=norm(VN)
def press(m,off):       # pull a pinned zone in toward the body surface
    dd,i=cKDTree(R.V).query(base[m],k=6); w=1/(dd+1e-3); w/=w.sum(1,keepdims=True); base[m]=np.einsum('nk,nkj->nj',w,R.V[i]+VN[i]*off)
STRAP=np.array([[.082,-.100,1.462],[.088,-.055,1.520],[.098,.010,1.512],[.108,.068,1.462],[.116,.098,1.390],[.128,.098,1.310],[.150,.070,1.230],[.166,.018,1.160],[.158,-.050,1.100],[.132,-.105,1.060]])      # right shoulder strap path (rest pose)
if G=='jacket':
    from scipy.interpolate import CubicSpline
    u=np.linspace(0,9,240); C=CubicSpline(np.arange(10),STRAP)(u); a=V0*[1,1,1]; aa=np.stack([np.abs(V0[:,0]),V0[:,1],V0[:,2]],1); ds,_=cKDTree(C).query(aa); torso=np.abs(V0[:,0])<.21
    st=np.clip(1-(ds-.024)/.016,0,1)*torso; pack=np.clip((.150-np.abs(V0[:,0]))/.02,0,1)*np.clip((V0[:,2]-1.00)/.03,0,1)*np.clip((1.475-V0[:,2])/.02,0,1)*(V0[:,1]<-.02)
    wr=R.h('wrist.R'); fw=norm(wr-R.h('lowerarm01.R')); cu=np.clip(1+((aa-wr)@fw+.028)/.012,0,1)*(np.abs(V0[:,0])>.30)
    m=(st>0)|(pack>0); b0=base.copy(); press(m,.0105); wt=np.maximum(st,pack)[:,None]; base=b0*(1-wt)+base*wt; mc=cu>0; b1=base.copy(); press(mc,.0045); base=b1*(1-cu[:,None])+base*cu[:,None]
    for _ in range(3): sm=L@base; base=np.where((wt>0)&(wt<1),sm,base)
    crown=np.clip((V0[:,2]-1.66)/.14,0,1)**1.5*.34; brim=np.clip((V0[:,1]-.075)/.03,0,1)*np.clip((V0[:,2]-1.60)/.04,0,1)*.30; crown=np.maximum(crown,brim)
    pin=np.maximum.reduce([st,pack,cu*.95,crown]); np.savez(WORK+'/zones_jacket.npz',strap=st,pack=pack,cuff=cu,ds=ds)
else:
    belt=np.clip((V0[:,2]-.965)/.03,0,1); tuck=0*belt; pin=np.maximum(belt,tuck); m=pin>0; b0=base.copy(); press(m,.0065); base=b0*(1-pin[:,None])+base*pin[:,None]      # belt line; the hems hang free over the boots
if G=='jacket':      # start clear of the trousers everywhere below the belt line
    pb=np.load(WORK+'/bind_pants.npz'); pv,pq=pb['base'],pb['F']; pt=np.concatenate([pq[:,[0,1,2]],pq[:,[0,2,3]]]); pn=np.zeros_like(pv); nn=np.cross(pv[pt[:,1]]-pv[pt[:,0]],pv[pt[:,2]]-pv[pt[:,0]]); [np.add.at(pn,pt[:,k],nn) for k in range(3)]; pn=norm(pn+1e-12); kt=cKDTree(pv); lo_=(V0[:,2]<1.09)&(np.abs(V0[:,0])<.26)&(pin<.5)
    for _ in range(12):
        dd,i=kt.query(base[lo_]); sd=np.einsum('ij,ij->i',base[lo_]-pv[i],pn[i]); base[lo_]+=pn[i]*np.maximum(.010-sd,0)[:,None]*.6*[1,1,.1]; sm=L@base; base[lo_]=.6*base[lo_]+.4*sm[lo_]
    dd,i=kt.query(base[lo_]); print('jacket verts still inside trousers at start:',int((np.einsum('ij,ij->i',base[lo_]-pv[i],pn[i])<.003).sum()))
# timeline: rest pose -> first performance frame -> performance
PR=48; n0=len(T); fr=[]
v0=(A['pel'][1]-A['pel'][0]); W64=R.W.astype(float); D0=D[0]
def ez(u): return u*u*u*(10-15*u+6*u*u)
seq=[]
off=0; vel=[ez(min(1,k/PR)) for k in range(PR+1)]; back=np.cumsum([0]+[1-v for v in vel[::-1]])
for k in range(PR+12):
    u=ez(min(1,k/(PR+4))); seq.append((k,u))
tot=PR+12; ramp=np.cumsum([ez(min(1,k/tot)) for k in range(tot)]); start=A['pel'][0]-np.array([0,v0[1],0])*(ramp[-1])
if G=='jacket': col=(foot<.5)&(R.V[:,2]>.62)
else: col=(R.V[:,2]<1.15)&(hand<.5)
fidx=np.where(col[R.F].all(1))[0]; used=np.unique(R.F[fidx]); rm=-np.ones(len(R.V),int); rm[used]=np.arange(len(used)); CF=rm[R.F[fidx]]; CV=R.V[used]; CW=W64[used]
if G=='pants':      # the boot shafts are part of the collider
    b=np.load(WORK+'/g_boots.npz'); 
    for sgn in (1,-1):
        bv,bf=b['bootV']*[sgn,1,1],b['bootF'] if sgn==1 else b['bootF'][:,::-1]; dd,i=cKDTree(R.V).query(bv,k=6); w=1/(dd+1e-3)**2; w/=w.sum(1,keepdims=True); bw=np.einsum('nk,nkb->nb',w,W64[i]); CF=np.concatenate([CF,bf+len(CV)]); CV=np.concatenate([CV,bv]); CW=np.concatenate([CW,bw])
frames=[]
def pose(Dm,Qm): return R.skin(Dm,Qm,CV,CW),R.skin(Dm,Qm,base,W)
colP=[];basP=[]
for k,(kk,u) in enumerate(seq):
    Dm=np.array([slerp(np.eye(3),D0[b],u) for b in range(len(R.names))]); pel=start+np.array([0,v0[1],0])*(ramp[k]); pel=pel*[1,1,1]; pel[2]=R.hipmid[2]*(1-u)+A['pel'][0][2]*u; pel[0]=A['pel'][0][0]*u; Qm=R.heads(Dm,pel); c,b=pose(Dm,Qm); colP.append(c); basP.append(b)
NF=n0 if LIM is None else min(LIM,n0)
for i in range(1,NF): c,b=pose(D[i],Q[i]); colP.append(c); basP.append(b)
first=len(seq)-1    # index of T[0]
import ctypes
if G=='jacket':      # the coat rides over the already simulated trousers
    ps=np.load(WORK+'/sim_pants_full.npy',mmap_mode='r'); pf=np.load(WORK+'/bind_pants.npz')['F']; pv=np.load(WORK+'/bind_pants.npz')['V']; keep=(pv[:,2]>.50)[pf].all(1); pf=pf[keep]; u_=np.unique(pf); r_m=-np.ones(len(pv),int); r_m[u_]=np.arange(len(u_)); pf=r_m[pf]
    up=(CV[:,2]>1.0)[CF].all(1); CF=np.concatenate([CF[up],pf+len(CV)]); colP=[np.concatenate([c,ps[i][u_]]) for i,c in enumerate(colP)]
lib=ctypes.CDLL(WORK+'/libcloth.so'); fp=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float)); ip=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_int))
t0=time.time(); B=np.ascontiguousarray(np.array(basP,np.float32)); C=np.ascontiguousarray(np.array(colP,np.float32)); ct=np.concatenate([CF[:,[0,1,2]],CF[:,[0,2,3]]]).astype(np.int32)
ct=ct[(ct[:,0]!=ct[:,1])&(ct[:,1]!=ct[:,2])&(ct[:,0]!=ct[:,2])]
E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,3]],F[:,[3,0]]]),1); E=E[E[:,0]!=E[:,1]]; own=np.tile(np.arange(len(F)),4)[:len(E)]; Eu,inv,cnt=np.unique(E,axis=0,return_inverse=True,return_counts=True)
S_=np.concatenate([F[:,[0,2]],F[:,[1,3]]]); S_=S_[S_[:,0]!=S_[:,1]]
fe={}; bend=[]                     # bending: vertices facing each other across every shared edge
for q in F:
    for k in range(4):
        a_,b_,c_,d_=q[k],q[(k+1)%4],q[(k+2)%4],q[(k+3)%4]
        if a_==b_: continue
        key=(min(a_,b_),max(a_,b_)); fe.setdefault(key,[]).append((a_,b_,c_,d_))
for (i,j),l in fe.items():
    if len(l)==2:
        m={l[0][0]:l[0][3],l[0][1]:l[0][2]}; n_={l[1][0]:l[1][3],l[1][1]:l[1][2]}
        for v in (i,j):
            if m[v]!=n_[v]: bend.append((m[v],n_[v]))
bend=np.unique(np.sort(np.array(bend),1),axis=0)
P=dict(jacket=dict(grow=.030,st=6e-8,sh=1.0e-6,be=4.5e-6,thick=.0055,mu=.45,drag=1.1),pants=dict(grow=.012,st=6e-8,sh=8e-7,be=2.8e-6,thick=.0055,mu=.40,drag=1.0))[G]
grow=np.full(len(V0),P['grow']); 
if G=='jacket':
    z=V0[:,2]; aa_=np.abs(V0[:,0]); grow=np.where(aa_>.24,.075,P['grow']); grow=np.where(z>1.50,.008,grow); grow=np.where((z<.86)&(aa_<.24),.01,grow); grow=np.where(cu>0,.0,grow)      # surplus length in the sleeves, bound hem and cuffs
def cons(pairs,comp,g_=True): l=np.linalg.norm(base[pairs[:,0]]-base[pairs[:,1]],axis=1); 
rl=lambda q:np.linalg.norm(base[q[:,0]]-base[q[:,1]],axis=1)*(1+(grow[q[:,0]]+grow[q[:,1]])*.5)
stiff=np.ones(len(V0)); 
if G=='jacket': stiff=np.where((V0[:,2]<.815)&(aa_<.24),.12,1.); stiff=np.where(V0[:,2]>1.52,.25,stiff)                        # stitched hem band resists folding
if G=='pants': stiff=np.where(V0[:,2]<.172,.10,1.)      # double-stitched hem
cb=P['be']*.5*(stiff[bend[:,0]]+stiff[bend[:,1]])
ci=np.concatenate([Eu,S_,bend]).astype(np.int32); cl=np.concatenate([rl(Eu),rl(S_),rl(bend)]).astype(np.float32); cc=np.concatenate([np.full(len(Eu),P['st']),np.full(len(S_),P['sh']),cb]).astype(np.float32)
o_=np.random.default_rng(1).permutation(len(ci)); ci,cl,cc=ci[o_],cl[o_],cc[o_]; ci=np.ascontiguousarray(ci)
nf=len(B); tt=np.arange(nf)/60; r_=np.random.default_rng(5); ph=r_.uniform(0,6.28,6); gust=.35+.25*np.sin(tt*1.3+ph[0])+.2*np.sin(tt*2.9+ph[1])+.12*np.sin(tt*6.1+ph[2]); wind=np.stack([gust*.9,-.25*gust,.05*np.sin(tt*3.3)],1).astype(np.float32)
first0=first; first=0; out=np.zeros((nf-first,len(V0),3),np.float32); mask=(1-np.minimum(1,pin*2)).astype(np.float32); mask=np.where(pin>.55,0,1).astype(np.float32); flo=np.array([.004],np.float32)
lib.simulate(len(V0),fp(B),fp(base.astype(np.float32)),fp(np.ascontiguousarray(pin.astype(np.float32))),len(ci),ip(ci),fp(cl),fp(cc),C.shape[1],len(ct),ip(np.ascontiguousarray(ct)),fp(C),nf,first,fp(out),ctypes.c_float(1/60),16,ctypes.c_float(P['thick']),ctypes.c_float(P['mu']),ctypes.c_float(1.6),ctypes.c_float(P['drag']),fp(np.ascontiguousarray(wind)),ctypes.c_float(.0075),fp(np.ascontiguousarray(mask)),fp(flo))
out[0]=B[0]                    # the solver starts writing at frame 1
from scipy.ndimage import gaussian_filter1d; out=gaussian_filter1d(out,.9,axis=0).astype(np.float32)
if G=='pants': np.save(WORK+'/sim_pants_full.npy',out)
out=out[first0:]; np.save(WORK+f'/sim_{G}.npy',out); np.savez(WORK+f'/bind_{G}.npz',V=V0,base=base,F=F,W=W,pin=pin,STRAP=STRAP)
E_=np.linalg.norm(out[::60][:,Eu[:,0]]-out[::60][:,Eu[:,1]],axis=2)/cl[np.argsort(o_)][:len(Eu)]; vel=np.linalg.norm(np.diff(out,axis=0),axis=2)*60
print(G,'frames',len(out),f'{time.time()-t0:.0f}s','stretch p50 %.3f p99 %.3f max %.3f'%(np.median(E_),np.percentile(E_,99),E_.max()),'nan',np.isnan(out).any(),'jitter p99.9 %.4f m/s2'%np.percentile(np.linalg.norm(np.diff(out,2,axis=0),axis=2)*3600,99.9))
