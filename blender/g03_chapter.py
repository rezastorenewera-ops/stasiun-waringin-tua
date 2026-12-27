"""Game stage 3: the rest of the chapter. Ticket office, corridor and the station master's office behind the platform wall, the generator shed behind the hall,
the way down to the track, the carriage with an inside, and everything that can be opened, taken or pulled.
-> work/game/station_game.npz (the film's station, cut open where the new rooms join), work/game/chapter.npz (new parts, props), work/game/chapter.json (collision, heights, places)"""
import bpy, bmesh, numpy as np, math, os, ast, json
from mathutils import Matrix, Vector, noise as mnoise
B=os.path.dirname(os.path.abspath(__file__))+'/..'; W=B+'/work'; O=W+'/game/'; rng=np.random.default_rng(21); bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; MATS={}; COL={}
# the station's own tools: walls, leaves, benches, tubes
src=open(B+'/blender/s07_station.py').read(); tree=ast.parse(src); want={'mat','coll','boxuv','finish','tr','addbox','box','tube','lathe','grid','wallpiece','leaf','bench','sign'}; PX0,PX1,WY=-2.7,3.4,2.15
for n in tree.body:
    if isinstance(n,ast.FunctionDef) and n.name in want or isinstance(n,ast.Assign) and getattr(n.targets[0],'id','') in('SIZE','fbm'): exec(compile(ast.Module([n],[]),'s07','exec'))
SIZE.update(sign_kantor=1,sign_genset=1,peta_jalur=1,kalender=1)
D2=math.radians
# ---- cutting the film's station open
def carve(V,N,UV,T,lo,hi):
    """removes what lies inside the box lo..hi from a mesh, cutting the triangles along its sides"""
    lo,hi=np.array(lo,float),np.array(hi,float); tv=V[T]; hit=((tv.max(1)>lo+1e-6)&(tv.min(1)<hi-1e-6)).all(1); 
    if not hit.any(): return V,N,UV,T
    out=[]; at=np.c_[V,N,UV].astype(float)
    def split(poly,ax,v,sg):      # part with sg*(x-v)>=0, and the rest
        a,b=[],[]; k=len(poly)
        for i in range(k):
            p,q=poly[i],poly[(i+1)%k]; dp,dq=sg*(p[ax]-v),sg*(q[ax]-v)
            if dp>=-1e-9: a.append(p)
            if dp<=1e-9: b.append(p)
            if (dp>1e-9 and dq<-1e-9) or (dp<-1e-9 and dq>1e-9): m=p+(q-p)*(dp/(dp-dq)); a.append(m); b.append(m)
        return a,b
    for t in T[hit]:
        rest=[at[i] for i in t]
        for ax in range(3):
            for v,sg in ((lo[ax],-1),(hi[ax],1)):
                if len(rest)<3: break
                a,rest=split(rest,ax,v,sg)
                if len(a)>=3: out.append(a)
    base=len(V); nv=[]; nt=[]
    for p in out:
        i=base+len(nv); nv+=p; nt+=[[i,i+j,i+j+1] for j in range(1,len(p)-1)]
    A=np.r_[at,np.array(nv).reshape(-1,8)]; T2=np.r_[T[~hit],np.array(nt,np.int32).reshape(-1,3)]; e=A[:,:3][T2]; ok=np.linalg.norm(np.cross(e[:,1]-e[:,0],e[:,2]-e[:,0]),axis=1)>1e-9; T2=T2[ok]; u,i=np.unique(T2,return_inverse=True); A=A[u]
    return A[:,:3].astype(np.float32),A[:,3:6].astype(np.float32),A[:,6:].astype(np.float32),i.reshape(-1,3).astype(np.int32)
ST=(-2.74,-7.6,-6.4,-1.72)      # stairs to the track: x0, y0, y1, x1
CUT={'hall_right':[((6.5,3.1,-.1),(6.9,4.2,2.35))],'floor_platform':[((ST[0]-.1,ST[1],-.1),(ST[3],ST[2],.1))],'yellow_line':[((ST[0]-.1,ST[1],-.1),(ST[3],ST[2],.1))],'coping':[((ST[0]-.1,ST[1],-1),(ST[3],ST[2],.1))],'platform_face':[((ST[0]-.1,ST[1],-1),(ST[3],ST[2],.1))]}
TROLLEY=1.0
GONE=('loket_dark','dark_-7.6','dark_-11.2','hall_outside_dark','carriage','leaf_-11.2a','leaf_-11.2b')
S=np.load(W+'/station.npz'); st={}; sp=[]
for n,c,m in S['parts']:
    b=n.split('|')[0]
    if b in GONE: continue
    a=[S[n+'/'+k] for k in('V','N','UV','T')]
    for k,cuts in CUT.items():
        if b==k or b.startswith(k+'_') and k=='coping':
            for lo,hi in cuts: a=carve(*a,lo,hi)
    if b=='wall_front_side':
        # hall_left already supplies the inner finish at x=-1.51. Recess the
        # backing, keeping the separate jambs and sills flush with the plaster.
        a[0][np.isclose(a[0][:,0], -1.51) & (a[1][:,0] > .99), 0] = -1.54
    if b=='hall_front_in': a[1]=-a[1]; a[3]=a[3][:,::-1].copy()      # this wall was built with its back to the hall
    if b.startswith('trolley'): a[0]=a[0]-np.float32([0,TROLLEY,0])      # out of the way of the office's own door
    if not len(a[3]): continue
    for k,x in zip(('V','N','UV','T'),a): st[n+'/'+k]=x
    sp.append((n,c,m))
for k,(b,d) in enumerate(((3,(10.2,-19.5,.9)),(3,(21.4,-23.5,.9)),(1,(27.5,-35.,.9)))):      # trees along the road behind the gate
    for q in('tree','trunk'):
        for n,c,m in S['parts']:
            if n.split('|')[0]==f'{q}_{b}': r=f'{q}_j{k}|{len(sp)}'; [st.__setitem__(r+'/'+x,S[n+'/'+x]+np.float32(d) if x=='V' else S[n+'/'+x]) for x in('V','N','UV','T')]; sp.append((r,c,m))
np.savez(O+'station_game.npz',parts=np.array(sp),**st)
# ---- new rooms.  collection name = zone; 'prop.<name>' = something that moves, modelled about its own hinge
J={'box':[],'walls':[],'props':{},'height':[],'places':{}}; MAPS={}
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
ZC=3.3; XA,XB,XC,XD=3.645,6.65,6.80,8.20      # loket | wall | corridor
Y0,Y1,Y2,Y3=-12.6,-6.05,-5.9,4.6
# ---- wing: floors, ceiling, walls
plane('lantai_sayap','wing','z',0,1,3.40,XD,Y0,Y3,'floor_int'); plane('plafon_sayap','wing','z',ZC,-1,XA,XD,Y0,Y3,'wood_paint')
DH=(3.1,4.2,-1,2.35); DL=(-3.35,-2.35,-1,2.2); DK=(7.0,8.0,-1,2.25)
plane('lorong_barat','wing','x',XC+.005,1,Y2,Y3,0,ZC,'wall_int',[DH,DL]); plane('lorong_timur','wing','x',XD,-1,Y2,Y3,0,ZC,'wall_int',[(-1.6,-.6,1.95,2.75)]); plane('lorong_utara','wing','y',Y3,-1,XC,XD,0,ZC,'wall_int'); plane('lorong_selatan','wing','y',Y2,1,XC,XD,0,ZC,'wall_int',[DK])
plane('loket_barat','wing','x',XA,1,Y2,-1.9,0,ZC,'wall_int',[(-4.6,-3.4,1.05,2.05)]); plane('loket_timur','wing','x',XB,-1,Y2,-1.9,0,ZC,'wall_int',[DL]); plane('loket_utara','wing','y',-1.9,-1,XA,XB,0,ZC,'wall_int'); plane('loket_selatan','wing','y',Y2,1,XA,XB,0,ZC,'wall_int')
plane('kantor_barat','wing','x',XA,1,Y0,Y1,0,ZC,'wall_int',[(-7.6,-6.5,1.0,2.6),(-11.2,-10.0,-1,2.5)]); plane('kantor_timur','wing','x',XD,-1,Y0,Y1,0,ZC,'wall_int'); plane('kantor_utara','wing','y',Y1,-1,XA,XD,0,ZC,'wall_int',[DK]); plane('kantor_selatan','wing','y',Y0,1,XA,XD,0,ZC,'wall_int')
jamb('kusen_hall','wing','x',6.58,6.82,3.1,4.2,2.35); jamb('kusen_loket','wing','x',XB-.01,XC+.02,-3.35,-2.35,2.2); jamb('kusen_kantor','wing','y',Y1-.01,Y2+.01,7.0,8.0,2.25)
many('langit_kisi','wing','rust',[((XD-.03,-1.6+k*.125-.008,1.95),(XD-.014,-1.6+k*.125+.008,2.75)) for k in range(1,8)]+[((XD-.05,-1.66,1.89),(XD+.02,-.54,1.95)),((XD-.05,-1.66,2.75),(XD+.02,-.54,2.81))],.002); box('langit_tebal',(XD+.0,-1.7,1.85),(XD+.22,-1.6,2.85),'wall_int','wing',0); box('langit_tebal2',(XD+.0,-.6,1.85),(XD+.22,-.5,2.85),'wall_int','wing',0); box('langit_tebal3',(XD+.0,-1.7,1.80),(XD+.22,-.5,1.95),'wall_int','wing',0); box('langit_tebal4',(XD+.0,-1.7,2.75),(XD+.22,-.5,2.9),'wall_int','wing',0)
many('balok_sayap','wing','wood_dark',[((XC,y-.05,ZC-.14),(XD,y+.05,ZC-.003)) for y in np.arange(-4.9,4.5,1.5)]+[((XA,y-.06,ZC-.16),(XD,y+.06,ZC-.003)) for y in (-11.2,-9.6,-8.0)]+[((XA,y-.05,ZC-.14),(XB,y+.05,ZC-.003)) for y in(-5.0,-3.4)],.008)
lis=[((XD-.018,Y2,.0),(XD,Y3,.14)),((XC+.006,Y2,0),(XC+.022,-3.36,.14)),((XC+.006,-2.34,0),(XC+.022,3.09,.14)),((XA,Y0,0),(XD,Y0+.018,.14)),((XD-.018,Y0,0),(XD,Y1,.14)),((XA,Y1-.018,0),(6.99,Y1,.14))]; many('lis_sayap','wing','wood_dark',lis,.003)
lamp('lorong1','wing',7.5,1.6,ZC,.62); lamp('lorong2','wing',7.5,-4.3,ZC,.62); lamp('loket','wing',5.0,-3.9,ZC,.66); lamp('kantor','wing',5.9,-9.0,ZC,.62,.22)
bm=bmesh.new(); tube(bm,[(XD-.02,-5.8,2.95),(XD-.02,4.5,2.98)],.013,6); tube(bm,[(XD-.02,-5.8,2.88),(XD-.02,4.5,2.91)],.009,6); [addbox(bm,(XD-.035,y-.012,2.85),(XD,y+.012,3.01),.002) for y in np.arange(-5,4.6,1.4)]; finish(bm,'kabel_lorong','black','wing',smooth=50)
# corridor: shut archive door, bench, cabinet, buckets, fallen boards
panelled('pintu_arsip',.98,2.18,'wing',M=tr(XC+.035,-.3,0,0,0,90)); jamb('kusen_arsip','wing','x',XC-.03,XC+.02,-.37,.75,2.25)
def shelf(name,zone,w,h,d,n,M,m='wood_dark'): return many(name,zone,m,[((0,0,0),(.035,d,h)),((w-.035,0,0),(w,d,h)),((0,d-.012,0),(w,d,h))]+[((.03,.005,z),(w-.03,d-.01,z+.028)) for z in np.linspace(.06,h-.03,n)],.003,M=M)
def binders(name,zone,M,w,rows,d=.20,k=.75):      # ledgers and boxes standing on shelves
    bm=bmesh.new()
    for z in rows:
        x=.06
        while x<w-.10:
            t=rng.uniform(.03,.075); h=rng.uniform(.20,.29)
            if rng.uniform()<k: addbox(bm,(x,.05,z),(x+t,.05+d*rng.uniform(.8,1),z+h),.003,M@tr(0,0,0,0,rng.normal(0,1.2),0))
            x+=t+.004+(rng.uniform(.05,.25) if rng.uniform()<.15 else 0)
    return finish(bm,name,'paper',zone,smooth=40)
