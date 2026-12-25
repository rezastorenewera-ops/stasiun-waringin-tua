"""Stage 9b: paint the garments. Seams/stitches follow smoothed 3D seam curves, so they run clean across pattern pieces.
usage: s09b_garment_paint.py jacket|pants [size] -> godot/textures/<g>_{col,nrm,orm}.png  (orm: R occlusion, G dry roughness, B soaked-ness)"""
import sys,os; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__))]
import numpy as np, moderngl, cv2, time; from rig import *; from scipy.spatial import cKDTree; from scipy.ndimage import map_coordinates
G=sys.argv[1]; N=int(sys.argv[2]) if len(sys.argv)>2 else 4096; OUT=WORK+'/../godot/textures'; R=Rig(); b=np.load(WORK+f'/bind_{G}.npz'); V,F=b['V'],b['F']; d=np.load(WORK+f'/uv_{G}.npz'); UV,lab,scale=d['UV'],d['lab'],float(d['scale']); rng=np.random.default_rng(3); t0=time.time()
# ---- rasterise rest position + label into UV space
tq=np.array([[0,1,2],[0,2,3]]); P=V[F][:,tq].reshape(-1,3); U=UV[:,tq].reshape(-1,2); Lb=np.repeat(lab,6).astype(float)
ctx=moderngl.create_standalone_context(backend='egl'); pr=ctx.program(vertex_shader='#version 330\nin vec2 u;in vec3 p;in float l;out vec3 q;flat out float k;void main(){q=p;k=l;gl_Position=vec4(u.x*2-1,1-u.y*2,0,1);}',fragment_shader='#version 330\nin vec3 q;flat in float k;out vec4 c;void main(){c=vec4(q,k+1);}')
vao=ctx.vertex_array(pr,[(ctx.buffer(np.c_[U,P,Lb].astype('f4').tobytes()),'2f 3f 1f','u','p','l')]); tex=ctx.texture((N,N),4,dtype='f4'); fb=ctx.framebuffer([tex]); fb.use(); fb.clear(); vao.render(); M=np.frombuffer(tex.read(),'f4').reshape(N,N,4).copy()       # row 0 = v 1 (image top)
ok=M[...,3]>0
for r in (1,2,3,4,6,8):       # pad chart borders outward
    k=np.ones((3,3),np.uint8); w=ok.astype(np.float32); s=cv2.blur(M*w[...,None],(2*r+1,2*r+1)); c=cv2.blur(w,(2*r+1,2*r+1)); new=(~ok)&(c>1e-4); f=s[new]/c[new][:,None]; f[:,3]=np.round(f[:,3]); M[new]=f; ok|=new
I=np.where(ok.ravel())[0]; p=M.reshape(-1,4)[I,:3].astype(np.float32); L=np.round(M.reshape(-1,4)[I,3]).astype(int)-1; print(G,'texels',len(I),f'{time.time()-t0:.0f}s')
# ---- seam curves: borders between panels + open hems, smoothed
E=np.concatenate([np.stack([F[:,k],F[:,(k+1)%4]],1) for k in range(4)]); own=np.tile(np.arange(len(F)),4); m=E[:,0]!=E[:,1]; E,own=np.sort(E[m],1),own[m]; u_,inv,cnt=np.unique(E,axis=0,return_inverse=True,return_counts=True); lo=np.full(len(u_),99); hi=np.full(len(u_),-1); np.minimum.at(lo,inv,lab[own]); np.maximum.at(hi,inv,lab[own]); seam=u_[(cnt==2)&(lo!=hi)]; hem=u_[cnt==1]
def curves(e,it,step=.0012):
    from collections import defaultdict; nb=defaultdict(list); [ (nb[a].append(b_),nb[b_].append(a)) for a,b_ in e.tolist()]; done=set(); out=[]
    for st in [k for k in nb if len(nb[k])!=2]+list(nb):
        for n1 in nb[st]:
            if (st,n1) in done: continue
            ch=[st,n1]; done|={(st,n1),(n1,st)}
            while len(nb[ch[-1]])==2:
                nx=[k for k in nb[ch[-1]] if (ch[-1],k) not in done]
                if not nx: break
                done|={(ch[-1],nx[0]),(nx[0],ch[-1])}; ch.append(nx[0])
            q=V[ch].copy(); closed=ch[0]==ch[-1]
            if len(q)<4: continue
            for _ in range(it):
                if closed: r=q[:-1]; r=.5*r+.25*np.roll(r,1,0)+.25*np.roll(r,-1,0); q=np.r_[r,r[:1]]
                else: q[1:-1]=.5*q[1:-1]+.25*q[:-2]+.25*q[2:]
            l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]; s=np.arange(0,l[-1],step); out.append((np.stack([np.interp(s,l,q[:,i]) for i in range(3)],1),s))
    return np.concatenate([o[0] for o in out]).astype(np.float32),np.concatenate([o[1]+17.3*i for i,o in enumerate(out)])
