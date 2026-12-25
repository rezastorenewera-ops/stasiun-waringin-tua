"""Stage 13: the station master in the dark hall. Same CC0 base body, own pose, uniform coat and trousers draped with the cloth solver, cap, dispatch disc.
-> work/figure_base.npz (parts in figure-local axes: origin between the feet, facing +Y). Parts named head_* turn with the head about HEADPIVOT."""
import sys,os,ctypes; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__))]
import numpy as np; from rig import *; from scipy.spatial import cKDTree; import scipy.sparse as sp
R=Rig(); A=np.load(WORK+'/anim.npz'); i0=int(np.argmin(abs(A['T']-6.1))); Do=A['D'][i0].astype(float); nm=R.names; ix=R.ix; D1=np.array([np.eye(3)]*len(nm))
def sub(b): 
    o=[b]; 
    for i in R.order:
        if R.P[i] in o: o.append(i)
    return o
for n,a in (('spine03',-1.5),('spine02',-3),('spine01',-4),('neck01',-7),('neck02',-8),('neck03',-9),('head',-13)):      # rounded back, head sunk forward
    if n in ix:
        for j in sub(ix[n]): D1[j]=Rx(a if n!='head' else a) if j==ix[n] else D1[ix[n]]
S_=D1[ix['spine01']]; So=Do[ix['spine01']]
for s in 'LR':
    root=ix['clavicle.'+s]
    for j in sub(root): D1[j]=S_@So.T@Do[j]
    for j in sub(ix['upperarm01.'+s]): D1[j]=Ry(-8 if s=='R' else 2)@D1[j]
for s,sg in (('R',1),('L',-1)):
    for j in sub(ix['upperleg01.'+s]): D1[j]=Ry(3.2*sg)
    for j in sub(ix['foot.'+s]): D1[j]=Rz(-4*sg)
pel=R.hipmid.copy(); Q1=R.heads(D1,pel); pel[2]-=(Q1[ix['foot.R']][2]-R.h('foot.R')[2]); Q1=R.heads(D1,pel)
tri=np.concatenate([R.F[:,[0,1,2]],R.F[:,[0,2,3]]])
def vnorm(V,F):
    n=np.zeros_like(V); t=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]) if F.shape[1]==4 else F; c=np.cross(V[t[:,1]]-V[t[:,0]],V[t[:,2]]-V[t[:,0]]); [np.add.at(n,t[:,k],c) for k in range(3)]; return norm(n+1e-15)
def bind(V,mask=None):
    I=np.arange(len(R.V)) if mask is None else np.where(mask)[0]; d,i=cKDTree(R.V[I]).query(V,k=8); w=1/(d+1e-3)**2; w/=w.sum(1,keepdims=True); return np.einsum('nk,nkb->nb',w,R.W[I][i])
hand=R.W[:,[i for i,n in enumerate(nm) if n[:6] in('finger','metaca','wrist.')]].sum(1); lib=ctypes.CDLL(WORK+'/libcloth.so'); fp=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float)); ip=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_int)); NR,NS=50,70
def poses(V,W):
    o=[]
    for k in range(NR+NS):
        u=min(1,k/NR); u=u*u*(3-2*u); Dm=np.array([slerp(np.eye(3),D1[b],u) for b in range(len(nm))]) if k<=NR else D1; o.append(R.skin(Dm,R.heads(Dm,R.hipmid*(1-u)+pel*u),V,W))
    return np.ascontiguousarray(np.array(o,np.float32))
def drape(V,F,W,pin,colV,colF,grow,be,extra=None):
    B=poses(V,W); C=poses(colV,bind(colV)) if extra is None else extra
    n=len(V); e=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,3]],F[:,[3,0]]]),1); e=np.unique(e[e[:,0]!=e[:,1]],axis=0); s=np.concatenate([F[:,[0,2]],F[:,[1,3]]]); s=s[s[:,0]!=s[:,1]]; a=sp.coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr(); b2=(a@a).tocoo(); far=np.linalg.norm(V[b2.row]-V[b2.col],axis=1); m=(b2.row<b2.col)&(b2.data==1); b=np.stack([b2.row[m],b2.col[m]],1)
    ci=np.concatenate([e,s,b]).astype(np.int32); cl=np.linalg.norm(V[ci[:,0]]-V[ci[:,1]],axis=1)*(1+grow); cc=np.r_[np.full(len(e),6e-8),np.full(len(s),8e-7),np.full(len(b),be)]; p=np.random.default_rng(1).permutation(len(ci)); ci,cl,cc=np.ascontiguousarray(ci[p]),cl[p].astype(np.float32),cc[p].astype(np.float32); ct=np.concatenate([colF[:,[0,1,2]],colF[:,[0,2,3]]]).astype(np.int32); nf=len(B); out=np.zeros((nf,n,3),np.float32); wd=np.zeros((nf,3),np.float32); ms=np.where(pin>.55,0,1).astype(np.float32); fl=np.array([.004],np.float32)
    lib.simulate(n,fp(B),fp(V.astype(np.float32)),fp(np.ascontiguousarray(pin.astype(np.float32))),len(ci),ip(ci),fp(cl),fp(cc),C.shape[1],len(ct),ip(np.ascontiguousarray(ct)),fp(C),nf,0,fp(out),ctypes.c_float(1/60),16,ctypes.c_float(.0055),ctypes.c_float(.45),ctypes.c_float(3.),ctypes.c_float(1.5),fp(wd),ctypes.c_float(.0075),fp(ms),fp(fl)); out[0]=B[0]; return out