M=tr(XD-.02,-2.6,0,0,0,90); shelf('rak_lorong','wing',1.5,2.0,.30,5,tr(XD-.32,-3.0,0,0,0,-90)@tr(0,0,0)); binders('berkas_lorong','wing',tr(XD-.32,-3.0,0,0,0,-90),1.5,[.09,.57,1.05,1.53])
wall(XD-.34,-4.55,0,XD,-2.95,2)
bench('l1',tr(7.86,.9,0,0,0,-90),1.6,False); o=bpy.data.objects['bench_l1']; [c.objects.unlink(o) for c in list(o.users_collection)]; coll('wing').objects.link(o); wall(7.52,.05,0,XD,1.75,1.0)
bm=bmesh.new(); [addbox(bm,(-.6,-.06,-.012),(.6,.06,.012),.003,tr(7.35+rng.normal(0,.25),3.3+rng.normal(0,.3)-4.2*(i%2),.03+.02*i,rng.uniform(-4,4),rng.uniform(-3,3),rng.uniform(0,180))) for i in range(5)]; finish(bm,'papan_jatuh','wood_paint','wing',smooth=40)
bm=bmesh.new(); [lathe(bm,[(0,0),(0,.10),(.24,.135),(.245,.142),(.235,.128),(.02,.095),(.02,0)],20,tr(x,y,0)) for x,y in((7.02,-5.45),(5.9,-2.25))]; finish(bm,'ember','steel_green','wing',smooth=50)
def scatter(name,zone,x0,x1,y0,y1,n):
    bm=bmesh.new()
    for i in range(n): a,b=rng.uniform(.05,.105),rng.uniform(.07,.15); M=tr(rng.uniform(x0,x1),rng.uniform(y0,y1),.006,rng.normal(0,3),rng.normal(0,3),rng.uniform(0,360)); g_=[[bm.verts.new(M@Vector((a*(i_-1),b*(j-1),.010*rng.uniform()*((i_!=1)+(j!=1))))) for i_ in range(3)] for j in range(3)]; [bm.faces.new((g_[j][i_],g_[j][i_+1],g_[j+1][i_+1],g_[j+1][i_])) for j in range(2) for i_ in range(2)]
    finish(bm,name,'paper',zone,smooth=80)
scatter('kertas_lorong','wing',6.9,8.0,-5.6,4.3,26); scatter('kertas_loket','wing',4.2,6.4,-5.4,-2.1,30); scatter('kertas_kantor','wing',3.9,8.0,-12.2,-6.4,34)
# the counter of the waiting hall has been boarded up
many('tutup_loket','hall','wood_paint',[((6.70+.006*(k%2),5.2+.0,1.05+k*.144+.004),(6.725+.006*(k%2),7.6,1.05+(k+1)*.144-.002)) for k in range(8)]+[((6.67,5.2+a,1.05),(6.70,5.2+a+.09,2.2)) for a in(.35,1.15,1.95)],.003)
# ticket office
many('meja_loket','wing','wood_paint',[((XA,-5.2,.93),(XA+.62,-2.8,.98)),((XA,-5.15,0),(XA+.55,-5.10,.93)),((XA,-2.90,0),(XA+.55,-2.85,.93)),((XA+.50,-5.12,.55),(XA+.54,-2.88,.93)),((XA,-5.12,.28),(XA+.5,-2.88,.31))]); wall(XA-.1,-5.2,0,XA+.62,-2.8,1.05)
many('laci_tiket','wing','wood_dark',[((XA+.05,-3.05+0,.98),(XA+.42,-2.86,1.42))]+[((XA+.42,-3.03,.99+k*.105),(XA+.43,-2.88,1.08+k*.105)) for k in range(4)])
M=tr(5.05,-5.89,0)@tr(0,0,0); L=[]; w_,h_=1.5,1.15      # pigeonholes for the tickets, one row of Edmondson tickets in each
L=[((0,0,.95),(w_,.24,.975)),((0,0,.95+h_),(w_,.24,.975+h_)),((0,0,.95),(.025,.24,.95+h_)),((w_-.025,0,.95),(w_,.24,.95+h_)),((0,0,.95),(w_,.012,.95+h_))]+[((x-.006,.01,.95),(x+.006,.22,.95+h_)) for x in np.linspace(0,w_,13)[1:-1]]+[((0,.01,z-.006),(w_,.23,z+.006)) for z in np.linspace(.95,.95+h_,9)[1:-1]]+[((0,0,0),(.05,.4,.95)),((w_-.05,0,0),(w_,.4,.95)),((0,0,.88),(w_,.44,.93)),((0,.37,.1),(w_,.40,.88))]; many('rak_tiket','wing','wood_dark',L,.002,M=M); wall(5.05,-5.95,0,6.55,-5.45,2)
bm=bmesh.new()
for i in range(12):
    for j in range(8):
        if rng.uniform()<.62: x=5.05+(i+.5)*w_/12; z=.95+j*h_/8+.012; addbox(bm,(x-.03,-5.87,z),(x+.03,-5.87+rng.uniform(.10,.19),z+rng.uniform(.02,.10)),.001)
