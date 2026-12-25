"""Skeleton + kinematics shared by every stage.
Rotations are stored as *deltas from rest* (D): a vertex v bound to bone b goes to  D_b (v - head_rest_b) + head_pose_b."""
import numpy as np, os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.path.join(HERE,'..','work')
SOLE=0.030                                    # boot sole thickness: bare foot is lifted by this in rest
def norm(v): return v/np.linalg.norm(v,axis=-1,keepdims=True)
def rot(axis,deg):
    a=norm(np.asarray(axis,float)); t=np.radians(deg); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]])
    return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def Rx(d): return rot([1,0,0],d)
def Ry(d): return rot([0,1,0],d)
def Rz(d): return rot([0,0,1],d)
def log(R):
    c=np.clip((np.trace(R)-1)/2,-1,1); t=np.arccos(c)
    if t<1e-8: return np.zeros(3)
    if t>np.pi-1e-4:
        w,v=np.linalg.eigh((R+R.T)/2); return v[:,-1]*t
    return t/(2*np.sin(t))*np.array([R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1]])
def exp(w):
    t=np.linalg.norm(w)
    return np.eye(3) if t<1e-9 else rot(w/t,np.degrees(t))
def slerp(A,B,t): return A@exp(log(A.T@B)*t)
def frame(z,x):
    """orthonormal frame, first axis exactly along z, second as near x as possible"""
    z=norm(z); x=norm(x-z*np.dot(x,z)); return np.stack([z,x,np.cross(z,x)],1)
class Rig:
    def __init__(s,path=None):
        d=np.load(path or WORK+'/body.npz'); s.V=d['V']+[0,0,SOLE]; s.F=d['F']; s.UV=d['UV']; s.FT=d['FT']
        N=[str(n) for n in d['names']]; H=d['head']+[0,0,SOLE]; T=d['tail']+[0,0,SOLE]; P=d['parent']; W=d['W']
        face=lambda n: any(n.startswith(k) for k in ('eye','jaw','levator','oculi','orbic','oris','risor','special','tempor','tongue'))
        def target(n):
            if face(n): return 'head'
            if n.startswith('breast'): return 'spine02'
            if n.startswith('toe'): return 'toe'+n[-2:]
            return n
        keep=[n for n in N if target(n)==n]; toes={}
        for k in 'LR':
            m=np.mean([H[N.index(f'toe{i}-1.{k}')] for i in range(1,6)],0); e=np.mean([T[N.index(f'toe{i}-{2 if i==1 else 3}.{k}')] for i in range(1,6)],0); toes['toe.'+k]=(m,e)
        s.names=keep+list(toes); s.ix={n:i for i,n in enumerate(s.names)}
        s.H=np.array([H[N.index(n)] for n in keep]+[toes[k][0] for k in toes]); s.T=np.array([T[N.index(n)] for n in keep]+[toes[k][1] for k in toes])
        par=[]
        for n in s.names:
            if n in toes: par.append(s.ix['foot'+n[-2:]]); continue
            p=P[N.index(n)]; par.append(s.ix[target(N[p])] if p>=0 else -1)
        s.P=np.array(par); s.W=np.zeros((len(s.V),len(s.names)),np.float32)
        for j,n in enumerate(N): s.W[:,s.ix[target(n)]]+=W[:,j]
        s.order=[]; done=set()
        while len(s.order)<len(s.names):
            for i in range(len(s.names)):
                if i not in done and (s.P[i]<0 or s.P[i] in done): s.order.append(i); done.add(i)
        s.hipmid=(s.h('upperleg01.L')+s.h('upperleg01.R'))/2
    def h(s,n): return s.H[s.ix[n]]
    def t(s,n): return s.T[s.ix[n]]
    def heads(s,D,rootpos):
        """D: (nb,3,3) deltas; rootpos: posed position of the mid-hip point"""
        Q=np.zeros_like(s.H)
        for i in s.order:
            p=s.P[i]
            Q[i]=rootpos+D[i]@(s.H[i]-s.hipmid) if p<0 else Q[p]+D[p]@(s.H[i]-s.H[p])
        return Q
    def skin(s,D,Q,V=None,W=None):
        V=s.V if V is None else V; W=s.W if W is None else W
        out=np.zeros_like(V)
        for i in range(len(s.names)):
            w=W[:,i]; m=w>0
            if m.any(): out[m]+=w[m,None]*((V[m]-s.H[i])@D[i].T+Q[i])
        return out
if __name__=='__main__':
    r=Rig(); print(len(r.names),r.names)
    for n in r.names: print(n,r.h(n).round(3),r.t(n).round(3),r.names[r.P[r.ix[n]]] if r.P[r.ix[n]]>=0 else None)
