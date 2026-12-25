"""Stage 9a: lay the garments out like a sewing pattern. usage: s09_garment_uv.py jacket|pants -> work/uv_<g>.npz (UV per face corner, panel label per face, metres per UV unit)"""
import sys,os; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__))]
import numpy as np, bpy, bmesh; from rig import *; import scipy.sparse as sp
G=sys.argv[1]; R=Rig(); b=np.load(WORK+f'/bind_{G}.npz'); V,F=b['V'],b['F']; C=V[F].mean(1); x,y,z=C.T; ax=np.abs(x); side=(x>0).astype(int)
if G=='jacket':
    S,E,W=[R.h(n+'.R') for n in ('upperarm01','lowerarm01','wrist')]; q=np.stack([ax,y,z],1)
    arm=(ax-.165)*.80+(1.44-z)*.10>.030; arm&=(z>.95)|(ax>.30); arm&=~((ax<.27)&(z<1.20))
    a1,a2=norm(E-S),norm(W-E); d1=np.linalg.norm(np.cross(q-S,a1),axis=1); d2=np.linalg.norm(np.cross(q-E,a2),axis=1); up=(q-E)@a1<0; a=np.where(up[:,None],a1,a2); o=np.where(up[:,None],S,E); r=q-o; r-=(r*a).sum(1,keepdims=True)*a
    inner=(r@norm(np.cross(a1,[1,0,0])*0+np.array([-.75,0,-.65]))>0)           # two-piece sleeve: outer / under panel
    lab=np.where(arm,2+side*2+inner,np.where(y+.012>0,6+side,8))              # 6/7 fronts (zip), 8 back
    hood=(z>1.505-.10*np.clip(y,0,.2))&(ax<.17); lab=np.where(hood,np.where((ax<.042)&((z>1.60)|(y<0)),10,11+side),lab)
else:
    cx=np.interp(z,[.09,.52,.94],[.19,.155,.10]); lab=np.where(y-np.interp(z,[.1,.5,.94],[-.004,.010,0])>0,0,1)+2*side; lab=np.where(z>1.0,4,lab); lab=np.where((ax<.012)&(z<.80),lab,lab)
n=len(F); e=np.concatenate([np.stack([F[:,k],F[:,(k+1)%4]],1) for k in range(4)]); own=np.tile(np.arange(n),4); m=e[:,0]!=e[:,1]; e,own=np.sort(e[m],1),own[m]; o=np.lexsort((e[:,1],e[:,0])); e,own=e[o],own[o]; s=(e[1:]==e[:-1]).all(1); pa,pb=own[:-1][s],own[1:][s]
K=lab.max()+1; A=sp.coo_matrix((np.ones(2*len(pa)),(np.r_[pa,pb],np.r_[pb,pa])),(n,n)).tocsr(); H=np.eye(K)[lab]                 # smooth panel borders
for _ in range(14): H=.4*H+.6*(A@H)/np.maximum(np.asarray(A.sum(1)),1); H=.75*H+.25*np.eye(K)[H.argmax(1)]
lab=H.argmax(1)
from scipy.sparse.csgraph import connected_components
same=lab[pa]==lab[pb]; nc,cc=connected_components(sp.coo_matrix((np.ones(same.sum()),(pa[same],pb[same])),(n,n)),directed=False); cnt=np.bincount(cc)      # swallow crumbs
for c in np.where(cnt<60)[0]:
    f=np.where(cc==c)[0]; nb=[lab[j] for i in f for j in A[i].indices if cc[j]!=c]
    if nb: lab[f]=np.bincount(nb).argmax()
print(G,'panels',{int(k):int((lab==k).sum()) for k in np.unique(lab)})
bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('g'); me.from_pydata(V.tolist(),[],[list(dict.fromkeys(f)) for f in F.tolist()]); ob=bpy.data.objects.new('g',me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; ob.select_set(True)
bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); 
for ed in bm.edges: ed.seam=bool(len(ed.link_faces)==2 and lab[ed.link_faces[0].index]!=lab[ed.link_faces[1].index])
bm.to_mesh(me); bm.free(); me.uv_layers.new(name='uv')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.unwrap(method='MINIMUM_STRETCH',iterations=30,margin=0); bpy.ops.object.mode_set(mode='OBJECT')
uv=np.array([l.uv[:] for l in me.uv_layers[0].data]); ls=np.array([p.loop_start for p in me.polygons]); lt=np.array([p.loop_total for p in me.polygons]); lv=np.array([l.vertex_index for l in me.loops])
UV=np.zeros((n,4,2)); 
for k in range(4): UV[:,k]=uv[ls+np.minimum(k,lt-1)]
# orient every panel upright (grain line = body vertical or limb axis), true scale in metres, then pack in rows
same=lab[pa]==lab[pb]; nc,cc=connected_components(sp.coo_matrix((np.ones(same.sum()),(pa[same],pb[same])),(n,n)),directed=False)
isl=[]
for c in range(nc):
    f=np.where(cc==c)[0]; u=UV[f].copy(); P=V[F[f]]
    g=P@np.array([0,0,1.]) if not (G=='jacket' and lab[f[0]] in (2,3,4,5)) else -np.linalg.norm(P*[np.sign(x[f[0]]),1,1]-S,axis=-1)
    X=u.reshape(-1,2); X=np.c_[X,np.ones(len(X))]; co=np.linalg.lstsq(X,g.reshape(-1),rcond=None)[0][:2]; t=np.arctan2(co[0],co[1]); Rm=np.array([[np.cos(t),-np.sin(t)],[np.sin(t),np.cos(t)]]); u=u@Rm.T
    l3=np.linalg.norm(P-np.roll(P,1,axis=1),axis=-1).sum(); l2=np.linalg.norm(u-np.roll(u,1,axis=1),axis=-1).sum(); u*=l3/l2
    a_=u[:,[1,2,3]]-u[:,:1]; ar=np.sum(a_[:,0,0]*a_[:,1,1]-a_[:,0,1]*a_[:,1,0]); u=u*[1,1] if ar>0 else u*[-1,1]
    u-=u.reshape(-1,2).min(0); isl.append([c,f,u,u.reshape(-1,2).max(0)])
best=None; gap=.012
for Wd in np.linspace(.8,3.2,49):
    h=x0=y0=0; pos={}
    for c,f,u,sz in sorted(isl,key=lambda i:-i[3][1]):
        if x0+sz[0]>Wd and x0>0: y0+=h+gap; x0=h=0
        pos[c]=(x0,y0); x0+=sz[0]+gap; h=max(h,sz[1])
    sd=max(Wd,y0+h); 
    if best is None or sd<best[0]: best=(sd,pos)
sd,pos=best; sd+=2*gap
for c,f,u,sz in isl: UV[f]=(u+np.array(pos[c])+gap)/sd
np.savez(WORK+f'/uv_{G}.npz',UV=UV,lab=lab,scale=sd,chart=cc); print('sheet side %.2f m'%sd,len(isl),'charts')
