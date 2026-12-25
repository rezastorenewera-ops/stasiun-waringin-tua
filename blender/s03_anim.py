"""Stage 3: the performance. Footfalls -> pelvis path -> leg IK -> counter-rotating torso -> arms -> flashlight raise, switch press and aim.
All timing/pose keys live in this file; edit and re-run. Output work/anim.npz sampled at 60 Hz (character walks toward +Y, stops near y=0)."""
import numpy as np, json, sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from rig import *; from scipy.interpolate import PchipInterpolator as PC, CubicSpline as CS; from scipy.optimize import least_squares; from scipy.ndimage import gaussian_filter1d as gf
R=Rig(); G=json.load(open(WORK+'/grip.json')); FPS=60; DUR=25.0; PRE=8.0      # shot runs from t=-6.5 to t=24.5; t=0 is the old first frame, so every original key keeps its time
T=np.arange(-PRE,DUR+1/FPS/2,1/FPS); N=len(T)
TK=np.where(T>12,12+.4*(1-np.exp(-np.maximum(T-12,0)/.4)),T); tk=lambda t:t if t<=12 else 12+.4*(1-np.exp(-(t-12)/.4))      # the first twelve seconds' curves glide to rest here; later acting is added on top with ext()
def ease(t,a,b):                      # minimum-jerk 0..1
    u=np.clip((t-a)/(b-a),0,1); return u**3*(10-15*u+6*u*u)
def keys(ks,kind=PC):
    k=np.array(ks,float); f=kind(k[:,0],k[:,1:]) ; v=f(np.clip(TK,k[0,0],k[-1,0])); return v[:,0] if v.shape[1]==1 else v
def ext(ks):      # additive layer: starts and ends flat
    k=[[ks[0][0]-.25]+list(ks[0][1:])]+[list(x) for x in ks]+[[ks[-1][0]+.25]+list(ks[-1][1:])]; k=np.array(k,float); v=PC(k[:,0],k[:,1:])(np.clip(T,k[0,0],k[-1,0])); return v[:,0] if v.shape[1]==1 else v
rng=np.random.default_rng(7)
def noise(amp,f0,f1,n=7):
    s=np.zeros(N)
    for _ in range(n): f=rng.uniform(f0,f1); s+=np.sin(2*np.pi*(f*T+rng.uniform()))/np.sqrt(f/f0)
    return amp*s/np.sqrt(n/2)
# ------------------------------------------------------------------ footfalls: foot, heel-strike time, ankle y, |x|, toe-out
ST=[('R',-2.04,-5.92,.062,6),('L',-1.45,-5.34,.060,7),('R',-.86,-4.755,.064,6),('L',-.27,-4.165,.060,7),('R',.325,-3.575,.066,6),('L',.915,-2.99,.058,7.5),('R',1.51,-2.405,.063,6),
    ('L',2.115,-1.83,.066,7),('R',2.73,-1.27,.062,6.5),('L',3.37,-.745,.070,8),('R',4.05,-.275,.078,8),('L',4.80,.115,.088,9),('R',5.72,-.105,.112,15)]
NP=14; ST=[('L' if k%2 else 'R',-2.04-.588*k+.006*np.sin(k*2.1),-5.92-.586*k+.007*np.sin(k*1.7+1),.062+.004*np.sin(k*2.9),6.4+.7*np.sin(k*1.3)) for k in range(NP,0,-1)]+ST      # the walk in from further down the platform
anc={s:R.h('foot.'+s) for s in 'LR'}; toeh={s:R.h('toe.'+s) for s in 'LR'}
HA=anc['L'][2]; SB=float(np.linalg.norm((toeh['L']-anc['L'])[:2])); ST_=.088; SH=.058; JZ=toeh['L'][2]      # ankle height, ankle->ball, ball->tip, ankle->heel edge
def footgeo(pitch,beta):
    """vertical extent + ankle offsets. pitch>0 heel up, beta toe bend. returns ankle (s,z) relative to tip anchor, to heel anchor and lowest z relative to the ankle"""
    p=np.radians(pitch); tau=np.radians(pitch-beta)
    r=lambda s,z,a:(s*np.cos(a)+z*np.sin(a),-s*np.sin(a)+z*np.cos(a))     # rotate (s fwd,z up) nose-down by a
    j=r(SB,JZ-HA,p); q=r(0,-JZ,tau); e=r(ST_,-JZ,tau); ball=(j[0]+q[0],j[1]+q[1]); tip=(j[0]+e[0],j[1]+e[1]); heel=r(-SH,-HA,p)      # toe hinge sits JZ above the sole
    return tip,ball,heel
