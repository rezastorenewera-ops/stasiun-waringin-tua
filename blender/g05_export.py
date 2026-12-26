"""Game stage 5: station, game additions, people, clips and folds as raw buffers for game/tools/build.gd. Same axes and layout as the film's s15.  -> work/game/build.json, work/game/geo.bin"""
import numpy as np, json, os, signal; signal.signal(signal.SIGPIPE,signal.SIG_IGN); B=os.path.dirname(os.path.abspath(__file__))+'/..'; W=B+'/work'; O=W+'/game'; blob=open(O+'/geo.bin','wb'); J={'meshes':[]}; pos=0
g3=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1).astype(np.float32)
def put(a):
    global pos; a=np.ascontiguousarray(a); b=a.tobytes(); blob.write(b); r=[pos,len(b)]; pos+=len(b); return r
# lighter index lists over the same vertices. Each is labelled with how far it strays from the full mesh, in metres; the engine takes one only while that is less than a pixel
import ctypes as ct, meshoptimizer as mo, meshoptimizer.simplifier as ms; from concurrent.futures import ThreadPoolExecutor
_u,_f,_z=ct.POINTER(ct.c_uint),ct.POINTER(ct.c_float),ct.c_size_t; ms.lib.meshopt_simplifyWithAttributes.argtypes=[_u,_u,_z,_f,_z,_z,_f,_z,_f,_z,ct.POINTER(ct.c_ubyte),_z,ct.c_float,ct.c_uint,_f]
ERR=[.0006,.0012,.0024,.005,.010,.020,.045,.10]
from scipy.spatial import cKDTree
def drift(V,T0,Ns,UV,t):      # how far shading and texture wander: 95 % of the full mesh's vertices stay within (degrees, metres)
    rng=np.random.default_rng(1); a,b,c=V[t[:,0]],V[t[:,1]],V[t[:,2]]; ar=np.linalg.norm(np.cross(b-a,c-a),axis=1); m=int(min(160000,max(8000,len(V)*8))); k=rng.choice(len(t),m,p=ar/ar.sum()) if ar.sum()>0 else np.zeros(m,int); u,v=rng.random((2,m)); f=u+v>1; u[f],v[f]=1-u[f],1-v[f]; w=np.stack([1-u-v,u,v],1)[...,None]; q=t[k]
    use=np.unique(T0); use=use[::max(1,len(use)//6000)]; P=(V[q]*w).sum(1); d,ix=cKDTree(P).query(V[use],k=6); ang=0
    for N in Ns:
        n=(N[q]*w).sum(1); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; o=N[use]/(np.linalg.norm(N[use],axis=1,keepdims=True)+1e-9); ang=max(ang,np.quantile(np.degrees(np.arccos(np.clip((n[ix]*o[:,None]).sum(-1).max(1),-1,1))),.95))
    e=np.r_[T0[:,:2],T0[:,1:]]; dp=np.linalg.norm(V[e[:,0]]-V[e[:,1]],axis=1); du=np.linalg.norm(UV[e[:,0]]-UV[e[:,1]],axis=1); den=np.median(du[dp>1e-6]/dp[dp>1e-6]) if (dp>1e-6).any() else 0; uv=np.quantile(np.abs(np.linalg.norm((UV[q]*w).sum(1)[ix]-UV[use][:,None],axis=-1)).min(1),.95)/den-np.quantile(d[:,0],.95) if den>1e-6 else 0
    return ang,uv
def lods(V,N,UV,idx,kn,ku,loose=False,folds=None):
    """folds: list of (offset, normal) per vertex in several moments, so that cloth keeps the creases the simulation put there"""
    if len(idx)<600: return []
    V=np.ascontiguousarray(V,np.float32); Ns=[N] if folds is None else [f[1] for f in folds]; src=np.ascontiguousarray(idx,np.uint32); out=[]; last=len(src); T0=src.reshape(-1,3).astype(np.int64)
    if not loose: a0,u0=drift(V,T0,Ns,UV,T0)
    if loose:
        import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
        T=src.reshape(-1,3); c=cc(sp.coo_matrix((np.ones(len(T)*2),(np.r_[T[:,0],T[:,1]],np.r_[T[:,1],T[:,2]])),(len(V),)*2),directed=False)[1]; k=c.max()+1; lo=np.full((k,3),9e9); hi=-lo; np.minimum.at(lo,c,V); np.maximum.at(hi,c,V); z=np.sort(hi-lo,1)[:,1]
        for e in np.quantile(z,[.35,.6,.8,.93]):
            d=T[z[c[T[:,0]]]>e]
            if len(d)*3<last*.8: out.append((float(e),d.ravel().astype(np.int32))); last=len(d)*3
        return out
    for e in ERR:
        for k in (1,2,4,8,16,32):
            A=np.ascontiguousarray(np.c_[N,UV] if folds is None else np.c_[tuple(np.c_[f[0],f[1]] for f in folds)+(UV,)],np.float32); w=np.float32([kn*k]*3+[ku]*2 if folds is None else ([1.]*3+[kn*k]*3)*len(folds)+[ku]*2)
            d=np.zeros_like(src); n=mo.simplify_with_attributes(d,src,V,A,w,target_index_count=36,target_error=e,options=mo.SIMPLIFY_ERROR_ABSOLUTE)
            if n>=last*.80 or n<36: break
            ang,uv=drift(V,T0,Ns,UV,d[:n].reshape(-1,3).astype(np.int64))
            if ang<a0+(1.8 if e<.004 else 3.5 if e<.015 else 9) and (ku==0 or uv<max(u0,0)+max(2*e,.0015)):      # against the full mesh measured the same way
                out.append((e,d[:n].astype(np.int32).copy())); last=n; break
    return out
def base(s,kn=.05,ku=.3,e=.0003):      # plain walls were modelled as fine grids: drop what strays less than 0.3 mm
    if len(s['T'])<600: return s
    V=np.ascontiguousarray(s['V'],np.float32); A=np.ascontiguousarray(np.c_[s['N'],s['UV']],np.float32); i=np.ascontiguousarray(s['T'].ravel(),np.uint32); d=np.zeros_like(i); r=np.zeros(1,np.float32)
    n=mo.simplify_with_attributes(d,i,V,A,np.float32([kn]*3+[ku]*2),target_index_count=36,target_error=e,options=mo.SIMPLIFY_ERROR_ABSOLUTE); u,k=np.unique(d[:n],return_inverse=True); return dict(s,V=s['V'][u],N=s['N'][u],UV=s['UV'][u],T=k.reshape(-1,3).astype(np.int32))
def ruas(s,size=5.5):      # long things in lengths along the track, so that what is far or out of sight can be left out
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
    V,T=s['V'],s['T']; c=cc(sp.coo_matrix((np.ones(len(T)*2),(np.r_[T[:,0],T[:,1]],np.r_[T[:,1],T[:,2]])),(len(V),)*2),directed=False)[1]; y=V[T].mean(1)[:,1]
    if c.max()>200: q=np.bincount(c,V[:,1])/np.bincount(c); y=q[c[T[:,0]]]      # loose pieces stay whole
    k=np.floor((y+16)/size).astype(int); out=[]
    for j in np.unique(k): u,i=np.unique(T[k==j],return_inverse=True); out.append(dict(s,V=V[u],N=s['N'][u],UV=s['UV'][u],T=i.reshape(-1,3).astype(np.int32)))
    return out
LONG=('ballast_stones','ballast','weeds','canopy_sheets','sleepers_0','sleepers_1','wet_leaves')
def mesh(group,name,surfs):
    e={'group':group,'name':name,'surfaces':[]}
    for s in surfs:
        T=s['T'][:,::-1].astype(np.int32); V=g3(s['V']); n=len(V); d=dict(material=s['mat'],verts=n,v=put(V),n=put(g3(s['N'])),i=put(T.ravel()),uv=put(np.stack([s['UV'][:,0],1-s['UV'][:,1]],1).astype(np.float32)))
        people=group in('character','figure','figure_head'); L=[] if group in('foliage','dynamic') or name.split('~')[0] in('wet_leaves','weeds','brows','hair') else lods(V,g3(s['N']),s['UV'],T.ravel(),.012 if people else .05,(.012 if name in('jacket','pants','face','eyes') else 0) if people else .10,name.startswith('ballast_stones'),s.get('folds')); d['lods']=[[e,put(x),len(x)//3] for e,x in L]
        if 'UV2' in s: d['uv2']=put(s['UV2'].astype(np.float32))
        if 'TAN' in s: d['t']=put(np.c_[g3(s['TAN'][:,:3]),s['TAN'][:,3]].astype(np.float32))
        if 'REST' in s: d['c0']=put(np.c_[g3(s['REST']),np.zeros(n)].astype(np.float32))
        if 'BI' in s: d['b']=put(s['BI'].astype(np.int32)); d['w']=put(s['BW'].astype(np.float32))
        e['surfaces'].append(d)
    J['meshes'].append(e)
S=np.load(W+'/station.npz'); obj={}; R=np.load(O+'/rooms.npz')
for n,c,m in S['parts']: obj.setdefault((c,n.split('|')[0]),[]).append(dict(V=S[n+'/V'],N=S[n+'/N'],UV=S[n+'/UV'],T=S[n+'/T'],mat=m))
for q,n,z,m in R['parts']: obj[('static',n)]=[dict(V=R[q+'/V'],N=R[q+'/N'],UV=R[q+'/UV'],T=R[q+'/T'],mat=m)]
for (c,n),s in obj.items():
    if c in('static','interior') and n not in LONG[:1]: s=[base(x) for x in s]
    if n in LONG: [mesh(c,'%s~%d'%(n,j),[x]) for j,x in enumerate(ruas(s[0]))]
    else: mesh(c,n,s)
import sys; sys.path.insert(0,B+'/blender'); from explorer import load; C=load(); K=np.load(O+'/clips.npz')
for n,m in C['parts']:
    n=str(n); s=dict(V=C[n+'/V'],N=C[n+'/N'],UV=C[n+'/UV'],T=C[n+'/T'],mat='chr_'+str(m),BI=C[n+'/BI'],BW=C[n+'/BW'],REST=C[n+'/REST'] if n+'/REST' in C.files else C[n+'/V'])
    if n+'/ID' in K.files:
        t=K[n+'/TAN']; Nn=C[n+'/N']; Nn=Nn/np.linalg.norm(Nn,axis=1,keepdims=True); bt=np.cross(Nn,t[:,:3])*t[:,3:]; F_=np.stack([t[:,:3],bt,Nn],1); I=K[n+'/ID'].astype(int); s['folds']=[tuple(g3(np.einsum('nk,nkj->nj',K['vat'][r][I][:,q:q+3],F_)) for q in(0,3)) for r in(0,8,16,33,36)]
    if n+'/ID' in K.files: s['UV2']=np.c_[K[n+'/ID'],K[n+'/ARM']]; s['TAN']=K[n+'/TAN']      # number of the vertex in the fold tables, share of arm bones
    mesh('character',n,[s])
F=np.load(W+'/figure.npz')
for n,m in F['parts']: mesh('figure_head' if n.startswith('head_') else 'figure',n,[dict(V=F[n+'/V'],N=F[n+'/N'],UV=np.zeros((len(F[n+'/V']),2)),T=F[n+'/T'],mat='chr_'+m,REST=F[n+'/V'])])
# ---- shadows need outlines only: everything that throws one, joined per set of lamps and drawn without its materials (stray <= 1 mm)
def outline(V,T,e):
    _,first,inv=np.unique(np.round(V,5),axis=0,return_index=True,return_inverse=True); i=inv.ravel()[T]; i=i[(i[:,0]!=i[:,1])&(i[:,1]!=i[:,2])&(i[:,0]!=i[:,2])]; W=np.ascontiguousarray(V[first],np.float32); src=np.ascontiguousarray(i.ravel(),np.uint32); d=np.zeros_like(src)
    n=mo.simplify(d,src,W,target_index_count=12,target_error=e,options=mo.SIMPLIFY_ERROR_ABSOLUTE) if len(i)>60 else (d.__setitem__(slice(None),src),len(src))[1]; u,k=np.unique(d[:n],return_inverse=True); return first[u],k.reshape(-1,3).astype(np.int32)
def join(parts,e):
    o={}; q=0
    for p in parts:
        f,T=outline(p['V'],p['T'],e); n=len(f)
        for k in p:
            if k not in('T','mat'): o.setdefault(k,[]).append(p[k][f])
        o.setdefault('T',[]).append(T+q); q+=n
    return {k:np.concatenate(v) for k,v in o.items()}
FINE=('ballast_stones','ballast','sleepers_0','sleepers_1','bank','ground_far','wet_leaves','weeds','cables','yellow_line'); KIND={k:v['kind'] for k,v in json.load(open(B+'/shared/materials.json')).items()}; lamp=[]; beam={}
for (c,n),s in obj.items():
    w=n.split('~')[0]; fine=w in FINE+('wall_front_side','wall_front','wall_right','platform_face') or w.startswith(('coping','floor')) or KIND.get(s[0]['mat'])=='leaf'
    if c=='static' and not fine: lamp+=s
    if c=='interior' or c=='static' and w.startswith(('door','rubble','wall_front')):
        for x in s: beam.setdefault(int(np.floor(np.median(x['V'][:,1])/5)),[]).append(x)
def caster(n,s,cloth): s=dict(s,mat='shadow_cloth' if cloth else 'shadow_skin' if 'BI' in s else 'shadow'); s['UV']=np.zeros((len(s['V']),2)); mesh('shadow',n,[s]); print('  bayangan %-16s %6d segitiga'%(n,len(s['T'])))
caster('lampu',join([{k:x[k] for k in('V','N','T')} for x in lamp],.003),0)
for k,v in beam.items(): caster('senter_%d'%k,join([{q:x[q] for q in('V','N','T')} for x in v],.001),0)
P={str(n):{k:C[str(n)+'/'+k] for k in('V','N','T','BI','BW')} for n,_ in C['parts'] if str(n) not in('torch_lens','torch_led','eyes','brows','hair')}
for n in P:
    if n+'/ID' in K.files: P[n]['UV2']=np.c_[K[n+'/ID'],K[n+'/ARM']]; P[n]['TAN']=K[n+'/TAN']
caster('orang_kain',join([v for v in P.values() if 'TAN' in v],.0012),1); caster('orang_badan',join([v for v in P.values() if 'TAN' not in v],.0012),0)
for h in (0,1): caster(['dia_badan','dia_kepala'][h],join([{k:F[n+'/'+k] for k in('V','N','T')} for n,_ in F['parts'] if n.startswith('head_')==bool(h)],.0012),0)
J['figure_pivot']=g3(F['HEADPIVOT']).tolist(); M=np.array([[1,0,0],[0,0,1],[0,-1,0]],float); H=K['H']@M.T; P=K['parents']
J['skeleton']=dict(names=[str(x) for x in K['names']],parents=P.tolist(),rest=(H-np.where((P>=0)[:,None],H[np.maximum(P,0)],0)).tolist(),bind=(K['bindH']@M.T).tolist())
J['clips']={c.rstrip('_'):dict(frames=len(K[c+'/rot']),length=float(K[c+'/len'][0]),loop=bool(K[c+'/len'][1]),vat=K[c+'/vat'].tolist(),rot=put(K[c+'/rot']),pos=put(K[c+'/pos'])) for c in [k[:-4] for k in K.files if k.endswith('/rot')]}; J['walk_speed']=float(K['walk_speed']); J['steps']=[[.001,1],[.497,0]]      # share of the stride at which each boot lands: right, left
A=K['vat']; f,n,_=A.shape; wd=2048; rows=int(np.ceil(n/wd)); a=np.zeros((f,rows*wd,4),np.float16); a[:,:n,:3]=A[...,:3]; b=np.zeros((f,rows*wd,4),np.float16); b[:,:n,:3]=A[...,3:]; J['vat']=dict(frames=f,rows=rows,width=wd,off=put(a),nrm=put(b))
N=np.load(W+'/rain.npz'); J['splash']=put(g3(N['splash'])); J['drip']=put(g3(N['drip'])); J['collision']=json.load(open(O+'/collision.json')); J['materials']=json.load(open(B+'/shared/materials.json')); json.dump(J,open(O+'/build.json','w')); blob.close(); print('meshes',len(J['meshes']),'blob MB',pos>>20,'folds',f,'x',rows,'rows; clips',{k:(v['frames'],round(v['length'],3),v['vat']) for k,v in J['clips'].items()})
