"""Stage 14: the people of KA 63 and the Caller. Same CC0 base body as the explorer and the station master; blouse, coat and trousers are draped over every pose with the cloth solver of s13_figure.py.
-> work/orang.npz: '<kind>/badan' (origin on the seat, or on the floor for those who stand, facing +Y) and '<kind>/kepala' (origin in the neck, upright) with V N T UV C(colour, roughness) O(open front, back, above, share of cloth); pivots in 'pivot/<kind>'.
   'penelepon/badan', 'penelepon/kepala': the figure of the station master in a soaked conductor's uniform, with a telephone handset and without a face."""
import sys,os; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__))]
import numpy as np, multiprocessing as mp; HERE_=os.path.dirname(os.path.abspath(__file__)); SRC=open(HERE_+'/s13_figure.py').read().split('\n'); at=lambda s:[i for i,l in enumerate(SRC) if l.startswith(s)][0]
G={'__file__':HERE_+'/s13_figure.py','__name__':'s13'}; exec('\n'.join(SRC[at('import sys'):at("for n,a in (('spine03'")]),G); exec('\n'.join(SRC[at('tri=np.concatenate'):at('out={}; parts=[]')]).replace('lib=ctypes','lib=ctypes'),G)
from rig import *; import h01_meshes as h1
R=G['R']; ix=R.ix; nm=R.names; sub=G['sub']; bind=G['bind']; vnorm=G['vnorm']; hand=G['hand']; Do=G['Do']; I3=np.eye(3)
def quad(F): F=np.asarray(F); T=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]) if F.shape[1]==4 else F; return T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
S=lambda x,a,b:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1))
# ---- poses
def lean(D,a):      # rounded back: degrees for spine05..01, neck
    k=0.
    for n,d in zip(('spine05','spine04','spine03','spine02','spine01'),a):
        k-=d
        for j in sub(ix[n]): D[j]=Rx(k)
    for j in sub(ix['neck01']): D[j]=Rx(k*.8)
    return D
def leg(D,s,spread,thigh,shin):
    z=Rz(spread*(1 if s=='L' else -1))
    for j in sub(ix['upperleg01.'+s]): D[j]=z@Rx(thigh)
    for j in sub(ix['lowerleg01.'+s]): D[j]=z@Rx(shin)
    for j in sub(ix['foot.'+s]): D[j]=z
def arm(D,root,s,wrist,elbow,point,palm,grip=False):      # wrist where it should be, elbow towards a direction, hand pointing and palm facing
    Q=R.heads(D,root); sh=Q[ix['upperarm01.'+s]]; u0=R.h('lowerarm01.'+s)-R.h('upperarm01.'+s); f0=R.h('wrist.'+s)-R.h('lowerarm01.'+s); a,b=np.linalg.norm(u0),np.linalg.norm(f0); d=np.array(wrist,float)-sh; L=min(np.linalg.norm(d),(a+b)*.995); d=norm(d); ca=(a*a+L*L-b*b)/(2*a*L); e=np.array(elbow,float); e=norm(e-d*(e@d)); E=sh+a*(d*ca+e*np.sqrt(max(0,1-ca*ca))); W=sh+d*L
    n0=np.cross(u0,f0); n1=np.cross(E-sh,W-E); Du=frame(E-sh,n1)@frame(u0,n0).T; Df=frame(W-E,n1)@frame(f0,n0).T
    w0=R.h('wrist.'+s); h0=R.h('finger3-1.'+s)-w0; tip=R.t('finger3-3.'+s)-w0; pn=np.cross(R.h('finger2-1.'+s)-w0,R.h('finger5-1.'+s)-w0); pn=pn*np.sign(pn@(tip-h0*(tip@h0)/(h0@h0))); Dh=frame(np.array(point,float),np.array(palm,float))@frame(h0,pn).T
    for j in sub(ix['upperarm01.'+s]): D[j]=Du
    for j in sub(ix['lowerarm01.'+s]): D[j]=Df
    for j in sub(ix['lowerarm02.'+s]): D[j]=slerp(Df,Dh,.45)
    for j in sub(ix['wrist.'+s]): D[j]=Dh
    if grip:
        m=ix['wrist.R']
        for j in sub(ix['wrist.R']): 
            k=nm[j][:-1]+s; r=Do[m].T@Do[j]; r=r if s=='R' else np.diag([-1,1,1])@r@np.diag([-1,1,1]); D[ix[k]]=Dh@r
    else:
        ax=np.cross(Dh@norm(h0),Dh@norm(pn))
        for q,k in((1,12),(2,16),(3,10)):
            for f in(2,3,4,5):
                for j in sub(ix[f'finger{f}-{q}.{s}']): D[j]=rot(ax,k)@D[j]
def pose(kind):
    D=np.array([I3]*len(nm)); root=R.hipmid.copy()
    if kind in('b_peci','b_kerudung'):
        lean(D,(0,1,2,3,4)); [leg(D,s,4,2,-2) for s in'LR']
        if kind=='b_peci': arm(D,root,'R',(.20,.20,1.80),(1,.3,-.4),(0,.0,1),(0,1,-.2),True); arm(D,root,'L',(-.27,.05,.86),(-.6,-1,0),(0,.05,-1),(1,0,0))
        else: arm(D,root,'R',(.05,.20,1.02),(1,-.3,-.3),(-1,.05,-.25),(0,-1,.1)); arm(D,root,'L',(-.06,.215,1.01),(-1,-.3,-.3),(1,.05,-.25),(0,-1,.1))
    else:
        root=np.array([0,0,.095]); a={'peci':(-6,2,5,6,6),'topi':(10,6,7,7,6),'kerudung':(-4,3,5,6,7),'nenek':(4,8,10,10,9),'masinis':(-10,3,5,7,8)}[kind]; lean(D,a); sp,th,sh={'peci':(8,86,-3),'topi':(11,85,2),'kerudung':(1.5,86,-4),'nenek':(1.5,86,-7),'masinis':(7,82,14)}[kind]; [leg(D,s,sp,th,sh) for s in'LR']
        for s,q in(('L',-1),('R',1)):
            if kind=='peci': arm(D,root,s,(.155*q,.30+.02*q,.215),(q*.8,-.6,-.2),(-.18*q,1,-.10),(0,-.1,-1))
            if kind=='topi': arm(D,root,s,(.075*q,.40+.015*q,.225),(q,-.3,-.1),(-.55*q,.8,-.45),(-.75*q,-.1,-.6))
            if kind=='kerudung': arm(D,root,s,(.075*q,.245+.03*q,.225+.012*q),(q,-.5,-.2),(-.9*q,.45,-.1),(0,-.1,-1))
            if kind=='nenek': arm(D,root,s,(.05*q,.30+.03*q,.23+.012*q),(q,-.4,-.3),(-.8*q,.55,-.1),(0,-.1,-1))
        if kind=='masinis': arm(D,root,'L',(-.20,.52,.52),(-.7,-.4,-.7),(.1,1,-.1),(0,-.1,-1),True); arm(D,root,'R',(.17,.25,.20),(.8,-.6,-.2),(-.2,1,-.2),(0,-.1,-1))
    if kind in('b_peci','b_kerudung'): Q=R.heads(D,root); root[2]-=Q[ix['foot.R']][2]-R.h('foot.R')[2]
    return D,root