feet={}
for s in 'LR':
    ev=[(i,)+x[1:] for i,x in enumerate(ST) if x[0]==s]
    Pk=[];Bk=[];St=[]
    for n,(i,hs,y,x,yaw) in enumerate(ev):
        last=n==len(ev)-1; spd=np.clip((y-ST[i-1][2] if i else .59)/.59,.25,1) if i else 1
        if i==len(ST)-1: spd=.12
        hsP=-17.5*spd**.8; tf=hs+.085+.05*spd
        Pk+=[(hs,hsP)]+([(hs+.055,hsP*.42)] if spd>.3 else [])+[(tf,0)]; Bk+=[(hs,-6*spd),(tf,0)]
        if not last:
            on=ST[i+1][1]; nxt=ev[n+1]; sp2=np.clip((nxt[2]-y)/1.17,.18,1); ds=.115+.10*(1-sp2); to=on+ds
            pk=22+30*sp2; ho=on-.20*sp2-.02
            Pk+=[(ho,0),(on,pk*.42),(to,pk),(to+.07,pk*1.10),(to+(nxt[1]-to)*.52,pk*.22),(to+(nxt[1]-to)*.80,-10*sp2)]
            Bk+=[(ho,0),(on,pk*.42),(to-.03,min(pk*.80,37)),(to+.10,18*sp2),(to+(nxt[1]-to)*.5,0)]
            St.append((hs,to,y,x,yaw,nxt))
        else: St.append((hs,99,y,x,yaw,None))
    # after stopping: the unloaded rear (right) heel peels up as weight moves onto the front leg, then resettles
    if s=='R': Pk+=[(6.25,0),(8.35,0),(9.25,11.5),(9.9,13.5),(10.8,12.0),(12.4,12.6)]; Bk+=[(6.25,0),(8.35,0),(9.25,11.5),(9.9,13.5),(10.8,12.0),(12.4,12.6)]
    else: Pk+=[(12.4,0)]; Bk+=[(12.4,0)]
    dd=lambda K:np.array([k for j,k in enumerate(sorted(K)) if j==0 or k[0]-sorted(K)[j-1][0]>1e-3])
    P=PC(*dd(Pk).T); B=PC(*dd(Bk).T); feet[s]=dict(P=lambda t,P=P:P(tk(t)),B=lambda t,B=B:B(tk(t)),St=St)
def ankle_stance(s,t,st):
    hs,to,y,x,yaw,_=st; p=float(feet[s]['P'](t)); b=float(feet[s]['B'](t)); tip,ball,heel=footgeo(p,b)
    if p>=0: q=(SB+ST_-tip[0],-tip[1])          # toe tip anchored where it lies when the foot is flat
    else: q=(-SH-heel[0],-heel[1])               # heel edge anchored
    sg=-1 if s=='L' else 1; ya=np.radians(yaw); return y+q[0]*np.cos(ya),max(q[1],-min(tip[1],ball[1],heel[1])),sg*x+sg*q[0]*np.sin(ya)
FP={s:dict(pos=np.zeros((N,3)),pitch=np.zeros(N),beta=np.zeros(N),yaw=np.zeros(N),con=np.zeros(N,int)) for s in 'LR'}
clrk=PC([0,.10,.28,.5,.74,.90,1],[0,.018,.036,.026,.040,.020,0])
for s in 'LR':
    F=feet[s]; sg=-1 if s=='L' else 1
    for i,t in enumerate(T):
        p=float(F['P'](t)); b=float(F['B'](t)); o=FP[s]; o['pitch'][i]=p; o['beta'][i]=b
        for st in F['St']:
            hs,to,y,x,yaw,nx=st
            if hs<=t<=to:
                a=ankle_stance(s,t,st); o['pos'][i]=[a[2],a[0],a[1]]; o['yaw'][i]=yaw; o['con'][i]=1; break
            if nx is not None and to<t<nx[1]:
                n2=[q for q in F['St'] if abs(q[0]-nx[1])<1e-6][0]; h=1e-3; a0=ankle_stance(s,to,st); a0b=ankle_stance(s,to-h,st); a1=ankle_stance(s,n2[0],n2); a1b=ankle_stance(s,n2[0]+h,n2)
                Tt=n2[0]-to; u=(t-to)/Tt; v0=(a0[0]-a0b[0])/h; v1=(a1b[0]-a1[0])/h*.6
                L=a1[0]-a0[0]; q=np.linspace(0,1,2)
                # quintic with matched end velocities, zero end acceleration bias
                c=np.array([a0[0],v0*Tt,0]); r_=np.array([a1[0]-a0[0]-v0*Tt,v1*Tt-v0*Tt,0]); M=np.array([[1,1,1],[3,4,5],[6,12,20]]); k=np.linalg.solve(M,r_)
                yy=c[0]+c[1]*u+k[0]*u**3+k[1]*u**4+k[2]*u**5
                tip,ball,heel=footgeo(p,b); amp=np.clip(L/1.1,.35,1); z=float(clrk(u))*amp-min(tip[1],ball[1],heel[1])
                w=u*u*(3-2*u); arc=np.sin(np.pi*u)*(-.012)       # swing foot passes slightly medial
                o['pos'][i]=[a0[2]+(a1[2]-a0[2])*w+sg*arc,yy,z]; o['yaw'][i]=yaw+(nx[4]-yaw)*w; break
