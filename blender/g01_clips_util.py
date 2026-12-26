"""Tangent frames shared by the game scripts."""
import numpy as np
norm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def tangents(V,N,UV,F):
    e1,e2=V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]; a,b=UV[F[:,1]]-UV[F[:,0]],UV[F[:,2]]-UV[F[:,0]]; r=a[:,0]*b[:,1]-b[:,0]*a[:,1]; r=np.where(abs(r)<1e-12,1e-12,r)[:,None]; tu=(e1*b[:,1:2]-e2*a[:,1:2])/r; tv=(e2*a[:,0:1]-e1*b[:,0:1])/r; ar=np.linalg.norm(np.cross(e1,e2),axis=1,keepdims=True); t=np.zeros_like(V); s=np.zeros_like(V)
    for j in range(3): np.add.at(t,F[:,j],norm(tu)*ar); np.add.at(s,F[:,j],norm(tv)*ar)
    t=t-N*(t*N).sum(1,keepdims=True); bad=np.linalg.norm(t,axis=1)<1e-9; t[bad]=np.cross(N[bad],[.3,.8,.52]); t=norm(t); return t,np.where((np.cross(N,t)*s).sum(1)<0,-1.,1.)

def potong(V,T,most=5200,least=3.0):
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