finish(bm,'tiket','paper','wing'); bm=bmesh.new(); lathe(bm,[(.44,0),(.44,.17),(.47,.175),(.48,.15),(.48,0)],20,tr(4.75,-3.7,0)); [tube(bm,[(4.75+.14*math.cos(a),-3.7+.14*math.sin(a),.45),(4.75+.20*math.cos(a),-3.7+.20*math.sin(a),0)],.014,6) for a in np.arange(4)*math.pi/2+.4]; finish(bm,'bangku_loket','wood_bench','wing',smooth=50); wall(4.57,-3.88,0,4.93,-3.52,.5)
many('peti_loket','wing','rust',[((5.95,-2.42,0),(6.5,-1.93,.62)),((6.0,-2.44,.05),(6.45,-2.42,.57))],.008); wall(5.92,-2.46,0,6.55,-1.9,.8); bm=bmesh.new(); lathe(bm,[(0,.05),(.02,.055),(.03,.02),(.03,0)],16,tr(6.32,-2.44,.33,90)); finish(bm,'peti_putar','steel_green','wing',smooth=50)
# the station master's office
DX,DY=5.2,-9.55; many('meja_kantor','wing','wood_bench',[((DX,DY,.74),(DX+1.7,DY+.85,.785)),((DX+.04,DY+.05,0),(DX+.48,DY+.80,.74)),((DX+1.22,DY+.05,0),(DX+1.66,DY+.80,.74)),((DX+.48,DY+.72,.30),(DX+1.22,DY+.75,.74))]+[((DX+a,DY+.03,.06+k*.23),(DX+a+.36,DY+.05,.26+k*.23)) for a in(.08,1.26) for k in range(3)]); wall(DX,DY,0,DX+1.7,DY+.85,.85)
def chair(name,zone,M): return many(name,zone,'wood_bench',[((-.21,-.21,.43),(.21,.21,.465))]+[((x-.02,y-.02,0),(x+.02,y+.02,.43)) for x in(-.18,.18) for y in(-.18,.18)]+[((x-.02,-.20,.46),(x+.02,-.165,.98)) for x in(-.18,.18)]+[((-.18,-.195,z),(.18,-.172,z+.07)) for z in(.62,.76,.90)],.004,M=M)
chair('kursi_kantor','wing',tr(DX+.85,DY-.35,0,0,0,8)); chair('kursi_tamu','wing',tr(6.9,-7.7,.21,0,-88,40)); wall(DX+.6,DY-.62,0,DX+1.1,DY-.1,.6)
many('lemari_arsip','wing','steel_green',[((4.7+k*.52,Y0+.02,0),(5.19+k*.52,Y0+.62,1.36)) for k in range(4)]+[((4.73+k*.52,Y0+.62,.05+j*.33),(5.16+k*.52,Y0+.635,.35+j*.33)) for k in range(4) for j in range(4)]+[((4.88+k*.52,Y0+.635,.22+j*.33),(5.01+k*.52,Y0+.655,.235+j*.33)) for k in range(4) for j in range(4)],.004); wall(4.68,Y0-.1,0,6.8,Y0+.66,1.5)
shelf('rak_kantor','wing',1.9,2.15,.32,5,tr(XD-.33,-6.6,0,0,0,-90)); binders('berkas_kantor','wing',tr(XD-.33,-6.6,0,0,0,-90),1.9,[.09,.60,1.12,1.64],k=.9); wall(XD-.36,-8.55,0,XD,-6.55,2.1)
bm=bmesh.new(); lathe(bm,[(0,.17),(.03,.16),(.04,.03),(1.72,.02),(1.76,.03),(1.78,0)],16,tr(7.75,-11.9,0)); [tube(bm,[(7.75,-11.9,1.55),(7.75+.11*math.cos(a),-11.9+.11*math.sin(a),1.52),(7.75+.17*math.cos(a),-11.9+.17*math.sin(a),1.64)],.010,6) for a in np.arange(5)*2*math.pi/5]; finish(bm,'gantungan','wood_dark','wing',smooth=50); wall(7.55,-12.1,0,7.95,-11.7,1.7)
# telephone, lamp and papers on the desk
bm=bmesh.new(); addbox(bm,(-.10,-.09,0),(.10,.09,.055),.012); addbox(bm,(-.075,-.05,.05),(.075,.075,.10),.018); lathe(bm,[(0,.055),(.012,.055),(.018,.04),(.018,0)],20,tr(0,-.055,.058,24)); finish(bm,'telepon','black','wing',tr(5.62,-9.02,.787,0,0,176),smooth=40)
bm=bmesh.new(); tube(bm,[(-.095,0,.0),(-.09,0,.022),(.09,0,.022),(.095,0,0)],.013,8); [lathe(bm,[(-.03,.022),(-.026,.030),(.0,.026),(.012,.012)],12,tr(s*.092,0,0)) for s in(-1,1)]; finish(bm,'gagang_telepon','black',dyn('gagang',(5.62,-9.035,.787+.128),176),smooth=50)
bm=bmesh.new(); lathe(bm,[(0,.08),(.014,.078),(.02,.012),(.30,.009),(.30,0)],16,tr(6.62,-8.95,.787)); lathe(bm,[(0,.105),(.004,.108),(.05,.095),(.10,.05),(.115,.02),(.115,0)],20,tr(6.62,-9.02,1.075,-14)); finish(bm,'lampu_meja','steel_green','wing',smooth=50)
bm=bmesh.new(); [addbox(bm,(-.148*s if s>0 else 0,-.105,0),(0 if s>0 else .148,.105,.014+.004*s),.003) for s in(1,-1)]; finish(bm,'buku_dinas','paper','wing',tr(6.12,-9.22,.787,0,0,-6),smooth=40); bm=bmesh.new(); addbox(bm,(-.155,-.112,-.0),(.155,.112,.006),.002); finish(bm,'buku_sampul','carriage','wing',tr(6.12,-9.22,.784,0,0,-6))
bm=bmesh.new(); [addbox(bm,(-.105,-.148,k*.0016),(.105,.148,k*.0016+.001),0,tr(0,0,0,0,0,rng.normal(0,5))) for k in range(9)]; finish(bm,'tumpukan','paper','wing',tr(6.45,-9.28,.787,0,0,12))
# lever frame with three signal levers; the middle one moves
LX_,LY_=4.35,-11.95; many('rangka_tuas','wing','steel_green',[((LX_-.45,LY_-.20,0),(LX_+.45,LY_+.20,.10)),((LX_-.45,LY_-.05,.10),(LX_-.40,LY_+.05,.62)),((LX_+.40,LY_-.05,.10),(LX_+.45,LY_+.05,.62)),((LX_-.45,LY_-.16,.60),(LX_+.45,LY_+.16,.64))]+[((LX_+x-.055,LY_-.17,.10),(LX_+x+.055,LY_+.17,.60)) for x in(-.25,0,.25)],.006); wall(LX_-.5,LY_-.7,0,LX_+.5,LY_+.22,1.3)
def lever(name,zone,M): bm=bmesh.new(); addbox(bm,(-.014,-.026,0),(.014,.026,.62),.005); addbox(bm,(-.013,.026,.36),(.013,.052,.60),.004); finish(bm,name+'_batang','rust',zone,M,smooth=40); bm=bmesh.new(); lathe(bm,[(.60,.0),(.60,.016),(.63,.021),(.76,.018),(.79,.020),(.80,0)],14); finish(bm,name+'_pegangan','white_enamel',zone,M,smooth=50)
lever('tuas_a','wing',tr(LX_-.25,LY_,.60,16)); lever('tuas_c','wing',tr(LX_+.25,LY_,.60,16)); lever('tuas_b',dyn('tuas',(LX_,LY_,.60)),None)
sign('sign_kantor',.62,.20,tr(7.5,Y2+.02,2.42,0,0,180),.02,'wing'); sign('peta_jalur',1.7,1.05,tr(6.0,Y0+.015,2.18,0,.6,180),.02,'wing'); sign('kalender',.34,.50,tr(XB-.012,-4.5,1.72,0,0,-90),.003,'wing')
# hook board: here hangs the green dispatch board
many('papan_gantung','wing','wood_dark',[((XA+.0,-9.35,1.42),(XA+.022,-8.45,1.60))]); bm=bmesh.new(); [tube(bm,[(XA+.02,y,1.54),(XA+.055,y,1.535),(XA+.075,y,1.56)],.006,6) for y in(-9.2,-9.0,-8.8,-8.6)]; finish(bm,'paku_gantung','rust','wing',smooth=50)
# ---- generator shed
GX0,GX1,GY0,GY1,GZ=-1.505,4.9,14.445,20.2,3.4
plane('lantai_gudang','shed','z',-.002,1,GX0,GX1,14.2,GY1,'concrete'); plane('gudang_selatan','shed','y',GY0,1,GX0,GX1,0,GZ,'brick',[(.2,1.8,-1,2.5),(3.4,4.5,1.0,2.7)]); plane('gudang_barat','shed','x',GX0,1,GY0,GY1,0,GZ,'brick'); plane('gudang_timur','shed','x',GX1,-1,GY0,GY1,0,GZ,'brick'); plane('gudang_utara','shed','y',GY1,-1,GX0,GX1,0,GZ,'brick'); plane('gudang_atap','shed','z',GZ,-1,GX0,GX1,GY0,GY1,'roof_sheet',[(-.4,.5,18.2,19.0),(3.6,4.1,16.0,17.2)])
many('gudang_balok','shed','wood_dark',[((GX0,y-.06,GZ-.20),(GX1,y+.06,GZ-.02)) for y in(15.4,16.9,18.4,19.6)]+[((x-.04,GY0,GZ-.06),(x+.04,GY1,GZ-.004)) for x in(-.6,.6,1.8,3.0,4.2)],.008)
for k,x in enumerate((-.9,.35)): leaf(f'pintu_gudang_{k}',1.22,2.5,tr(x,GY1-.05,0),'shed')
many('palang_gudang','shed','rust',[((-1.0,GY1-.13,1.15),(1.7,GY1-.085,1.25)),((-.98,GY1-.09,1.08),(-.90,GY1-.0,1.32)),((1.60,GY1-.09,1.08),(1.68,GY1-.0,1.32))])
lamp('gudang','shed',1.7,17.2,GZ,.70); lamp('hall1','hall',1.0,4.0,4.5,.88,.24); lamp('hall2','hall',3.6,9.6,4.5,.88,.24)
# the generator: bed, single-cylinder engine with fins, tank, flywheel (turns), alternator, exhaust
GX,GY=2.75,17.9; many('genset_rangka','shed','steel_green',[((GX-1.05,GY-.36,0),(GX+1.05,GY-.26,.12)),((GX-1.05,GY+.26,0),(GX+1.05,GY+.36,.12)),((GX-1.0,GY-.36,.12),(GX-.88,GY+.36,.18)),((GX+.88,GY-.36,.12),(GX+1.0,GY+.36,.18)),((GX-.62,GY-.24,.12),(GX+.12,GY+.24,.60)),((GX-.55,GY-.20,.60),(GX+.02,GY+.20,.66))],.014)
many('genset_silinder','shed','rust',[((GX-.44,GY-.17,.66+k*.030),(GX-.08,GY+.17,.676+k*.030)) for k in range(10)]+[((GX-.40,GY-.13,.64),(GX-.12,GY+.13,1.0)),((GX-.42,GY-.15,.98),(GX-.10,GY+.15,1.06))],.003)
bm=bmesh.new(); addbox(bm,(GX-.50,GY-.22,1.16),(GX+.22,GY+.22,1.42),.05); [addbox(bm,(GX+x-.02,GY-.20,.60),(GX+x+.02,GY-.17,1.18),.003) for x in(-.46,.16)]; [addbox(bm,(GX+x-.02,GY+.17,.60),(GX+x+.02,GY+.20,1.18),.003) for x in(-.46,.16)]; lathe(bm,[(0,.045),(.035,.045),(.04,0)],16,tr(GX-.30,GY,1.42)); finish(bm,'genset_tangki','carriage','shed',smooth=40)
bm=bmesh.new(); lathe(bm,[(-.32,0),(-.32,.17),(-.29,.215),(.27,.215),(.31,.17),(.31,0)],28,tr(GX+.52,GY,.42,0,90)); [addbox(bm,(-.30+.0,.20,-.012),(.28,.235,.012),.003,tr(GX+.52,GY,.42,a)) for a in range(0,360,30)]; addbox(bm,(GX+.34,GY-.16,.12),(GX+.70,GY+.16,.26),.01); addbox(bm,(GX+.36,GY-.14,.62),(GX+.68,GY+.14,.80),.012); finish(bm,'genset_dinamo','steel_green','shed',smooth=40)
bm=bmesh.new(); tube(bm,[(GX-.26,GY+.17,.90),(GX-.26,GY+.34,.92),(GX-.26,GY+.42,1.05),(GX-.26,GY+.42,2.3),(GX-.26,GY+.42,3.38)],.032,10); lathe(bm,[(1.45,.032),(1.48,.075),(1.92,.075),(1.95,.032)],16,tr(GX-.26,GY+.42,0)); finish(bm,'genset_knalpot','rust','shed',smooth=50)
z=dyn('roda',(GX-.78,GY,.42)); bm=bmesh.new(); lathe(bm,[(-.045,.0),(-.045,.06),(-.012,.07),(-.012,.245),(-.05,.25),(-.05,.30),(.05,.30),(.05,.25),(.012,.245),(.012,.07),(.045,.06),(.045,0)],36,tr(0,0,0,0,90)); [addbox(bm,(-.016,.07,-.028),(.016,.25,.028),.004,tr(0,0,0,a)) for a in range(0,360,60)]; finish(bm,'genset_roda','rust',z,smooth=40); bm=bmesh.new(); addbox(bm,(GX-.75,GY-.05,.37),(GX-.60,GY+.05,.47),.01); finish(bm,'genset_poros','rust','shed')
z=dyn('engkol',(GX-.86,GY,.42)); bm=bmesh.new(); tube(bm,[(.02,0,0),(-.06,0,0),(-.07,0,.02),(-.08,0,.17),(-.09,0,.185),(-.20,0,.185)],.013,8); finish(bm,'genset_engkol','rust',z,smooth=50); wall(GX-1.1,GY-.4,0,GX+1.05,GY+.5,1.5)
# fuse board on the east wall: iron box, door hanging open, three sockets, one empty
PX,PY,PZ=GX1,16.05,1.45; many('panel_kotak','shed','steel_green',[((PX-.16,PY-.30,PZ-.38),(PX,PY-.285,PZ+.38)),((PX-.16,PY+.285,PZ-.38),(PX,PY+.30,PZ+.38)),((PX-.16,PY-.30,PZ-.38),(PX,PY+.30,PZ-.365)),((PX-.16,PY-.30,PZ+.365),(PX,PY+.30,PZ+.38)),((PX-.02,PY-.29,PZ-.37),(PX-.005,PY+.29,PZ+.37))],.002); box('panel_pintu',(0,-.008,-.38),(.56,.008,.38),'steel_green','shed',.003,tr(PX-.16,PY+.30,PZ,0,0,118))
many('panel_dudukan','shed','white_enamel',[((PX-.055,PY+y-.045,PZ+z_-.03),(PX-.018,PY+y+.045,PZ+z_+.03)) for y in(-.16,0,.16) for z_ in(-.10,.14)],.006); many('panel_jepit','shed','rust',[((PX-.085,PY+y-.018,PZ+z_-.010),(PX-.05,PY+y+.018,PZ+z_+.010)) for y in(-.16,0,.16) for z_ in(-.10,.14)],.002)
def fuse(name,zone,M=None): bm=bmesh.new(); lathe(bm,[(-.085,0),(-.085,.024),(.085,.024),(.085,0)],16); finish(bm,name+'_porselen','white_enamel',zone,M,smooth=50); bm=bmesh.new(); [lathe(bm,[(s*.10-.022,0),(s*.10-.022,.027),(s*.10+.022,.027),(s*.10+.022,0)],16) for s in(-1,1)]; finish(bm,name+'_tutup','rust',zone,M,smooth=50)
fuse('sekring_a','shed',tr(PX-.07,PY-.16,PZ+.02)); fuse('sekring_b','shed',tr(PX-.07,PY+.16,PZ+.02)); fuse('sekring_c',dyn('sekring_pasang',(PX-.07,PY,PZ+.02),hidden=True)); fuse('sekring_d',dyn('sekring',(XA+.40,-4.32,1.103),12))
box('panel_tuas_kotak',(PX-.12,PY+.52,PZ-.16),(PX,PY+.70,PZ+.16),'steel_green','shed',.006); bm=bmesh.new(); [tube(bm,[(PX-.03,PY+y,PZ+.38),(PX-.03,PY+y,3.3)],.012,6) for y in(-.15,.0,.15)]; tube(bm,[(PX-.03,PY,PZ-.38),(PX-.03,PY,.05),(GX+1.0,GY-.6,.03),(GX+.9,GY,.10)],.016,6); finish(bm,'kabel_panel','black','shed',smooth=50)
bm=bmesh.new()
for x,y in((-1.05,16.0),(-.42,15.35),(-1.08,15.32)): lathe(bm,[(0,0),(0,.275),(.02,.29),(.29,.29),(.30,.30),(.31,.29),(.58,.29),(.59,.30),(.60,.29),(.86,.29),(.875,.285),(.86,.27),(.86,0)],28,tr(x,y,0)); wall(x-.29,y-.29,0,x+.29,y+.29,.95)
finish(bm,'drum','carriage','shed',smooth=40); shelf('rak_gudang','shed',2.0,1.9,.42,4,tr(GX0+.42,19.75,0,0,0,-90)@tr(0,0,0)); wall(GX0,17.7,0,GX0+.45,19.8,1.9)
bm=bmesh.new()
for z in(.10,.69,1.27):
    y=17.95
    while y<19.55:
        r=rng.uniform(.045,.10); h=rng.uniform(.10,.27); q=rng.uniform()
        if q<.55: lathe(bm,[(0,0),(0,r),(h,r),(h+.01,r*.85),(h+.01,0)],12,tr(GX0+.22,y,z))
        elif q<.85: addbox(bm,(GX0+.08,y-r,z),(GX0+.08+rng.uniform(.18,.3),y+r,z+h),.006)
        y+=2*r+rng.uniform(.02,.16)