def near(C,S,lim):
    dd,i=cKDTree(C).query(p,distance_upper_bound=lim,workers=4); j=np.minimum(i,len(S)-1); return np.where(i<len(S),dd,9.).astype(np.float32),S[j]
ds,ss_=near(*curves(seam,14),.040); dh,sh=near(*curves(hem,10),.040); print('seams',f'{time.time()-t0:.0f}s')
def n3(f,seed,o=4,an=(1,1,1),g=.5):
    r=np.random.default_rng(seed); a=np.zeros(len(p),np.float32); amp=1.; t=0
    for k in range(o): g3=r.random((32,32,32)).astype(np.float32); g3[31]=g3[0]; g3[:,31]=g3[:,0]; g3[:,:,31]=g3[:,:,0]; c=(p*np.array(an,np.float32)*f*2**k+r.random(3)*32)%31; a+=amp*map_coordinates(g3,c.T,order=1,mode='nearest'); t+=amp; amp*=g
    return a/t
S=lambda x,a,b_:np.clip((x-a)/(b_-a),0,1)**2*(3-2*np.clip((x-a)/(b_-a),0,1)); bump=lambda x,c,w:np.exp(-((x-c)/w)**2)
x,y,z=p.T; ax=np.abs(x); H=np.zeros(len(p),np.float32); dirt=n3(6,1); fine=n3(60,2,3); med=n3(18,3)
st=lambda s,per=.0042,d=.62: S(np.abs((s/per)%1-.5),d/2+.05,d/2-.05)         # stitch dashes along the curve
# felled seams: ridge, valley, two rows of stitching, puckers
H+=.00055*S(ds,.0105,.0085)-.0009*bump(ds,0,.0009); stitch=np.maximum(bump(ds,.0022,.0006),bump(ds,.0080,.0006))*st(ss_); H+=-.00035*np.maximum(bump(ds,.0022,.0011),bump(ds,.0080,.0011))+.00045*stitch; H+=.0007*(n3(1,5,1)*0+np.sin(ss_*2*np.pi/.017+6*med))*np.exp(-ds/.012)*(ds<.04)*.55
hw=.022 if G=='jacket' else .024; H+=.0007*S(dh,hw+.001,hw-.001); st2=np.maximum(bump(dh,hw-.003,.0006),bump(dh,.0035,.0006))*st(sh); H+=.00045*st2-.0003*bump(dh,hw-.003,.0012); H+=.0008*np.sin(sh*2*np.pi/.021+7*med)*np.exp(-np.abs(dh-hw)/.012)*(dh<.04)*.6; stitch=np.maximum(stitch,st2)
patch=np.zeros(len(p),np.float32)
def pocket(u,v,cx,cy,w,h,r=.008,flap=.35,mask=None,rise=.0022):       # patch pocket with bound flap, in local metres
    global H,stitch,patch
    q=np.maximum(np.abs(u-cx)-w/2+r,0),np.maximum(np.abs(v-cy)-h/2+r,0); sd=np.hypot(*q)-r+np.minimum(np.maximum(np.abs(u-cx)-w/2+r,np.abs(v-cy)-h/2+r),0); sd=np.where(mask,sd,9.) if mask is not None else sd
    per=np.where(np.abs(u-cx)/w>np.abs(v-cy)/h,v,u); H+=rise*S(sd,.0008,-.0016)+.0012*S(sd,0,-.05); s1=np.maximum(bump(sd,-.003,.0006),bump(sd,-.0085,.0006))*st(per); fl=cy+h/2-h*flap; s2=bump(v,fl+.0035,.0006)*st(u)*(sd<-.003); H+=rise*.8*S(v,fl-.0008,fl+.0012)*(sd<.001)-.0008*bump(v,fl-.001,.0016)*(sd<0); stitch=np.maximum(stitch,np.maximum(s1,s2)); H+=.0004*np.maximum(s1,s2)
    sn=np.hypot(u-cx,v-(fl+.014)); H+=(.0016*S(sn,.0078,.0062)-.0006*S(sn,.0045,.003))*(sd<0); patch=np.maximum(patch,2.*(sn<.0075)*(sd<0))
