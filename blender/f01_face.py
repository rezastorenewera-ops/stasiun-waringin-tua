"""Face stage 1: the explorer's head, rest pose. Adult features from the CC0 MakeHuman shapes, then everything the base mesh lacks: eyes, lashes, brows, hair, skin.
python3 blender/f01_face.py MPFB_DATA [size]      -> work/face.npz (parts with UVs and weights) and work/face/*.png"""
import numpy as np, gzip, json, os, sys, time; from scipy.spatial import cKDTree; from PIL import Image, ImageDraw, ImageFilter
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); from rig import Rig
D=sys.argv[1]; SZ=int(sys.argv[2]) if len(sys.argv)>2 else 4096; W=H+'/../work/'; OUT=W+'face/'; os.makedirs(OUT,exist_ok=True); t0=time.time(); rng=np.random.default_rng(7); log=lambda *a:print('%5.1f s'%(time.time()-t0),*a,flush=True)
nrm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12); ss=lambda a,b,x:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1)); mix=lambda a,b,k:a*(1-k)+b*k
# ---- shape. SCALE is the factor s01_body.py arrived at (height 1.74 m)
SCALE=1.068599152490327; R=Rig(); V=R.V.copy(); B=np.load(W+'body.npz'); Vall=B['Vall']+[0,0,.030]; Vall0=Vall.copy(); VT=B['UV']
SHAPE={'eyes/%s-eye-height1-incr':.12,'eyes/%s-eye-height2-incr':.16,'eyes/%s-eye-height3-incr':.12,'eyes/%s-eye-bag-incr':.40,'eyes/%s-eye-eyefold-convex':.35,'eyes/%s-eye-scale-incr':.12,'cheek/%s-cheek-bones-incr':.60,'cheek/%s-cheek-volume-decr':.35,'cheek/%s-cheek-inner-decr':.25}
SHAPE={k%s:w for k,w in SHAPE.items() for s in 'lr'}|{'nose/nose-width1-incr':.2,'nose/nose-greek-incr':.28,'nose/nose-volume-decr':.12,'nose/nose-point-width-decr':.15,'nose/nose-scale-depth-incr':.25,'mouth/mouth-scale-horiz-incr':.22,'mouth/mouth-upperlip-volume-decr':.25,'mouth/mouth-lowerlip-volume-decr':.10,'mouth/mouth-upperlip-height-decr':.35,'mouth/mouth-lowerlip-height-decr':.15,'mouth/mouth-cupidsbow-incr':.25,'mouth/mouth-laugh-lines-in':.3,'mouth/mouth-philtrum-volume-decr':.2,'chin/chin-jaw-drop-decr':.0,'chin/chin-prominent-incr':.25,'chin/chin-width-incr':.35,'chin/chin-bones-incr':.55,'eyebrows/eyebrows-trans-forward':.60,'eyebrows/eyebrows-trans-down':.40,'forehead/forehead-temple-decr':.25,'head/head-age-incr':.22}
for n,w in SHAPE.items():
    for l in gzip.open(f'{D}/targets/{n}.target.gz','rt'):
        if l[0]=='#': continue
        p=l.split()
        if len(p)==4: x=[float(q) for q in p[1:]]; Vall[int(p[0])]+=np.array([-x[0],x[2],x[1]])*.1*SCALE*w
V=Vall[:len(V)]; hz=R.V[:,2]; hd=(R.W[:,[R.ix[n] for n in R.names if n.startswith(('head','neck'))]].sum(1)>.35)&(hz>1.42); sel=hd[R.F].all(1); F=R.F[sel]; FT=R.FT[sel]; move=np.linalg.norm(V-R.V,axis=1); log('largest change of shape %.1f mm'%(move[np.unique(F)].max()*1e3))
eye=[]
for k in('helper-r-eye','helper-l-eye'):
    a,b=json.load(open(D+'/mesh_metadata/basemesh_vertex_groups.json'))[k][0]; e=Vall[a:b+1]; x=np.linalg.lstsq(np.c_[2*e,np.ones(len(e))],(e**2).sum(1),rcond=None)[0]; eye.append((x[:3],np.sqrt(x[3]+x[:3]@x[:3])))
log('eyes',[(c.round(4).tolist(),round(r,5)) for c,r in eye]); EZ=(eye[0][0][2]+eye[1][0][2])/2; EX=abs(eye[0][0][0])
# ---- new UV layout: the scalp-and-face island as large as it goes, the rest beside it, the eye in a corner of its own
isl=[((.641,.149,.994,.818),1.472,(.004,.006)),((.264,.873,.497,.974),1.472,(.60,.008)),((.758,.012,.924,.136),1.0,(.56,.18)),((.012,.547,.077,.633),1.40,(.76,.18)),((.086,.547,.151,.633),1.40,(.87,.18))]
def layout(uv):
    o=np.zeros_like(uv); c=uv.mean(1); done=np.zeros(len(uv),bool)
    for (a,b,x,y),s,(p,q) in isl: m=(c[:,0]>a)&(c[:,0]<x)&(c[:,1]>b)&(c[:,1]<y)&~done; o[m]=(uv[m]-[a,b])*s+[p,q]; done|=m
    assert done.all(); return o