# ---- after t=12: the right foot steps up to the threshold, later snatches itself back; the left heel lifts and settles with the weight
def restep(s,toff,ton,y1,x1,yaw1,pk,hsp,after):
    o=FP[s]; sg=-1 if s=='L' else 1; i0=int(np.argmin(abs(T-toff))); i1=int(np.argmin(abs(T-ton))); pre=ton-toff; p0,b0,yw0=o['pitch'][i0-60],o['beta'][i0-60],o['yaw'][i0-60]; y0,x0=o['ref'][i0][0],o['ref'][i0][1]
    P=PC([toff-.42,toff-.12,toff,toff+.06,toff+.5*pre,toff+.82*pre,ton,ton+.13]+[a[0] for a in after],[p0,p0+(pk-p0)*.45,pk,pk*1.05,pk*.2,hsp*.7,hsp,0]+[a[1] for a in after]); B=PC([toff-.42,toff-.12,toff,toff+.10,toff+.5*pre,ton,ton+.13]+[a[0] for a in after],[b0,b0+(min(pk,34)-b0)*.5,min(pk*.85,34),10,0,hsp*.3,0]+[a[1] for a in after])
    def stance(p,b,y,x,yaw):
        tip,ball,heel=footgeo(p,b); q=(SB+ST_-tip[0],-tip[1]) if p>=0 else (-SH-heel[0],-heel[1]); ya=np.radians(yaw); return np.array([sg*x+sg*q[0]*np.sin(ya),y+q[0]*np.cos(ya),max(q[1],-min(tip[1],ball[1],heel[1]))])
    A0=stance(float(P(toff)),float(B(toff)),y0,x0,yw0); A1=stance(hsp,hsp*.3,y1,x1,yaw1); V0=(A0-stance(float(P(toff-.004)),float(B(toff-.004)),y0,x0,yw0))/.004
    for i in range(int(np.searchsorted(T,toff-.42)),N):
        t=T[i]; e=min(t,(after[-1][0] if after else ton+.13)); p,b=float(P(e)),float(B(e)); o['pitch'][i]=p; o['beta'][i]=b
        if t<=toff: o['pos'][i]=stance(p,b,y0,x0,yw0); o['yaw'][i]=yw0; o['con'][i]=1
        elif t>=ton: o['pos'][i]=stance(p,b,y1,x1,yaw1); o['yaw'][i]=yaw1; o['con'][i]=1; o['ref'][i]=(y1,x1)
        else:
            u=(t-toff)/pre; w=u**3*(10-15*u+6*u*u); h=u*(1-u)**3*(1+3*u); tip,ball,heel=footgeo(p,b); q=A0+(A1-A0)*w; q[1]+=V0[1]*pre*h*.6; q[2]=float(clrk(u))*.8-min(tip[1],ball[1],heel[1]); o['pos'][i]=q; o['yaw'][i]=yw0+(yaw1-yw0)*w; o['con'][i]=0
for s_ in 'LR': k_=[x for x in ST if x[0]==s_][-1]; FP[s_]['ref']=np.tile([k_[2],k_[3]],(N,1))
restep('R',17.62,18.22,.560,.098,12,30,-9,[(19.2,0),(21.55,0)])
restep('R',21.66,22.03,.045,.118,17,15,4,[(22.25,0),(25.4,0)])
def heel_lift(s,ks):      # planted foot: heel peels about the ball while the toes stay put
    o=FP[s]; e=ext(ks); sg=-1 if s=='L' else 1
    for i in np.where(T>12)[0]:
        if e[i]<=1e-4: continue
        p=o['pitch'][i]+e[i]; b=o['beta'][i]+e[i]; tip,ball,heel=footgeo(p,b); q=(SB+ST_-tip[0],-tip[1]); ya=np.radians(o['yaw'][i]); y,x=o['ref'][i]; o['pitch'][i]=p; o['beta'][i]=b; o['pos'][i]=[sg*x+sg*q[0]*np.sin(ya),y+q[0]*np.cos(ya),max(q[1],-min(tip[1],ball[1],heel[1]))]
heel_lift('L',[(18.15,0),(18.75,13),(19.6,15.5),(21.0,14.5),(21.62,0),(22.4,0)])
# ------------------------------------------------------------------ pelvis
hs=[(x[1],x[0],x[2],x[3]) for x in ST]      # rhythm of the walk
yk=[];xk=[];zk=[]
for i in range(1,len(hs)):
    t0=hs[i-1]; t1=hs[i]; Ts=t1[0]-t0[0]; ds=.12
    yk.append((t1[0]+ds*.45,(t0[2]+t1[2])/2-.012)); zk.append((t1[0]+ds*.35,-.019 if i<10+NP else -.010)); xk.append((t1[0]+ds*.45,0))
    if i<len(hs)-1:
        n=hs[i+1]; tm=t1[0]+.5*(n[0]-t1[0])+.05; yk.append((tm,t1[2]+.012)); zk.append((tm,.012 if i<10+NP else .004)); xk.append((tm,(-1 if t1[1]=='L' else 1)*(.024 if i<10+NP else .034)))
