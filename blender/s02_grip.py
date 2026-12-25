"""Stage 2: solve the right-hand grip on the flashlight against the real hand surface, plus thumb poses and a relaxed left hand.
Everything is expressed as rotation deltas relative to the wrist bone."""
import numpy as np, sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tools'))
from rig import *; from scipy.optimize import minimize
R=Rig(); GLOVE=.0014; RB=.0135; TAIL=.0
tri=np.concatenate([R.F[:,[0,1,2]],R.F[:,[0,2,3]]]); n=np.cross(R.V[tri[:,1]]-R.V[tri[:,0]],R.V[tri[:,2]]-R.V[tri[:,0]]); VN=np.zeros_like(R.V)
for k in range(3): np.add.at(VN,tri[:,k],n)
VN=norm(VN); Vg=R.V+VN*GLOVE
def handframe(s):
    w=R.h('wrist.'+s); m=[R.h(f'finger{i}-1.{s}') for i in (2,3,4,5)]
    f=norm(m[1]-w); t=norm((m[0]-m[3])-f*np.dot(m[0]-m[3],f)); p=np.cross(t,f)*(1 if s=='R' else -1); return w,f,t,p,m
w,f,t,p,m=handframe('R')
hb=[i for i,nm in enumerate(R.names) if nm.endswith('.R') and (nm.startswith('finger') or nm.startswith('metac') or nm.startswith('wrist'))]
hv=np.where(R.W[:,hb].sum(1)>.5)[0]
def fingerchain(s,angles,base=None):
    """angles: dict bone -> (flex, spread, twist) degrees. returns deltas relative to the wrist for all hand bones"""
    w,f,t,p,m=handframe(s); D=np.tile(np.eye(3),(len(R.names),1,1)); sg=1 if s=='R' else -1
    for i in R.order:
        nm=R.names[i]
        if not nm.endswith('.'+s) or not (nm.startswith('finger') or nm.startswith('metac')): continue
        par=D[R.P[i]]
        a=angles.get(nm[:-2],(0,0,0)); d=norm(R.T[i]-R.H[i])
        if nm.startswith('finger1'):
            side=norm(np.cross(d,p)); side=norm(side); ax=norm(np.cross(d,THN[s])); sp=THN[s]
        else: ax=norm(np.cross(d,p))*1.0; sp=p
        D[i]=par@rot(d,a[2])@rot(sp,a[1])@rot(ax,a[0])
    return D
# thumb pad normal at rest (palmar side of the distal phalanx): estimated from the nail-opposite surface
THN={}
for s_ in 'LR':
    b=R.ix['finger1-3.'+s_]; d=norm(R.T[b]-R.H[b]); w_,f_,t_,p_,m_=handframe(s_); q=R.V[R.W[:,b]>.9]; q=q-q.mean(0); q=q-np.outer(q@d,d)
    ev,U=np.linalg.eigh(q.T@q); nn=U[:,1]; nn=norm(nn-d*(nn@d))      # flattened direction of the thumb tip = pad normal
    THN[s_]=nn*np.sign(nn@(p_+.5*norm(m_[2]-R.T[b]))); print('thumb pad normal',s_,THN[s_].round(2),'eig',ev.round(5))
def heads(D):
    Q=np.zeros_like(R.H); wi=R.ix['wrist.R']
    for i in R.order:
        if i==wi: Q[i]=R.H[i]
        elif i in hb and R.P[i] in hb: Q[i]=Q[R.P[i]]+D[R.P[i]]@(R.H[i]-R.H[R.P[i]])
    return Q
WH=R.W[hv][:,hb]; 
def posed(D,V=None):
    V=Vg[hv] if V is None else V; Q=heads(D); o=np.zeros((len(hv),3))
    for k,b in enumerate(hb):
        ww=WH[:,k]; o+=ww[:,None]*((V-R.H[b])@D[b].T+Q[b])
    return o
seg={}
for i in range(1,6):
    for j in (1,2,3):
        b=hb.index(R.ix[f'finger{i}-{j}.R']); seg[i,j]=np.where(WH[:,b]>.8)[0]
palm=np.where(WH[:,[hb.index(R.ix[x+'.R']) for x in ('wrist','metacarpal1','metacarpal2','metacarpal3','metacarpal4')]].sum(1)>.7)[0]
def axis_from(q):   # q: obliquity, tilt out of the palm, offset along palm normal, offset along finger dir
    a=norm(-t*np.cos(np.radians(q[0]))-f*np.sin(np.radians(q[0]))+p*np.sin(np.radians(q[1]))); c=(m[1]+m[2])/2+p*q[2]+f*q[3]; return a,c