def drape(kind):
    """what s13_figure.py does for the station master, for another pose (UP: the solver has a floor at 0)"""
    D,root=pose(kind); UP=np.array([0,0,.60 if not kind.startswith('b_') else 0.]); G.update(D1=D,pel=root+UP,Q1=R.heads(D,root+UP)); m=np.zeros(len(R.V),int); out={}; seat=not kind.startswith('b_')
    if kind not in('kerudung','nenek','b_kerudung'):
        g=np.load(WORK+'/g_pants.npz'); V,F=g['pantsV'].astype(float),g['pantsF']; pin=np.clip((V[:,2]-.955)/.03,0,1); lo=(R.V[:,2]<1.15)&(hand<.5); cf=R.F[lo[R.F].all(1)]; u=np.unique(cf); m[u]=np.arange(len(u)); P=G['drape'](V,F,bind(V),pin,R.V[u],m[cf],.0,3e-6); out['trousers']=(P[-1].astype(float),quad(F)); pk=(V[:,2]>.5)[F].all(1); more=(F[pk],P)
    else: more=None
    g=np.load(WORK+'/g_coat.npz'); V,F=g['jacketV'].astype(float),g['jacketF']; W=bind(V,hand<.5); pin=np.maximum(np.clip((V[:,2]-1.505)/.02,0,1),np.clip((V[:,2]-1.40)/.06,0,1)*(np.abs(V[:,0])<.16)*.5); up=(R.V[:,2]>.45 if more is None else R.V[:,2]>.90)&(hand<.5); cf=R.F[up[R.F].all(1)]; u=np.unique(cf); m[u]=np.arange(len(u)); CB=G['poses'](R.V[u],R.W[u])
    J=G['drape'](V,F,W,pin,None,np.concatenate([m[cf],more[0]+len(u)]) if more else m[cf],.004,4e-6,np.ascontiguousarray(np.concatenate([CB,more[1]],1)) if more else CB); out['coat']=(J[-1].astype(float),quad(F)); return kind,{n:(v-UP,t) for n,(v,t) in out.items()}
# ---- small solids
def loft(rs,cap=False,close=True):
    n=len(rs[0]); V=np.concatenate(rs); w=n if close else n-1; F=[[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(len(rs)-1) for j in range(w)]
    if cap: V=np.r_[V,[rs[-1].mean(0)]]; F+=[[(len(rs)-1)*n+j,(len(rs)-1)*n+(j+1)%n,len(V)-1,len(V)-1] for j in range(w)]
    return V,quad(np.array(F))
def two(V,T,h=.0012): N=vnorm(V,T); return np.r_[V,V-N*h],np.r_[T,T[:,::-1]+len(V)]
SKIN=np.array([.165,.108,.074])
BV=R.V; BT=quad(R.F); BN=vnorm(BV,BT); hw=R.W[:,ix['head']]; top=BV[hw>.9][:,2].max(); PIV=R.h('neck02').copy(); EYE=np.array([[-.031,.126,1.655],[.031,.126,1.655]])
# ---- faces: young and old, men and women (CC0 shapes, kept in wajah_bentuk.npz), eyes that are balls with an iris
SHP=np.load(HERE_+'/wajah_bentuk.npz'); VALL=np.load(WORK+'/body.npz')['Vall']+[0,0,.030]
LOOK=dict(pemuda=dict(kakek=.05,**{'head-oval':.4,'nose-scale-horiz-incr':.3}),peci=dict(kakek=.55,**{'head-round':.35,'nose-scale-horiz-incr':.5}),topi=dict(kakek=.95,**{'head-square':.4,'l-cheek-inner-decr':.6,'r-cheek-inner-decr':.6}),masinis=dict(kakek=.45,**{'head-square':.5,'head-fat-incr':.25,'nose-scale-horiz-incr':.4}),kerudung=dict(perempuan=1.,**{'head-oval':.4,'nose-scale-horiz-incr':.25}),sanggul=dict(perempuan=1.,**{'head-round':.5,'mouth-lowerlip-volume-incr':.4,'l-eye-scale-incr':.3,'r-eye-scale-incr':.3}),nenek=dict(nenek=.95,**{'l-cheek-inner-decr':.5,'r-cheek-inner-decr':.5}))
def face(kind):      # -> rest vertices of the whole body with this face, and the two eyes (middle, radius)
    A=VALL.copy(); i=SHP['idx']; z=A[i,2]; w=S(z,1.455,1.545)[:,None]
    for n,k in LOOK[kind.replace('b_','')].items(): A[i]+=SHP[n]*k*w
    e=[]
    for a,b in SHP['eyes']: q=A[a:b+1]; x=np.linalg.lstsq(np.c_[2*q,np.ones(len(q))],(q**2).sum(1),rcond=None)[0]; e.append((x[:3],np.sqrt(x[3]+x[:3]@x[:3])))
    return A[:len(BV)],e
def finer(V,T,C=None,round_=.7):      # every triangle in four, the new points lifted onto the curve
    N=vnorm(V,T); e=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1); u,inv=np.unique(e,axis=0,return_inverse=True); m=(len(V)+inv.ravel()).reshape(3,-1); a,b=u.T; P=(V[a]+V[b])/2; P=P-round_*.5*(((P-V[a])*N[a]).sum(1)[:,None]*N[a]+((P-V[b])*N[b]).sum(1)[:,None]*N[b]); x,y,z=m
    return np.r_[V,P],np.concatenate([np.stack([T[:,0],x,z],1),np.stack([x,T[:,1],y],1),np.stack([z,y,T[:,2]],1),np.stack([x,y,z],1)]),None if C is None else np.r_[C,(C[a]+C[b])/2]
