"""Game stage 2: what the game adds to the film's station, and what the player bumps into.
-> work/game/rooms.npz (parts), work/game/collision.json (boxes + convex hulls, Blender axes)"""
import numpy as np, json, os; from scipy.spatial import ConvexHull
B=os.path.dirname(os.path.abspath(__file__))+'/..'; O=B+'/work/game/'; os.makedirs(O,exist_ok=True); S=np.load(B+'/work/station.npz'); parts=[]; out={}
def uvscale(n):
    V,UV,T=S[n+'/V'],S[n+'/UV'],S[n+'/T']; e=V[T[:,1]]-V[T[:,0]]; u=UV[T[:,1]]-UV[T[:,0]]; k=np.linalg.norm(e,axis=1)>.05; return float(np.median(np.linalg.norm(u[k],axis=1)/np.linalg.norm(e[k],axis=1)))
USC={m:uvscale(n) for n,c,m in S['parts'] if m in('wall_ext','concrete','rust','steel_green','wall_int','wood_dark','floor_tile')}
class Part:
    def __init__(s,name,zone,mat): s.a=(name,zone,mat); s.V=[];s.N=[];s.UV=[];s.T=[];s.n=0; s.k=USC.get(mat,.5)
    def quad(s,c,n):
        c=np.array(c,float); n=np.array(n,float); w=int(np.argmax(abs(n))); u,v=((1,2),(0,2),(0,1))[w]; t=np.array([[0,1,2],[0,2,3]]); t=t if np.cross(c[1]-c[0],c[2]-c[0])@n>0 else t[:,::-1]; s.V.append(c); s.N.append(np.tile(n,(4,1))); s.UV.append(c[:,[u,v]]*s.k); s.T.append(t+s.n); s.n+=4
    def box(s,lo,hi,cut=0,skip=()):
        """cut: largest face edge, so per-vertex light has something to work with"""
        lo,hi=np.array(lo,float),np.array(hi,float)
        for w in range(3):
            u,v=((1,2),(0,2),(0,1))[w]
            for sd in (0,1):
                if (w,sd) in skip: continue
                nu=max(1,int(np.ceil((hi[u]-lo[u])/cut))) if cut else 1; nv=max(1,int(np.ceil((hi[v]-lo[v])/cut))) if cut else 1; gu,gv=np.linspace(lo[u],hi[u],nu+1),np.linspace(lo[v],hi[v],nv+1)
                for i in range(nu):
                    for j in range(nv):
                        c=np.zeros((4,3)); c[:,w]=(lo,hi)[sd][w]; c[:,u]=[gu[i],gu[i+1],gu[i+1],gu[i]]; c[:,v]=[gv[j],gv[j],gv[j+1],gv[j+1]]; n=np.zeros(3); n[w]=2*sd-1; s.quad(c,n)
    def rod(s,a,b,r,k=6):
        a,b=np.array(a,float),np.array(b,float); d=(b-a)/np.linalg.norm(b-a); x=np.cross(d,[.31,.2,.9]); x/=np.linalg.norm(x); y=np.cross(d,x); g=np.arange(k)*2*np.pi/k; n=np.cos(g)[:,None]*x+np.sin(g)[:,None]*y; m=max(1,int(np.linalg.norm(b-a)/.6)); V=np.concatenate([a+(b-a)*i/m+n*r for i in range(m+1)]); T=[]
        for i in range(m):
            for j in range(k): p,q=i*k+j,i*k+(j+1)%k; T+=[[p,q,p+k],[q,q+k,p+k]]
        T=np.array(T); c=np.cross(V[T[0,1]]-V[T[0,0]],V[T[0,2]]-V[T[0,0]]); T=T if c@n[0]>0 else T[:,::-1]; s.V.append(V); s.N.append(np.tile(n,(m+1,1))); s.UV.append(np.c_[np.tile(g*r*3,m+1),np.repeat(np.linspace(0,np.linalg.norm(b-a),m+1),k)]*s.k); s.T.append(T+s.n); s.n+=len(V)
    def ring(s,c,R,r,ax,k=7,h=4,stretch=1.):
        ax=np.array(ax,float); x=np.cross(ax,[.3,.5,.8]); x/=np.linalg.norm(x); y=np.cross(ax,x); V=[];N=[]
        for i in range(k):
            a=2*np.pi*i/k; d=np.cos(a)*x+np.sin(a)*y; p=np.array(c)+np.cos(a)*x*R*stretch+np.sin(a)*y*R
            for j in range(h): b=2*np.pi*j/h; n=np.cos(b)*d+np.sin(b)*ax; V.append(p+n*r); N.append(n)
        T=[]; 
        for i in range(k):
            for j in range(h): p,q=i*h+j,i*h+(j+1)%h; p2,q2=((i+1)%k)*h+j,((i+1)%k)*h+(j+1)%h; T+=[[p,q,p2],[q,q2,p2]]
        V,N,T=np.array(V),np.array(N),np.array(T); c_=np.cross(V[T[0,1]]-V[T[0,0]],V[T[0,2]]-V[T[0,0]]); T=T if c_@N[0]>0 else T[:,::-1]; s.V.append(V); s.N.append(N); s.UV.append(V[:,:2]*s.k); s.T.append(T+s.n); s.n+=len(V)
    def done(s): q=f'r{len(parts)}'; out[q+'/V'],out[q+'/N'],out[q+'/UV'],out[q+'/T']=[np.concatenate(x).astype(np.int32 if i==3 else np.float32) for i,x in enumerate((s.V,s.N,s.UV,s.T))]; parts.append((q,)+s.a)