UV=layout(VT[FT]); EYEBOX=(.60,.36,.24)
# ---- one round of Catmull-Clark in Blender, weights and UVs along with it
import bpy
def subdivide(V,F,UV,Wg,levels):
    bpy.ops.wm.read_factory_settings(use_empty=True); u=np.unique(F); m=np.zeros(len(V),int); m[u]=np.arange(len(u)); me=bpy.data.meshes.new('h'); me.from_pydata(V[u].tolist(),[],m[F].tolist()); me.uv_layers.new(name='UVMap').data.foreach_set('uv',UV.reshape(-1).astype(np.float32)); o=bpy.data.objects.new('h',me); bpy.context.scene.collection.objects.link(o); w=Wg[u]; bones=np.where(w.max(0)>0)[0]
    for b in bones:
        g=o.vertex_groups.new(name=str(b)); [g.add([int(i)],float(w[i,b]),'REPLACE') for i in np.where(w[:,b]>0)[0]]
    md=o.modifiers.new('s','SUBSURF'); md.levels=levels; md.uv_smooth='PRESERVE_BOUNDARIES'; bpy.context.view_layer.update(); e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); n=len(e.vertices); co=np.empty(n*3,np.float32); e.vertices.foreach_get('co',co); q=np.empty(len(e.loops),np.int32); e.loops.foreach_get('vertex_index',q); uv=np.empty(len(e.loops)*2,np.float32); e.uv_layers[0].data.foreach_get('uv',uv); no=np.empty(n*3,np.float32); e.vertices.foreach_get('normal',no); ww=np.zeros((n,Wg.shape[1]),np.float32)
    for i,v in enumerate(e.vertices):
        for g in v.groups: ww[i,bones[g.group]]=g.weight
    return co.reshape(-1,3).astype(float),q.reshape(-1,4),uv.reshape(-1,4,2).astype(float),nrm(no.reshape(-1,3).astype(float)),ww/np.maximum(ww.sum(1,keepdims=True),1e-8)
V1,F1,UV1,N1,W1=subdivide(V,F,UV,R.W,1); log('head',len(V1),'points',2*len(F1),'triangles')
# ---- openness: how much sky each point of the skin sees, hood and all left out
from mathutils.bvhtree import BVHTree; from mathutils import Vector
eyeball=[]; lat,lon=np.meshgrid(np.linspace(0,np.pi,9),np.linspace(0,2*np.pi,17)[:-1],indexing='ij'); sph=np.c_[(np.sin(lat)*np.cos(lon)).ravel(),(np.cos(lat)).ravel(),(np.sin(lat)*np.sin(lon)).ravel()]; sf=[[i*16+j,i*16+(j+1)%16,(i+1)*16+(j+1)%16,(i+1)*16+j] for i in range(8) for j in range(16)]
allv=V1.tolist(); allf=F1.tolist()
for c,r in eye: b=len(allv); allv+=(c+sph*r).tolist(); allf+=[[b+k for k in q] for q in sf]
tree=BVHTree.FromPolygons(allv,allf); g=(1+5**.5)/2; k=np.arange(40)+.5; ph=np.arccos(1-k/40); th=2*np.pi*k/g; loc=np.c_[np.sin(ph)*np.cos(th),np.sin(ph)*np.sin(th),np.cos(ph)]
def openness(P,N,far=.05):
    o=np.zeros(len(P))
    for i,(p,n) in enumerate(zip(P,N)):
        a=np.cross(n,[0,0,1.] if abs(n[2])<.9 else [1.,0,0]); a/=np.linalg.norm(a); b=np.cross(n,a); d=loc@np.array([a,b,n]); s=Vector((p+n*.0004).tolist()); w=0
        for q,z in zip(d.tolist(),loc[:,2]):
            h=tree.ray_cast(s,q,far); w+=z*(1. if h[0] is None else min(h[3]/far,1.)**.7)
        o[i]=w/loc[:,2].sum()
    return o
AO=openness(V1,N1); log('openness',np.quantile(AO,[0,.1,.5,.9]).round(2))
# ---- where on the skin each texel lies
def raster(size):
    pos=np.full((size*size,3),np.nan,np.float32); nor=np.zeros((size*size,3),np.float32); ao=np.zeros(size*size,np.float32); isk=np.zeros(size*size,np.int8); q=UV1*size; cu=UV1.mean(1); main=np.where(cu[:,0]<.53,1,np.where(cu[:,1]<.17,2,np.where(cu[:,0]<.75,3,4)))
    for tri in((0,1,2),(0,2,3)):
        A=q[:,tri]; lo=np.floor(A.min(1)-1.).astype(int).clip(0,size-1); hi=np.ceil(A.max(1)+1.).astype(int).clip(0,size-1); I=F1[:,tri]
        for f in range(len(F1)):
            x=np.arange(lo[f,0],hi[f,0]+1); y=np.arange(lo[f,1],hi[f,1]+1); X,Y=np.meshgrid(x+.5,y+.5); a,b,c=A[f]; d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
            if abs(d)<1e-9: continue
            v=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; w=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; e=1.2/np.sqrt(abs(d)); m=(v>=-e)&(w>=-e)&(v+w<=1+e); ii=(Y[m]-.5).astype(int)*size+(X[m]-.5).astype(int); v,w=v[m],w[m]; inside=(v>=-.002)&(w>=-.002)&(v+w<=1.002); ok=inside|np.isnan(pos[ii,0]); ii,v,w=ii[ok],v[ok][:,None],w[ok][:,None]; j=I[f]; pos[ii]=V1[j[0]]*(1-v-w)+V1[j[1]]*v+V1[j[2]]*w; nor[ii]=N1[j[0]]*(1-v-w)+N1[j[1]]*v+N1[j[2]]*w; ao[ii]=(AO[j[0]]*(1-v-w)+AO[j[1]]*v+AO[j[2]]*w)[:,0]; isk[ii]=main[f]
    return pos,nrm(nor),ao,isk