def dist(P,a,c): 
    d=P-c; return np.linalg.norm(d-np.outer(d@a,a),axis=1)-RB
def ang(x):
    A={}
    for k,i in enumerate((2,3,4,5)):
        b=x[k*4:k*4+4]; A[f'finger{i}-1']=(b[0],b[3],0); A[f'finger{i}-2']=(b[1],0,0); A[f'finger{i}-3']=(b[2],0,0)
    return A
FV={}
for i in (1,2,3,4,5):     # per-finger vertex subsets keep each solve small
    cols=[hb.index(R.ix[f'finger{i}-{j}.R']) for j in (1,2,3)]; FV[i]=np.where(WH[:,cols].max(1)>.8)[0]
def posed_sub(D,sub):
    Q=heads(D); o=np.zeros((len(sub),3)); V=Vg[hv][sub]; W_=WH[sub]
    for k,b in enumerate(hb):
        ww=W_[:,k]
        if ww.max()>0: o+=ww[:,None]*((V-R.H[b])@D[b].T+Q[b])
    return o
PIPAX={}
def fl(b,i,a,c):
    A={f'finger{i}-1':(b[0],b[3],0),f'finger{i}-2':(b[1],0,0),f'finger{i}-3':(b[2],0,0)}
    P=posed_sub(fingerchain('R',A),FV[i]); d=dist(P,a,c); L=0
    for j in (1,2,3):
        k=np.isin(FV[i],seg[i,j]); dd=d[k]; mn=np.sort(dd)[:3].mean(); wt={1:.4,2:1.2,3:1.6}[j]; L+=wt*(max(mn,0)*1000)**2
    L+=2.5*np.sum(np.minimum(d+.0006,0)**2)*1e6
    L+=.004*(b[2]-.6*b[1])**2+.03*b[3]**2+.002*(b[0]-50)**2
    return L+np.minimum(b[0]-5,0)**2+np.minimum(b[1]-5,0)**2+np.minimum(b[2]-2,0)**2+np.maximum(b[1]-108,0)**2+np.maximum(b[2]-72,0)**2+np.maximum(b[0]-92,0)**2
seeds={i:[[30,55,30,0],[50,75,45,0],[65,60,35,0]] for i in (2,3,4,5)}
def solve_all(q,seeds,it=3):
    a,c=axis_from(q); X=[];T=0
    for i in (2,3,4,5):
        rs=[minimize(fl,np.array(s0,float),args=(i,a,c),method='Powell',options=dict(maxiter=it,xtol=.1,ftol=1e-3)) for s0 in seeds[i]]
        r=min(rs,key=lambda r:r.fun); X.append(r.x); T+=r.fun
    dp=dist(Vg[hv][palm],a,c); T+=1.2*(max(np.partition(dp,5)[:6].mean(),0)*1000)**2+3*np.sum(np.minimum(dp+.0008,0)**2)*1e6+.10*(q[0]-4)**2+.05*q[1]**2
    return T,X
# --- shared curl first: put the barrel inside an already closed fist ---
def shared(u):
    mc,pi,q=u[0],u[1],u[2:6]; A={}
    for k,i in enumerate((2,3,4,5)): A[f'finger{i}-1']=(mc+3*k,0,0); A[f'finger{i}-2']=(pi+3*k,0,0); A[f'finger{i}-3']=(.55*pi,0,0)
    P=posed_sub(fingerchain('R',A),ALLF); a,c=axis_from(q); d=dist(P,a,c); L=0
    for i in (2,3,4,5):
        for j in (1,2,3): dd=np.sort(d[SEGI[i,j]])[:3].mean(); L+=(dd*1000)**2*{1:.6,2:1,3:1}[j]
    dp=np.sort(dist(Vg[hv][palm],a,c)); L+=4*(dp[:6].mean()*1000)**2
    return L+.10*(q[0]-4)**2+.05*q[1]**2+.01*(mc-55)**2
ALLF=np.unique(np.concatenate([FV[i] for i in (2,3,4,5)])); SEGI={(i,j):np.where(np.isin(ALLF,seg[i,j]))[0] for i in (2,3,4,5) for j in (1,2,3)}
rs=[]
for mc in (40,58):
    for pi in (50,75):
        for fo in (-.005,.012): rs.append(minimize(shared,[mc,pi,6,0,.036,fo],method='Nelder-Mead',options=dict(maxiter=260,initial_simplex=np.array([[mc,pi,6,0,.036,fo]]+[list(np.array([mc,pi,6,0,.036,fo])+np.eye(6)[k]*[10,10,8,6,.006,.008][k]) for k in range(6)]))))