finish(bm,'kaleng','rust','shed',smooth=40); many('meja_kerja','shed','wood_dark',[((2.1,GY1-.72,.84),(4.3,GY1-.04,.90)),((2.14,GY1-.68,0),(2.24,GY1-.58,.84)),((4.16,GY1-.68,0),(4.26,GY1-.58,.84)),((2.14,GY1-.14,0),(2.24,GY1-.04,.84)),((4.16,GY1-.14,0),(4.26,GY1-.04,.84)),((2.14,GY1-.68,.22),(4.26,GY1-.08,.25))],.006); wall(2.1,GY1-.72,0,4.3,GY1,1.0)
bm=bmesh.new(); addbox(bm,(2.4,GY1-.5,.90),(2.75,GY1-.25,1.06),.01); addbox(bm,(3.5,GY1-.45,.90),(3.72,GY1-.40,.93),.004); addbox(bm,(3.48,GY1-.5,.90),(3.52,GY1-.34,.95),.006); lathe(bm,[(.90,0),(.90,.06),(1.08,.06),(1.09,.02),(1.13,.018),(1.13,0)],14,tr(3.05,GY1-.35,0)); finish(bm,'perkakas','rust','shed',smooth=40); sign('sign_genset',.42,.52,tr(2.15,14.19,1.75,0,1.4,0),.004,'hall')
# ---- the way down to the track
x0,ya,yb,x1=ST; n=5; many('tangga','peron','concrete',[((x0+(x1-x0)*k/n,ya,-.95),(x0+(x1-x0)*(k+1)/n,yb,-.85+.85*(k+.5)/n+.0)) for k in range(n)],.012); many('tangga_dinding','peron','concrete',[((x0,ya-.10,-.95),(x1,ya,-.002)),((x0,yb,-.95),(x1,yb+.10,-.002)),((x1,ya-.1,-.95),(x1+.10,yb+.1,-.002))],.006)
z=dyn('palang',(x1+.06,ya+.02,.0),open=-168); many('palang_tiang','peron','rust',[((x1+.03,ya-.06,0),(x1+.09,ya+.0,1.0)),((x1+.03,yb,0),(x1+.09,yb+.06,1.0))],.006); many('palang_lengan',z,'white_enamel',[((-.022,.02,.84),(.022,1.15,.92)),((-.018,.02,.42),(.018,1.15,.47))],.004); many('palang_merah',z,'carriage',[((-.024,.18+k*.36,.838),(.024,.36+k*.36,.922)) for k in range(3)],.003)
# ---- the carriage, hollow, with steps up to its doors
CX0,CX1,CY0,CY1,ZF=-9.25,-6.55,1.2,18.7,.35; DA,DB=(1.75,2.55),(17.35,18.15); wy=np.arange(CY0+1.6,CY1-1.6,1.18); bm=bmesh.new(); mats=['carriage','carriage_cream','black','rust']
def cb(lo,hi,mi,bev=0,M=None): n0=set(bm.faces); addbox(bm,lo,hi,bev,M); [setattr(f,'material_index',mi) for f in bm.faces if f not in n0]
t=.05
def side(x,doors):      # lower panel, posts between the windows, upper panel; gaps where the doors are
    a,b=(x-t,x) if x==CX1 else (x,x+t); segs=[]; y=CY0
    for d in doors: segs.append((y,d[0])); y=d[1]
    segs.append((y,CY1))
    for s0,s1 in segs:
        cb((a,s0,ZF-.02),(b,s1,ZF+.95),0,.0); cb((a,s0,ZF+1.75),(b,s1,ZF+2.35),0,.0); prev=s0
        for w in [w for w in wy if s0+.1<w and w+.88<s1-.05]: cb((a,prev,ZF+.95),(b,w,ZF+1.75),1); prev=w+.88; cb((a+.015,w+.42,ZF+.95),(b-.015,w+.46,ZF+1.75),3)
        cb((a,prev,ZF+.95),(b,s1,ZF+1.75),1); e=(x-.004,x+.014) if x==CX1 else (x-.014,x+.004); cb((e[0],s0+.02,ZF+.86),(e[1],s1-.02,ZF+.92),3,.003)
    for d in doors: cb((a,d[0],ZF+2.02),(b,d[1],ZF+2.35),0); 
