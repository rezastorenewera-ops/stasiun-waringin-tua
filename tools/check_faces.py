"""Looks around from everywhere the player can stand and reports surfaces that show their back, and places where one sees out of the world.   python3 tools/check_faces.py"""
import bpy, numpy as np, json, os, collections
from mathutils.bvhtree import BVHTree
from mathutils import Vector
B=os.path.dirname(os.path.abspath(__file__))+'/..'; S=np.load(B+'/work/lite/station.npz'); C=json.load(open(B+'/work/game/chapter.json')); V=[];T=[];own=[];n=0
for i,(p,b,z,m,k) in enumerate(S['parts']):
    if k in('leaf','glow') or z.startswith('prop.'): continue
    v,t=S[p+'/V'],S[p+'/T']; V.append(v); T.append(t+n); own+= [i]*len(t); n+=len(v)
V=np.concatenate(V); T=np.concatenate(T); tree=BVHTree.FromPolygons(V.tolist(),T.tolist()); rng=np.random.default_rng(3); rooms=dict(peron=(-1.9,3.2,-14.3,1.9),hall=(-1.3,6.3,2.7,13.9),lorong=(7.0,8.0,-5.6,4.3),loket=(4.4,6.4,-5.3,-2.2),kantor=(3.9,7.9,-11.2,-6.4),gudang=(-.6,4.4,14.8,19.2),rel=(-6.0,-3.2,-9.0,19.0),gerbong=(-8.1,-7.7,1.6,18.3))
for r,(x0,x1,y0,y1) in rooms.items():
    back=collections.Counter(); out=0; N=9000; ground=-.85 if r=='rel' else .35 if r=='gerbong' else 0
    for i in range(N):
        o=Vector((rng.uniform(x0,x1),rng.uniform(y0,y1),ground+rng.uniform(1.2,1.7))); d=rng.normal(size=3); d[2]*=.6; d=Vector(d/np.linalg.norm(d)); h=tree.ray_cast(o,d,60)
        if h[0] is None: out+=1; continue
        t=T[h[2]]; g=np.cross(V[t[1]]-V[t[0]],V[t[2]]-V[t[0]])
        if g@np.array(d)>1e-7: back[S['parts'][own[h[2]]][1]]+=1
    print(f'{r:8s} keluar {out/N:6.2%}   terbalik', [(b,f'{c/N:.2%}') for b,c in back.most_common(8) if c>=4])
