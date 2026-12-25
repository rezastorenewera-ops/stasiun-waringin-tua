"""Stage 4: cut the hooded rain jacket, trousers, boots and gloves around the body as signed-distance shells,
quad-remesh them evenly for cloth simulation. Output work/garments.npz (rest pose)."""
import sys,os; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__)),os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tools')]
import numpy as np, bpy, trimesh; from rig import *; from scipy.spatial import cKDTree; from scipy import ndimage as nd; from skimage.measure import marching_cubes
R=Rig(); tri=np.concatenate([R.F[:,[0,1,2]],R.F[:,[0,2,3]]]); W=R.W; ix=R.ix
def sample(mask_fn,n=260000,seed=0):
    m=trimesh.Trimesh(R.V,tri,process=False); keep=mask_fn(R.V)[tri].all(1); m=m.submesh([np.where(keep)[0]],append=True,repair=False); P,f=trimesh.sample.sample_surface(m,n,seed=seed); return np.asarray(P),np.asarray(m.face_normals[f])
def field(lo,hi,h,P,Nn):
    ax=[np.arange(lo[k],hi[k],h) for k in range(3)]; g=np.stack(np.meshgrid(*ax,indexing='ij'),-1); q=g.reshape(-1,3); c=cKDTree(P[::12]).query(q,k=1,workers=2)[0]; m=c<.13; d=np.repeat(c[:,None],1,1); d_,i=cKDTree(P).query(q[m],k=3,workers=2); s_=np.sign(np.sum((q[m][:,None]-P[i])*Nn[i],-1).mean(1)); r=c.copy()
    ins=cKDTree(P[::12]).query(q[~m],k=1,workers=2)[1]; r[~m]*=np.where(np.sum((q[~m]-P[::12][ins])*Nn[::12][ins],-1)<0,-1,1); r[m]=d_[:,0]*s_; return g,r.reshape(g.shape[:3])
    s=np.sign(np.sum((q[:,None]-P[i])*Nn[i],-1).mean(1)); return g,(d[:,0]*s).reshape(g.shape[:3])
def close(d,r,h):       # bridge concavities the way draped cloth does
    o=d<r; e=nd.distance_transform_edt(o)*h; f=np.where(o,r-e+h*.5,np.maximum(d,h*.5)); return nd.gaussian_filter(np.where(o,f,d-0),1.0)
def shell(d,g,h):
    v,f,_,_=marching_cubes(d,0); return v*h+g[0,0,0],f[:,::-1]
def largest(V,F):
    m=trimesh.Trimesh(V,F,process=True); c=m.split(only_watertight=False); m=max(c,key=lambda a:len(a.faces)); return np.asarray(m.vertices),np.asarray(m.faces)
def quads(V,F,n,smooth=6):
    bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('m'); me.from_pydata(V.tolist(),[],F.tolist()); o=bpy.data.objects.new('m',me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
    if smooth:
        md=o.modifiers.new('s','SMOOTH'); md.iterations=smooth; md.factor=.5; bpy.ops.object.modifier_apply(modifier='s')
    r=bpy.ops.object.quadriflow_remesh(mode='FACES',target_faces=n,use_preserve_boundary=True,use_mesh_symmetry=False,seed=3); me=o.data; V=np.array([v.co[:] for v in me.vertices]); F=[list(p.vertices) for p in me.polygons]
    Q=np.array([f if len(f)==4 else f+[f[2]] for f in F if len(f) in (3,4)]); print('  quadriflow',r,len(V),len(Q),'tris',sum(len(f)==3 for f in F)); return V,Q
def outward(V,F,axis):      # consistent outward winding, needed by the cloth collider and by back-face culling
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); c=V[F].mean(1); return F if np.sum(n*(c-axis(c))*[1,1,0])>0 else F[:,::-1]
def cut(V,F,fn,it=40):
    k=fn(V)[F].all(1); V,F=largest(V,F[k]); e=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); u,c=np.unique(e,axis=0,return_counts=True); b=u[c==1]     # fair the cut edges so hems run clean
    n=len(V); import scipy.sparse as sp; A=sp.coo_matrix((np.ones(2*len(b)),(np.r_[b[:,0],b[:,1]],np.r_[b[:,1],b[:,0]])),(n,n)).tocsr(); deg=np.asarray(A.sum(1)).ravel(); m=deg>0
    for _ in range(it): V=V.copy(); V[m]=.5*V[m]+.5*(A@V)[m]/deg[m,None]
    return V,F