side(CX1,[DA,DB]); side(CX0,[]); [cb((CX0,y,ZF-.02),(CX1,y+t,ZF+2.35),0) for y in(CY0,CY1-t)]
for k in range(14):
    a0,a1=math.pi*k/14,math.pi*(k+1)/14; xc=(CX0+CX1)/2; rw=(CX1-CX0)/2+.05; v=[bm.verts.new((xc+rw*math.cos(a),y,ZF+2.33+.42*math.sin(a))) for a in(a0,a1) for y in(CY0-.1,CY1+.1)]; f=bm.faces.new((v[0],v[1],v[3],v[2])); f.material_index=3; f.smooth=True
for by in(CY0+2.6,CY1-2.6):
    cb((CX0+.35,by-1.2,-.30),(CX1-.35,by+1.2,-.02),2,.02)
    for wy_ in(by-.85,by+.85):
        for xx in(-7.85-.5335,-7.85+.5335): n0=set(bm.faces); lathe(bm,[(-.06,.40),(.05,.40),(.06,.44),(.075,.44),(.075,0),(-.06,0)],28,tr(xx,wy_,-.23,0,90,0)); [setattr(f,'material_index',3) for f in bm.faces if f not in n0]
cb((CX0+.2,CY0-.05,.05),(CX1-.2,CY1+.05,ZF-.03),2,.02)
def close(bm,name,cl,recalc=True):
    if recalc: bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    boxuv(bm,2.0); bm.normal_update(); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); [me.materials.append(mat(k)) for k in mats]; me.set_sharp_from_angle(angle=D2(40)); coll(cl).objects.link(bpy.data.objects.new(name,me))
close(bm,'gerbong','yard')
IX0_,IX1_=CX0+t+.012,CX1-t-.012; AX=(CX0+CX1)/2; IY0_,IY1_=CY0+t,CY1-t; PT=15.35      # inside: lining, floor, ceiling, partition of the guard's compartment
def rect(name,zone,m,L):
    bm=bmesh.new()
    for p0,du,dv,nu,nv in L: p0,du,dv=map(Vector,(p0,du,dv)); g_=[[bm.verts.new(p0+du*(i/nu)+dv*(j/nv)) for i in range(nu+1)] for j in range(nv+1)]; [bm.faces.new((g_[j][i],g_[j][i+1],g_[j+1][i+1],g_[j+1][i])) for j in range(nv) for i in range(nu)]
    return finish(bm,name,m,zone,uvoff=False)
rect('gerbong_lantai','car','wood_dark',[((IX0_,IY0_,ZF+.004),(IX1_-IX0_,0,0),(0,IY1_-IY0_,0),6,40)])
a=np.linspace(0,math.pi,9); R=(IX1_-IX0_)/2; bm=bmesh.new(); ys=np.linspace(IY0_,IY1_,36); g_=[[bm.verts.new((AX+R*math.cos(q),y,ZF+2.20+.30*math.sin(q))) for y in ys] for q in a]
for i in range(8):
    for j in range(35): f=bm.faces.new((g_[i][j],g_[i][j+1],g_[i+1][j+1],g_[i+1][j])); f.normal_update(); f.normal.z>0 and f.normal_flip()
finish(bm,'gerbong_plafon','carriage_cream','car',smooth=60)
def lining(x,sg,doors):      # inner skin of a side wall; sg: direction it faces
    lo=[]; hi=[]; y=IY0_; segs=[]
    for d in doors: segs.append((y,d[0]-.02)); y=d[1]+.02
    segs.append((y,IY1_)); q=lambda y0,y1,z0,z1:((x,y0 if sg>0 else y1,z0),(0,(y1-y0) if sg>0 else (y0-y1),0),(0,0,z1-z0),max(1,int((y1-y0)/.45)),max(1,int((z1-z0)/.45)))
    for s0,s1 in segs:
        lo.append(q(s0,s1,ZF,ZF+.95)); hi.append(q(s0,s1,ZF+1.75,ZF+2.22)); prev=s0
        for w in [w for w in wy if s0+.1<w and w+.88<s1-.05]: hi.append(q(prev,w,ZF+.95,ZF+1.75)); prev=w+.88
        hi.append(q(prev,s1,ZF+.95,ZF+1.75))
    for d in doors: hi.append(q(d[0]-.02,d[1]+.02,ZF+2.02,ZF+2.22))
    return lo,hi
lA,hA=lining(IX1_,-1,[DA,DB]); lB,hB=lining(IX0_,1,[]); ends=[((IX1_,IY0_+.01,ZF),(IX0_-IX1_,0,0),(0,0,2.45),4,5),((IX0_,IY1_-.01,ZF),(IX1_-IX0_,0,0),(0,0,2.45),4,5)]; rect('gerbong_bawah','car','wood_paint',lA+lB); rect('gerbong_atas','car','carriage_cream',hA+hB+ends)
many('gerbong_sekat','car','wood_paint',[((IX0_,PT,ZF),(AX-.36,PT+.05,ZF+2.42)),((AX+.36,PT,ZF),(IX1_,PT+.05,ZF+2.42)),((AX-.36,PT,ZF+1.95),(AX+.36,PT+.05,ZF+2.47))],.003); many('gerbong_kusen','car','wood_dark',[((AX-.40,PT-.02,ZF),(AX-.35,PT+.07,ZF+1.98)),((AX+.35,PT-.02,ZF),(AX+.40,PT+.07,ZF+1.98)),((AX-.40,PT-.02,ZF+1.95),(AX+.40,PT+.07,ZF+2.0))]+[((AX+s*.95-.015,y0_,ZF+1.70),(AX+s*.95+.015,y0_+1.16,ZF+1.73)) for s in(-1,1) for y0_ in np.arange(3.0,15,1.2)],.004)
L=[]; bw=.92      # slatted seats back to back, luggage racks
for k,y in enumerate(np.arange(3.35,15.0,1.62)):
    for s in(-1,1):
        x0_,x1_=(IX0_,IX0_+bw) if s<0 else (IX1_-bw,IX1_)
        if (k,s) in((3,1),): continue
        L+=[((x0_,y-.025,ZF+.45),(x1_,y+.025,ZF+1.12))]
        for d in(-1,1): L+=[((x0_,min(y+d*(.07+j*.095),y+d*(.145+j*.095)),ZF+.42),(x1_,max(y+d*(.07+j*.095),y+d*(.145+j*.095)),ZF+.445)) for j in range(4)]
        xe=x1_-.05 if s<0 else x0_; L+=[((xe,y-.43,ZF),(xe+.05,y-.38,ZF+.42)),((xe,y+.38,ZF),(xe+.05,y+.43,ZF+.42)),((xe,y-.03,ZF),(xe+.05,y+.03,ZF+1.16)),((xe,y-.43,ZF+.36),(xe+.05,y+.43,ZF+.42))]; wall(x0_,y-.46,ZF-1,x1_,y+.46,ZF+1.16)
many('gerbong_kursi','car','wood_bench',L,.0025); many('gerbong_kursi_roboh','car','wood_bench',[((-.45,-.4+j*.095,0),(.45,-.33+j*.095,.024)) for j in range(8)]+[((-.45,-.03,.02),(.45,.02,.6))],.003,M=tr(AX+.88,8.2,ZF+.25,-62,8,14)); wall(AX+.42,7.75,ZF-1,IX1_,8.7,ZF+1)
bm=bmesh.new()
for s in(-1,1):
    for j in range(4): x=AX+s*(1.24-j*.09); tube(bm,[(x,3.0,ZF+1.72),(x,15.2,ZF+1.72)],.008,5)
