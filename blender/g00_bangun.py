"""Shared tools for the worlds of chapters two and three (train, river): the same walls, leaves, lamps and doors as g03_chapter.py, without the station itself.
from g00_bangun import *  -> geometry goes into collections (= zones; 'prop.<name>' = something that moves); simpan(name) writes work/dunia/<name>.npz + .json"""
import bpy, bmesh, numpy as np, math, os, ast, json
from mathutils import Matrix, Vector, noise as mnoise
B=os.path.dirname(os.path.abspath(__file__))+'/..'; W=B+'/work'; O=W+'/dunia/'; rng=np.random.default_rng(63); bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; MATS={}; COL={}; D2=math.radians
tree=ast.parse(open(B+'/blender/s07_station.py').read()); want={'mat','coll','boxuv','finish','tr','addbox','box','tube','lathe','grid','sign'}
for n in tree.body:
    if isinstance(n,ast.FunctionDef) and n.name in want or isinstance(n,ast.Assign) and getattr(n.targets[0],'id','') in('SIZE','fbm'): exec(compile(ast.Module([n],[]),'s07','exec'))
SIZE.setdefault('papan_hijau',1.)
J={'box':[],'walls':[],'props':{},'height':[],'floor':[],'edge':[],'bars':{},'hull':[],'hides':[],'lamps':{},'doors':{}}; MAPS={}; RAW=[]
def plane(name,zone,axis,at,side,u0,u1,z0,z1,m,holes=(),step=1.2):
    """one side of a wall, floor or ceiling (axis 'x','y','z'); side = direction it faces.  Its light goes into the zone's light texture"""
    ax='xyz'.index(axis); ua,va=[(1,2),(0,2),(0,1)][ax]; us=sorted({round(x,4) for x in [u0,u1]+[h for q in holes for h in q[:2]] if u0<=x<=u1}|{round(x,4) for x in np.arange(u0,u1,step)}); vs=sorted({round(x,4) for x in [z0,z1]+[h for q in holes for h in q[2:4]] if z0<=x<=z1}|{round(x,4) for x in np.arange(z0,z1,step)}); bm=bmesh.new(); vd={}
    def P(u,v):
        if (u,v) not in vd: c=[0,0,0]; c[ax]=at; c[ua]=u; c[va]=v; vd[u,v]=bm.verts.new(c)
        return vd[u,v]
    for a,b in zip(us,us[1:]):
        for c,d in zip(vs,vs[1:]):
            if any(q[0]-1e-4<=(a+b)/2<=q[1]+1e-4 and q[2]-1e-4<=(c+d)/2<=q[3]+1e-4 for q in holes): continue
            f=bm.faces.new((P(a,c),P(b,c),P(b,d),P(a,d))); f.normal_update()
            if f.normal[ax]*side<0: f.normal_flip()
    o=finish(bm,name,m,zone,uvoff=False); MAPS[name]=(ax,side); return o
def jamb(name,zone,axis,a0,a1,u0,u1,z1,m='wood_door',t=.07,lip=.03):
    """door frame lining an opening through a wall from a0 to a1"""
    bm=bmesh.new(); f=lambda lo,hi:addbox(bm,lo if axis=='y' else (lo[1],lo[0],lo[2]),hi if axis=='y' else (hi[1],hi[0],hi[2]),.006); f((u0,a0-lip,0),(u0+t,a1+lip,z1)); f((u1-t,a0-lip,0),(u1,a1+lip,z1)); f((u0,a0-lip,z1-t),(u1,a1+lip,z1)); return finish(bm,name,m,zone,smooth=40)
def many(name,zone,m,L,bev=.006,smooth=40,M=None):
    bm=bmesh.new(); [addbox(bm,lo,hi,bev,*(q[:1] if q else ())) for lo,hi,*q in L]; return finish(bm,name,m,zone,M,smooth=smooth)
def lamp(name,zone,x,y,zc,drop,r=.17):      # enamel shade on a cable; the bulb is its own glowing part
    z=zc-drop; bm=bmesh.new(); lathe(bm,[(.17,.018),(.15,.05),(.06,r*.75),(0,r),(-.006,r),(.05,r*.7),(.13,.045)],24,tr(x,y,z)); finish(bm,name+'_kap','white_enamel',zone,smooth=50); bm=bmesh.new(); tube(bm,[(x,y,zc),(x,y,z+.16)],.006,5); finish(bm,name+'_kabel','black',zone); bm=bmesh.new(); lathe(bm,[(.075,0),(.07,.02),(.03,.034),(-.004,.03),(-.022,.012),(-.026,0)],12,tr(x,y,z+.01)); finish(bm,'bola_'+name,'lamp_glow',zone,smooth=60)