out={}; PART=sys.argv[1]; h=.008
ss=lambda x,a,b:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
# ------------------------------------------------ jacket + hood (one piece)
if PART in('jacket','coat'):
    h=.008; armw=lambda V:np.abs(V[:,0])>0
    P,Nn=sample(lambda V:V[:,2]>.72); g,d=field([-.62,-.32,.70],[.62,.42,1.98],h,P,Nn); X,Y,Z=g[...,0],g[...,1],g[...,2]; ax_=np.abs(X)
    Sd,E,Wr=[R.h(n+'.R') for n in ('upperarm01','lowerarm01','wrist')]
    def segd(A,B): q=g*[1,1,1]; q=np.stack([ax_,Y,Z],-1); ab=B-A; t=np.clip(((q-A)@ab)/(ab@ab),0,1); return np.linalg.norm(q-A-t[...,None]*ab,axis=-1),t
    d1,t1=segd(Sd,E); d2,t2=segd(E,Wr); arm=(np.minimum(d1,d2)<.10)&(ax_>.20)
    u=np.where(d1<d2,t1*.5,.5+t2*.5)                                   # 0 shoulder .. 1 wrist
    torso=close(np.where(arm&(ax_>.27),.2,d),.075,h)
    off_t=.015+.016*ss(1.42-Z,0,.30)+.007*ss(1.12-Z,0,.16)               # fitted yoke, looser waist, flared hem
    off_a=.0165+.010*np.sin(np.pi*np.clip(u,0,1))-.004*ss(u,.86,1)
    sleeve=np.where(ax_>.17,nd.gaussian_filter(np.minimum(d,.2),1.2)-off_a,.2)
    body=torso-off_t
    hp,hN=sample(lambda V:V[:,2]>1.50,120000); _,dh=field([-.62,-.32,.70],[.62,.42,1.98],h,hp,hN)
    hood=close(np.where(Z>1.46,dh,.3),.115,h)-(.021+.012*ss(Z,1.62,1.80)+.008*ss(-Y,.0,.08)*ss(Z,1.50,1.58)+.016*ss(.02-Y,0,.12)*ss(Z,1.50,1.66))
    if PART=='jacket':
        rx=np.interp(Z,[1.46,1.50,1.56,1.62,1.70,1.76],[.080,.098,.131,.137,.126,.10]); ry=np.interp(Z,[1.46,1.50,1.56,1.62,1.70,1.76],[.070,.088,.124,.132,.124,.10]); yc=.004
        neck=np.maximum((np.hypot(X/rx,(Y-yc)/ry)-1)*.11,np.maximum(Z-1.74,1.47-Z)); qx,qy,qz=ax_-.026,np.abs(Y-.000)-.034,np.abs(Z-1.718)-.016
        crown=np.linalg.norm(np.maximum(np.stack([qx,qy,qz],-1),0),axis=-1)+np.minimum(np.maximum.reduce([qx,qy,qz]),0)-.090; hood=np.minimum(hood,np.minimum(neck,crown))
    k=.028; f=-k*np.log(np.exp(-body/k)+np.exp(-sleeve/k)+(np.exp(-hood/k*1.0)*(Z>1.47) if PART=='jacket' else np.exp(-np.where(Z>1.44,np.minimum(dh,.3)-.014,.3)/k))); f=nd.gaussian_filter(f,1.3)
    V,F=shell(f,g,h); fw=norm(Wr-E)
    def jk(V):
        a=np.abs(V[:,0]); q=np.stack([a,V[:,1],V[:,2]],1); wr=((q-Wr)@fw)<.004; hem=V[:,2]>(.865-.03*ss(-V[:,1],0,.12)); arm_=(a>.30)
        face=(V[:,1]>.118+.10*(1.60-V[:,2]))&(V[:,2]>1.545)&(a<.13)
        if PART=='coat': return np.where(arm_,((q-Wr)@fw)<.012,V[:,2]>.862)&((V[:,2]<1.545+.10*np.clip(-V[:,1],0,.08))|arm_)
        return np.where(arm_,wr,hem)&~face
    V,F=cut(V,F,jk); print('jacket',len(V)); out['jacketV'],out['jacketF']=quads(V,F,21000 if PART=='jacket' else 12000)