r=min(rs,key=lambda r:r.fun); print('shared curl',round(r.fun,1),r.x.round(3),[round(k.fun) for k in rs],flush=True)
mc,pi=r.x[:2]; q=r.x[2:6]; PR={i:np.array([mc+3*(i-2),pi+3*(i-2),.55*pi,0]) for i in (2,3,4,5)}
_fl=fl
def fl(b,i,a,c): return _fl(b,i,a,c)+.12*np.sum((b-PR[i])**2*[1,1,1,4])+3*np.sum(np.maximum(np.abs(b-PR[i])-16,0)**2)
seeds={i:[PR[i]] for i in PR}; T,X=solve_all(q,seeds,4); stepq=np.array([4,3,.0015,.002])
for rnd in range(3):
    for k in range(4):
        for sg in (1,-1):
            q2=np.array(q,float); q2[k]+=sg*stepq[k]; T2,X2=solve_all(q2,{i:[X[i-2]] for i in seeds},2)
            if T2<T-.05: T,q,X=T2,q2,X2
    stepq=stepq/2
T2,X2=solve_all(q,{i:[X[i-2]]+seeds[i] for i in seeds},6)
if T2<T: T,X=T2,X2
print('grip loss',round(T,2),flush=True)
x=np.concatenate([np.concatenate(X),q]); a,c=axis_from(x[16:20]); D=fingerchain('R',ang(x)); P=posed(D); d=dist(P,a,c)
print('flexion',x[:16].reshape(4,4).round(1).tolist(),'axis q',x[16:20].round(4))
for i in (2,3,4,5): print('finger',i,'pad gap mm',[round(float(d[seg[i,j]].min()*1000),2) for j in (1,2,3)])
near=d<.004; s_=((P-c)@a)[near]; lo,hi=np.percentile(s_,1),np.percentile(s_,99); print('n',{k:len(v) for k,v in seg.items()}); print('fist spans',lo.round(4),hi.round(4))
idx=np.concatenate([seg[2,j] for j in (1,2,3)]); radial=((P-c)@a)[idx].min(); print('index radial edge',radial)
tail_s=radial-.011; tail=c+a*tail_s      # tail cap end 17 mm past the index finger
# ---- thumb poses ----
pad=seg[1,3]; bt=R.ix['finger1-3.R']; dd=norm(R.T[bt]-R.H[bt])
nrm=VN[hv][pad]; padset=pad[(nrm@THN['R']>.75)&(((Vg[hv][pad]-R.H[bt])@dd)>.35*np.linalg.norm(R.T[bt]-R.H[bt]))&(((Vg[hv][pad]-R.H[bt])@dd)<.95*np.linalg.norm(R.T[bt]-R.H[bt]))]
print('pad verts',len(padset))
def thumbang(y,A): A=dict(A); A['finger1-1']=(y[0],y[1],y[2]); A['finger1-2']=(y[3],0,0); A['finger1-3']=(y[4],0,0); return A
TH=np.concatenate([seg[1,j] for j in (1,2,3)]); IDX=np.concatenate([seg[2,j] for j in (1,2,3)]+[seg[3,j] for j in (1,2,3)])
from scipy.spatial import cKDTree
TS=np.unique(np.concatenate([TH,padset,IDX]))
def tloss(y,target,nd,wn,A,keep):
    D=fingerchain('R',thumbang(y,A)); P=np.zeros((len(hv),3)); P[TS]=posed_sub(D,TS); c0=P[padset].mean(0); nn=D[bt]@THN['R']
    L=(4 if keep else 1)*(np.linalg.norm(c0-target)*1000)**2+wn*(1-nn@nd)*100
    dt=dist(P[TH],a,c); s=(P[TH]-tail)@a; pen=np.where(s>0.0005,np.minimum(dt+.0005,0),0); L+=np.sum(pen**2)*1e6*.8
    tr=cKDTree(P[IDX]); q,_=tr.query(P[TH]); L+=np.sum(np.minimum(q-.0035,0)**2)*1e6*.15*keep
    L+=.004*(y[0]-10)**2+.004*y[1]**2+.02*y[2]**2+.002*(y[3]-20)**2+.002*(y[4]-25)**2+np.sum(np.maximum(np.abs(y[:3])-[55,60,35],0)**2)+np.maximum(-5-y[3],0)**2+np.maximum(-12-y[4],0)**2+np.maximum(y[4]-80,0)**2+np.maximum(y[3]-62,0)**2
    return L