EYES=[]      # middle and radius of the eyes of the head being made, for light()
def head(kind):
    """pieces of a head in rest pose: (V,T,colour per vertex,roughness,cloth)"""
    o=[]; k0=kind.replace('b_',''); woman=k0 in('kerudung','sanggul','nenek'); old=k0 in('nenek','peci','topi'); BV,eye=face(kind); BN=vnorm(BV,BT); EYES[:]=[(c-PIV,r) for c,r in eye]; c=SKIN*{'pemuda':1.05,'nenek':.95,'kerudung':1.16,'sanggul':1.20,'topi':.86,'masinis':.92}.get(k0,1.)
    k=(R.W[:,[i for i,n in enumerate(nm) if n.startswith(('head','neck'))]].sum(1)>.6)&(BV[:,2]>1.500); T=BT[k[BT].all(1)]; T,V=h1.compact(T,BV); V=V.astype(float); V,T,_=finer(V,T); C=np.tile(c,(len(V),1)); fr=V[:,1]>.05
    g=lambda x,s:np.exp(-(x/s)**2); hcol=np.array({'nenek':[.12,.12,.115],'topi':[.085,.083,.078],'peci':[.030,.028,.026]}.get(k0,[.0085,.0072,.0062]))
    for ce,er in eye:      # lids, lashes, the shadow under the brow, bags, then the brow itself
        d=V-ce; de=np.linalg.norm(d,axis=1); sx=np.sign(ce[0]); C*=(1-.42*np.exp(-((de-er)/.0085).clip(0)**2)*fr)[:,None]; lash=S(-(de-er),-.0022,-.0004)*np.where(d[:,2]>-.001,.92,.45)*fr*(d[:,1]>.003); C=C*(1-lash[:,None])+np.array([.007,.006,.005])*lash[:,None]
        C*=(1-(.26 if old else .10)*g(d[:,2]+.0185,.0050)*g(d[:,0],.016)*fr)[:,None]; u=(V[:,0]-ce[0])*sx; arch=ce[2]+.0225+.0035*np.clip(u/.020,-1,1)-.0060*np.clip((u-.010)/.016,0,1.4)**2; th=(.0030 if woman else .0043)*(1-.55*np.clip((u-.004)/.024,0,1)); b=g(V[:,2]-arch,th)*S(u,-.023,-.015)*(1-S(u,.022,.030))*fr*(.62 if woman else .80); C=C*(1-b[:,None])+hcol*1.1*b[:,None]
    ml=eye[0][0][2]-.0655; mx=(np.abs(V[:,0])<.030)&(V[:,2]>ml-.02)&(V[:,2]<ml+.02)&fr; lips=g(V[:,2]-ml,.0072)*(1-S(np.abs(V[:,0]),.014,.0255))*fr; lc=np.array([.150,.058,.048])*(1.1 if woman else .82); C=C*(1-.62*lips[:,None])+lc*.62*lips[:,None]; seam=g(V[:,2]-ml-.0006,.0017)*(1-S(np.abs(V[:,0]),.018,.026))*fr; C*=(1-.55*seam)[:,None]
    ck=np.linalg.norm((np.abs(V)-[.040,eye[0][0][1]-.012,eye[0][0][2]-.036])*[1,.8,1],axis=1); C*=(1+np.outer(g(ck,.020)*fr,[.16,-.02,-.05]))*(1-(.30 if old else 0)*g(ck+.004,.018)*fr)[:,None]; C*=(1-.18*g(np.abs(V[:,0])-.030-.35*(ml+.03-V[:,2]).clip(0),.0045)*g(V[:,2]-ml-.012,.016)*fr*(1. if old else .4))[:,None]      # warm cheeks; hollow and lined when old
    if not woman: st=S(ml+.022-V[:,2],0,.012)*fr*(1-lips)*S(V[:,2],1.545,1.565); C=C*(1-.17*st[:,None])+hcol*.17*st[:,None]      # stubble
    rng=np.random.default_rng(sum(map(ord,kind))); C*=(1+.05*np.sin(V[:,0]*160+3*np.sin(V[:,2]*90))*np.sin(V[:,1]*140+V[:,2]*70))[:,None]
    # hair: the scalp again, lifted; its edge is uneven and fades into the skin
    zt=lambda P:P[:,2]-top; line=lambda P:-.050-.078*S(-P[:,1],-.085,.02)-.036*S(-P[:,1],.02,.08)-(.052*S(-P[:,1],-.04,.05) if k0=='pemuda' else 0)+.0045*np.sin(P[:,0]*190+2*np.sin(P[:,0]*83))+.003*np.sin(P[:,1]*260+P[:,2]*150)+(.012*np.exp(-(P[:,0]/.020)**2)*(-1 if woman else .4)); ear=lambda P:(np.abs(P[:,0])>.057)&(P[:,1]>(.022 if k0=='pemuda' else .012))&(zt(P)<-.088); th={'pemuda':.0135,'sanggul':.015,'nenek':.010,'peci':.004,'topi':.005,'masinis':.006,'kerudung':0}.get(k0,0)
    fade=S(zt(V)-line(V),-.016,.004)*(~ear(V)); fade[V[:,1]>.10]*=S(V[V[:,1]>.10][:,2],eye[0][0][2]+.040,eye[0][0][2]+.055); C=C*(1-.93*fade[:,None])+hcol*.93*fade[:,None]; o.append((V,T,C,np.where(fade>.5,.6,.56),0.))
    a=np.radians([0,17,34,48,60,72,84]); t=np.linspace(0,2*np.pi,14,endpoint=False)
    for ce,er in eye: rs=[ce+er*1.0*np.c_[np.sin(x)*np.cos(t),np.full(14,np.cos(x)),np.sin(x)*np.sin(t)] for x in a[1:]]; E=np.r_[[ce+[0,er*1.03,0]],np.concatenate(rs)]; F=[[0,1+(j+1)%14,1+j] for j in range(14)]+[q for i in range(5) for j in range(14) for q in([1+i*14+j,1+i*14+(j+1)%14,1+(i+1)*14+(j+1)%14],[1+i*14+j,1+(i+1)*14+(j+1)%14,1+(i+1)*14+j])]; F=np.array(F); F=F if (vnorm(E,F)*(E-ce)).sum()>0 else F[:,::-1]; o.append((E,F,np.tile(c*.55,(len(E),1)),.07,0.))      # .07: the shader paints the iris, and closes the lid over it
    sc=(zt(BV)>line(BV)-.010)&k&~ear(BV)&~((BV[:,1]>.09)&(BV[:,2]<eye[0][0][2]+.040))
    if th:
        T=BT[sc[BT].all(1)]; T,V=h1.compact(T,BV); V=V.astype(float); V=rim(V,T,np.ones(len(V),bool),14); V,T,_=finer(V,T); N=vnorm(V,T); e=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1); u,ct=np.unique(e,axis=0,return_counts=True); bd=np.unique(u[ct==1]); d=np.linalg.norm(V[:,None]-V[bd][None],axis=2).min(1); w=.0004+th*S(d,0,.030); out_=norm(V-[0,.03,top-.10]); part=np.exp(-((V[:,0]-(.030 if not woman else 0))/.006)**2)*(V[:,1]>-.03)*(V[:,2]>top-.07)*(k0 in('pemuda','sanggul','nenek','masinis'))
        lump=.16*np.sin(V[:,0]*(150 if woman else 210)+3*np.sin(V[:,1]*40))+.10*np.sin(V[:,0]*90+V[:,1]*130+V[:,2]*110); V=V+(N*.4+out_*.6)*(w*(1+lump*(th>.008))*(1-.75*part))[:,None]; o.append((V,T,np.tile(hcol,(len(V),1)),.46,0.))
    q=BV[(hw>.9)&(np.abs(BV[:,2]-(top-.070))<.008)]; cx=(q.min(0)+q.max(0))/2; rx,ry=(q[:,0].max()-q[:,0].min())/2+.006,(q[:,1].max()-q[:,1].min())/2+.006; t=np.linspace(0,2*np.pi,36,endpoint=False); ring=lambda z,k,dy=0,kx=1,ky=1,dz=0:np.stack([cx[0]+rx*k*kx*np.cos(t),cx[1]+dy+ry*k*ky*np.sin(t),top-.070+z+dz*np.sin(t)],1)
    if kind in('peci','b_peci'): V,T=loft([ring(-.010,1.0,dz=.012),ring(-.010,1.035,dz=.012),ring(.005,1.035,dz=.006),ring(.02,1.03),ring(.040,1.01),ring(.058,.985),ring(.064,.955),ring(.058,.80),ring(.056,.3)],True); o.append((V,T,np.tile([.010,.010,.011],(len(V),1)),.62,0.))
    if kind=='topi':
        V,T=loft([ring(.005,1.0),ring(.004,1.05),ring(-.004,1.42,ky=.98,dz=.004),ring(-.001,1.44,ky=.98,dz=.004),ring(.008,1.06),ring(.030,1.055),ring(.074,.99),ring(.090,.90,dz=-.004),ring(.082,.62,ky=1.1),ring(.066,.18,ky=2.2)],True); c_=np.tile([.055,.046,.034],(len(V),1)); c_[4*36:6*36]=[.012,.010,.009]; o.append((V,T,c_,.7,0.))
    if kind in('sanggul','nenek'):
        c0=np.array([0,-.082 if kind=='sanggul' else -.070,1.640 if kind=='sanggul' else 1.632]); r=.050 if kind=='sanggul' else .032; a=np.linspace(-np.pi/2,np.pi/2,11); V,T=loft([c0+np.stack([r*np.cos(x)*np.cos(t)*1.3,np.full(36,-r*np.sin(x)*.8),r*np.cos(x)*np.sin(t)*(1+.09*np.sin(3*t+x*2))],1) for x in a]); V[:,1]=c0[1]-(V[:,1]-c0[1]); T=T if (vnorm(V,T)*(V-c0)).sum()>0 else T[:,::-1]; o.append((V,T,np.tile(hcol,(len(V),1)),.46,0.))
    if kind in('kerudung','b_kerudung'):      # a loose scarf over the hair, open round the face, its folds gathered under the chin
        from scipy.interpolate import CubicSpline; rs=[]; sw=np.linspace(0,1,64); Z=np.array([(top+.0135-top,.06,.06,-.01,0,0),(.011,.45,.45,-.006,0,0),(-.012,.82,.84,-.004,0,0),(-.045,1.11,1.10,-.002,0,0),(-.062,1.18,1.15,-.002,42,.012),(-.095,1.23,1.18,-.004,50,.016),(-.14,1.20,1.17,-.006,51,.014),(-.185,1.13,1.13,-.004,43,.012),(-.215,1.08,1.10,.0,22,.006),(-.238,1.10,1.13,.004,3,0),(-.265,1.22,1.20,.002,0,0),(-.292,1.44,1.32,-.004,0,0),(-.322,1.66,1.44,-.010,0,0)]); u=np.arange(len(Z)); cs=CubicSpline(u,Z)
        for x in np.r_[np.arange(0,3.01,.5),np.arange(3.5,12.01,.5)]:
            z,kx,ky,dy,op,fw=cs(x); op=max(op,0) if x>3.4 else 0; fw=max(fw,0); a=np.radians(90+op+(360-2*op)*sw); low=S(-z,.17,.30); w=1+.010*np.sin(a*9+z*60)+low*(.045*np.sin(a*8+1.7*np.sin(a*3)+z*14)+.022*np.sin(a*17-z*30)); hang=1+(.12 if z<-.1 else 0)*np.exp(-((a-np.radians(270))/.6)**2); rs.append(np.stack([cx[0]+rx*kx*w*np.cos(a),cx[1]+dy+(ry*ky*w*hang)*np.sin(a)+fw*np.sin(a).clip(0),np.full(64,top+z)+.010*np.sin(a).clip(0)*(op>0)-low*.018*np.sin(a*5+.6)],1))
        V,T=loft(rs[::-1],close=False); T=T[:,::-1] if (vnorm(V,T)*(V-[0,.02,top-.12])).sum(1).mean()<0 else T; V,T=two(V,T,.003); o.append((V,T,np.tile([.19,.175,.15],(len(V),1)),.72,1.))
    return [(V-PIV,T,C,r,w) for V,T,C,r,w in o]