pos,nor,ao,isk=raster(SZ); on=np.where(~np.isnan(pos[:,0]))[0]; P=pos[on].astype(np.float32); N=nor[on]; A=ao[on]; face_i=isk[on]==1; log('texels',len(on),'of',SZ*SZ)
TB=rng.random((64,64,64)).astype(np.float32)*2-1
def noise(p,mm,seed=0):      # smooth noise with features of the given size in millimetres
    q=p*(1000./mm)+np.array([seed*7.31,seed*3.77,seed*5.13],np.float32); i=np.floor(q).astype(np.int32); f=q-i; f=f*f*(3-2*f); i&=63; j=(i+1)&63; o=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1): o=o+TB[(j if a else i)[:,0],(j if b else i)[:,1],(j if c else i)[:,2]]*(f[:,0] if a else 1-f[:,0])*(f[:,1] if b else 1-f[:,1])*(f[:,2] if c else 1-f[:,2])
    return o
fbm=lambda p,mm,n,seed=0:sum(noise(p,mm/2**k,seed+k)*.5**k for k in range(n))/1.6
# ---- landmarks, read off the mesh
fr=V1[(abs(V1[:,0])<.004)&(V1[:,2]>EZ-.10)&(V1[:,2]<EZ+.02)]; tip=fr[fr[:,1].argmax()]; L=Image.open(D+'/textures/mpfb_lips.jpg').convert('L').transpose(Image.FLIP_TOP_BOTTOM); L=np.asarray(L,np.float32)/255
def mask(img):      # a mask in the MakeHuman layout, read in ours
    a,b=isl[0][0][:2]; s=isl[0][1]; p,q=isl[0][2]; u=(on%SZ+.5)/SZ; v=(on//SZ+.5)/SZ; x=((u-p)/s+a)*img.shape[1]-.5; y=((v-q)/s+b)*img.shape[0]-.5; x=np.clip(x,0,img.shape[1]-2); y=np.clip(y,0,img.shape[0]-2); i,j=x.astype(int),y.astype(int); f,h=x-i,y-j; return (((img[j,i]*(1-f)+img[j,i+1]*f)*(1-h)+(img[j+1,i]*(1-f)+img[j+1,i+1]*f)*h)*face_i).astype(np.float32)
lips=mask(np.asarray(Image.fromarray((L*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)),np.float32)/255); lp=P[lips>.5]; mouth=lp.mean(0); mw=np.ptp(lp[:,0])/2; log('nose tip',tip.round(4),'mouth',mouth.round(4),'half width %.4f'%mw)
x,y,z=P.T; ax=abs(x); gau=lambda c,s:np.exp(-.5*(((P-np.array(c,np.float32))/np.array(s,np.float32))**2).sum(1)); both=lambda c,s:gau(c,s)+gau((-c[0],c[1],c[2]),s); front=ss(-.02,.05,y-.02)
az=np.degrees(np.arctan2(ax,y-.035))      # 0 in front, 90 at the ear
line=np.interp(az,[0,14,30,45,58,68,76,84,96,130,180],[EZ+.066,EZ+.067,EZ+.070,EZ+.066,EZ+.050,EZ+.022,EZ-.018,EZ-.022,EZ+.030,EZ-.035,EZ-.080]); hairy=ss(-.0055,.0060,z-line+fbm(P,14,3,40)*.0055)
# ---- colour, in linear light
vein=fbm(P,16,4,3); mott=fbm(P,5,4,11); fine=fbm(P,1.4,3,19); tone=np.array([.270,.142,.082],np.float32); red=np.zeros(len(P),np.float32)
red+=.60*gau(tip-[0,.004,.004],(.011,.016,.012))+.42*both((.040,tip[1]-.040,EZ-.034),(.016,.03,.014))+.55*gau((0,mouth[1]-.012,mouth[2]-.030),(.014,.02,.010))*.6+.35*both((.082,.03,EZ-.01),(.012,.03,.03))
red+=.16*vein+.12*mott; mela=.10*fbm(P,24,3,27)+.10*mott+.05*fine+.30*ss(.045,.075,z-EZ)*.4
under=both((EX,.143,EZ-.0165),(.0125,.016,.0050)); lid=both((EX,.146,EZ+.0088),(.0145,.018,.0050)); inner=both((EX-.0165,.140,EZ-.002),(.006,.012,.007)); fold=both((.030,mouth[1]-.012,mouth[2]+.016),(.0040,.02,.012))
beard=(ss(-.004,-.016,z-(mouth[2]+.030-.55*ax))*ss(-.030,.03,y-.045)*ss(.080,.066,ax)*.75+1.0*gau((0,mouth[1],mouth[2]+.0125),(.017,.02,.0058))+.7*gau((0,mouth[1]-.012,mouth[2]-.036),(.019,.03,.013)))*(1-ss(.1,.6,lips)); beard=np.clip(beard*(1+.35*fbm(P,9,2,50)),0,1)*ss(EZ-.150,EZ-.128,z); beard*=1-.75*gau((0,mouth[1]-.003,mouth[2]-.0165),(.012,.02,.0045))
c=tone*np.exp(-np.stack([.55*mela,.95*mela,1.35*mela],1)); c*=np.exp(-red[:,None]*np.array([-.10,.42,.34],np.float32)); c*=np.exp(-(under*.46+lid*.42+inner*.28+fold*.18)[:,None]*np.array([.85,1.05,.92],np.float32))
c*=1+.05*fine[:,None]; c=mix(c,c*np.array([.66,.72,.80],np.float32),(beard*.62)[:,None])
lc=np.array([.185,.070,.054],np.float32)*(1+.22*fbm(P,3,3,60))[:,None]; crease=np.exp(-((z-mouth[2]-.0004+.0009*np.cos(x*190))/.00075)**2)*ss(mw*1.12,mw*.92,ax)*(y>mouth[1]-.02); lipk=ss(.12,.85,lips+.10*noise(P,2.,61)); c=mix(c,lc,(lipk*.72)[:,None])
# hairs so short that they are only paint: stubble, brows, lashes' roots, scalp
def scatter(k,n,seed):      # n points spread over the skin, thicker where k is large
    r=np.random.default_rng(seed); w=k*(isk[on]==1); w=np.cumsum(w,dtype=np.float64); return np.searchsorted(w,r.random(n)*w[-1])
st=scatter(beard**1.3,30000,1); d,_=cKDTree(P[st]).query(P,distance_upper_bound=.0004,workers=4); stub=np.exp(-(np.minimum(d,1)/.000105)**2)*(.40+.60*beard)
def onskin(x_,z_):      # the point of the face in front of (x, z)
    o=[]
    for a,b in zip(np.atleast_1d(x_),np.atleast_1d(z_)): h=tree.ray_cast(Vector((float(a),.30,float(b))),(0,-1,0),.4); o.append((*h[0],*h[1]) if h[0] is not None else (np.nan,)*6)
    o=np.array(o); return o[:,:3],o[:,3:]
def brow(t): return .0105+.0405*t, EZ+.0138+.0050*np.sin(np.pi*np.clip(t*.84,0,1))**1.2-.0046*t*t      # inner end to outer end
bt=np.linspace(0,1,60); bx,bz=brow(bt); half=np.interp(bt,[0,.12,.55,1],[.0038,.0054,.0046,.0014]); dz=np.full(len(P),9.,np.float32); bt_=np.interp(ax,bx,bt); bzz=np.interp(ax,bx,bz); bh=np.interp(ax,bx,half); inb=ss(1.35,.45,abs(z-bzz)/bh)*ss(.0085,.0125,ax)*ss(.0525,.047,ax)*(y>.08)*face_i; inb*=np.clip(.80+.5*fbm(P*np.array([1,1,.4],np.float32),2.2,2,70),0,1)
black=np.array([.020,.0145,.0115],np.float32); lash=sum(ss(.0016,.0004,abs(np.linalg.norm(P-ce.astype(np.float32),axis=1)-er))*ss(ce[1]+.004,ce[1]+.008,y)*np.where(z>ce[2]-.001,.85,.40) for ce,er in eye).astype(np.float32)
c=mix(c,black*1.6,np.clip(stub*.72,0,1)[:,None]); c=mix(c,black*1.5,(inb*.80)[:,None]); strand=np.clip(.5+.9*fbm(P*np.array([1.,.25,.35],np.float32),1.1,2,80),0,1); c=mix(c,black*(1+.6*strand[:,None]),(hairy*(.78+.22*strand))[:,None])
c=mix(c,black*1.5,np.clip(lash,0,1)[:,None])
mole=[(.022,EZ-.046),(-.036,EZ-.022),(.047,EZ-.060),(-.012,EZ+.047),(-.027,EZ-.078)]
for (a,b),r in zip(mole,(.0010,.0007,.0008,.0006,.0009)): q,_=onskin(a,b); dd=np.linalg.norm(P-q[0].astype(np.float32),axis=1); c=mix(c,np.array([.055,.026,.018],np.float32),(ss(r*1.25,r*.55,dd)*.8)[:,None])
cav=ss(.10,.62,A); c=mix(c*np.array([.42,.27,.23],np.float32),c,np.clip(cav,0,1)[:,None]); c=mix(c,np.array([.045,.012,.010],np.float32),(crease*.86)[:,None]); mouthin=isk[on]==3; c[mouthin]*=np.array([.45,.2,.18],np.float32)
# ---- relief: pores, the skin's own cross-hatching, creases. Metres
kp=np.clip(.25+1.0*gau(tip-[0,.006,.002],(.013,.02,.016))+.9*both((.030,tip[1]-.03,EZ-.030),(.018,.03,.016))+.45*gau((0,.15,EZ+.040),(.04,.04,.022)),0,1.2)*(1-hairy)*(1-lipk); po=scatter(np.clip(kp,.02,1),42000,2); d,i=cKDTree(P[po]).query(P,distance_upper_bound=.0009,workers=4); size=np.r_[np.random.default_rng(3).uniform(.00010,.00023,len(po)),1.][i]; pore=np.exp(-(np.minimum(d,1)/size)**2)*kp
cell=cKDTree(P[scatter(np.ones(len(P)),230000,4)]); d2,_=cell.query(P,k=2,workers=4); hatch=np.clip((d2[:,1]-d2[:,0])/.00035,0,1)
wr=lambda q,f,s:np.sin(q*f+2.2*noise(P,18,90+s)); fore=np.zeros(len(P),np.float32)
for h in(.034,.044,.054): fore+=np.exp(-((z-EZ-h-.0018*np.cos(x*55)-.0012*noise(P,14,95))/.00055)**2)*ss(.036,.018,ax)*(y>.09)
eyl=np.zeros(len(P),np.float32)
for h in(.0105,.0140): eyl+=both((EX,.14,EZ-h),(.011,.02,.00042))
h=(-.000055*pore+.0000105*hatch*(1-hairy)+.000020*fine*(1-hairy)+.00006*mott*.25-.000040*fore-.000045*eyl+lipk*(.000030*np.sin(x*3300+1.6*noise(P,2.4,97))+.00002*fine)-.00016*crease+.000060*stub+.00009*inb*noise(P*np.array([1,1,.3],np.float32),.7,99)+hairy*.00016*strand).astype(np.float32)
hm=np.full(SZ*SZ,np.nan,np.float32); hm[on]=h; hm=hm.reshape(SZ,SZ); pm=pos.reshape(SZ,SZ,3)
def grad(ax_):
    a=np.roll(hm,-1,ax_); b=np.roll(hm,1,ax_); q=np.linalg.norm(np.roll(pm,-1,ax_)-np.roll(pm,1,ax_),axis=2); g=(a-b)/np.maximum(q,2e-6); return np.where(np.isfinite(g)&(q<.004),g,0)
gx,gy=np.clip(grad(1),-1.2,1.2),np.clip(grad(0),-1.2,1.2); nm=nrm(np.dstack([-gx,-gy,np.ones_like(gx)]))
ro=.57-.12*np.clip(gau(tip-[0,.004,.0],(.014,.02,.016))+.7*gau((0,.15,EZ+.036),(.032,.04,.018))+.6*both((.036,tip[1]-.03,EZ-.022),(.014,.03,.010)),0,1)+.10*pore+.06*fine+.05*mott; ro=mix(ro,.46+.08*fine,lipk); ro=mix(ro,.55,np.clip(hairy+inb*.5,0,1)); ro=np.clip(ro,.2,.9)
enc=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.clip(c,1e-9,None)**(1/2.4)-.055); col=np.zeros((SZ*SZ,3),np.float32); col[:]=tone; col[on]=np.clip(c,0,1); orm=np.zeros((SZ*SZ,3),np.float32); orm[:]=(1,.5,0); orm[on]=np.c_[mix(.35,1.,ss(.05,.75,A)),ro,np.zeros(len(on))]
# ---- the eye, painted around its axis: r = angle from the middle of the pupil
def eyetex(n):
    q=(np.mgrid[0:n,0:n]+.5)/n*2-1; Y,X=q; r=np.hypot(X,Y)*92.; a=np.arctan2(Y,X); p=np.c_[X.ravel(),Y.ravel(),np.zeros(n*n)].astype(np.float32); f=lambda s,k:fbm(p*s,1000.,3,k).reshape(n,n); IR=22.5; PU=8.2
    sc=np.array([.50,.425,.375])*(1+.05*f(6,200))[...,None]; w=a+.35*f(5,201); ve=np.zeros((n,n))
    for k in range(26): v=rng.random()*2*np.pi; am=.05+.05*rng.random(); dd=np.angle(np.exp(1j*(a-v-am*np.sin(r*.16+k)-.05*f(9,210+k%5)))); ve+=np.exp(-(dd*r/(.55+.4*rng.random()))**2)*ss(30+22*rng.random(),75,r)*rng.uniform(.3,1)
    sc=mix(sc,np.array([.42,.105,.075]),np.clip(ve*.42+.22*ss(48,85,r),0,1)[...,None]); sc=mix(sc,np.array([.34,.105,.085]),(ss(-.36,-.52,X)*ss(.30,.10,abs(Y+.03))*.85)[...,None]); sc=sc*mix(.42,1.,ss(.40,.02,Y))[...,None]*mix(.62,1.,ss(.60,.28,abs(X)))[...,None]; fi=np.sin(a*61+3*np.sin(a*7)+r*.12)*.5+.5*np.sin(a*113+2*np.sin(a*11)-r*.2); ir=np.array([.040,.0170,.0085])*(1+.42*fi*ss(PU,PU+3,r)*ss(IR,IR-5,r))[...,None]*(1+1.0*np.exp(-((r-PU-3.2)/2.6)**2))[...,None]*mix(1.,.24,ss(IR-5.5,IR-.4,r))[...,None]; ir=mix(ir,np.array([.0025,.002,.002]),ss(PU+.7,PU-.7,r)[...,None]); ir=ir*mix(.35,1.,ss(.34,.02,Y))[...,None]; return mix(ir,sc,ss(IR-1.0,IR+1.6,r)[...,None])
