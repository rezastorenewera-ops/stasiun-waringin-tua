"""Stage 15: write every mesh, the skeleton, the performance and the camera as raw buffers for godot/tools/build_scene.gd.  Blender (x,y,z) -> Godot (x,z,-y)."""
import numpy as np, json, os; B=os.path.dirname(os.path.abspath(__file__))+'/..'; W=B+'/work'; O=W+'/gd'; blob=open(O+'/geo.bin','wb'); J={'meshes':[]}; pos=0
g3=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1).astype(np.float32)
def put(a):
    global pos; a=np.ascontiguousarray(a); b=a.tobytes(); blob.write(b); r=[pos,len(b)]; pos+=len(b); return r
def mesh(group,name,surfs):
    e={'group':group,'name':name,'surfaces':[]}
    for s in surfs:
        T=s['T'][:,::-1].astype(np.int32); V=g3(s['V']); n=len(V); d=dict(material=s['mat'],verts=n,v=put(V),n=put(g3(s['N'])),i=put(T.ravel()),uv=put(np.stack([s['UV'][:,0],1-s['UV'][:,1]],1).astype(np.float32)))
        if 'UV2' in s: d['uv2']=put(s['UV2'].astype(np.float32))
        if 'REST' in s: d['c0']=put(np.c_[g3(s['REST']),np.zeros(n)].astype(np.float32))
        if 'BI' in s: d['b']=put(s['BI'].astype(np.int32)); d['w']=put(s['BW'].astype(np.float32))
        e['surfaces'].append(d)
    J['meshes'].append(e)
S=np.load(W+'/station.npz'); obj={}
for n,c,m in S['parts']: obj.setdefault((c,n.split('|')[0]),[]).append(dict(V=S[n+'/V'],N=S[n+'/N'],UV=S[n+'/UV'],T=S[n+'/T'],mat=m))
for (c,n),s in obj.items(): mesh(c,n,s)
C=np.load(W+'/char.npz'); sim={}; T=C['T']; keep=np.where(T>-7.0001)[0]
for n,m in C['parts']:
    s=dict(V=C[n+'/V'],N=C[n+'/N'],UV=C[n+'/UV'],T=C[n+'/T'],mat='chr_'+m,BI=C[n+'/BI'],BW=C[n+'/BW'],REST=C[n+'/REST'] if n+'/REST' in C.files else C[n+'/V'])
    if n+'/OFF' in C.files:
        s['UV2']=np.c_[C[n+'/SIM'],0*C[n+'/SIM']]; ks=keep[::2]; off=C[n+'/OFF'][ks]; nv=off.shape[1]; wd=2048; rows=int(np.ceil(nv/wd)); pad=rows*wd-nv; a=np.zeros((len(ks),rows*wd,4),np.float16); a[:,:nv,:3]=g3(off.astype(np.float32)); 
        o=C[n+'/OCT'][ks].astype(np.float32); z=1-np.abs(o).sum(-1); nn=np.dstack([o,z]); neg=z<0; xy=(1-np.abs(o[...,::-1]))*np.where(o>=0,1,-1); nn[...,:2]=np.where(neg[...,None],xy,o); nn/=np.linalg.norm(nn,axis=-1,keepdims=True); nn=g3(nn); l=np.abs(nn).sum(-1,keepdims=True); q=nn/l; oo=np.where(q[...,2:]<0,(1-np.abs(q[...,1::-1]))*np.where(q[...,:2]>=0,1,-1),q[...,:2]); b=np.zeros((len(ks),rows*wd,2),np.float16); b[:,:nv]=oo
        nmax=16384//rows; assert len(ks)<=nmax; sim[n]=dict(frames=len(ks),fps=30,t0=float(T[ks[0]]),rows=rows,width=wd,verts=nv,off=put(a),oct=put(b))
    mesh('character',n,[s])
J['sim']=sim; F=np.load(W+'/figure.npz')
for n,m in F['parts']: mesh('figure_head' if n.startswith('head_') else 'figure',n,[dict(V=F[n+'/V'],N=F[n+'/N'],UV=np.zeros((len(F[n+'/V']),2)),T=F[n+'/T'],mat='chr_'+m,REST=F[n+'/V'])])
J['figure_pivot']=g3(F['HEADPIVOT']).tolist()
# skeleton: rest = translation only, poses = world deltas made parent-relative
M=np.array([[1,0,0],[0,0,1],[0,-1,0]],float); D=np.einsum('ij,tbjk,lk->tbil',M,C['D'][keep].astype(float),M); Q=C['Q'][keep].astype(float)@M.T; Hb=C['bindH'].astype(float)@M.T; H=C['H'].astype(float)@M.T; P=C['P']; nb=len(P); L=np.zeros_like(D); q=np.zeros_like(Q)
for b in range(nb):
    p=P[b]
    if p<0: L[:,b]=D[:,b]; q[:,b]=Q[:,b]
    else: L[:,b]=np.einsum('tji,tjk->tik',D[:,p],D[:,b]); q[:,b]=np.einsum('tji,tj->ti',D[:,p],Q[:,b]-Q[:,p])
from scipy.spatial.transform import Rotation as Ro
qu=Ro.from_matrix(L.reshape(-1,3,3)).as_quat().reshape(len(keep),nb,4)
for t in range(1,len(keep)): f=(qu[t]*qu[t-1]).sum(-1)<0; qu[t][f]*=-1
J['skeleton']=dict(names=[str(x) for x in C['names']],parents=P.tolist(),rest=(H-np.where((P>=0)[:,None],H[np.maximum(P,0)],0)).tolist(),bind=Hb.tolist(),frames=len(keep),t0=float(T[keep[0]]),rot=put(qu.astype(np.float32)),pos=put(q.astype(np.float32)))
K=np.load(W+'/camera.npz'); cy,sy=np.cos(K['yaw']),np.sin(K['yaw']); R=Ro.from_euler('YXZ',np.stack([K['yaw'],K['pitch'],K['roll']],1)); J['camera']=dict(pos=put(g3(K['pos'])[keep]),rot=put(R.as_quat()[keep].astype(np.float32)),fov=put(K['fov'][keep].astype(np.float32)),focus=put(K['focus'][keep].astype(np.float32)))
N=np.load(W+'/rain.npz'); J['splash']=put(g3(N['splash'])); J['drip']=put(g3(N['drip'])); J['beamhit']=put(g3(N['beamhit'])[keep]); J['beamdist']=put(N['beamdist'][keep].astype(np.float32)); J['counts']=dict(splash=len(N['splash']),drip=len(N['drip'])); J['pel']=put(g3(C['pel'])[keep])
J['materials']=json.load(open(B+'/shared/materials.json')); json.dump(J,open(O+'/build.json','w')); blob.close(); print('meshes',len(J['meshes']),'blob MB',pos>>20,{k:(v['frames'],v['rows']) for k,v in sim.items()})