def rim(V,T,near,n=40):
    """a cut edge follows the triangles in zigzag: draw it smooth, and let the cloth beside it follow"""
    e=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1); u,ct=np.unique(e,axis=0,return_counts=True); b=u[ct==1]; b=b[near[b].all(1)]; V=V.copy(); W0=V.copy(); k=np.unique(b); m=np.zeros(len(V)); np.add.at(m,b.ravel(),1)
    for _ in range(n): a=np.zeros_like(V); np.add.at(a,b[:,0],V[b[:,1]]); np.add.at(a,b[:,1],V[b[:,0]]); g=k[m[k]>=2]; V[g]=V[g]*.5+a[g]/m[g][:,None]*.5
    if len(k): from scipy.spatial import cKDTree; d,j=cKDTree(W0[k]).query(W0); w=np.clip(1-d/.022,0,1)*(d>1e-9); V=V+(V[k]-W0[k])[j]*w[:,None]
    return V
def body(kind,dr):
    """clothes, hands, feet of a pose; origin on the seat"""
    base={'pemuda':'peci','sanggul':'kerudung','b_pemuda':'b_peci'}.get(kind,kind); D,root=pose(base); Q=R.heads(D,root); P=R.skin(D,Q); o=[]; woman=base in('kerudung','nenek','b_kerudung'); stand_=base.startswith('b_')
    # shirts and blouses
    V,T=dr['coat']; rest=np.load(WORK+'/g_coat.npz')['jacketV']; c=np.tile({'topi':[.10,.085,.065],'masinis':[.035,.042,.055],'pemuda':[.17,.15,.13],'b_pemuda':[.16,.15,.13]}.get(kind,[.20,.19,.17]),(len(V),1)).astype(float)
    ce=rest[T].mean(1); lim=(1.478-(.022 if 'kerudung' in kind else .095 if woman else .055)*np.exp(-(np.abs(ce[:,0])/(.036 if woman else .022))**1.6)*(ce[:,1]>.0)); T=T[(ce[:,2]<lim)|(np.hypot(ce[:,0],ce[:,1]-.01)>.094)]; T,V,rest,c=h1.compact(T,V,rest,c); V=rim(V,T,(rest[:,2]>1.36)&(np.hypot(rest[:,0],rest[:,1]-.01)<.12))      # neckline
    if kind in('nenek',): sh=rest[:,2]+.35*np.abs(rest[:,0]+(.0 if kind=='nenek' else .12))-(1.33 if kind=='nenek' else 1.43); m=S(sh,-.012,.012); V=V+vnorm(V,T)*((.011+.003*np.sin(rest[:,0]*70+rest[:,2]*40))*m)[:,None]; c=c*(1-m[:,None])+np.array([.075,.05,.035])*m[:,None]      # a shawl over the shoulders
    o.append((V,T,c,.78,1.,'kain',800))
    if 'trousers' in dr: V,T=dr['trousers']; o.append((V,T,np.tile([.055,.05,.045] if kind!='masinis' else [.03,.034,.042],(len(V),1)),.8,.55,'kain',480))
    else:      # a wrapped batik skirt: a skin round both legs together
        from scipy.spatial import ConvexHull; legw=R.W[:,[i for i,n in enumerate(nm) if n.startswith(('upperleg','lowerleg','pelvis','spine05','spine04','root'))]].sum(1)>.6; rs=[]; kn=(Q[ix['lowerleg01.L']]+Q[ix['lowerleg01.R']])/2; an=(Q[ix['foot.L']]+Q[ix['foot.R']])/2; hp=root.copy(); pts=P[legw]; n=40
        way=[(hp+[0,0,.17],[0,.15,1.]),(hp+[0,.02,.10],[0,-.3,1.])]+[(hp*(1-u)+kn*u,None) for u in(.18,.42,.66,.88)]+[(kn*(1-u)+an*u,None) for u in(.02,.22,.45,.70,.93)] if not stand_ else [(hp+[0,0,.16],[0,0,1.]),(hp+[0,0,.06],[0,0,1.])]+[(hp*(1-u)+an*u,None) for u in np.linspace(.08,.93,9)]
        for i,(p,a) in enumerate(way):
            a=norm(np.array(a)) if a is not None else norm((way[i-1][0]-(way[i+1][0] if i+1<len(way) else 2*p-way[i-1][0]))); d=pts-p; q=d[(np.abs(d@a)<.035)&(np.linalg.norm(d,axis=1)<.36)]; X=np.array([1.,0,0]); Y=norm(np.cross(a,X)); xy=np.c_[q@X,q@Y]; H=xy[ConvexHull(xy).vertices]; t=np.linspace(0,2*np.pi,n,endpoint=False); dr_=np.c_[np.cos(t),np.sin(t)]; c0=(H.min(0)+H.max(0))/2; sup=((H-c0)@dr_.T).max(0)      # support function, then the polygon it bounds
            r=np.array([min(sup[k]/max(np.cos(t[k]-t[j]),1e-3) for k in range(n) if np.cos(t[k]-t[j])>.2) for j in range(n)]); w=1+.012*np.sin(5*t+i*1.7)+.010*np.sin(11*t-i); rs.append(p+((c0[0]+dr_[:,0]*(r*w+.009))[:,None]*X+(c0[1]+dr_[:,1]*(r*w+.009))[:,None]*Y))
        fine=[]; [fine.extend([rs[i]*(1-u)+rs[i+1]*u for u in(0,.5)]) for i in range(len(rs)-1)]; fine.append(rs[-1]); V,T=loft(fine); T=T if (vnorm(V,T)*(V-np.repeat([f.mean(0) for f in fine],n,0))).sum(1).mean()>0 else T[:,::-1]; j=np.arange(len(V)); s_=(j//n)*.045; t_=(j%n)*.030; pt=.5+.5*np.sin(s_*70)*np.sin(t_*66+s_*35); V,T=two(V,T,.004); c=np.array([.085,.045,.022])*(1-pt[:,None])+np.array([.19,.145,.085])*pt[:,None]; o.append((V,T,np.r_[c,c],.8,1.,'kain',620))
    # collar, neck, hands, feet
    if not woman and kind!='masinis' or kind=='masinis':
        if woman: pass
        else:
            nk=np.radians(90+16+(360-32)*np.linspace(0,1,25)); c0=np.array([0,.010,1.494]); cl=[np.stack([(.060+a)*np.cos(nk),c0[1]+(.063+a)*np.sin(nk),c0[2]+z-.022*np.sin(nk).clip(0)-dz*np.sin(nk).clip(0)**3],1) for a,z,dz in((.010,-.012,0),(.005,.030,0),(.0075,.034,0),(.014,.026,.004),(.030,-.006,.030),(.029,-.008,.030))]; V,T=loft(cl,close=False); V=(V-R.h('neck01'))@D[ix['spine01']].T+Q[ix['neck01']]; T=T if (vnorm(V,T)*(V-V.mean(0)))[25*3:25*5].sum()>0 else T[:,::-1]; V,T=two(V,T,.001); o.append((V,T,np.tile(o[0][2][0],(len(V),1)),.8,1.,'kerah',190))
            t_=np.linspace(0,2*np.pi,25); V,T=loft([np.stack([(.052+a)*np.cos(t_),c0[1]+(.055+a)*np.sin(t_),np.full(25,c0[2]+z)-.016*np.sin(t_).clip(0)],1) for a,z in((.0,.012),(.002,-.004),(.008,-.022),(.016,-.044),(.022,-.066))],close=False); V=(V-R.h('neck01'))@D[ix['spine01']].T+Q[ix['neck01']]; T=T if (vnorm(V,T)*(V-V.mean(0))).sum()>0 else T[:,::-1]; o.append((V,T,np.tile([.30,.28,.24],(len(V),1)),.85,0.,'kaos',160))      # the vest under it
    for sel,name,nt in(((R.W[:,[i for i,n in enumerate(nm) if n.startswith(('neck','spine01','clavicle','spine02'))]].sum(1)>.6)&(BV[:,2]>(1.33 if woman else 1.34))&(BV[:,2]<1.555),'leher',210 if woman else 200),(hand>.05,'tangan',620)):
        T=BT[sel[BT].all(1)]; T,V,N=h1.compact(T,P,BN); V=V-(vnorm(V,T)*.0025 if name=='leher' else 0); o.append((V,T,np.tile(SKIN*(.92 if kind=='nenek' else 1.),(len(V),1)),.48,0.,name,nt))
    b=np.load(WORK+'/g_boots.npz')
    if woman: sel=(R.W[:,[i for i,n in enumerate(nm) if n.startswith(('foot','toe','lowerleg02'))]].sum(1)>.6); T=BT[sel[BT].all(1)]; T,V=h1.compact(T,P); o.append((V,T,np.tile(SKIN*.85,(len(V),1)),.5,0.,'kaki',300))
    else: V=np.concatenate([b['bootV'],b['bootV']*[-1,1,1]]); F=np.concatenate([b['bootF'],b['bootF'][:,::-1]+len(b['bootV'])]); F=F[V[F].mean(1)[:,2]<.125]; V=R.skin(D,Q,V,bind(V)); o.append((V,quad(F),np.tile([.016,.013,.011],(len(V),1)),.34,0.,'sepatu',200))      # shoes: the shaft stays inside the trousers
    low=0. if stand_ else (P[(R.W[:,[i for i,n in enumerate(nm) if n.startswith('upperleg')]].sum(1)>.7)&(P[:,1]<.25)][:,2].min()+.036); piv=(PIV-R.h('neck01'))@D[ix['neck01']].T+Q[ix['neck01']]; sh=np.array([0,0,low]); return [(V-sh,)+tuple(x) for V,*x in o],piv-sh
def light(o,k=1.,tol=.02):      # simplified, joined, with how open every point is
    import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
    Vs,Ts,Ns,Cs,Us=[],[],[],[],[]; q=0
    for V,T,C,r,w,name,nt in o:
        T=np.asarray(T); N=vnorm(V,T); t=h1.simplify(V,T,min(1.,nt*k/len(T)),tol,(np.c_[N,C],[.05]*3+[1.]*3)) if len(T)>nt*k else T; t,V,N,C,r=h1.compact(t,V,N,C,np.broadcast_to(r,len(V))); Vs.append(V);Ts.append(t+q);Ns.append(N);Cs.append(np.c_[C,r]);Us.append(np.full(len(V),w)); q+=len(V)
    V,T,N,C,w=map(np.concatenate,(Vs,Ts,Ns,Cs,Us)); tree=BVHTree.FromPolygons(V.tolist(),T.tolist()); kk=np.arange(24)+.5; ph=np.arccos(1-kk/24); th=2.399963*kk; ray=np.c_[np.sin(ph)*np.cos(th),np.sin(ph)*np.sin(th),np.cos(ph)]; up=np.where(abs(N[:,2:])<.9,[[0,0,1.]],[[1.,0,0]]); a=norm(np.cross(N,up)); b=np.cross(N,a); op=np.zeros(len(V)); ab=np.zeros(len(V))
    for i in range(len(V)):
        s=Vector((V[i]+N[i]*.004).tolist()); x=0.
        for d,z in zip((ray@np.array([a[i],b[i],N[i]])).tolist(),ray[:,2].tolist()): h=tree.ray_cast(s,Vector(d),.30)[3]; x+=z*(1. if h is None else (h/.30)**.8)
        op[i]=x/ray[:,2].sum(); ab[i]=np.mean([tree.ray_cast(s,Vector(d),.7)[0] is None for d in((0,0,1),(.3,0,.95),(-.3,0,.95),(0,.3,.95),(0,-.3,.95),(.55,.3,.78),(-.55,.3,.78),(0,-.6,.8))])
    from scipy.spatial import cKDTree; near=cKDTree(V).query(V,k=7)      # a corner that is tucked into something else must not leave a black spot on what can be seen
    for _ in range(2): j=near[1]; q=np.where((N[j]*N[:,None]).sum(2)>.35,1/(near[0]+.006),0); op=np.maximum(op,(op[j]*q).sum(1)/q.sum(1)*.9); ab=(ab[j]*q).sum(1)/q.sum(1)
    op=np.where(w<.5,np.maximum(op,.55 if len(EYES) else .42),np.maximum(op,.26)); ax=np.abs(N).argmax(1); UV=np.stack([np.where(ax==0,V[:,1],V[:,0]),np.where(ax==2,V[:,1],V[:,2])],1)*3.
    for ce,er in EYES: e=(C[:,3]<.10)&(np.linalg.norm(V-ce,axis=1)<er*1.2); UV[e]=(V[e]-ce)[:,[0,2]]/er; op[e]=.85; ab[e]=.7      # on the eyes: where on the ball
    return dict(V=V,N=N,T=T,UV=UV,C=C,O=np.c_[op,op,ab,w])
def caller():
    """the station master's figure in Karsa's soaked khaki; where the face was, only skin"""
    F=np.load(WORK+'/figure.npz',allow_pickle=True); piv=F['HEADPIVOT']; kh=[.050,.041,.022]; col=dict(trousers=[.030,.026,.018],coat=kh,placket=kh,pockets=kh,collar=kh,belt=[.011,.009,.008],buckle=[.10,.085,.05],buttons=[.10,.085,.05],hands=[.215,.20,.175],boot=[.012,.011,.010],sole=[.012,.011,.010]); lim=dict(trousers=3200,coat=4200,hands=1500,boot=900,sole=300,buttons=420,collar=400,pockets=260,placket=180,belt=260,buckle=60); o=[]
    for n,c in col.items(): V=F[n+'/V'].astype(float); T=F[n+'/T']; V,T=weld(V,T); wet=n in('trousers','coat','placket','pockets','collar'); d=np.ones(len(V)) if not wet else (1-.42*S(1.0-V[:,2],-.1,.95))*(.8+.2*np.sin(V[:,0]*31+2*np.sin(V[:,2]*17))); o.append((V,T,np.array(c)*d[:,None],.30 if n in('hands',) else .42 if wet else .3,1. if wet else 0.,n,lim[n]))
    # the handset in the right hand, its cord torn off
    a0=F['disc_handle/V'].astype(float); ax=norm(a0[20:40].mean(0)-a0[:20].mean(0)); tl=a0[:20].mean(0)+ax*.10; fr=frame(ax,np.array([0,1.,0])); X,Y=fr[:,1],fr[:,2]; t=np.linspace(0,2*np.pi,16,endpoint=False); ci=lambda r:(np.cos(t)[:,None]*X+np.sin(t)[:,None]*Y)*r; tube=lambda ps,r:loft([p+(lambda f:(np.cos(t)[:,None]*f[:,1]+np.sin(t)[:,None]*f[:,2])*q)(frame(d,np.array([.3,.2,1.]) if abs(d@np.array([.3,.2,1.]))<.9 else X)) for p,d,q in zip(ps,np.gradient(ps,axis=0),np.broadcast_to(r,len(ps)))],True)
    s=np.linspace(-.115,.115,13); ps=tl+np.outer(s,ax)-np.outer((s/.115)**2*.020,X)*-1; o.append((*tube(ps,.0135+.004*np.abs(s/.115)),None,.28,0.,'gagang',300))
    for e in(-1,1): c=tl+ax*e*.108+X*.022; o.append((*loft([c+X*h+(np.cos(t)[:,None]*ax+np.sin(t)[:,None]*Y)*r for h,r in((-.012,.004),(-.012,.022),(.004,.029),(.022,.031),(.026,.027),(.024,.004))]),None,.28,0.,'gagang',150))
    u=np.linspace(0,1,150); p0=tl-ax*.12; w=2*np.pi*26*u; ps=p0+np.outer(u*.34,[0,-.02,-1])+np.outer(np.sin(w)*.010,[1,0,0])+np.outer(np.cos(w)*.010,[0,1,0]); V,T=loft([p+np.array([[.0024*np.cos(q),.0024*np.sin(q),.0016*np.sin(q*2)] for q in np.linspace(0,2*np.pi,4,endpoint=False)]) for p in ps]); o.append((V,T,None,.35,0.,'kabel',1300))
    o=[(V,T if (vnorm(V,T)*(V-V.mean(0))).sum()>0 or n=='kabel' else T[:,::-1],np.tile([.008,.008,.009],(len(V),1)) if C is None else C,r,k,n,m) for V,T,C,r,k,n,m in o]; body_=light(o)
    # the head: radius over direction, smoothed until nothing is left of eyes, nose and mouth
    V=F['head_skin/V'].astype(float); T=F['head_skin/T']; V,T=weld(V,T); D1=lean(np.array([I3]*len(nm)),(0,0,0,0,0)); c=piv+np.array([0,.048,.092]); d=V-c; r=np.linalg.norm(d,axis=1); u=d/r[:,None]; up=u[:,2]>-.74
    def sh(u): x,y,z=u.T; return np.stack([np.ones(len(u)),x*x,y,z,y*y,y*z,z*z,y*y*y,z*z*z,y*z*z,y*y*z,x*x*y,x*x*z,x**4,z**4],1)
    b=np.round(u*7).astype(int); _,i=np.unique(b,axis=0,return_inverse=True); i=i.ravel(); far=np.zeros(i.max()+1); np.maximum.at(far,i,r); keep=up&(r>far[i]*.93)&(np.abs(V[:,0])<.074)&~((np.abs(V[:,0])<.022)&(u[:,1]>.55)&(u[:,2]>-.62)&(u[:,2]<.40)); co=np.linalg.lstsq(sh(u[keep]),r[keep],rcond=None)[0]; fit=lambda u:sh(u)@co
    from scipy.spatial import cKDTree; out_=up&(r>far[i]*.95); tr=cKDTree(u[out_]); ro=r[out_]; share=lambda w,x:S(w[:,1],.02,.34)*S(w[:,2],-.86,-.66)*(np.abs(x)<.0745)
    def env(w): dd,jj=tr.query(w,k=6); q=1/(dd+.01); return (ro[jj]*q).sum(1)/q.sum(1)
    m=share(u,V[:,0]); rad=lambda w:(lambda m:env(w)*(1-m)+fit(w)*m)(S(w[:,1],.02,.34)*S(w[:,2],-.86,-.66))-.0045*S(w[:,2],.66,.78); cs=np.array([.235,.215,.185]); dim=lambda P,u:1-.12*np.exp(-((np.abs(P[:,:1]-c[0])-.031)**2+(P[:,2:]-c[2]-.02)**2)/.016**2)*(u[:,1:2]>.4)
    t=T[(m[T]<.30).any(1)]; V1=V-vnorm(V,T)*(.0060*S(share(u,V[:,0]*0),.0,.16))[:,None]; t,V1=h1.compact(t,V1); hp=[(V1,t,cs*dim(V1,norm(V1-c)),.27,0.,'kulit',1500)]
    az,el=np.meshgrid(np.radians(np.linspace(-84,84,57)),np.radians(np.linspace(-58,66,45))); w=np.stack([np.sin(az)*np.cos(el),np.cos(az)*np.cos(el),np.sin(el)],2).reshape(-1,3); q=np.arange(57*45).reshape(45,57); ms=S(w[:,1],.02,.34)*S(w[:,2],-.86,-.66); T1=np.concatenate([np.stack([q[:-1,:-1],q[:-1,1:],q[1:,1:]],2).reshape(-1,3),np.stack([q[:-1,:-1],q[1:,1:],q[1:,:-1]],2).reshape(-1,3)]); T1=T1[(ms[T1]>.12).all(1)]
    P=c+w*(rad(w)+.0004)[:,None]; T1=T1 if (vnorm(P,T1)*w).sum()>0 else T1[:,::-1]; T1,P=h1.compact(T1,P); hp.append((P,T1,cs*dim(P,norm(P-c)),.27,0.,'wajah',1500)); N=vnorm(V,T); P=V; print('wajah kosong',len(P),'puncak',round(float(np.abs(fit(w)-env(w))[ms>.95].max()),4))
    # the station master's cap hid that there is no skull under it: the back of the head is drawn new, wet hair combed down over it
    V2=F['head_hair/V'].astype(float); D2=np.concatenate([V2,P[out_&(np.abs(P[:,0])<.076)]])-c; r2=np.linalg.norm(D2,axis=1); u2=D2/r2[:,None]; tr2=cKDTree(u2); na,ne=72,44; az,el=np.meshgrid(np.linspace(0,2*np.pi,na+1),np.radians(np.linspace(-46,90,ne))); w=np.stack([np.sin(az)*np.cos(el),np.cos(az)*np.cos(el),np.sin(el)],2).reshape(-1,3)
    dd,jj=tr2.query(w,k=30); g_=np.exp(-(dd/np.maximum(dd[:,5:6],.10))**2); g_[:,0]+=1e-9; R2=((r2[jj]*g_).sum(1)/g_.sum(1)).reshape(ne,na+1)
    for _ in range(6): R2[:,-1]=R2[:,0]; R2[1:-1,1:-1]=(R2[1:-1,1:-1]*2+R2[:-2,1:-1]+R2[2:,1:-1]+R2[1:-1,:-2]+R2[1:-1,2:])/6; e_=(R2[1:-1,0]*2+R2[:-2,0]+R2[2:,0]+R2[1:-1,1]+R2[1:-1,-2])/6; R2[1:-1,0]=e_; R2[1:-1,-1]=e_; R2[-1]=R2[-1].mean()
    line=w[:,2]-(.70-.95*S(-w[:,1],-.45,.25)-.25*S(-w[:,1],.35,.9)); x_=w[:,0]*R2.ravel(); ear=(np.abs(x_)>.060)&(w[:,1]>-.30)&(w[:,2]<.22); hair=S(line,-.01,.05)*(1-ear); lift=-.0035+.0085*S(line,0,.16)*(1-ear)*(1+.22*np.sin(az.ravel()*31+3*np.sin(el.ravel()*5)))
    Q=c+w*(R2.ravel()+lift)[:,None]; q=np.arange(ne*(na+1)).reshape(ne,na+1); T2=np.concatenate([np.stack([q[:-1,:-1],q[:-1,1:],q[1:,1:]],2).reshape(-1,3),np.stack([q[:-1,:-1],q[1:,1:],q[1:,:-1]],2).reshape(-1,3)]); keep=(line>0)|(w[:,1]<.10); T2=T2[keep[T2].all(1)]; Q[:]=Q; C2=cs*.8*(1-hair[:,None])+np.array([.007,.0065,.006])*hair[:,None]
    V,t=weld(Q,T2); C2=C2[cKDTree(Q).query(V)[1]]; t=t if (vnorm(V,t)*(V-c)).sum()>0 else t[:,::-1]; t,V,C2=h1.compact(t,V,C2); hp.append((V,t,C2,.26,0.,'rambut',1700)); hd=light([(a-piv,)+tuple(x) for a,*x in hp]); q=hd['V']+piv-c; rr=np.linalg.norm(q,axis=1); uu=q/rr[:,None]; f_=(np.abs(rr-fit(uu))<.003)&(uu[:,1]>.2)&(uu[:,2]>-.8); hd['O'][f_,:3]=np.maximum(hd['O'][f_,:3],[.95,.95,.8]); return body_,hd,piv
def weld(V,T): _,f,i=np.unique(np.round(V*2e4).astype(int),axis=0,return_index=True,return_inverse=True); T=i.ravel()[T]; return V[f],T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
KINDS=['peci','topi','pemuda','kerudung','sanggul','nenek','b_peci','b_kerudung','b_pemuda','masinis']
def make(kind):
    dr=np.load(WORK+'/orang_kain.npz'); base={'pemuda':'peci','sanggul':'kerudung','b_pemuda':'b_peci'}.get(kind,kind); b,p=body(kind,{n:(dr[f'{base}/{n}/V'],dr[f'{base}/{n}/T']) for n in('coat','trousers') if f'{base}/{n}/V' in dr.files}); EYES[:]=[]; B_=light(b,.5); B2=light(b,2.6,.006); hp=head(kind); sz=lambda q,many:140 if np.max(q[3])<.1 else many; H_=light([(*q[:5],'kepala',(760 if n==0 else 60 if np.max(q[3])<.1 else 240)) for n,q in enumerate(hp)]); H2=light([(*q[:5],'kepala',(3400 if n==0 else 200 if np.max(q[3])<.1 else 1500)) for n,q in enumerate(hp)],1.,.004)
    if kind in('b_pemuda','pemuda'):      # the other hand
        for x in(B_,H_,B2,H2): x['UV'][x['C'][:,3]<.10]*=[-1,1]; x['V']=x['V']*[-1,1,1]; x['N']=x['N']*[-1,1,1]; x['T']=x['T'][:,::-1]
        p=p*[-1,1,1]
    return kind,B_,H_,p,B2,H2
if __name__=='__main__':
    if 'kain' in sys.argv[1:] or not os.path.exists(WORK+'/orang_kain.npz'):
        os.environ['OMP_NUM_THREADS']='1'
        ALL=['peci','topi','masinis','b_peci','kerudung','nenek','b_kerudung']; todo=[k for k in ALL if k in sys.argv] or ALL; old=dict(np.load(WORK+'/orang_kain.npz')) if len(todo)<7 else {}
        with mp.Pool(4) as pool: D=dict(pool.imap_unordered(drape,todo,1))
        np.savez(WORK+'/orang_kain.npz',**{k:v for k,v in old.items() if k.split('/')[0] not in todo},**{f'{k}/{n}/{x}':a.astype(np.float32 if x=='V' else np.int32) for k,o in D.items() for n,v in o.items() for x,a in zip('VT',v)}); print('draped')
    with mp.Pool(4) as pool: L=pool.map(make,KINDS,1)
    out={}; names=[]; EYES[:]=[]; b,h,p=caller(); L.append(('penelepon',b,h,p))
    for k,b,h,p,*near in L:
        for n,x in(('badan',b),('kepala',h),*zip(('badan_d','kepala_d'),near)): names.append(f'{k}/{n}'); [out.__setitem__(f'{k}/{n}/{a}',v.astype(np.int32 if a=='T' else np.float32)) for a,v in x.items()]
        out['pivot/'+k]=np.array(p,np.float32); print('%-11s badan %5d kepala %5d dekat %s  z %.3f..%.3f  leher %s'%(k,len(b['T']),len(h['T']),[len(x['T']) for x in near],b['V'][:,2].min(),b['V'][:,2].max(),np.round(p,3)))
    np.savez(WORK+'/orang.npz',daftar=np.array(names),**out)
