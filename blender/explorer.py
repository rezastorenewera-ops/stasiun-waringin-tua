"""The explorer as the game and the raw files use it: work/char.npz with the plain head replaced by the finished one from f01_face.py (face, eyes, brows and lashes, hair)."""
import numpy as np, os
W=os.path.dirname(os.path.abspath(__file__))+'/../work/'
class Explorer(dict):
    files=property(lambda s:list(s.keys()))
def load():
    C=np.load(W+'char.npz',allow_pickle=True); F=np.load(W+'face.npz'); O=Explorer({k:C[k] for k in C.files if not k.startswith('head/')}); O['parts']=np.array([(n,m) for n,m in F['parts']]+[(n,m) for n,m in C['parts'] if n!='head'])
    O["names"]=C["names"]
    for k in F.files:
        if '/' in k: O[k]=F[k]
    return O
_plain=load
def _ss(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def _normals(V,T,g,n):
    f=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); N=np.zeros((n,3)); [np.add.at(N,g[T[:,i]],f) for i in range(3)]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; return N[g]
def fit_hood(O):
    """the hood was cut with room for a helmet: 6 to 8 cm of air all round.  Lets it lie on the head - crown, back and sides - and hang from there to the collar"""
    import bpy; from mathutils.bvhtree import BVHTree
    V=O['jacket/V'].astype(float); T=O['jacket/T']; V0=V.copy(); _,g=np.unique(np.round(V*2e4).astype(np.int64),axis=0,return_inverse=True); g=g.ravel(); n=g.max()+1; P=np.zeros((n,3)); P[g]=V; N0=_normals(V,T,g,n); e=np.unique(np.sort(g[np.r_[T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]],1),axis=0); hd=BVHTree.FromPolygons(O['face/V'].tolist(),O['face/T'].tolist())
    k=np.where(P[:,2]>1.50)[0]; at=np.full(n,-1); at[k]=np.arange(len(k)); ek=at[e]; ek=ek[(ek>=0).all(1)]; deg=np.bincount(ek.ravel(),minlength=len(k))[:,None].clip(1); Q=P[k]; x,y,z=Q.T
    def blur(D,m):
        for _ in range(m): S=np.zeros_like(D); np.add.at(S,ek[:,0],D[ek[:,1]]); np.add.at(S,ek[:,1],D[ek[:,0]]); D=.35*D+.65*S/deg
        return D
    # cloth bridges hollows: it lies on the hull of the head, and hangs from there straight to the collar
    from scipy.spatial import ConvexHull
    F=O['face/V'].astype(float); F=F[(F[:,2]>1.585)&(F[:,1]<.135)]; ring=Q[(z>1.500)&(z<1.525)&(y<.045)]; c0=np.array([0,.02,0]); r_=(ring-c0)[:,:2]; ring=ring.copy(); ring[:,:2]-=r_/np.linalg.norm(r_,axis=1,keepdims=True)*.016; A=np.r_[F,ring]; hl=ConvexHull(A); hd=BVHTree.FromPolygons(A.tolist(),hl.simplices.tolist())
    fro=_ss(y,.045,.085)*_ss(1.655-z,0,.05); w=_ss(z,1.502,1.56)*(1-fro); th=np.arctan2(x,-y); crown=_ss(z,1.76,1.82); goal=.0115+.0060*_ss(abs(x),.05,.09)*(1-crown)+.004*_ss(y,.05,.10); D=np.zeros_like(Q)
    def near(A):
        L=[hd.find_nearest(p) for p in A.tolist()]; q=np.array([h[0] for h in L]); d=A-q; r=np.linalg.norm(d,axis=1); fn=np.array([h[1] for h in L]); mid=np.array([0,.03,1.66]); sg=np.sign((fn*(q-mid)).sum(1)); fn*=sg[:,None]; ins=(d*fn).sum(1)<0; u=np.where(ins[:,None]|(r[:,None]<1e-5),fn,d/(r[:,None]+1e-9)); return u,np.where(ins,-r,r),ins
    for it in range(16): u,r,_=near(Q+D); D+=blur(-u*((r-goal)*w*.45)[:,None],10 if it<13 else 4)      # little by little, so that neighbours keep their order
    lo=_ss(1.70-z,0,.09)*_ss(z,1.50,1.56); fold=np.cos(th*7+.5+1.3*np.sin(th*2.2)+(z-1.6)*9)*.55+np.cos(th*12.+2.+(z-1.6)*-14)*.3; D+=np.c_[np.sin(th),-np.cos(th),np.zeros(len(th))]*(.0042*lo*_ss(-y,-.07,.02)*(fold+.35))[:,None]      # the spare cloth gathers below the back of the head
    D+=np.c_[np.zeros((len(th),2)),np.ones(len(th))]*(.0022*np.sin((y-.02)*70+x*9)*_ss(z,1.72,1.80)*_ss(.10-y,0,.05))[:,None]
    skin=BVHTree.FromPolygons(O['face/V'].tolist(),O['face/T'].tolist())
    P2=P.copy(); P2[k]=Q+D; V=P2[g]; N1=_normals(V,T,g,n); a=np.cross(N0,N1); c=(N0*N1).sum(1,keepdims=True); N=O['jacket/N'].astype(float); m=V0[:,2]>1.50; N[m]=(N*c+np.cross(a,N)+a*(a*N).sum(1,keepdims=True)/(1+c).clip(.05))[m]; N/=np.linalg.norm(N,axis=1,keepdims=True)
    O['jacket/V']=V.astype(np.float32); O['jacket/N']=N.astype(np.float32); h=_ss(V0[:,2],1.60,1.68)[:,None]; b=int(np.where(np.array([str(q) for q in O['names']])=='head')[0][0]) if 'names' in O else None
    # hair that would stick through the cloth is pressed flat under it
    hood=BVHTree.FromPolygons(V.tolist(),T.tolist()); H=O['hair/V'].astype(float); s=0
    for i in np.where(H[:,2]>1.60)[0]:
        q,nn,_,r=hood.find_nearest(H[i].tolist())
        if q is None or r>.03: continue
        o=(H[i]-np.array(q))@np.array(nn); 
        if -.0035<o and np.linalg.norm(H[i]-np.array(q)-o*np.array(nn))<.004: H[i]-=np.array(nn)*(o+.0035); s+=1
    O['hair/V']=H.astype(np.float32); O['hood_gap']=(np.array([skin.find_nearest(p)[3] for p in P2[k].tolist()]),w,s,Q); return O
def load(): return fit_hood(_plain())