for y in np.arange(3.2,15.2,.8): tube(bm,[(AX+.30,y,ZF+2.42),(AX+.30,y,ZF+2.02)],.006,4); tube(bm,[(AX+.30+.055*math.cos(q),y,ZF+1.96+.06*math.sin(q)) for q in np.linspace(0,2*math.pi,9)],.006,4)
finish(bm,'gerbong_rak','rust','car',smooth=50); many('koper','car','carriage',[((IX0_+.02,6.2,ZF+1.735),(IX0_+.42,6.85,ZF+1.93)),((IX1_-.40,11.3,ZF+1.735),(IX1_-.03,11.75,ZF+1.96)),((AX-.62,12.55,ZF),(AX-.36,13.05,ZF+.42))],.02); bm=bmesh.new()
for i in range(40): a_,b_=rng.uniform(.04,.10),rng.uniform(.05,.13); M=tr(rng.uniform(IX0_+.1,IX1_-.1),rng.uniform(1.6,18.2),ZF+.012,rng.normal(0,3),rng.normal(0,3),rng.uniform(0,360)); bm.faces.new([bm.verts.new(M@Vector(p)) for p in((-a_,-b_,0),(a_,-b_,.004),(a_,b_,0),(-a_,b_,.006))])
finish(bm,'kertas_gerbong','paper','car')
# guard's compartment: bunk, folding table, lantern, coat hook with the whistle
many('kondektur','car','wood_bench',[((IX0_,16.6,ZF+.40),(IX0_+.72,18.45,ZF+.45)),((IX0_+.66,16.62,ZF),(IX0_+.72,16.70,ZF+.40)),((IX0_+.66,18.35,ZF),(IX0_+.72,18.43,ZF+.40)),((IX1_-.55,15.75,ZF+.72),(IX1_,16.75,ZF+.755)),((IX1_-.52,15.78,ZF),(IX1_-.47,15.83,ZF+.72)),((IX1_-.52,16.67,ZF),(IX1_-.47,16.72,ZF+.72))],.006); wall(IX0_,16.55,ZF-1,IX0_+.74,CY1,ZF+.8); wall(IX1_-.57,15.70,ZF-1,IX1_,16.80,ZF+.85)
lx,ly,lz=IX1_-.28,16.1,ZF+.757; bm=bmesh.new(); lathe(bm,[(0,0),(0,.075),(.05,.08),(.06,.05),(.075,.045)],16,tr(lx,ly,lz)); lathe(bm,[(.205,.045),(.215,.06),(.235,.05),(.26,.022),(.27,0)],16,tr(lx,ly,lz)); [tube(bm,[(lx+.062*math.cos(q),ly+.062*math.sin(q),lz+.05),(lx+.062*math.cos(q),ly+.062*math.sin(q),lz+.22)],.004,5) for q in np.arange(4)*math.pi/2]; tube(bm,[(lx-.06,ly,lz+.20),(lx-.045,ly,lz+.31),(lx+.045,ly,lz+.31),(lx+.06,ly,lz+.20)],.004,5); finish(bm,'lentera','rust','car',smooth=50); bm=bmesh.new(); lathe(bm,[(.085,0),(.09,.012),(.115,.017),(.15,.009),(.175,0)],10,tr(lx,ly,lz)); finish(bm,'bola_lentera','lamp_glow','car',smooth=60)
many('gantung_peluit','car','wood_dark',[((AX+.55,PT+.05,ZF+1.50),(AX+1.05,PT+.07,ZF+1.60))]); z=dyn('peluit',(AX+.72,PT+.10,ZF+1.52)); bm=bmesh.new(); tube(bm,[(0,-.02,.02),(.012,.0,-.05),(.0,.004,-.17)],.003,5); tube(bm,[(0,-.02,.02),(-.012,.0,-.05),(-.0,.004,-.17)],.003,5); finish(bm,'peluit_tali','black',z); bm=bmesh.new(); lathe(bm,[(-.011,0),(-.011,.017),(.011,.017),(.011,0)],14,tr(0,.01,-.19,0,90)); addbox(bm,(-.009,.008,-.182),(.009,.055,-.170),.002); finish(bm,'peluit_logam','rust',z,smooth=50)
for k,d in enumerate((DA,DB)): many(f'tangga_gerbong_{k}','yard','wood_dark',[((CX1+.02+.165*j,d[0]-.08,-.93),(CX1+.02+.165*(j+1),d[1]+.08,ZF-.24*(j+.5))) for j in range(5)],.008)
z=dyn('pintu_gerbong',(CX1-.03,DA[0]+.01,ZF),90,open=184,size=leaf_(.78,2.0)); many('pintu_gerbong',z,'carriage',[((0,-.018,0),(.78,.018,1.0)),((0,-.018,1.0),(.14,.018,1.62)),((.64,-.018,1.0),(.78,.018,1.62)),((0,-.018,1.62),(.78,.018,2.0))],.004)
# ---- doors, gate halves, dispatch board
# 'open' = where the leaf ends up, folded back against the wall of the room it opens into
z=dyn('pintu_hall',(6.835,3.17,.0),90,open=-70,size=leaf_(.96,2.27)); panelled('pintu_hall',.96,2.27,z); z=dyn('pintu_loket',(6.615,-3.28,.0),90,open=252,size=leaf_(.86,2.12)); panelled('pintu_loket',.86,2.12,z); z=dyn('pintu_kantor',(7.07,-6.085,.0),0,open=-162,size=leaf_(.86,2.17)); panelled('pintu_kantor',.86,2.17,z)
for k,(y,r) in enumerate(((-11.14,90),(-10.06,-90))): z=dyn(f'pintu_peron_{k}',(3.375,y,.01),r,open=r+(150 if r>0 else -150),size=leaf_(.535,2.42)); leaf(f'pintu_peron_{k}',.535,2.42,None,z)
R_=np.load(O+'rooms.npz')
def raw(prop,name,m,V,N,UV,T): RAW.append((prop,name,m,V,N,UV,T))
RAW=[]; from_rooms={str(b):(str(r),str(m)) for r,b,z_,m in R_['parts']}; r,m=from_rooms['gate_iron']; V,N,UV,T=[R_[r+k] for k in('/V','/N','/UV','/T')]
for name,hx,sel in(('gerbang_kiri',-.56,lambda c:c[:,0]<.545),('gerbang_kanan',1.66,lambda c:c[:,0]>.555)):
    top_=V[:,2]>2.775; tt=T[sel(V[T].mean(1))&~top_[T].any(1)]; u,i=np.unique(tt,return_inverse=True); dyn(name,(hx,-14.93,0),open=-104 if hx<0 else 104,size=[0,-.03,0,1.1,.03,2.75] if hx<0 else [-1.1,-.03,0,0,.03,2.75]); raw(name,name,m,V[u]-[hx,-14.93,0],N[u],UV[u],i.reshape(-1,3))
tt=T[(V[:,2]>2.775)[T].all(1)]; u,i=np.unique(tt,return_inverse=True); RAW.append(('peron','gate_lintel',m,V[u],N[u],UV[u],i.reshape(-1,3))); r,m=from_rooms['gate_chain']; dyn('rantai',(.55,-14.87,1.15)); raw('rantai','rantai',m,R_[r+'/V']-[.55,-14.87,1.15],R_[r+'/N'],R_[r+'/UV'],R_[r+'/T'])
def disc(name,zone,M=None):
    bm=bmesh.new(); lathe(bm,[(-.004,0),(-.004,.105),(.004,.105),(.004,0)],36,tr(0,0,0,90)); finish(bm,name+'_putih','white_enamel',zone,M,smooth=40); bm=bmesh.new(); lathe(bm,[(-.005,.104),(-.005,.142),(.005,.142),(.005,.104),(-.005,.104)],36,tr(0,0,0,90)); finish(bm,name+'_hijau','papan_hijau',zone,M,smooth=40); bm=bmesh.new(); lathe(bm,[(-.36,0),(-.36,.013),(-.13,.011),(-.13,0)],12); finish(bm,name+'_gagang','wood_bench',zone,M,smooth=50)