def solve(target,nd,wn,y0,keep=1):
    many=len(y0)>3; R0=[]
    for y00 in y0:
        r=minimize(tloss,np.array(y00,float),args=(target,nd,wn,A,keep),method='Powell',options=dict(maxiter=2 if many else 8,xtol=.1,ftol=1e-3)); R0.append(r)
    R0.sort(key=lambda r:r.fun); out=[]
    for r in R0[:3]:
        for k in range(3): r=minimize(tloss,r.x,args=(target,nd,wn,A,keep),method='Powell',options=dict(maxiter=8,xtol=.05,ftol=1e-4))
        out.append(r)
    b=min(out,key=lambda r:r.fun)
    D=fingerchain('R',thumbang(b.x,A)); P=posed(D); print('  thumb loss',round(b.fun,2),'pad err mm',round(np.linalg.norm(P[padset].mean(0)-target)*1000,2),'align',round((D[bt]@THN['R'])@nd,3),'angles',b.x.round(1),flush=True); return b.x
A=ang(x); starts=[[a0,a1,0,a3,35] for a0 in (-25,5,35) for a1 in (-40,0,40) for a3 in (10,45)]
press=solve(tail-a*.0010,a,1.0,starts); 
touch=solve(tail-a*.0034,a,1.0,[press]); hover=solve(tail-a*.013-f*.002,a,.5,[touch])
# walking hold: thumb laid over the side of the barrel / index finger
midb=P[seg[2,2]].mean(0); wrapT=c+a*(radial+.012)+norm(-f*.35+p*1.0)*(RB+.002); wrap=solve(wrapT,-norm(wrapT-(c+a*((wrapT-c)@a))),.6,starts)
# relaxed left hand
rel={}
for k,i in enumerate((2,3,4,5)): rel[f'finger{i}-1']=(14+6*k,[-2,0,1,3][k],0); rel[f'finger{i}-2']=(20+5*k,0,0); rel[f'finger{i}-3']=(12+3*k,0,0)
rel['finger1-1']=(6,0,0); rel['finger1-2']=(8,0,0); rel['finger1-3']=(14,0,0)
ten=dict(rel)
for k,i in enumerate((2,3,4,5)): ten[f'finger{i}-1']=(26+7*k,[-1,0,1,2][k],0); ten[f'finger{i}-2']=(40+6*k,0,0); ten[f'finger{i}-3']=(24+3*k,0,0)
ten['finger1-1']=(12,0,0); ten['finger1-2']=(16,0,0); ten['finger1-3']=(24,0,0)
import json
json.dump(dict(fingers={k:list(map(float,v)) for k,v in A.items()},press=press.tolist(),touch=touch.tolist(),hover=hover.tolist(),wrap=wrap.tolist(),relaxed=rel,tense=ten,
  axis=a.tolist(),tail=tail.tolist(),THN={k:v.tolist() for k,v in THN.items()},frame=dict(w=w.tolist(),f=f.tolist(),t=t.tolist(),p=p.tolist())),open(WORK+'/grip.json','w'),indent=1)
import glview as g
hf=np.isin(R.F,hv).all(1); remap=-np.ones(len(R.V),int); remap[hv]=np.arange(len(hv)); HF=remap[R.F[hf]]
ims=[]
for y in (wrap,hover,press):
    P=posed(fingerchain('R',thumbang(y,A)))
    fl=[(*g.cyl(tail,tail+a*.105,RB-.0004),(.12,.12,.13)),(*g.cyl(tail+a*.105,tail+a*.118,RB,.019),(.12,.12,.13)),(*g.cyl(tail+a*.118,tail+a*.150,.019),(.12,.12,.13)),(*g.cyl(tail-a*.003,tail,.007),(.7,.25,.1))]
    ce=c
    for e in (-a*.32-f*.02+p*.12, p*.34-a*.05, -p*.2+f*.1-a*.25,  f*.3+p*.1-a*.1):
        ims.append(g.render([(P,HF,(.55,.42,.34))]+fl,ce+e,ce,28,(400,400)))
g.sheet(ims,4,'/tmp/w/grip.jpg')
