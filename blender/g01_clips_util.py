"""Tangent frames shared by the game scripts."""
import numpy as np
norm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def tangents(V,N,UV,F):
    e1,e2=V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]; a,b=UV[F[:,1]]-UV[F[:,0]],UV[F[:,2]]-UV[F[:,0]]; r=a[:,0]*b[:,1]-b[:,0]*a[:,1]; r=np.where(abs(r)<1e-12,1e-12,r)[:,None]; tu=(e1*b[:,1:2]-e2*a[:,1:2])/r; tv=(e2*a[:,0:1]-e1*b[:,0:1])/r; ar=np.linalg.norm(np.cross(e1,e2),axis=1,keepdims=True); t=np.zeros_like(V); s=np.zeros_like(V)
    for j in range(3): np.add.at(t,F[:,j],norm(tu)*ar); np.add.at(s,F[:,j],norm(tv)*ar)
    t=t-N*(t*N).sum(1,keepdims=True); bad=np.linalg.norm(t,axis=1)<1e-9; t[bad]=np.cross(N[bad],[.3,.8,.52]); t=norm(t); return t,np.where((np.cross(N,t)*s).sum(1)<0,-1.,1.)

def potong(V,T,most=9000,least=3.0):
    """cuts a mesh into neighbouring lumps of at most so many triangles, so that what is behind the camera need not be drawn. -> [indices of triangles]"""
    if len(T)<=most*1.35: return [np.arange(len(T))]
    c=V[T].mean(1); out=[]
    def cut(i):
        d=c[i].max(0)-c[i].min(0); a=int(np.argmax(d))
        if len(i)<=most*1.35 or d[a]<least: out.append(i); return
        n=max(2,round(len(i)/most)); k=n//2/n; at=np.quantile(c[i,a],k); l=c[i,a]<=at
        if l.all() or not l.any(): out.append(i); return
        cut(i[l]); cut(i[~l])
    cut(np.arange(len(T))); return out
# ---- what the graphics chip has to do for a mesh, without changing the picture
TURN=.09      # how far a surface may turn (as a vector) before that counts as the whole error: corrugated iron has to keep its waves
STEPS=(.004,.012,.035,.10)      # metres a simplified mesh may be off; the engine takes one only where that is less than a pixel
def rapi(V,T,keep):
    """the same triangles, equal corners shared, in the order the chip works through fastest. keep: every other array of the mesh -> (old corners in their new order, triangles)"""
    import meshoptimizer as mo
    row=np.concatenate([np.round(np.asarray(a,np.float64).reshape(len(V),-1),5) for a in (V,*keep)],1); _,first,inv=np.unique(row,axis=0,return_index=True,return_inverse=True); i=np.ascontiguousarray(inv.ravel()[T].ravel(),np.uint32); n=len(first); a=np.zeros_like(i); mo.optimize_vertex_cache(a,i,len(i),n)
    P=np.ascontiguousarray(V[first],np.float32); b=np.zeros_like(a); mo.optimize_overdraw(b,a,P,len(a),n,12,1.05); m=np.zeros(n,np.uint32); k=mo.optimize_vertex_fetch_remap(m,b,len(b),n); used=m!=np.uint32(0xffffffff); o=np.zeros(k,np.int64); o[m[used]]=first[used]; return o,m[b].astype(np.int32).reshape(-1,3)
def jauh(V,T,N,looks,steps=STEPS):
    """lighter index lists for a distance -> [(error in metres, triangles)]. looks: [(array, how much of a difference counts as much as the whole error)]: baked light, colour, texture place"""
    import meshoptimizer as mo
    import ctypes as c; f=mo.simplifier.lib.meshopt_simplifyWithAttributes; z,p=c.c_size_t,c.POINTER; f.argtypes=[p(c.c_uint),p(c.c_uint),z,p(c.c_float),z,z,p(c.c_float),z,p(c.c_float),z,p(c.c_ubyte),z,c.c_float,c.c_uint,p(c.c_float)]; f.restype=z      # the package leaves these out
    out=[]; last=len(T); P=np.ascontiguousarray(V,np.float32); src=np.ascontiguousarray(T.ravel(),np.uint32)
    if last<150: return out
    for e in steps:
        A=np.concatenate([np.asarray(N)/TURN]+[np.asarray(a).reshape(len(V),-1)/d for a,d in looks],1).astype(np.float32); size=float((P.max(0)-P.min(0)).max()); W=np.full(A.shape[1],e/size,np.float32); d=np.zeros_like(src); n=mo.simplify_with_attributes(d,src,P,np.ascontiguousarray(A),W,target_index_count=12,target_error=e,options=mo.SIMPLIFY_ERROR_ABSOLUTE)
        if n<12 or n//3>last*.82: continue
        a=d[:n].copy(); b=np.zeros_like(a); mo.optimize_vertex_cache(b,a,n,len(P)); out.append((e,b.astype(np.int32).reshape(-1,3))); last=n//3
    return out
def looks(shader,s,u):      # what besides the shape has to stay as it is
    L=[(s['TINT'][u],.04),(s['UV'][u],.25 if shader in('leaf','flat','chr_flat') else .03)]
    if 'COL' in s: L.append((s['COL'][u],.02))
    if shader not in('floor','wall_map','solid_map') and not shader.startswith('chr_'): L.append((s['UV2'][u],.15))
    return L
def datar(V,T,N,L,e=.0008):      # flat things cut finer than anybody can see: under a millimetre off, also from close by
    r=jauh(V,T,N,[(a,d/4) for a,d in L],(e,)); return r[0][1] if r else T
