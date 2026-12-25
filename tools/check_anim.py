"""numerical acceptance tests for the performance"""
import sys; sys.path[:0]=['/home/user/stasiun/blender']
import numpy as np, json; from rig import *
R=Rig(); a=np.load(WORK+'/anim.npz'); T=a['T']; D=a['D'].astype(float); Q=a['Q'].astype(float); dt=T[1]-T[0]; vis=(T>=-6.5)&(T<=24.5); bad=0
def rep(n,v,lim,unit=''):
    global bad; ok=v<=lim; bad+=not ok; print(f"{'PASS' if ok else 'FAIL'}  {n}: {v:.2f}{unit} (limit {lim}{unit})")
SB=float(np.linalg.norm((R.h('toe.L')-R.h('foot.L'))[:2]))
for s in 'LR':
    f=R.h('foot.'+s); d=R.h('toe.'+s)-f; d[2]=0; d=norm(d); pts={'heel':f*[1,1,0]-d*.058,'ball':f*[1,1,0]+d*SB,'tip':f*[1,1,0]+d*(SB+.088)}; P={}
    for k,v in pts.items():
        b=R.ix[('toe.' if k!='heel' else 'foot.')+s]; P[k]=np.einsum('nij,j->ni',D[:,b],v-R.H[b])+Q[:,b]
    lo=min(p[vis][:,2].min() for p in P.values()); rep(f'sole {s} deepest ground penetration',max(0,-lo*1000),1.5,' mm')
    con=a['con'+s]==1; pit=a['pitch'+s]; sl=0
    for k,p in P.items():
        m=con[1:]&con[:-1]&vis[1:]; m&=(np.abs(pit[1:])<.05)&(np.abs(pit[:-1])<.05) if k!='tip' else (pit[1:]>=0)&(pit[:-1]>=0)&(a['pitch'+s][1:]-a['beta'+s][1:]<.2)
        v=np.linalg.norm(np.diff(p[:,:2],axis=0),axis=1)*1000; sl=max(sl,v[m].max())
    rep(f'planted foot {s} slide per 1/60 s',sl,.3,' mm')
    st=np.min([p[:,2] for p in P.values()],0); rep(f'foot {s} floats while loaded',(st[con&vis]).max()*1000,1.5,' mm')
    k=a['knee'+s][vis]; rep(f'knee {s} hyper-extension (min flexion deficit)',max(0,2-k.min()),0,' deg'); rep(f'knee {s} max flexion',k.max(),75,' deg')
    leg=np.linalg.norm(Q[:,R.ix['foot.'+s]]-a['foot'+s],axis=1)[vis].max()*1000; rep(f'ankle {s} IK miss',leg,.5,' mm')
aR=a['aR'][T>7.6]
for n,k,lo,hi in (('wrist flexion',5,-45,45),('wrist deviation',6,-25,18),('forearm rotation',4,-70,70),('elbow',3,0,142),('shoulder abduction',1,-5,80)):
    rep(f'R {n} outside human range',max(0,lo-aR[:,k].min(),aR[:,k].max()-hi),0,' deg')
for n in ('head','spine01','upperarm02.R','lowerarm01.R','wrist.R','upperarm02.L','wrist.L','root'):
    M=D[:,R.ix[n]]; w=np.array([log(M[i].T@M[i+1]) for i in range(len(M)-1)])/dt; w=np.einsum('nij,nj->ni',M[:-1],w); ac=np.linalg.norm(np.diff(w,axis=0),axis=1)/dt; v=np.degrees(np.linalg.norm(w,axis=1))
    vv=vis[1:-1]; print(f'      {n:13s} peak speed {v[vis[1:]].max():6.0f} deg/s   peak accel {np.degrees(ac[vv].max()):7.0f} deg/s2 at t={T[1:-1][vv][ac[vv].argmax()]:.2f}')
G=json.load(open(WORK+'/grip.json')); w=R.ix['wrist.R']; ax=np.einsum('nij,j->ni',D[:,w],np.array(G['axis'])); rep('flashlight vs hand drift',np.abs(ax-a['axis']).max()*1000,.01,' mrad')
i=(T>8.2)&((T<14.58)|(T>15.16)); lens=a['tail']+a['axis']*.15; e=np.degrees(np.arccos(np.clip(np.sum(norm(a['aimP']-lens)*a['axis'],1),-1,1))); rep('beam aim error (outside the deliberate shake at 14.6-15.2 s)',e[i].max(),1.0,' deg'); j=np.where(i)[0][e[i].argmax()]; print('      worst at t=%.2f'%T[j])
h=Q[:,R.ix['head']]; print('head height bob (walk) mm',np.ptp(h[(T>0)&(T<4),2])*1000, ' pelvis',np.ptp(a['pel'][(T>0)&(T<4),2])*1000)
print('FAILED' if bad else 'ALL PASSED',bad)