yk=[k for k in yk if k[0]<4.75]; xk=[k for k in xk if k[0]<5.0]; zk=[k for k in zk if k[0]<5.4]
#  stop: momentum carries the hips over the front foot, rocks back, settles; later weight rolls onto the front (left) leg while aiming
yk+=[(4.90,-.075),(5.25,.018),(5.62,.040),(5.95,.022),(6.45,-.018),(7.1,-.022),(7.9,-.012),(8.6,.018),(9.4,.062),(10.2,.074),(11.2,.069),(12.4,.076)]
xk+=[(5.25,-.036),(5.68,-.020),(6.05,.020),(6.55,.044),(7.2,.040),(7.9,.028),(8.6,-.010),(9.3,-.046),(10.1,-.054),(11.2,-.050),(12.4,-.053)]
zk+=[(5.75,-.014),(6.1,-.008),(6.7,-.004),(7.6,-.006),(8.4,-.016),(9.3,-.030),(10.2,-.036),(12.4,-.036)]
stop=ease(T,5.3,6.6)
Epy=ext([(13.75,0),(14.0,-.018),(14.6,-.034),(15.5,-.030),(16.5,-.004),(17.2,-.012),(17.62,.030),(18.22,.190),(18.75,.292),(19.4,.312),(20.6,.306),(21.40,.300),(21.62,.205),(21.95,.045),(22.35,-.012),(22.9,.006),(25,.010)])
Epx=ext([(13.8,0),(14.7,.018),(15.6,.016),(16.7,-.006),(17.45,-.030),(17.9,-.022),(18.4,.040),(19.2,.088),(20.4,.084),(21.40,.080),(21.72,-.006),(22.1,.010),(22.7,.030),(25,.026)])
Epz=ext([(13.8,0),(14.05,-.012),(14.8,-.004),(16.5,0),(17.5,-.004),(17.95,-.012),(18.35,-.022),(19.2,-.012),(20.9,-.014),(21.50,-.018),(21.80,-.044),(22.3,-.030),(23.2,-.022),(25,-.022)])
py=keys(yk,CS)+noise(.0022,.25,.7)*stop; px=keys(xk,PC)+noise(.0022,.2,.6)*stop; px=gf(px,4)+Epx; py=gf(py,2)+gf(Epy,3)
pz=gf(keys(zk,PC),4)+R.hipmid[2]-.021+noise(.0010,.25,.5)*stop+gf(Epz,3)
fR,fL=FP['R']['pos'],FP['L']['pos']; sep=(fR[:,1]-fL[:,1]); walk=1-ease(T,4.6,6.1)
def lag(x,s): return np.interp(T-s,T,x)
pyaw=gf(np.clip(sep/.59,-1.2,1.2)*4.6,5)*(.25+.75*walk)+keys([(-1,0),(5.6,0),(6.6,-4.5),(7.8,-3.5),(9.3,3.0),(10.3,4.0),(12.4,3.6)])+gf(ext([(13.8,0),(14.6,-5),(15.6,-4.5),(16.6,-.5),(17.3,1.5),(18.2,5.5),(19.0,3.5),(19.65,2.5),(20.05,-4),(20.9,-4.5),(21.5,1),(21.9,-7),(22.6,-8.5),(25,-8)]),4)
# pelvic list: swing side drops just after each heel strike
lst=np.zeros(N)
for i,(t0,s,_,_) in enumerate(hs[:-1]):
    d=hs[i+1][0]-t0; a=3.6*(1 if i<10+NP else .55); lst+=(1 if s=='R' else -1)*a*np.exp(-.5*((T-(t0+.30*d))/(.17*d))**2)
plist=gf(lst,3)+keys([(-1,0),(5.7,0),(6.6,3.4),(7.6,2.8),(8.5,0),(9.3,-3.6),(10.2,-4.2),(12.4,-4.0)])+gf(ext([(13.8,0),(14.7,2.2),(15.6,2.0),(16.8,-.5),(17.6,-1.8),(18.3,3.4),(19.2,6.8),(21.4,6.6),(21.8,.5),(22.5,2.6),(25,2.4)]),4)      # >0 : left side drops
tw=gf(np.gradient(py,1/FPS),6); ptilt=6.5+1.2*np.sin(np.unwrap(np.interp(T,[h[0] for h in hs],np.pi*2*np.arange(len(hs))))-.6)*walk+keys([(-1,0),(5.6,0),(8.3,0),(9.6,3.5),(12.4,4.2)])+gf(ext([(13.8,0),(14.1,-2.5),(15.4,-1.5),(16.6,0),(18.2,1.5),(19.4,2.2),(21.4,2.0),(21.8,-3.5),(22.6,-2.0),(25,-1.6)]),4)
Dp=np.array([Rz(pyaw[i])@Ry(plist[i])@Rx(-(ptilt[i]-6.5)) for i in range(N)])    # rest pelvis already carries its anatomical tilt; Rx(-) = forward tilt
pel=np.stack([px,py,pz],1)
# reach: never let a loaded knee lock
l1={s:np.linalg.norm(R.h('lowerleg01.'+s)-R.h('upperleg01.'+s)) for s in 'LR'}; l2={s:np.linalg.norm(R.h('foot.'+s)-R.h('lowerleg01.'+s)) for s in 'LR'}
def kneelen(s,flex): return np.sqrt(l1[s]**2+l2[s]**2+2*l1[s]*l2[s]*np.cos(np.radians(flex)))
cap=np.full(N,9.)
for s in 'LR':
    hipo=np.einsum('nij,j->ni',Dp,R.h('upperleg01.'+s)-R.hipmid); H=pel+hipo; d=FP[s]['pos']-H; hor=np.hypot(d[:,0],d[:,1]); zmax=FP[s]['pos'][:,2]+np.sqrt(np.maximum(kneelen(s,5.0)**2-hor**2,0))-hipo[:,2]; cap=np.minimum(cap,zmax)