eu,ev,es=EYEBOX; n=int(es*SZ); a0,b0=int(eu*SZ),int(ev*SZ); et=eyetex(n); col=col.reshape(SZ,SZ,3); col[b0:b0+n,a0:a0+n]=et; orm=orm.reshape(SZ,SZ,3); orm[b0:b0+n,a0:a0+n]=(1,.07,0); nm[b0:b0+n,a0:a0+n]=(0,0,1)
save=lambda im,f:Image.fromarray((np.clip(im,0,1)*255+.5).astype(np.uint8)[::-1]).save(OUT+f); save(enc(col),'face_col.png'); save(nm*.5+.5,'face_nrm.png'); save(orm,'face_orm.png'); log('skin painted')
# ---------------------------------------------------------------- parts
parts={}; hb=R.ix['head']
def tri(q): return np.r_[q[:,[0,1,2]],q[:,[0,2,3]]]
def weld(F,UV):      # one vertex per (point, uv)
    key=np.c_[F.ravel(),np.round(UV.reshape(-1,2)*1e5)]; u,i,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); return u[:,0].astype(int),UV.reshape(-1,2)[i],inv.reshape(F.shape)
src,uv,f=weld(F1,UV1); w=W1[src]; bi=np.argsort(-w,1)[:,:8]; bw=np.take_along_axis(w,bi,1); bw/=bw.sum(1,keepdims=True); parts['face']=dict(V=V1[src],N=N1[src],UV=uv,T=tri(f),BI=bi,BW=bw,mat='face')
def rigid(n,V,N,UV,T,mat,**k): bi=np.zeros((len(V),8),int); bi[:,0]=hb; bw=np.zeros((len(V),8)); bw[:,0]=1; parts[n]=dict(V=V,N=N,UV=UV,T=T,BI=bi,BW=bw,mat=mat,**k)
# eyes: a ball with a slightly raised cornea, looking a touch inwards and down
EV=[];EN=[];EU=[];ET=[]
ang=np.radians(np.r_[0,4,8,12,16,19.5,22.5,26,31,38,48,60,74,90]); m=28; th=np.linspace(0,2*np.pi,m,endpoint=False)
for s,(ce,r) in zip((1,-1),eye):
    dirs=np.array([[np.sin(a)*np.cos(t),np.cos(a),np.sin(a)*np.sin(t)] for a in ang for t in th]); bulge=np.array([1+.040*(1-ss(0,1,np.degrees(a)/24.)) for a in ang for t in th]); yaw=np.radians(1.5)*s*(1 if ce[0]<0 else 1)*(-np.sign(ce[0])*s); pit=np.radians(-1.5); Rm=np.array([[np.cos(yaw),np.sin(yaw),0],[-np.sin(yaw),np.cos(yaw),0],[0,0,1]])@np.array([[1,0,0],[0,np.cos(pit),-np.sin(pit)],[0,np.sin(pit),np.cos(pit)]]); p=(dirs*bulge[:,None])@Rm.T*r*.985+ce; b=len(EV)*len(dirs) if EV else 0; q=[[i*m+j,i*m+(j+1)%m,(i+1)*m+(j+1)%m,(i+1)*m+j] for i in range(len(ang)-1) for j in range(m)]; rr=np.degrees(np.repeat(ang,m))/92.; tt=np.tile(th,len(ang)); u=np.c_[rr*np.cos(tt)*np.sign(ce[0]),rr*np.sin(tt)]*.5+.5; EV.append(p); EN.append(nrm(p-ce)); EU.append(u*es+[eu,ev]); ET.append(tri(np.array(q)[:,::-1])+b)