if G=='jacket':
    Sd,El,Wr=[R.h(n+'.R') for n in ('upperarm01','lowerarm01','wrist')]; q=np.stack([ax,y,z],1); a2=norm(Wr-El); slv=(L>=2)&(L<=5); lt=(q-El)@a2; back=L==8; front=(L==6)|(L==7); hood=L>=10
    # oilcloth yoke over the shoulders, double-layer elbows
    yk=np.where(back,z-(1.335+.02*np.cos(x*9)),np.where(front,z-1.365,-9.)); yk=np.where(slv,(.105-np.linalg.norm(q-Sd,axis=1)),yk); el=np.where(slv&((L==2)|(L==4)),.082-np.hypot(lt*.80,(q-El)@norm(np.cross(a2,[0,0,1]))*0),-9.)
    for sd_,rise in ((yk,.0007),(el,.0006)): H+=rise*S(sd_,-.0006,.0012); s_=bump(sd_,.0040,.0006)*st(np.where(slv,(q@norm(np.array([.1,.95,.3]))),x)); s_=np.maximum(s_,bump(sd_,.0095,.0006)*st(np.where(slv,(q@norm(np.array([.1,.95,.3]))),x))); stitch=np.maximum(stitch,s_*(sd_>0)); H+=.0004*s_; patch=np.maximum(patch,S(sd_,-.0004,.0006))
    # three-panel hood: two felled seams over the crown, a volume tab with its cord lock at the back
    hs=np.where(hood&(y<.10)&(z>1.545),np.abs(ax-.043-.010*S(z,1.70,1.56)),9.); per=z-y; H+=.0006*S(hs,.0075,.0058)-.0010*bump(hs,0,.0010); s_=np.maximum(bump(hs,.0024,.0006),bump(hs,.0060,.0006))*st(per); stitch=np.maximum(stitch,s_); H+=.0004*s_+.0006*np.sin(per*2*np.pi/.019+9*med)*np.exp(-hs/.014)*(hs<.05); ds=np.minimum(ds,hs)
    pocket(x,z,.0,1.655,.024,.066,r=.004,flap=.5,mask=hood&(y<-.02),rise=.0022)
    pocket(ax,z,.115,.968,.145,.145,mask=front); pocket(ax,z,.105,1.265,.115,.130,mask=front)
    cuff=S(dh,.050,.047)*slv*(lt>.12); H+=.0008*cuff; tab=slv*(np.abs(dh-.024)<.011)*((L==2)|(L==4)); H+=.0012*tab; patch=np.maximum(patch,tab*1.)
    wr=np.exp(-(lt/.055)**2)*slv*1.+np.exp(-((dh-.06)/.03)**2)*slv*.8+.35*back+.5*bump(z,1.04,.05)*(~slv)*(~hood)+hood*(.30+.9*S(z,1.64,1.54)); an=n3(1.,8,3,(26,26,95)); H+=.0016*wr*(np.abs(an-.5)*-4+1)
    base_=np.array([.165,.104,.046]); alt=np.array([.080,.054,.030]); top=S(z,1.25,1.62)*np.where(slv,.75,1.)+.35*hood; low=S(z,.98,.80)*(~slv); cu=S(lt,.12,.26)*slv
    soak=np.clip(top*1.05+.9*low+.55*cu+.95*(med-.45)+.25,0,1); wear=np.clip((.0105-ds)/.0105,0,1)*.35+.5*np.clip((.006-np.abs(dh-.0))/.006,0,1)+.35*np.exp(-((lt)/.06)**2)*slv
else:
    kz=R.h('lowerleg01.R')[2]; w0=np.arctan2(y,ax-.16); fr=(L%2==1)&(L<4); bk=(L%2==0)&(L<4); yy=y
    out_=np.exp(-((w0)/.9)**2); pocket(yy,z,.0,.640,.150,.185,r=.010,flap=.32,mask=(ax>.165)&(L<4),rise=.0028)
    kp=np.where(fr,np.minimum(.125-np.abs(z-kz-.01),9),-9.); H+=.0006*S(kp,-.0006,.0012); s_=np.maximum(bump(kp,.004,.0006),bump(kp,.0095,.0006))*st(x)*(kp>0); stitch=np.maximum(stitch,s_); H+=.0004*s_; patch=np.maximum(patch,S(kp,-.0004,.0006))
    wr=bk*np.exp(-((z-kz-.02)/.09)**2)*1.1+.8*S(z,.30,.14)+.6*bump(z,.86,.05); an=n3(1.,8,3,(24,24,85)); H+=.0017*wr*(np.abs(an-.5)*-4+1)
    base_=np.array([.075,.062,.047]); alt=np.array([.060,.049,.037]); mud=S(z,.42,.12); soak=np.clip(mud*1.1+.25+.9*(med-.45)+.4*fr*S(z,.55,.75),0,1); wear=np.clip((.0105-ds)/.0105,0,1)*.35+.5*np.clip((.006-dh)/.006,0,1)+.35*fr*np.exp(-((z-kz)/.09)**2)