def wall(*lohi): J['box'].append([float(v) for v in lohi])      # x0 y0 z0 x1 y1 z1
leaf_=lambda w,h:[0,-.025,.02,w,.025,h]      # what one bumps into: the leaf in its own hinge's axes
def dyn(name,at,rz=0,**k): J['props'][name]=dict(at=[float(v) for v in at],rz=float(rz),**k); return 'prop.'+name
def panelled(name,w,h,zone,m='wood_door',M=None,glass=False):      # a plain panelled door leaf, hinge at x=0
    bm=bmesh.new(); t=.04
    for a,b in ((0,.11),(w-.11,w)): addbox(bm,(a,-t/2,0),(b,t/2,h),.004)
    for a,b in ((0,.22),(h*.40,h*.40+.14),(h-.13,h)): addbox(bm,(.11,-t/2,a),(w-.11,t/2,b),.004)
    addbox(bm,(.10,-.009,.2),(w-.10,.009,h*.42),.0); addbox(bm,(.10,-.009,h*.5),(w-.10,.009,h-.1),.0); addbox(bm,(w/2-.03,-t/2,.2),(w/2+.03,t/2,h*.42),.004); o=finish(bm,name,m,zone,M,smooth=40)
    bm=bmesh.new(); [(lathe(bm,[(0,.012),(.045,.012),(.05,.026),(.066,.028),(.074,.016),(.076,0)],12,tr(w-.06,0,h*.45,90*s)),addbox(bm,(w-.085,min(0,-s*.024),h*.45-.09),(w-.035,max(0,-s*.024),h*.45+.06),.002)) for s in(1,-1)]; finish(bm,name+'_gagang','rust',zone,M,smooth=50); return o
def rect(name,zone,m,L):
    bm=bmesh.new()
    for p0,du,dv,nu,nv in L: p0,du,dv=map(Vector,(p0,du,dv)); g_=[[bm.verts.new(p0+du*(i/nu)+dv*(j/nv)) for i in range(nu+1)] for j in range(nv+1)]; [bm.faces.new((g_[j][i],g_[j][i+1],g_[j+1][i+1],g_[j+1][i])) for j in range(nv) for i in range(nu)]
    return finish(bm,name,m,zone,uvoff=False)
def cell(name,at): bm=bmesh.new(); z=dyn(name,at); [lathe(bm,[(0,0),(0,.0165),(.056,.0165),(.056,0)],14,tr(s*.018,0,0)) for s in(-1,1)]; finish(bm,name+'_badan','carriage_cream',z,smooth=50); bm=bmesh.new(); [lathe(bm,[(.056,0),(.056,.0168),(.060,.0165),(.060,.006),(.064,.006),(.064,0)],14,tr(s*.018,0,0)) for s in(-1,1)]; finish(bm,name+'_ujung','rust',z,smooth=50)
def note(name,at,rz,w=.075,h=.105): bm=bmesh.new(); addbox(bm,(-w,-h,0),(w,h,.0025),0); finish(bm,name,'paper',dyn(name,at,rz),smooth=None)
def shape(name,zone,m,fn,smooth=40,M=None): bm=bmesh.new(); fn(bm); return finish(bm,name,m,zone,M,smooth=smooth)
GESER=None      # moves points of the finished model (n x 3); set by a world that is made roomier than it was drawn
def simpan(name,**extra):
    dg=bpy.context.evaluated_depsgraph_get(); out={}; parts=[]
    for c in bpy.data.collections:
        for o in c.objects:
            me=o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); M=np.array(o.matrix_world); nl=len(me.loops); V=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',V); V=V.reshape(-1,3)@M[:3,:3].T+M[:3,3]; V=V if GESER is None or c.name.startswith('prop.') else GESER(V); N=np.zeros(nl*3,np.float32); me.corner_normals.foreach_get('vector',N); N=N.reshape(-1,3)@np.linalg.inv(M[:3,:3]); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; uv=np.zeros(nl*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); lv=np.zeros(nl,int); me.loops.foreach_get('vertex_index',lv); T=np.zeros(len(me.loop_triangles)*3,int); me.loop_triangles.foreach_get('loops',T); T=T.reshape(-1,3); mi=np.zeros(len(T),int); me.loop_triangles.foreach_get('material_index',mi)
            for k in np.unique(mi):
                t_=T[mi==k]; key=np.c_[lv[t_.ravel()],np.round(N[t_.ravel()]*200),np.round(uv[t_.ravel()]*8192)].astype(np.int64); _,f,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); L=t_.ravel()[f]; q=f'c{len(parts)}'; out[q+'/V']=V[lv[L]].astype(np.float32); out[q+'/N']=N[L]; out[q+'/UV']=uv[L]; out[q+'/T']=inv.reshape(-1,3).astype(np.int32); m=o.material_slots[k].material.name; kind='map' if o.name in MAPS else 'glow' if m=='lamp_glow' else 'vert'; parts.append((q,o.name,c.name,m,kind))
    for z,n,m,V,N,UV,T in RAW: q=f'c{len(parts)}'; out[q+'/V'],out[q+'/N'],out[q+'/UV'],out[q+'/T']=V.astype(np.float32),N.astype(np.float32),UV.astype(np.float32),T.astype(np.int32); parts.append((q,n,z,m,'vert'))
    J.update(extra); np.savez(O+name+'.npz',parts=np.array(parts),maps=json.dumps(MAPS),**out); json.dump(J,open(O+name+'.json','w')); z={}
    for q,n,c,m,k in parts: z.setdefault(c,[0,0]); z[c][0]+=len(out[q+'/T']); z[c][1]+=1
    print({k:v for k,v in z.items() if not k.startswith('prop')},'props',sum(v[0] for k,v in z.items() if k.startswith('prop')),len(J['props']),'boxes',len(J['box']))