rigid('eyes',np.concatenate(EV),np.concatenate(EN),np.concatenate(EU),np.concatenate(ET),'face'); 
nn=parts['eyes']; fn=np.cross(nn['V'][nn['T'][:,1]]-nn['V'][nn['T'][:,0]],nn['V'][nn['T'][:,2]]-nn['V'][nn['T'][:,0]]); bad=(fn*nn['N'][nn['T'][:,0]]).sum(1)<0; nn['T'][bad]=nn['T'][bad][:,::-1]
# fine hairs as slim blades: brows and lashes
def blades(root,dirs,bend,length,width,seg,side):      # bend: added to the direction towards the tip
    n=len(root); t=np.linspace(0,1,seg+1); C=root[:,None]+nrm(dirs)[:,None]*(t[None,:,None]*length[:,None,None])+bend[:,None]*(t[None,:,None]**2*length[:,None,None]); w=width[:,None]*(1-t**1.6)[None]; sd=nrm(side); L_=C-sd[:,None]*w[...,None]/2; R_=C+sd[:,None]*w[...,None]/2; V_=np.stack([L_,R_],2).reshape(-1,3); base=np.arange(n)[:,None,None]*(2*(seg+1)); q=np.array([[2*i,2*i+1,2*i+3,2*i+2] for i in range(seg)]); T=tri((base+q[None]).reshape(-1,4)); return V_,T