# ------------------------------------------------ trousers
if PART=='pants':
    P,Nn=sample(lambda V:V[:,2]<1.12); lo,hi=[-.34,-.24,.05],[.34,.26,1.10]; g,d=field(lo,hi,h,P,Nn); X,Y,Z=g[...,0],g[...,1],g[...,2]; ax_=np.abs(X)
    crotch=R.V[(np.abs(R.V[:,0])<.01)&(R.V[:,2]<1.0)][:,2].min(); print('crotch',crotch)
    kn=R.h('lowerleg01.R'); an=R.h('foot.R'); cx=np.interp(Z,[an[2],kn[2],.94],[an[0],kn[0],.10]); cy=np.interp(Z,[an[2],.27,kn[2],.94],[-.004,-.006,.012,-.01])
    rad=np.interp(Z,[.05,.13,.30,.52,.70,.82,.90],[.072,.072,.074,.081,.090,.092,.090]); tube=np.hypot((ax_-cx),(Y-cy)*.92)-rad        # straight cargo leg
    leg=np.minimum(np.where(Z>.20,d,.3)-np.interp(Z,[.2,.5,.8,1.0],[.012,.012,.013,.010]),np.where(Z<.80,tube,.3))
    leg=np.maximum(leg,np.where(Z<crotch+.0,.006-ax_,-9)); leg=nd.gaussian_filter(leg,1.4)
    V,F=shell(leg,g,h); V,F=cut(V,F,lambda V:(V[:,2]>.140+.20*np.clip(V[:,1],0,.2))&(V[:,2]<1.03)); print('trousers',len(V)); out['pantsV'],out['pantsF']=quads(V,F,14000)

# ------------------------------------------------ boots (upper + sole), right foot, mirrored for the left
if PART=='boots':
    h=.004; P,Nn=sample(lambda V:(V[:,2]<.40)&(V[:,0]>0),200000); an=R.h('foot.R'); toe=R.h('toe.R'); fd=toe-an; fd[2]=0; fd=norm(fd); la=np.array([fd[1],-fd[0],0])
    g,d=field([.08,-.12,-.012],[.32,.27,.36],h,P,Nn); q=g-an*[1,1,0]; s_=q@fd; l_=q@la; Z=g[...,2]
    up=close(np.where(Z<.33,d,.2),.03,h)-(.0075+.006*ss(s_,.10,.20)+.006*ss(Z,.20,.30)); up=np.where(Z<.024,.05,up)
    foot=np.array([[ (v-an*[1,1,0])@fd,(v-an*[1,1,0])@la] for v in R.V[(R.V[:,2]<.09)&(R.V[:,0]>0)]]); from scipy.spatial import ConvexHull; hull=foot[ConvexHull(foot).vertices]
    import cv2; sd2=np.vectorize(lambda a,b:cv2.pointPolygonTest((hull*1000).astype(np.float32),(float(a*1000),float(b*1000)),True)/1000)
    S2=sd2(s_[:,:,0],l_[:,:,0])[:,:,None]; S2=nd.gaussian_filter(S2,(2,2,0)); welt=-S2-.0095                                              # sole outline = foot hull + welt
    rock=.012*ss(s_,.165,.235)**1.5                                                                                                    # toe spring
    sole=np.maximum(np.maximum(welt+.0015*np.sin(np.clip(Z,0,.03)/.03*np.pi),rock-Z),Z-.031-rock*.6); arch=np.maximum(np.maximum(.012-Z*0-np.abs(s_-.045)+.010,0),0)
    sole=np.maximum(sole,np.where((s_>.012)&(s_<.066),.0125-Z,-1))                                                                      # raised arch between heel block and forefoot
    groove=np.where((np.abs(((s_+.004*np.sign(l_))/.0135)%1-.5)<.17)&(np.abs(l_)>.010)&((s_>.066)|(s_<.012)),.0055-Z,-1); sole=np.maximum(sole,groove)
    V1,F1=shell(nd.gaussian_filter(up,1.0),g,h); V1,F1=cut(V1,F1,lambda V:V[:,2]<.272); V2,F2=shell(nd.gaussian_filter(sole,.6),g,h); V2,F2=largest(V2,F2)
    out['bootV'],out['bootF']=quads(V1,F1,3800,4)
    m=trimesh.Trimesh(V2,F2,process=True); import fast_simplification as fs; v,f=fs.simplify(np.asarray(m.vertices,np.float32),np.asarray(m.faces),target_reduction=.45); out['soleV'],out['soleF']=v.astype(float),f; print('sole',len(v),len(f),'min z',v[:,2].min())

leg=lambda c:np.stack([np.sign(c[:,0])*np.where(c[:,2]<.84,.14,0),0*c[:,0],c[:,2]],1); foot_=lambda c:np.array([.19,.05,0])+c*[0,0,1]
for k in [k for k in out if k.endswith('F')]: out[k]=outward(out[k[:-1]+'V'],out[k],foot_ if PART=='boots' else leg)
np.savez_compressed(WORK+f'/g_{PART}.npz',**out)