bm=bmesh.new(); lathe(bm,[(0,.24),(.004,.245),(.004,.335),(0,.34)],40,tr(0,0,0,0,-90)); finish(bm,'tanda','white_enamel',dyn('tanda',(-1.30,-2.90,.001)),smooth=None); bm=bmesh.new(); addbox(bm,(-.10,-.035,.0),(.10,.035,.004),.0); addbox(bm,(-.035,-.10,.0),(.035,.10,.004),.0); finish(bm,'tanda_silang','white_enamel','prop.tanda',smooth=None)      # where the station master stands to send a train off
# ---- the road behind the gate: wet ground, a low wall, a street lamp far enough away to be only a promise
road=lambda x,y:Vector((x,y,-.03-.10*min(1,max(0,(-15.4-y)/3))+.05*fbm(x,y,3.,.35)*min(1,max(0,(-15.6-y)))-.03*math.exp(-((abs(x-.4)-.8)/.22)**2)*min(1,max(0,(-16-y)/2)))); grid('jalan',np.linspace(-9,11,41),np.concatenate([np.linspace(-15.02,-24,31),np.linspace(-25,-52,19)])[::-1],road,'ground','yard')
# ---- and the land goes on under and behind all of it, until the haze takes it
far_=np.array([-120,-90,-68,-52,-40,-32,-25,-19,-14.5,-11.6,-9,-4,1,6,11,14.5,19,25,32,40,52,68,90,120.]); land=lambda x,y:Vector((x,y,-1.30+1.06*min(1,max(0,(-15.2-y)/5))*(1 if x>-7.5 else min(1,max(0,(-17-y)/8)))+.35*min(1,max(0,(abs(x)-30)/40))+.25*fbm(x,y,4,.05))); grid('tanah_jauh',far_,np.array([-130,-95,-70,-56,-46,-38,-32,-27,-23,-20,-17.5,-15.6,-15.15,-10,-4,3,10,17,24,31,38,46,56,70,95,140.]),land,'ground','yard')
slope=lambda x,y:Vector((x,y,-.95+max(0,(-11.6-x))*.16+.25*fbm(x,y,3,.35))); xs_=np.linspace(-38,-11.2,14); grid('tanah_jauh_s',xs_,np.array([-95,-80,-68,-58,-50,-44,-38,-33,-29,-26,-23,-20.]),slope,'ground','yard'); grid('tanah_jauh_u',xs_,np.array([60,66,74,84,96,110.]),slope,'ground','yard')      # the bank along the track, on both ends
for s,x in((-1,-3.3),(1,4.6)): many(f'jalan_tembok_{(s+1)//2}','yard','wall_ext',[((x-.11,y0-3.4,-.3),(x+.11,y0,1.15+.05*math.sin(y0*7))) for y0 in(-15.2,-18.8,-22.4,-26.0)]+[((x-.17,y0-.22,-.3),(x+.17,y0+.12,1.42)) for y0 in(-18.7,-22.3,-25.9,-29.5)],.012)
bm=bmesh.new(); tube(bm,[(3.4,-23.,-.3),(3.4,-23.,3.9),(3.25,-23.,4.35),(2.7,-23.,4.55),(2.2,-23.,4.52)],[.06,.045,.035,.028,.024],8); finish(bm,'jalan_tiang','rust','yard',smooth=50); lamp('jalan','yard',2.2,-23.,4.53,.22,.19)
SIZE['papan_hijau']=1.; disc('papan',dyn('papan',(XA+.075,-8.9,1.40),90)); disc('papan_tangan',dyn('papan_tangan',(0,0,0),hidden=True))
def cell(name,at): bm=bmesh.new(); z=dyn(name,at); [lathe(bm,[(0,0),(0,.0165),(.056,.0165),(.056,0)],14,tr(s*.018,0,0)) for s in(-1,1)]; finish(bm,name+'_badan','carriage_cream',z,smooth=50); bm=bmesh.new(); [lathe(bm,[(.056,0),(.056,.0168),(.060,.0165),(.060,.006),(.064,.006),(.064,0)],14,tr(s*.018,0,0)) for s in(-1,1)]; finish(bm,name+'_ujung','rust',z,smooth=50)
cell('baterai_1',(XA+.30,-4.75,.98)); cell('baterai_2',(3.35,GY1-.30,.90)); cell('baterai_3',(6.75,-9.35,.787)); cell('baterai_4',(AX+.80,11.62,ZF+.447))
def note(name,at,rz): bm=bmesh.new(); addbox(bm,(-.075,-.105,0),(.075,.105,.0025),0); finish(bm,name,'paper',dyn(name,at,rz),smooth=None)
note('catatan_1',(XA+.33,-3.35,.982),14); note('catatan_2',(2.95,GY1-.42,.902),-20); note('catatan_3',(IX1_-.20,16.52,ZF+.757),30)
# ---- the last train: one locomotive, one carriage used three times.  Modelled round the middle of the track, front end at y=0, running towards +y
RX=-4.35; z=dyn('kereta_loko',(RX,0,0),hidden=True); hw=1.36
def ring_(bm,P0,P1): v=[bm.verts.new(p) for p in P0]+[bm.verts.new(p) for p in P1]; n=len(P0); [bm.faces.new((v[i],v[(i+1)%n],v[n+(i+1)%n],v[n+i])) for i in range(n)]
sec=lambda k,h:[(-hw*k,.30),(-hw*k,.30+h*.80),(-hw*k*.82,.30+h*.95),(-hw*k*.4,.30+h),(hw*k*.4,.30+h),(hw*k*.82,.30+h*.95),(hw*k,.30+h*.80),(hw*k,.30)]
bm=bmesh.new(); L_=[(0,.90,2.25),(-.55,.985,2.62),(-1.2,1.,2.72),(-13.2,1.,2.72),(-13.7,.96,2.6)]
for (y0,k0,h0),(y1,k1,h1) in zip(L_,L_[1:]): ring_(bm,[(x,y0,z_) for x,z_ in sec(k0,h0)],[(x,y1,z_) for x,z_ in sec(k1,h1)])
for (y,k,h) in(L_[0],L_[-1]): bm.faces.new([bm.verts.new((x,y,z_)) for x,z_ in sec(k,h)])
bmesh.ops.recalc_face_normals(bm,faces=bm.faces); finish(bm,'loko_badan','carriage',z,smooth=35)
many('loko_garis','%s'%z,'carriage_cream',[((s*hw-.012,-13.2,1.05),(s*hw+.012,-1.2,1.32)) for s in(-1,1)]+[((-hw*.9,.0,1.05),(hw*.9,.012,1.30))],.0); many('loko_bawah',z,'black',[((-1.2,-12.9,-.25),(1.2,-.5,.32)),((-1.25,-.35,-.42),(1.25,.05,.30))]+[((-.72,y-1.7,-.55),(.72,y+1.7,-.10)) for y in(-3.2,-10.6)]+[((s*hw-.02,-9.6+k*.8,1.5),(s*hw+.03,-9.05+k*.8,2.2)) for s in(-1,1) for k in range(7)],.02)
many('loko_kaca',z,'glass',[((-hw*.80,-.42,1.86),(-.06,-.02,2.42)),((.06,-.42,1.86),(hw*.80,-.02,2.42))]+[((s*hw*1.0-.03,-1.75,1.72),(s*hw*1.0+.03,-1.15,2.32)) for s in(-1,1)],.0)
bm=bmesh.new(); [lathe(bm,[(0,0),(0,.13),(.05,.13),(.06,.10),(.06,0)],20,tr(x,.0,zz,-90)) for x,zz in((0,2.66),(-.92,.78),(.92,.78))]; finish(bm,'lampu_depan','lamp_glow',z,smooth=50)
z=dyn('kereta_gerbong',(RX,-30,0),hidden=True); GL=15.2; bm=bmesh.new(); win=[(-GL+1.9+k*1.42,-GL+1.9+k*1.42+.96) for k in range(8)]; dr=[(-GL+.55,-GL+1.35),(-1.35,-.55)]
for s in(-1,1):
    x0_,x1_=sorted((s*hw,s*(hw-.05))); ys_=[-GL]+[q for w in win for q in w]+[0]; addbox(bm,(x0_,-GL,-.02+.30),(x1_,0,1.22)); addbox(bm,(x0_,-GL,1.98),(x1_,0,2.72)); [addbox(bm,(x0_,a,1.22),(x1_,b,1.98)) for a,b in zip(ys_[::2],ys_[1::2])]
[addbox(bm,(-hw,y-.05 if y==0 else y,.28),(hw,y if y==0 else y+.05,2.72)) for y in(0,-GL)]; ring_(bm,[(x,-GL-.05,z_+.55) for x,z_ in sec(1.02,2.55)[1:7]],[(x,.05,z_+.55) for x,z_ in sec(1.02,2.55)[1:7]]); finish(bm,'kg_badan','carriage',z,smooth=30)
many('kg_garis',z,'carriage_cream',[((s*hw-.012,-GL+.02,.98),(s*hw+.012,-.02,1.18)) for s in(-1,1)],0); many('kg_bawah',z,'black',[((-1.2,-GL+.3,-.12),(1.2,-.3,.28))]+[((-.72,y-1.3,-.55),(.72,y+1.3,-.10)) for y in(-2.6,-GL+2.6)],.02)
bm=bmesh.new(); addbox(bm,(-hw+.10,-GL+.1,1.10),(hw-.10,-.1,2.05)); finish(bm,'jendela_kereta','lamp_glow',z)
bm=bmesh.new()      # whoever rides in it
for s in(-1,1):
    for k,(a,b) in enumerate(win):
        for q in range(2):
            if rng.uniform()<.72: cx=a+(.26+.46*q)+rng.normal(0,.04); hh=1.52+rng.uniform(-.05,.16); X=s*(hw-.075); w_=rng.uniform(.92,1.08); cap=rng.uniform()<.3; P=[(-.215,1.1),(-.212,hh-.17),(-.195,hh-.115),(-.155,hh-.07),(-.085,hh-.04),(-.052,hh-.01),(-.05,hh+.03)]+([(-.088*math.sin(t),hh+.125-.118*math.cos(t)) for t in np.linspace(.62,2*math.pi-.62,17)] if not cap else [(-.088*math.sin(t),hh+.125-.118*math.cos(t)) for t in np.linspace(.62,1.75,6)]+[(-.092,hh+.17),(-.086,hh+.255),(.086,hh+.255),(.092,hh+.17)]+[(.088*math.sin(t),hh+.125-.118*math.cos(t)) for t in np.linspace(1.75,.62,6)])+[(.05,hh+.03),(.052,hh-.01),(.085,hh-.04),(.155,hh-.07),(.195,hh-.115),(.212,hh-.17),(.215,1.1)]; P=[(u*w_,v) for u,v in P]; f=bm.faces.new([bm.verts.new((X,cx+u*s,v)) for u,v in P]); f.normal_update(); f.normal.x*s<0 and f.normal_flip()