r=np.random.default_rng(11); BV=[];BT=[];BN=[];cnt=0
for sg in(1,-1):
    k=520; t=r.random(k)**.92; bx_,bz_=brow(t); off=(r.random(k)*2-1); hf=np.interp(t,bt,half); q,n_=onskin(sg*bx_,bz_+off*hf*.85); ok=~np.isnan(q[:,0]); q,n_,t,off=q[ok],n_[ok],t[ok],off[ok]; k=len(q); tan=nrm(np.c_[sg*np.ones(k),np.zeros(k),np.interp(t,[0,.25,.6,1],[1.7,.55,.10,-.42])+r.normal(0,.16,k)-off*np.interp(t,[0,.4,1],[.1,.45,.35])]); tan=nrm(tan-n_*(tan*n_).sum(1,keepdims=True)); ln=np.interp(t,[0,.2,.7,1],[.0060,.0085,.0078,.0052])*r.uniform(.75,1.15,k); v,f=blades(q+n_*.00005,tan+n_*r.uniform(.10,.26,k)[:,None],-n_*.16,ln,r.uniform(.00015,.00025,k),2,np.cross(tan,n_)); BV.append(v); BT.append(f+cnt); BN.append(np.repeat(n_,6,0)); cnt+=len(v)
gj=json.load(open(D+'/mesh_metadata/basemesh_vertex_groups.json'))
for sg in(1,-1):      # lashes grow from the rim of the lids
    ce,er=eye[0] if eye[0][0][0]*sg>0 else eye[1]; ring=[]
    for a in np.linspace(-np.pi,np.pi,97)[:-1]:
        for q in np.arange(.0004,.0175,.00015):      # outwards from the middle of the ball, seen from the front, until skin comes first
            h=tree.ray_cast(Vector((ce[0]+q*np.cos(a),.30,ce[2]+q*np.sin(a))),(0,-1,0),.4)
            if h[0] is not None and h[2]<len(F1): ring.append(np.array(h[0])); break
    ring=np.array(ring); an=np.arctan2(ring[:,2]-ce[2],ring[:,0]-ce[0]); o=np.argsort(an); ring,an=ring[o],an[o]
    for up,cn,l0 in((1,80,.0078),(-1,46,.0042)):
        t=np.sort(r.uniform(.10,np.pi-.10,cn))*up; p=np.stack([np.interp(t,np.r_[an-2*np.pi,an,an+2*np.pi],np.tile(ring[:,i],3)) for i in range(3)],1); out=nrm(np.c_[(p[:,0]-ce[0])*1.0+r.normal(0,.0012,cn),np.full(cn,.0130),(p[:,2]-ce[2])*(.35 if up>0 else .8)]); bend=np.c_[np.zeros(cn),np.zeros(cn),np.full(cn,.55*up)]; v,f=blades(p+np.array([0,.0002,0]),out,bend,l0*r.uniform(.7,1.1,cn)*np.interp(abs(t),[0,.5,1.6,2.6,np.pi],[.7,1,1,1,.7]),r.uniform(.00016,.00024,cn),3,np.cross(out,[0,0,1.])); BV.append(v); BT.append(f+cnt); BN.append(np.tile([0,1.,.2],(len(v),1))); cnt+=len(v)