capS=-gf(-np.minimum(cap,pz+.05),3); raw=pz.copy(); k=.006; pz=-k*np.log(np.exp(-pz/k)+np.exp(-cap/k)); pz=np.minimum(gf(pz,3),cap+.0005); pel[:,2]=pz
print('pelvis lowered by reach limit: max %.1f mm, mean %.1f mm'%((raw-pz).max()*1000,(raw-pz).mean()*1000))
# ------------------------------------------------------------------ torso and head
br=2*np.pi*np.cumsum(np.interp(T,[-1,4,6.5,8.2,9.8,10.4,12,12.8,13.7,14.2,15.6,16.6,17.4,19.4,19.8,20.9,21.5,22,25],[.36,.36,.42,.36,.30,.10,.08,.14,.30,.42,.45,.20,.32,.34,.08,.06,.10,.70,.78]))/FPS; k0=int(np.argmin(abs(T+1))); br+=2*np.pi*.36/FPS-br[k0]
brA=np.interp(T,[-1,5,6.6,8.3,9.9,10.6,12,12.8,13.7,14.2,15.6,16.6,17.4,19.4,19.8,20.9,21.5,22,25],[.8,.8,1.35,1.0,.9,.25,.2,.5,.8,1.1,1.1,.4,.7,.7,.2,.15,.3,1.5,1.45]); breath=np.sin(br)*brA
tyaw=-.95*lag(pyaw,.05)*walk+keys([(-1,0),(5.0,0),(6.2,-3),(7.2,-9),(7.9,-10),(9.2,-7),(10.4,-5),(12.4,-5.5)])+gf(ext([(13.75,0),(14.35,-6),(15.5,-5.5),(16.4,-.5),(17.3,1),(18.1,7),(18.6,6),(19.5,-1),(19.68,-1.5),(20.08,-10),(20.9,-10.5),(21.42,0),(21.85,-10),(22.6,-8),(25,-7.5)]),3)       # world yaw of the rib cage; negative = right shoulder back
tlist=gf(-.55*plist*walk,3)+keys([(-1,0),(5.6,0),(6.6,-2.2),(7.7,-3.0),(9.2,1.2),(10.4,2.4),(12.4,2.2)])+gf(ext([(13.8,0),(14.6,-2.2),(15.5,-2.0),(16.6,0),(17.7,1.2),(18.4,-1.6),(19.3,-3.4),(21.4,-3.2),(21.8,1.0),(22.5,-1.6),(25,-1.4)]),4)+noise(.25,.2,.5)*stop
tpit=keys([(-1,7.0),(3.4,7.0),(4.6,6.0),(5.35,8.6),(5.95,4.2),(6.6,4.6),(7.6,3.6),(8.5,6.0),(9.4,10.2),(10.3,12.2),(12.4,12.8)])+gf(ext([(13.35,0),(13.62,-1.2),(13.84,-.8),(14.02,-5.5),(14.55,-1.5),(15.5,-2.5),(16.3,-1.0),(17.5,-1.0),(18.0,2.4),(18.6,1.0),(19.5,1.8),(19.72,.5),(20.9,.8),(21.42,1.5),(21.82,-12.5),(22.15,-9.0),(22.9,-7.0),(25,-6.4)]),3)+1.0*np.sin(np.interp(T,[h[0] for h in hs],np.pi*2*np.arange(len(hs)))+.4)*walk-.75*breath+noise(.22,.2,.6)*stop
Dt=np.array([Rz(tyaw[i])@Ry(tlist[i])@Rx(-tpit[i]) for i in range(N)])
hyaw=keys([(-1,-4),(.3,-3),(1.0,15),(1.9,20),(2.5,12),(3.1,-2),(4.2,-5),(5.6,-3),(6.4,-4),(7.3,-6),(7.75,-8),(8.3,-6),(8.9,5),(9.5,3),(10.15,-7.5),(11.0,-8.5),(12.4,-8)])+gf(ext([(-5.9,0),(-4.9,15),(-3.8,18),(-2.9,5),(-2.1,0)]),3)*(T<-1)+gf(ext([(13.8,0),(14.02,3),(14.38,-19),(15.50,-20),(15.95,-3),(16.4,1),(17.05,1),(17.85,10),(18.4,9),(19.25,-4),(19.62,-5),(19.92,-15),(20.9,-14),(21.32,.5),(21.9,-1),(23,.5),(25,.5)]),3)+noise(.5,.15,.5)
hpit=keys([(-1,8),(1,5),(2,3),(3,6),(4.4,2),(5.6,3),(6.4,5),(7.35,9),(7.8,9),(8.25,8),(8.9,3),(9.6,2),(10.3,1),(12.4,2.5)])+gf(ext([(13.8,0),(14.0,-3),(14.42,15),(15.52,14),(16.0,2),(16.5,-1),(17.8,4),(18.4,1),(19.3,6),(19.62,5),(19.95,1),(20.9,0),(21.35,2),(21.75,-6),(22.3,-2),(23,-1),(25,-1)]),3)+.35*breath+noise(.4,.2,.6)
hrol=keys([(-1,0),(1.8,-2),(3,0),(5.8,0),(6.7,3),(7.8,2.5),(9,-1.5),(10.4,-4),(12.4,-5)])+gf(ext([(13.8,0),(14.5,8),(15.5,7),(16.4,3),(17.8,4),(19.4,5),(20.1,8),(20.9,6),(21.6,3),(22.5,5),(25,5)]),4)+noise(.3,.2,.5)
Dh=np.array([Rz(hyaw[i])@Ry(hrol[i])@Rx(-hpit[i]) for i in range(N)])
# ------------------------------------------------------------------ arms
rest={}
for s in 'LR':
    S,E,Wr=R.h('upperarm01.'+s),R.h('lowerarm01.'+s),R.h('wrist.'+s); zu=norm(E-S); zf=norm(Wr-E); rest[s]=dict(S=S,E=E,W=Wr,Fu=frame(zu,zf),Ff=frame(zf,zu),zf=zf)
    m=[R.h(f'finger{i}-1.{s}') for i in (2,3,4,5)]; f=norm(m[1]-Wr); t=norm((m[0]-m[3])-f*((m[0]-m[3])@f)); p=np.cross(t,f)*(1 if s=='R' else -1); rest[s].update(f=f,t=t,p=p)
def arm(s,q,Dth):
    """q=[flex,abd,humeral rotation,elbow,pronation,wrist flex,wrist deviation] -> deltas for upper arm, forearm (no twist), forearm twist angle, hand"""
    sg=1 if s=='R' else -1; r=rest[s]
    B=Ry(-sg*q[1])@Rx(q[0]); zu=B@np.array([0,0,-1.]); x=B@np.array([0,1.,0]); x=rot(zu,sg*q[2])@x         # abduction outward, flexion forward; hrot>0 turns forearm inward
    zu=Dth@zu; x=Dth@x; Du=np.stack([zu,x,np.cross(zu,x)],1)@r['Fu'].T; e=np.radians(q[3]); zf=np.cos(e)*zu+np.sin(e)*x
    Df=frame(zf,zu)@r['Ff'].T if q[3]>1 else Du; tw=rot(zf,sg*(q[4]+PR0[s])); Dw=tw@Df; Dh_=Dw@rot(r['t'],-q[5]*sg)@rot(r['p'],q[6]*sg); return Du,Df,zf,Dh_