out={}; parts=[]
def add(n,V,F,mat,N=None):
    F=np.asarray(F); T=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]) if F.shape[1]==4 else F; T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]; out[n+'/V']=V.astype(np.float32); out[n+'/T']=T.astype(np.int32); out[n+'/N']=(vnorm(V,F) if N is None else N).astype(np.float32); parts.append([n,mat])
g=np.load(WORK+'/g_pants.npz'); V,F=g['pantsV'].astype(float),g['pantsF']; pin=np.clip((V[:,2]-.955)/.03,0,1); lo=(R.V[:,2]<1.15)&(hand<.5); cf=R.F[lo[R.F].all(1)]; u_=np.unique(cf); m=np.zeros(len(R.V),int); m[u_]=np.arange(len(u_)); P=drape(V,F,bind(V),pin,R.V[u_],m[cf],.0,3e-6); add('trousers',P[-1],F,'fig_trousers'); pF=F
g=np.load(WORK+'/g_coat.npz'); V,F=g['jacketV'].astype(float),g['jacketF']; W=bind(V,hand<.5); pin=np.maximum(np.clip((V[:,2]-1.505)/.02,0,1),np.clip((V[:,2]-1.40)/.06,0,1)*(np.abs(V[:,0])<.16)*.5); up=(R.V[:,2]>.90)&(hand<.5); cf=R.F[up[R.F].all(1)]; u_=np.unique(cf); m[u_]=np.arange(len(u_)); CB=poses(R.V[u_],R.W[u_]); keep=(g['jacketV']*0).sum()==0
pk=(np.load(WORK+'/g_pants.npz')['pantsV'][:,2]>.5)[pF].all(1); J=drape(V,F,W,pin,None,np.concatenate([m[cf],pF[pk]+len(u_)]),.004,4e-6,np.ascontiguousarray(np.concatenate([CB,P],1))); add('coat',J[-1],F,'fig_coat')
BV=R.skin(D1,Q1); nk=np.array([R.W[:,[i for i,n in enumerate(nm) if n.startswith(('head','neck'))]].sum(1)>.3])[0]&(R.V[:,2]>1.42); cf=R.F[nk[R.F].all(1)]; HT=R.V[(R.W[:,ix['head']]>.9)][:,2].max(); q_=R.V[cf].mean(1); hr=(q_[:,2]>HT-.170-.03*np.clip((q_[:,1]+.02)/.05,0,1)*-1)&(q_[:,1]<.022)&(np.abs(q_[:,0])<.0765)
for nme,sel,mt in (('head_skin',~hr,'fig_skin'),('head_hair',hr,'fig_hair')): c_=cf[sel]; u_=np.unique(c_); m[u_]=np.arange(len(u_)); add(nme,BV[u_]+(vnorm(BV,R.F)[u_]*.0015 if mt=='fig_hair' else 0),m[c_],mt,vnorm(BV,R.F)[u_])
if 1: pass; hm=hand>.05; cf=R.F[hm[R.F].all(1)]; u_=np.unique(cf); m[u_]=np.arange(len(u_)); add('hands',BV[u_],m[cf],'fig_skin')
b=np.load(WORK+'/g_boots.npz')
for n in ('boot','sole'): V=np.concatenate([b[n+'V'],b[n+'V']*[-1,1,1]]); F=np.concatenate([b[n+'F'],b[n+'F'][:,::-1]+len(b[n+'V'])]); add(n,R.skin(D1,Q1,V,bind(V)),F,'fig_shoe')
# peaked cap: band, flared stiff crown, visor, crown piping
h=ix['head']; HV=R.V[(R.W[:,h]>.9)]; top=HV[:,2].max(); q=HV[np.abs(HV[:,2]-(top-.070))<.008]; cxy=(q.min(0)+q.max(0))/2; rx,ry=(q[:,0].max()-q[:,0].min())/2+.007,(q[:,1].max()-q[:,1].min())/2+.007; print('cap band radii %.3f %.3f'%(rx,ry)); th=np.linspace(0,2*np.pi,64,endpoint=False)
def ring(z,k,dz=0,dy=0): return np.stack([cxy[0]+rx*k*np.cos(th),cxy[1]+dy+(ry*k)*np.sin(th),top-.070+z+dz*np.sin(th)],1)
def loft(rs,cap=False):
    V=np.concatenate(rs); n=len(th); F=[[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(len(rs)-1) for j in range(n)]
    if cap: V=np.r_[V,[rs[-1].mean(0)]]; F+=[[(len(rs)-1)*n+j,(len(rs)-1)*n+(j+1)%n,len(V)-1,len(V)-1] for j in range(n)]
    return V,np.array(F)
rg=lambda V:(V-R.H[h])@D1[h].T+Q1[h]; tilt=.018
bv,bf=loft([ring(-.004,.985),ring(-.004,1.02),ring(.020,1.025),ring(.046,1.03)]); add('head_capband',rg(bv),bf,'fig_black'); cv,cf=loft([ring(.044,1.0),ring(.044,1.034),ring(.060,1.12,.004),ring(.078,1.235,.012,.004),ring(.086,1.262,tilt,.006),ring(.0905,1.255,tilt,.006),ring(.097,1.18,tilt*.95,.006),ring(.102,.9,tilt*.7,.005),ring(.104,.5,tilt*.4,.004),ring(.1045,.12,tilt*.1,.004)],True); add('head_capcrown',rg(cv),cf,'fig_red')
pv,pf=loft([ring(.040,1.036),ring(.040,1.052),ring(.047,1.052),ring(.047,1.036)]); add('head_captrim',rg(pv),pf,'fig_gold'); a=np.linspace(np.radians(18),np.radians(162),40); vs=[]
for r,zz in ((0,0),(.35,-.006),(.7,-.017),(1,-.032),(1,-.0345),(.7,-.0195),(.35,-.0085),(0,-.0025)): vs.append(np.stack([cxy[0]+rx*1.02*np.cos(a)*(1+.10*r),cxy[1]+ry*1.02*np.sin(a)+.058*r*np.sin((a-a[0])/(a[-1]-a[0])*np.pi)**.7,np.full(40,top-.070+.002+zz)],1))
vv=np.concatenate(vs); vf=np.array([[i*40+j,i*40+j+1,((i+1)%8)*40+j+1,((i+1)%8)*40+j] for i in range(8) for j in range(39)])[:,::-1]; add('head_capvisor',rg(vv),vf,'fig_black')
# dispatch disc held in the right fist exactly like the grip solved for the flashlight barrel
import json; gj=json.load(open(WORK+'/grip.json')); w=ix['wrist.R']; ax=D1[w]@np.array(gj['axis']); tl=D1[w]@(np.array(gj['tail'])-R.H[w])+Q1[w] if np.linalg.norm(np.array(gj['tail'])-R.H[w])<.3 else D1[w]@np.array(gj['tail'])+Q1[w]; ax=norm(ax); print('disc handle axis',ax.round(2),'tail',tl.round(2)); fr=frame(ax,np.array([1.,0,0])); X,Y=fr[:,1],fr[:,2]
def cylV(r0,r1,l0,l1,n=20):
    t=np.linspace(0,2*np.pi,n,endpoint=False); ci=np.cos(t)[:,None]*X+np.sin(t)[:,None]*Y; V=np.concatenate([tl+ax*l0+ci*r0,tl+ax*l1+ci*r1,[tl+ax*l0,tl+ax*l1]]); F=[[j,(j+1)%n,n+(j+1)%n,n+j] for j in range(n)]+[[(j+1)%n,j,2*n,2*n] for j in range(n)]+[[n+j,n+(j+1)%n,2*n+1,2*n+1] for j in range(n)]; return V,np.array(F)
V,F=cylV(.012,.012,-.03,.20); add('disc_handle',V,F,'fig_wood'); c=tl+ax*(.20+.135); up=ax; sd=norm(np.cross([0,1.,0],ax)); nrm_=np.cross(sd,up); t=np.linspace(0,2*np.pi,56,endpoint=False); rim=lambda r,o:c+np.cos(t)[:,None]*sd*r+np.sin(t)[:,None]*up*r+nrm_*o
for nme,r0,r1,mt in (('disc_ring',.104,.142,'fig_green'),('disc_face',0.0,.1045,'fig_white')):
    vs=[rim(r0,.003),rim(r1,.003),rim(r1,-.003),rim(r0,-.003)]; V=np.concatenate(vs); F=np.array([[i*56+j,i*56+(j+1)%56,((i+1)%4)*56+(j+1)%56,((i+1)%4)*56+j] for i in range(4) for j in range(56)]); add(nme,V,F,mt)
allv=np.concatenate([out[p[0]+'/V'] for p in parts]); print('min z %.3f height %.3f'%(allv[:,2].min(),allv[:,2].max())); piv=Q1[ix['neck02']]; np.savez(WORK+'/figure_base.npz',parts=np.array(parts),HEADPIVOT=piv,**out)