mt=S(patch,1.4,1.6); pm=np.clip(patch,0,1)*(1-mt); c=base_*(1-pm[:,None])+alt*pm[:,None]; c=c*(.70+.62*dirt[:,None])*(.86+.28*fine[:,None]); wear=np.clip(wear*(.35+1.3*med)+.55*np.clip(dirt-.62,0,1),0,1); c=c*(1-.42*wear[:,None])+np.array([.30,.235,.15])*.42*wear[:,None]*(1.0 if G=='jacket' else .62)
if G=='pants': gm=np.clip(mud*(.25+1.3*med)-.18,0,.75)[:,None]; c=c*(1-gm)+np.array([.105,.070,.042])*gm
c=c*(1-.55*np.exp(-ds/.0022)[:,None]*(ds<.04)[:,None])*(1-.4*np.exp(-np.abs(dh-hw)/.002)[:,None]); thread=np.array([.27,.21,.13]) if G=='jacket' else np.array([.15,.12,.085]); c=c*(1-.8*stitch[:,None])+thread*.8*stitch[:,None]; c=c*(1-mt[:,None])+np.array([.23,.19,.13])*mt[:,None]
streak=n3(1.,12,3,(120,120,7)); c*= (1-.20*S(streak,.52,.66)*soak)[:,None]
rough=.80-.10*pm+.10*(fine-.5)+.08*wear-.35*mt; occ=np.clip(1-.55*np.exp(-ds/.0016)*(ds<.04)-.3*np.exp(-np.abs(dh-hw)/.002),.3,1)
def img(v,fill): a=np.full((N*N,)+v.shape[1:],fill,np.float32); a[I]=v; return a.reshape((N,N)+v.shape[1:])
# beads of rain standing on the waxed cloth
hb=np.zeros((N,N),np.float32); bead=np.zeros((N,N),np.float32); sk=img(soak,0.); px=scale/N; nb=int(26000*(scale/1.8)**2*(1. if G=='jacket' else .5)); uu=rng.integers(8,N-8,(nb*3,2)); uu=uu[(rng.random(len(uu))<sk[uu[:,0],uu[:,1]]*.9+.05)&ok[uu[:,0],uu[:,1]]][:nb]; yy_,xx_=np.mgrid[-9:10,-9:10]
for (r_,c_) in uu:
    rad=np.clip(rng.lognormal(np.log(.00088),.42),.0005,.0030)/px; k=int(min(9,np.ceil(rad))); g=np.sqrt(np.clip(1-(yy_[9-k:10+k,9-k:10+k]**2+(xx_[9-k:10+k,9-k:10+k]*1.12)**2)/rad**2,0,1)); a,b2=slice(max(r_-k,0),r_+k+1),slice(max(c_-k,0),c_+k+1); t_=hb[a,b2]
    if t_.shape==g.shape: hb[a,b2]=np.maximum(t_,g*rad*px*.55); bead[a,b2]=np.maximum(bead[a,b2],(g>0)*1.)
bead=cv2.GaussianBlur(bead,(0,0),.7); h=cv2.GaussianBlur(img(H,0.),(0,0),.8)
gx=cv2.Sobel(h+hb,cv2.CV_32F,1,0,ksize=3)/8/px; gy=cv2.Sobel(h+hb,cv2.CV_32F,0,1,ksize=3)/8/px; edge=cv2.erode(ok.astype(np.uint8),np.ones((5,5),np.uint8))>0; gx*=edge; gy*=edge; Nn=np.stack([-gx,gy,np.ones_like(gx)],-1); Nn/=np.linalg.norm(Nn,axis=-1,keepdims=True)
sv=lambda n,a:cv2.imwrite(f'{OUT}/{G}_{n}.png',a[...,::-1],[cv2.IMWRITE_PNG_COMPRESSION,3]); C=img(c.astype(np.float32),0.); m0=c.mean(0); C[~ok]=m0
sv('col',(np.clip(C,0,1)**(1/2.2)*255+rng.random((N,N,1))-.5).clip(0,255).astype(np.uint8)); sv('nrm',((Nn*.5+.5)*255).astype(np.uint8)); ro=img(rough.astype(np.float32),.8); sv('orm',(np.stack([img(occ.astype(np.float32),1.),ro*(1-bead)+.04*bead,np.clip(sk*(1-bead)+bead,0,1)],-1).clip(0,1)*255).astype(np.uint8)); print('done',f'{time.time()-t0:.0f}s')