finish(bm,'penumpang','black',z)
# ---- flatten
dg=bpy.context.evaluated_depsgraph_get(); out={}; parts=[]
for c in bpy.data.collections:
    for o in c.objects:
        me=o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); M=np.array(o.matrix_world); nl=len(me.loops); V=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',V); V=V.reshape(-1,3)@M[:3,:3].T+M[:3,3]; N=np.zeros(nl*3,np.float32); me.corner_normals.foreach_get('vector',N); N=N.reshape(-1,3)@np.linalg.inv(M[:3,:3]); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; uv=np.zeros(nl*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); lv=np.zeros(nl,int); me.loops.foreach_get('vertex_index',lv); T=np.zeros(len(me.loop_triangles)*3,int); me.loop_triangles.foreach_get('loops',T); T=T.reshape(-1,3); mi=np.zeros(len(T),int); me.loop_triangles.foreach_get('material_index',mi)
        for k in np.unique(mi):
            t_=T[mi==k]; key=np.c_[lv[t_.ravel()],np.round(N[t_.ravel()]*200),np.round(uv[t_.ravel()]*8192)].astype(np.int64); _,f,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); L=t_.ravel()[f]; q=f'c{len(parts)}'; out[q+'/V']=V[lv[L]].astype(np.float32); out[q+'/N']=N[L]; out[q+'/UV']=uv[L]; out[q+'/T']=inv.reshape(-1,3).astype(np.int32); m=o.material_slots[k].material.name; kind='map' if o.name in MAPS else 'glow' if m=='lamp_glow' else 'vert'; parts.append((q,o.name,c.name,m,kind))
for z,n,m,V,N,UV,T in RAW: q=f'c{len(parts)}'; out[q+'/V'],out[q+'/N'],out[q+'/UV'],out[q+'/T']=V.astype(np.float32),N.astype(np.float32),UV.astype(np.float32),T.astype(np.int32); parts.append((q,n,z if z=='peron' else 'prop.'+z,m,'vert'))
np.savez(O+'chapter.npz',parts=np.array(parts),maps=json.dumps(MAPS),**out)
# ---- what the player bumps into.  Boxes: x0 y0 z0 x1 y1 z1
C=json.load(open(O+'collision.json')); old=[b for b in C['box'] if b not in([3.40,-15,0,3.7,2.2,4],[-2.75,-15,0,-2.18,2.6,3],[6.58,2.4,0,6.9,14.3,4],[-1.6,14.18,0,6.8,14.5,4],[-2.6,-15.1,0,3.7,-14.75,3.0])]; Z=4.; J['hides']=[[-1.72,2.22,-.2,-.30,2.33,4.9],[1.40,2.22,-.2,6.6,2.33,4.9],[-.30,2.22,3.10,1.40,2.33,4.9]]; nb0=len(J['box'])
wall(-2.6,-15.1,0,-.56,-14.75,3); wall(1.66,-15.1,0,3.7,-14.75,3); wall(-2.6,-15.1,2.8,3.7,-14.75,4.4); wall(-7,-15.3,-1.2,-2.6,-15.0,4)
wall(3.40,-15,0,3.64,-11.2,Z); wall(3.40,-10.0,0,3.64,-7.6,Z); wall(3.40,-7.6,0,3.64,-6.5,Z); wall(3.40,-6.5,0,3.64,-4.6,Z); wall(3.40,-4.6,0,3.64,-3.4,1.05); wall(3.40,-4.6,2.05,3.64,-3.4,Z); wall(3.40,-3.4,0,3.64,2.2,Z); wall(3.40,-11.2,2.5,3.64,-10,Z)      # platform wall
wall(3.6,2.15,0,6.8,2.42,Z)      # hall, south-east
wall(6.6,2.4,0,6.8,3.1,Z); wall(6.6,4.2,0,6.8,14.3,Z); wall(6.6,3.1,2.35,6.8,4.2,Z)      # hall, east
wall(-1.6,14.2,0,.2,14.44,Z); wall(1.8,14.2,0,6.8,14.44,Z); wall(.2,14.2,2.5,1.8,14.44,Z); wall(.16,14.28,0,.60,15.0,2.4)      # hall, back
wall(XD,Y0-.2,0,XD+.2,Y3+.2,Z); wall(XC,Y3,0,XD,Y3+.2,Z); wall(XB,Y2,0,XC,-3.35,Z); wall(XB,-2.35,0,XC,3.1,Z); wall(XB,-3.35,2.2,XC,-2.35,Z); wall(3.64,-1.9,0,XC,-1.7,Z); wall(XA,Y1,0,7.0,Y2,Z); wall(8.0,Y1,0,XD,Y2,Z); wall(7.0,Y1,2.25,8.0,Y2,Z); wall(XA,Y0-.2,0,XD,Y0,Z); wall(XA,Y0,ZC,XD+.2,Y3+.2,ZC+.3)
wall(GX0-.2,GY0,0,GX0,GY1,Z); wall(GX1,GY0,0,GX1+.2,GY1,Z); wall(GX0,GY1,0,GX1,GY1+.2,Z); wall(GX0,GY0,GZ,GX1,GY1,GZ+.3); wall(GX1-.2,PY-.32,1.0,GX1,PY+.8,2)
E0,E1=-1.2,3.2; wall(-2.74,-15,E0,-2.45,ya-.1,-.02); wall(-2.74,yb+.1,E0,-2.45,20.,-.02)      # platform face, seen from the track
J['edge']=[[-2.75,-15,.02,-2.25,ya-.02,3],[-2.75,yb+.02,.02,-2.25,2.6,3]]; J['edge_open']=[[-1.80,ya-.05,.02,-1.60,yb+.05,3]]      # keeps the player on the platform; the second goes with the bar
wall(ST[0],ya-.25,-1.2,ST[3],ya-.0,.9); wall(ST[0],yb,-1.2,ST[3],yb+.25,.9); wall(-7.0,-9.4,E0,-2.7,-9.2,E1); wall(-7.0,19.6,E0,-2.2,19.8,E1); wall(-7.0,-9.4,E0,-6.8,CY0,E1); wall(-7.0,CY1,E0,-6.8,19.8,E1); wall(-2.5,2.6,.02,-2.2,20,E1)
wall(CX1-.06,CY0,E0,CX1,DA[0],2.8); wall(CX1-.06,DA[1],E0,CX1,DB[0],2.8); wall(CX1-.06,DB[1],E0,CX1,CY1,2.8); wall(CX0,CY0,E0,CX0+.06,CY1,2.8); wall(CX0,CY0-.0,E0,CX1,CY0+.06,2.8); wall(CX0,CY1-.06,E0,CX1,CY1,2.8); wall(CX0,CY0,ZF+2.40,CX1,CY1,ZF+2.7); wall(IX0_,PT,E0,AX-.36,PT+.05,2.8); wall(AX+.36,PT,E0,IX1_,PT+.05,2.8)
for d in(DA,DB): wall(CX1,d[0]-.3,E0,CX1+.85,d[0]-.08,.9); wall(CX1,d[1]+.08,E0,CX1+.85,d[1]+.3,.9)
J['box']=old+J['box']; J['hull']=[dict(h,p=[[q[0],q[1]-TROLLEY] for q in h['p']]) if h['name'].startswith('trolley') else h for h in C['hull'] if h['name']!='hall_back_leaf']
# ground: [x0,y0,x1,y1, height at x0, height at x1], first match wins
J['height']=[[ST[0],ya-.3,ST[3],yb+.3,-.85,0.],[CX1,DA[0]-.3,CX1+.83,DA[1]+.3,ZF,-.85],[CX1,DB[0]-.3,CX1+.83,DB[1]+.3,ZF,-.85],[CX0,CY0,CX1,CY1,ZF,ZF],[-12,-15,ST[0],42,-.85,-.85]]
J['hides']+=[b for b in J['box'][nb0:] if b[2]==0 and b[5]==Z]; J['doors']=dict(pintu_hall=[6.72,3.65,1.1],pintu_loket=[6.735,-2.85,1.1],pintu_kantor=[7.5,-6.0,1.1],pintu_peron=[3.42,-10.6,1.1],palang=[ST[3]+.06,(ya+yb)/2,.9],pintu_gerbong=[CX1-.03,sum(DA)/2,ZF+1.1])
J['floor']=[[ST[3],-60,-.4,40,40,0],[ST[0],-60,-.4,ST[3],ST[1],0],[ST[0],ST[2],-.4,ST[3],40,0],[-40,-60,-1.3,ST[0],60,-.85],[CX0,CY0,ZF-.1,CX1,CY1,ZF]]; J['bars']=dict(palang=[[-1.80,ya-.05,.02,-1.60,yb+.05,3]]); J['lamps']={k:list(v) for k,v in dict(lorong1=(7.5,1.6,ZC-.60),lorong2=(7.5,-4.3,ZC-.60),loket=(5.0,-3.9,ZC-.64),kantor=(5.9,-9.0,ZC-.60),gudang=(1.7,17.2,GZ-.68),hall1=(1.0,4.0,3.62),hall2=(3.6,9.6,3.62),lentera=(lx,ly,lz+.12),jalan=(2.2,-23.,4.31)).items()}; J['car']=[CX0,CY0,CX1,CY1,ZF]
json.dump(J,open(O+'chapter.json','w')); z={}
for q,n,c,m,k in parts: z.setdefault(c,[0,0]); z[c][0]+=len(out[q+'/T']); z[c][1]+=1
print({k:v for k,v in z.items() if not k.startswith('prop')},'props',sum(v[0] for k,v in z.items() if k.startswith('prop')),len(J['props'])); print('boxes',len(J['box']),'station parts',len(sp),'of',len(S['parts']))