# calibrate pronation: upper arm down, elbow 90 -> palm faces the midline
PR0={'L':0,'R':0}
for s in 'LR':
    best=max(np.arange(-180,180,1.),key=lambda a:(PR0.__setitem__(s,a),(arm(s,[0,0,0,90,0,0,0],np.eye(3))[3]@rest[s]['p'])@np.array([-1 if s=='R' else 1,0,0]))[1]); PR0[s]=best
print('pronation offsets',PR0)
relL=gf(lag(fL[:,1]-py,.045),3); relR=gf(lag(fR[:,1]-py,.045),3)
def swing(rel,g): return -g*(rel/.30)
aL=np.zeros((N,7)); aR=np.zeros((N,7))
sL=swing(relL,15.5)*walk; sR=swing(relR,10.5)*walk
aL[:,0]=-1+sL+keys([(-1,0),(5.2,0),(6.6,2),(8.4,4),(9.6,9),(12.4,11)])+noise(.5,.2,.6); aL[:,1]=9.5+keys([(-1,0),(5.4,0),(6.0,3),(7,1),(9.5,7),(12.4,7.5)])+noise(.4,.2,.5)-.06*sL; aL[:,2]=14+keys([(-1,0),(7.8,0),(9.8,10),(12.4,11)])
LA=np.stack([gf(ext([(13.8,0)]+k+[(25,k[-1][1])]),4) for k in ([(14.3,3),(15.5,2),(17.6,-3),(18.3,5),(19.5,3),(21.45,3),(21.84,16),(22.4,9),(23.5,7)],[(14.0,3),(15,1),(18,2),(21.45,2),(21.86,12),(22.5,7),(23.5,6)],[(14.3,5),(15.5,3),(17.6,2),(18.4,7),(19.5,4),(21.45,4),(21.90,22),(22.6,13),(23.5,11)])],1); aL[:,0]+=LA[:,0]; aL[:,1]+=LA[:,1]
aL[:,3]=22+.62*lag(sL,.06)+keys([(-1,0),(5.4,0),(6.6,3),(8.4,8),(9.7,22),(10.6,25),(12.4,26)])+noise(.6,.2,.6); aL[:,4]=8+keys([(-1,0),(8.4,0),(9.8,12),(12.4,13)]); aL[:,5]=6+.25*lag(sL,.12)+keys([(-1,0),(8.4,0),(9.8,-9),(12.4,-9)])+noise(.8,.3,.8); aL[:,6]=2; aL[:,3]+=LA[:,2]
aR[:,0]=1+sR+noise(.4,.2,.6); aR[:,1]=11+.05*sR; aR[:,2]=10; aR[:,3]=27+.5*lag(sR,.06); aR[:,4]=4; aR[:,5]=4+.2*lag(sR,.12); aR[:,6]=0
# clavicles
cel=np.zeros((N,2)); cel[:,0]=.9*breath*.7+keys([(-1,0),(9,0),(10,1.5),(12.4,2)]); cel[:,1]=.9*breath*.7+keys([(-1,0),(6.3,0),(7.3,7),(8.2,6),(12.4,6.5)])
cel+=gf(ext([(13.8,0),(14.0,3.5),(14.6,1.5),(16.4,.5),(19.62,.5),(19.85,2.5),(20.8,1.5),(21.45,1.5),(21.80,8.5),(22.6,5.5),(25,5)]),3)[:,None]
cpr=np.zeros((N,2)); cpr[:,0]=.22*sL+keys([(-1,0),(8.5,0),(10,4),(12.4,4)]); cpr[:,1]=.22*sR+keys([(-1,0),(6.3,0),(7.4,5),(9.6,8),(12.4,9)])
D=np.tile(np.eye(3),(N,len(R.names),1,1)); ix=R.ix
def setb(n,M): D[:,ix[n]]=M
for n in ('root','pelvis.L','pelvis.R'): setb(n,Dp)
for n,w in (('spine05',.12),('spine04',.34),('spine03',.58),('spine02',.82),('spine01',1.)): setb(n,np.array([slerp(Dp[i],Dt[i],w) for i in range(N)]))
for n,w in (('neck01',.22),('neck02',.45),('neck03',.72),('head',1.)): setb(n,np.array([slerp(Dt[i],Dh[i],w) for i in range(N)]))
for k,s in enumerate('LR'):
    sg=1 if s=='R' else -1; setb('clavicle.'+s,np.array([Dt[i]@Ry(-sg*cel[i,k])@Rz(sg*cpr[i,k]) for i in range(N)]))
def shoulderpos(i,s):
    Q=pel[i]+Dp[i]@(R.h('root')-R.hipmid); prev='root'; 
    for n in ('spine05','spine04','spine03','spine02','spine01','clavicle.'+s,'shoulder01.'+s,'upperarm01.'+s): Q=Q+D[i,ix[prev]]@(R.h(n)-R.h(prev)); prev=n
    return Q