# ---- the way out, chained shut: a wall across the platform with an iron double gate
w=Part('gate_wall','peron','wall_ext'); Y0,Y1=-15.05,-14.80
w.box((-2.28,Y0,0),(-.72,Y1,2.75),.45); w.box((1.82,Y0,0),(3.40,Y1,2.75),.45); w.done()
w=Part('gate_cap','peron','concrete'); w.box((-2.34,Y0-.05,2.75),(-.66,Y1+.05,2.86),.6); w.box((1.76,Y0-.05,2.75),(3.40,Y1+.05,2.86),.6)
for x in (-.86,1.68): w.box((x,Y0-.06,0),(x+.28,Y1+.06,3.02),.5)
w.done(); w=Part('gate_iron','peron','rust')
for a,b in ((-.56,.53),(.57,1.66)):
    for z in (.14,1.10,2.36): w.box((a,-14.95,z),(b,-14.91,z+.05),.6)
    for x in (a,b-.04): w.box((x,-14.955,.06),(x+.04,-14.905,2.50),.6)
    for x in np.arange(a+.13,b-.06,.118): w.rod((x,-14.93,.14),(x,-14.93,2.62+.10*np.sin((x-a)/(b-a)*np.pi)),.0095,5)
w.box((-.62,-14.96,2.78),(1.72,-14.90,2.84),.6); w.done(); w=Part('gate_chain','peron','steel_green'); rng=np.random.default_rng(3); t=np.linspace(0,1,22)
for i,u in enumerate(t):
    x=.36+.38*u; z=1.30-.13*np.sin(u*np.pi)+.05*u; y=-14.885+.012*(i%2); w.ring((x,y,z),.017,.0042,(0,.35,1) if i%2 else (0,1,.2),stretch=1.45)
w.box((.50,-14.875,1.02),(.585,-14.835,1.125)); w.ring((.5425,-14.855,1.135),.028,.006,(0,1,0)); w.done()
np.savez(O+'rooms.npz',parts=np.array(parts),**out)
# ---- collision
box=[[-2.6,-15.1,0,3.7,-14.75,3.0],[3.40,-15,0,3.7,2.2,4],[-1.85,2.15,0,-.06,2.42,4],[1.24,2.15,0,3.7,2.42,4],[-2.75,-15,0,-2.18,2.6,3],[-2.3,2.12,0,-1.7,2.6,3],      # platform: gate, wall, front, edge
     [-1.8,2.4,0,-1.50,14.3,4],[6.58,2.4,0,6.9,14.3,4],[-1.6,14.18,0,6.8,14.5,4]]      # hall
hull=[]
for n,c,m in S['parts']:
    b=n.split('|')[0]
    if not b.startswith(('bench_','crate_','trolley','column_','hall_column','counter','door_leaf','hall_back_leaf','fallen_sheet')) or b.startswith('leaf'): continue
    V=S[n+'/V']; V=V[(V[:,2]<1.7)&(V[:,2]>-.05)]
    if len(V)<4 or V[:,1].min()<-15: continue
    p=V[ConvexHull(V[:,:2]).vertices][:,:2]; h=min(1.9,float(V[:,2].max())); hull.append(dict(name=b,z=h if h>.35 else .35,p=p.round(3).tolist()))
by={}
for h in hull: by.setdefault(h['name'].split('_')[0]+h['name'].split('_')[-1] if h['name'].startswith('trolley') else h['name'],[]).append(h)
json.dump(dict(box=box,hull=hull),open(O+'collision.json','w')); print('parts',[(p[1],len(out[p[0]+'/T'])) for p in parts],'uv/m',{k:round(v,2) for k,v in USC.items()}); print([(h['name'],np.round([min(q[0] for q in h['p']),min(q[1] for q in h['p']),max(q[0] for q in h['p']),max(q[1] for q in h['p'])],1).tolist()) for h in hull])