v=np.concatenate(BV); rigid('brows',v,nrm(np.concatenate(BN)),np.tile([.5,.5],(len(v),1)),np.concatenate(BT),'strand')
# ---- hair: strips that follow the skull, combed forward and to one side, wet
def hairtex(n=1024):
    im=np.zeros((n,n,4),np.float32); r=np.random.default_rng(5); ims=[]
    for k in range(4):
        w=n; big=Image.new('L',(n//4*2,n*2),0); dr=ImageDraw.Draw(big); sh=Image.new('L',big.size,0); ds=ImageDraw.Draw(sh)
        for j in range([70,54,40,26][k]):
            x0=r.normal(.5,[.21,.20,.17,.13][k]); x0=min(max(x0,.05),.95); x1=.5+(x0-.5)*r.uniform(.15,.75)+r.normal(0,.05); e=r.uniform(.62,1.); pts=[((x0+(x1-x0)*t**1.3+.02*np.sin(t*5+j))*big.size[0],(t*e)*big.size[1]) for t in np.linspace(0,1,18)]; br=int(r.uniform(70,255))
            for a,b,t in zip(pts,pts[1:],np.linspace(0,1,17)): wd=max(1,int(round(6.5*(1-t)**.6))); dr.line([a,b],fill=255,width=wd); ds.line([a,b],fill=br,width=wd)
        ims.append((np.asarray(big.resize((n//4,n),Image.LANCZOS),np.float32)/255,np.asarray(sh.resize((n//4,n),Image.LANCZOS),np.float32)/255))
    a=np.concatenate([i[0] for i in ims],1); s=np.concatenate([i[1] for i in ims],1); s=np.where(a>.05,s/np.maximum(a,.05),.5); lin=np.array([.021,.0150,.0118])*(.45+1.25*s)[...,None]; return np.dstack([enc(lin),a])      # row 0 = root
ht=hairtex(); Image.fromarray((np.clip(ht,0,1)*255+.5).astype(np.uint8)).save(OUT+'hair.png'); C=np.load(W+'char.npz'); hood=BVHTree.FromPolygons(C['jacket/V'].tolist(),C['jacket/T'].tolist()); top=np.array([0.012,.030,EZ+.115])
az1=np.degrees(np.arctan2(abs(V1[:,0]),V1[:,1]-.035)); l1=np.interp(az1,[0,14,30,45,58,68,76,84,96,130,180],[EZ+.066,EZ+.067,EZ+.070,EZ+.066,EZ+.050,EZ+.022,EZ-.018,EZ-.022,EZ+.030,EZ-.035,EZ-.080])+.004
cq=V1[F1].mean(1); cn_=nrm(N1[F1].mean(1)); ar=np.linalg.norm(np.cross(V1[F1[:,2]]-V1[F1[:,0]],V1[F1[:,3]]-V1[F1[:,1]]),axis=1)/2; hl=l1[F1].mean(1); mainq=UV1.mean(1)[:,0]<.53; k=(cq[:,2]>hl)&(cq[:,1]>.0)&mainq; wgt=ar*k*(1+1.6*np.exp(-((cq[:,2]-hl)/.012)**2)); r=np.random.default_rng(21); NC=430; pick=r.choice(len(cq),NC,p=wgt/wgt.sum()); HV=[];HN=[];HU=[];HT=[]; SEG=6
order=np.argsort(-(cq[pick]-top)[:,1]); 
for c_i,fi in enumerate(pick[order]):
    e=F1[fi]; w=r.dirichlet([1,1,1,1]); p=w@V1[e]; n=nrm(w@N1[e]); edge=np.exp(-((p[2]-hl[fi])/.014)**2); sidey=ss(.045,.075,abs(p[0]))
    flow=nrm(np.array([.55+.35*np.sign(p[0])*sidey*0+r.normal(0,.22),1.0*(1-sidey)+.15,-.35-.9*sidey+r.normal(0,.12)])); ln=mix(.050,.036,sidey)*r.uniform(.75,1.25)*(1+.25*edge); lift=r.uniform(.0015,.0065)*(1-.55*sidey); wd=r.uniform(.0050,.0095)*mix(1,.8,sidey); hd_=hood.find_nearest(Vector(p.tolist())); room=hd_[3] if hd_[3] else .03; lift=min(lift,room*.45); pt=p+n*.0004; d=nrm(flow-n*(flow@n)); cs=[];ns=[];ds=[]
    for s in range(SEG+1):
        t=s/SEG; cs.append(pt.copy()); ns.append(n.copy()); ds.append(d.copy()); pt=pt+d*ln/SEG; h_=tree.find_nearest(Vector(pt.tolist())); q=np.array(h_[0]); n=nrm(np.array(h_[1])) if (np.array(h_[1])@(pt-q))>=0 else nrm(np.array(h_[1])*.3+n); want=.0005+lift*np.sin(np.pi*min(1,.25+t*.85)); pt=q+n*max(want,.0004); d=nrm(d-n*(d@n)+np.array([0,0,-.18*t])+r.normal(0,.05,3)); d=nrm(d-n*(d@n)*.85)
    cs,ns,ds=map(np.array,(cs,ns,ds)); sd=nrm(np.cross(ds,ns)); tw=r.normal(0,.25); sd=nrm(sd*np.cos(tw)+ns*np.sin(tw)); tp=np.linspace(0,1,SEG+1); ww=wd*(.75+.35*np.sin(np.pi*np.clip(tp*.9+.1,0,1))-.25*tp); b=len(HV)*2*(SEG+1); HV.append(np.stack([cs-sd*ww[:,None]/2,cs+sd*ww[:,None]/2],1).reshape(-1,3)); HN.append(nrm(np.stack([ns-sd*.45,ns+sd*.45],1).reshape(-1,3))); vi=r.integers(0,4); HU.append(np.stack([np.c_[np.full(SEG+1,(vi+.02)/4),1-tp*.995],np.c_[np.full(SEG+1,(vi+.98)/4),1-tp*.995]],1).reshape(-1,2)); HT.append(tri(np.array([[2*i,2*i+1,2*i+3,2*i+2] for i in range(SEG)]))+b)
rigid('hair',np.concatenate(HV),np.concatenate(HN),np.concatenate(HU),np.concatenate(HT),'hair'); O={'parts':np.array([(n,p['mat']) for n,p in parts.items()]),'eye':np.array([np.r_[c,r] for c,r in eye])}
for n,p in parts.items():
    for k in('V','N','UV','BW'): O[f'{n}/{k}']=p[k].astype(np.float32)
    O[f'{n}/T']=p['T'].astype(np.int32); O[f'{n}/BI']=p['BI'].astype(np.int32); log(n,len(p['V']),'points',len(p['T']),'triangles')
np.savez(W+'face.npz',**O); log('done')