# ---- flashlight aim: world-space gaze of the beam (door plane at y=+2.15; interior behind it)
aimP=keys([(-1,.35,2.4,.0),(7.6,.30,2.5,.02),(8.15,.32,2.6,.02),(8.75,-.10,3.4,.12),(9.25,-.62,5.2,.75),(9.65,-.35,6.8,1.15),(10.25,.86,9.0,1.32),(10.7,.98,9.4,1.42),(12.4,.96,9.4,1.44)])
sm=lambda a,s:np.stack([gf(a[:,j],s) for j in range(a.shape[1])],1)
AE=ext([(13.86,0,0,0),(14.36,-.50,-5.9,-1.05),(15.0,-.50,-5.9,-1.03),(15.72,-.48,-5.8,-1.00),(16.38,.02,0,-.05),(17.0,-.02,0,0),(17.95,-1.10,-1.8,-.32),(18.5,-1.02,-1.2,.12),(19.35,.62,-1.0,-.80),(19.66,.64,-1.0,-.82),(20.02,.86,-2.2,-.24),(20.5,.80,-2.0,-.10),(20.95,.84,-2.1,-.16),(21.42,-.16,-4.1,-.12),(21.60,-.17,-4.1,-.08),(21.80,-.10,-4.1,.22),(22.15,-.17,-4.1,-.10),(22.9,-.16,-4.1,-.02),(25,-.16,-4.1,-.02)])
aimP=sm(aimP,5)+sm(AE,3); gax=np.array(G['axis']); gtail=np.array(G['tail']); gmid=gtail+gax*.050
offs=keys([(-1,.072,.190,.108),(7.8,.072,.190,.108),(8.6,.068,.200,.114),(9.8,.060,.212,.124),(12.4,.058,.216,.126)])+sm(ext([(13.86,0,0,0),(14.34,-.010,-.040,-.042),(15.60,-.010,-.040,-.040),(16.36,0,0,0),(18.2,0,.008,-.004),(19.6,0,.006,-.004),(21.45,0,.008,0),(21.78,-.006,-.040,.018),(22.4,-.004,-.022,.006),(25,-.004,-.020,.004)]),4)     # fist centre relative to the shoulder joint, thorax-yaw frame
act=T>=6.0; prefer=np.array([45,46,18,112,0,0,0.]); wreg=np.array([.5,5.0,.8,.10,.8,2.6,4.4]); qa=np.zeros((N,7)); q0=np.array([45,46,18,112,0,0,0.]); trem=np.stack([noise(.0016,1.2,3.2),noise(.0012,1.2,3.2)],1)
for i in np.where(act)[0]:
    Sh=shoulderpos(i,'R')-0; Yaw=Rz(tyaw[i]*.6); tgt=Sh+Yaw@offs[i]
    def res(q,i=i,Sh=Sh,tgt=tgt):
        Du,Df,zf,Dw=arm('R',q,Dt[i]); r=rest['R']; Epos=Sh+Du@(r['E']-r['S']); Wp=Epos+Df@(r['W']-r['E']); g=Wp+Dw@(gmid-r['W']); ax=Dw@gax; want=norm(aimP[i]-g); up=np.array([0,0,1.]); si=norm(np.cross(want,up)); u2=np.cross(si,want)
        return np.concatenate([(g-tgt)*170,[(ax@si-trem[i,0])*160,(ax@u2-trem[i,1])*160],(q-prefer)*wreg*.10])
    q0=least_squares(res,q0,method='lm',max_nfev=60).x; qa[i]=q0
first=np.where(act)[0][0]; qa[:first]=qa[first]
# raise: elbow leads, shoulder follows, wrist arrives last
wt=np.stack([ease(T,6.58,7.62),ease(T,6.50,7.50),ease(T,6.56,7.62),ease(T,6.44,7.56),ease(T,6.62,7.64),ease(T,6.78,7.72),ease(T,6.78,7.74)],1)
aR=aR*(1-wt)+qa*wt; aR[:,1]+=5.0*np.sin(np.pi*np.clip((T-6.52)/.98,0,1))**2       # elbow drifts out as the hand comes up
PR2=(15.20,15.47); se=ease(T,14.60,14.72)*(1-ease(T,14.98,15.14)); sp=2*np.pi*4.4*(T-14.60)      # the light is dead: two quick shakes, then the switch, twice
aR[:,5]+=8.0*se*np.sin(sp); aR[:,4]+=6.0*se*np.sin(sp-.6); aR[:,3]+=3.0*se*np.sin(sp+.4)
for q in PR2: aR[:,5]+=2.2*np.exp(-.5*((T-q-.05)/.045)**2)
aR[:,5]+=2.2*np.exp(-.5*((T-7.93)/.045)**2)                                          # tiny wrist reaction to the press
hand={}
for k,(s,A) in enumerate((('L',aL),('R',aR))):
    for i in range(N):
        Du,Df,zf,Dw=arm(s,A[i],Dt[i]); D[i,ix['upperarm01.'+s]]=Du; D[i,ix['upperarm02.'+s]]=Du; D[i,ix['shoulder01.'+s]]=slerp(D[i,ix['clavicle.'+s]],Du,.30); sg=1 if s=='R' else -1
        a=sg*(A[i,4]+PR0[s]); a=(a+180)%360-180; D[i,ix['lowerarm01.'+s]]=rot(zf,a*.33)@Df; D[i,ix['lowerarm02.'+s]]=rot(zf,a*.78)@Df; D[i,ix['wrist.'+s]]=Dw
# ------------------------------------------------------------------ legs (two-bone IK)
kf={}
for s in 'LR':
    sg=1 if s=='R' else -1; hipR,knR,anR=R.h('upperleg01.'+s),R.h('lowerleg01.'+s),anc[s]; fr=toeh[s]-anc[s]; fr[2]=0; fr=norm(fr); kf[s]=np.zeros(N)
    for i in range(N):
        H=pel[i]+Dp[i]@(hipR-R.hipmid); A=FP[s]['pos'][i]; d=A-H; L=np.linalg.norm(d); L=min(L,(l1[s]+l2[s])*.9995); c=np.clip((L*L-l1[s]**2-l2[s]**2)/(2*l1[s]*l2[s]),-1,1); kf[s][i]=np.degrees(np.arccos(c))
        yaw=-sg*(FP[s]['yaw'][i]*.75)+pyaw[i]*.35; pole=Rz(yaw)@np.array([0,1.,0]); u=norm(d); pole=norm(pole-u*(pole@u)); ca=(l1[s]**2+L*L-l2[s]**2)/(2*l1[s]*L); K=H+u*l1[s]*ca+pole*l1[s]*np.sqrt(max(1-ca*ca,0))
        Dth=frame(K-H,pole)@frame(knR-hipR,fr).T; Dsh=frame(A-K,pole)@frame(anR-knR,fr).T
        ff=Rz(-sg*FP[s]['yaw'][i])@np.array([0,1.,0]); lat=np.cross(ff,[0,0,1.]); Fr=np.stack([fr,np.cross(fr,[0,0,1.]),[0,0,1.]],1); base=np.stack([ff,lat,[0,0,1.]],1)@Fr.T
        Dft=rot(lat,-FP[s]['pitch'][i])@base; Dto=rot(lat,-(FP[s]['pitch'][i]-FP[s]['beta'][i]))@base
        for n,M in (('upperleg01',Dth),('upperleg02',Dth),('lowerleg01',Dsh),('lowerleg02',Dsh),('foot',Dft),('toe',Dto)): D[i,ix[n+'.'+s]]=M
# ------------------------------------------------------------------ fingers
import importlib
def fc(s,A,Dw,i):
    w,f,t,p=rest[s]['W'],rest[s]['f'],rest[s]['t'],rest[s]['p']; THN=np.array(G['THN'][s])
    for b in R.order:
        nm=R.names[b]
        if not nm.endswith('.'+s) or not (nm.startswith('finger') or nm.startswith('metac')): continue
        par=D[i,R.P[b]]; a=A.get(nm[:-2],(0,0,0)); d=norm(R.T[b]-R.H[b])
        if nm.startswith('finger1'): ax=norm(np.cross(d,THN)); sp=THN
        else: ax=norm(np.cross(d,p)); sp=p
        sg=1
        D[i,b]=par@rot(d,a[2])@rot(sp,a[1])@rot(ax,a[0])
def mixA(A,B,w): return {k:tuple(np.array(A[k])*(1-w)+np.array(B[k])*w) for k in A}
def th(y): return {'finger1-1':(y[0],y[1],y[2]),'finger1-2':(y[3],0,0),'finger1-3':(y[4],0,0)}
Tw,Th,Tt,Tp=[np.array(G[k]) for k in ('wrap','hover','touch','press')]
hoverw=ease(T,7.02,7.58); touchw=ease(T,7.60,7.82); pressw=ease(T,7.84,7.93)*(1-ease(T,8.02,8.16))+sum(ease(T,q-.04,q+.04)*(1-ease(T,q+.08,q+.17)) for q in PR2); tense=ease(T,6.2,7.4)*.45+ease(T,8.6,9.8)*.55; curl=noise(1.6,.2,.7)
for i in range(N):
    y=Tw+(Th-Tw)*hoverw[i]; y=y+(Tt-Th)*touchw[i]; y=y+(Tp-Tt)*pressw[i]
    A={k:tuple(v) for k,v in G['fingers'].items()}; A.update(th(y)); fc('R',A,None,i)
    B=mixA(G['relaxed'],G['tense'],tense[i]); B={k:(v[0]+curl[i]*(1 if '1-' not in k[:8] else .3),v[1],v[2]) for k,v in B.items()}; fc('L',B,None,i)
Q=np.array([R.heads(D[i],pel[i]) for i in range(N)])
w=ix['wrist.R']; axis=np.einsum('nij,j->ni',D[:,w],gax); tail=np.einsum('nij,j->ni',D[:,w],gtail-R.h('wrist.R'))+Q[:,w]
np.savez_compressed(WORK+'/anim.npz',T=T,D=D.astype(np.float32),Q=Q.astype(np.float32),pel=pel,axis=axis,tail=tail,press=pressw,aimP=aimP,pyaw=pyaw,tyaw=tyaw,names=np.array(R.names),
  conL=FP['L']['con'],conR=FP['R']['con'],footL=FP['L']['pos'],footR=FP['R']['pos'],kneeL=kf['L'],kneeR=kf['R'],aR=aR,aL=aL,pitchL=FP['L']['pitch'],pitchR=FP['R']['pitch'],betaL=FP['L']['beta'],betaR=FP['R']['beta'])
print('knee flex L %.1f..%.1f R %.1f..%.1f'%(kf['L'].min(),kf['L'].max(),kf['R'].min(),kf['R'].max()))
print('right arm range (raised)',[f'{n}:{aR[T>7.6][:,k].min():.0f}..{aR[T>7.6][:,k].max():.0f}' for k,n in enumerate(('flex','abd','hrot','elbow','pron','wflex','wdev'))])
i=np.where(T>8.2)[0]; tl=tail+axis*.15; err=np.degrees(np.arccos(np.clip(np.sum(norm(aimP-tl)*axis,1),-1,1))); print('beam aim error deg (t>8.2) max %.2f'%err[i].max())
