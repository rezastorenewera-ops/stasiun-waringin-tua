"""Stage 7: the abandoned station 'Waringin Tua' (fictional). Everything is modelled here from scratch, in metres.
Explorer stops at the origin facing +Y; doorway plane at y=2.15; track side is -X; station building side is +X.  -> work/station.blend"""
import bpy, bmesh, numpy as np, math, os, sys
from mathutils import Matrix, Vector, noise as mnoise
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=HERE+'/../work'; rng=np.random.default_rng(11)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
SIZE=dict(floor_tile=1.32,concrete=2.4,wall_ext=2.6,wall_int=3.0,brick=2.4,roof_sheet=1.6,steel_green=1.4,rust=1.0,red_paint=1.8,wood_dark=1.5,wood_door=1.1,wood_paint=1.6,floor_int=2.0,ballast=1.1,ground=2.5,sleeper=1.2,rail=.8,black=1.0,glass=1.0,white_enamel=1.0,rooftile=1.8,leaf=1.0,grass=1.0,paper=1.0,wood_bench=1.3,lamp_glow=1.0,tube_glow=1.0,signal_red=1.0,yellow_line=1.0,carriage=2.0,carriage_cream=2.0,cable=1.0,bush=1.0,plaster_chunk=.7)
MATS={}
def mat(n):
    if n not in MATS: MATS[n]=bpy.data.materials.new(n); MATS[n].use_nodes=True
    return MATS[n]
COL={}
def coll(n):
    if n not in COL: COL[n]=bpy.data.collections.new(n); sc.collection.children.link(COL[n])
    return COL[n]
def boxuv(bm,size,off=(0,0)):
    uv=bm.loops.layers.uv.get('uv') or bm.loops.layers.uv.new('uv')
    for f in bm.faces:
        n=f.normal; a=max(range(3),key=lambda i:abs(n[i]))
        for l in f.loops:
            c=l.vert.co; u=(c.y,c.z) if a==0 else (c.x,c.z) if a==1 else (c.x,c.y); l[uv].uv=(u[0]/size+off[0],u[1]/size+off[1])
def finish(bm,name,m,cl,M=None,smooth=None,uv='box',uvoff=True):
    bm.normal_update()
    if uv=='box': boxuv(bm,SIZE[m] if isinstance(m,str) else SIZE[m[0]],(rng.uniform(),rng.uniform()) if uvoff else (0,0))
    me=bpy.data.meshes.new(name); 
    if smooth is not None: [setattr(f,'smooth',True) for f in bm.faces]
    bm.to_mesh(me); bm.free()
    if smooth is not None: me.set_sharp_from_angle(angle=math.radians(smooth))
    for k in ([m] if isinstance(m,str) else m): me.materials.append(mat(k))
    o=bpy.data.objects.new(name,me); coll(cl).objects.link(o)
    if M is not None: o.matrix_world=M
    return o
def tr(x=0,y=0,z=0,rx=0,ry=0,rz=0): return Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Rotation(math.radians(ry),4,'Y')@Matrix.Rotation(math.radians(rx),4,'X')
def addbox(bm,lo,hi,bev=0,M=None,jit=0):
    r=bmesh.ops.create_cube(bm,size=1); v=r['verts']; lo=np.array(lo,float); hi=np.array(hi,float)
    for q in v: q.co=Vector([(q.co[i]+.5)*(hi[i]-lo[i])+lo[i]+(rng.normal(0,jit) if jit else 0) for i in range(3)])
    if bev:
        e=list({e for q in v for e in q.link_edges}); r=bmesh.ops.bevel(bm,geom=e+v,offset=bev,segments=2,profile=.6,affect='EDGES'); v=[q for q in {w for f in r['faces'] for w in f.verts}|{q for q in v if q.is_valid}]
    if M is not None: bmesh.ops.transform(bm,matrix=M,verts=[q for q in v if q.is_valid])
    return v
def box(name,lo,hi,m,cl,bev=.006,M=None,jit=0): bm=bmesh.new(); addbox(bm,lo,hi,bev,None,jit); return finish(bm,name,m,cl,M,smooth=40)
def tube(bm,P,r,n=10,cap=True):
    P=[Vector(p) for p in P]; r=[r]*len(P) if np.isscalar(r) else r; rings=[]; up=Vector((0,0,1))
    for i,p in enumerate(P):
        t=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); s=t.cross(up if abs(t.z)<.95 else Vector((1,0,0))).normalized(); u=s.cross(t); rings.append([bm.verts.new(p+(s*math.cos(a)+u*math.sin(a))*r[i]) for a in np.linspace(0,2*math.pi,n,endpoint=False)])
    for a,b in zip(rings,rings[1:]):
        for k in range(n): bm.faces.new((a[k],a[(k+1)%n],b[(k+1)%n],b[k]))
    if cap: bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
def lathe(bm,prof,n=32,M=None):
    rings=[[bm.verts.new((r*math.cos(a),r*math.sin(a),z)) for a in np.linspace(0,2*math.pi,n,endpoint=False)] for z,r in prof]; vs=[v for r in rings for v in r]
    for a,b in zip(rings,rings[1:]):
        for k in range(n): bm.faces.new((a[k],a[(k+1)%n],b[(k+1)%n],b[k]))
    if M is not None: bmesh.ops.transform(bm,matrix=M,verts=vs)
def grid(name,x,y,fn,m,cl,smooth=60):
    bm=bmesh.new(); vs=[[bm.verts.new(fn(a,b)) for a in x] for b in y]
    for j in range(len(y)-1):
        for i in range(len(x)-1): bm.faces.new((vs[j][i],vs[j][i+1],vs[j+1][i+1],vs[j+1][i]))
    return finish(bm,name,m,cl,smooth=smooth,uvoff=False)
fbm=lambda x,y,z=0.,s=1.,o=4: mnoise.fractal(Vector((x*s,y*s,z)),1.,2.,o)
# ------------------------------------------------------------ platform
PX0,PX1,WY=-2.7,3.4,2.15
def fz(x,y): return Vector((x,y,0))
grid('floor_platform',np.linspace(PX0+.42,PX1,26),np.linspace(-15,WY,60),fz,'floor_tile','static')
grid('floor_platform_far',np.linspace(PX0+.42,-1.75,5),np.linspace(WY,30,60),fz,'floor_tile','static')
for i,y in enumerate(np.arange(-15,30,1.05)):
    dz=rng.normal(0,.004); box(f'coping_{i}',(PX0-.03,y+.006,-.16),(PX0+.42,y+1.044,.0+dz),'concrete','static',.018,jit=.003)
bm=bmesh.new()
for y in np.arange(-15,30,.5):
    if rng.uniform()<.86: addbox(bm,(PX0+.17,y+rng.uniform(0,.04),.0045),(PX0+.27,y+.5-rng.uniform(0,.06),.0062))
finish(bm,'yellow_line','yellow_line','static')
box('platform_face',(PX0+.02,-15,-.95),(PX0+.3,30,-.15),'concrete','static',0)
# ------------------------------------------------------------ track bed, rails, sleepers
def bed(x,y): return Vector((x,y,-.84+.05*fbm(x,y,0,1.7)-.10*max(0,min(1,(abs(abs(x+6.1)-1.75)-1.35)/.8))*1.0))
grid('ballast',np.linspace(-11.5,PX0+.1,70),np.linspace(-15,42,200),bed,'ballast','static')
for tn,(cx,y0,y1) in enumerate(((-4.35,-15,42),(-7.85,-15,42))):
    bm=bmesh.new()
    for y in np.arange(y0,y1,.66): addbox(bm,(cx-.95,y-.1+rng.normal(0,.01),-.90),(cx+.95,y+.1+rng.normal(0,.01),-.765+rng.normal(0,.006)),.012,jit=.004)
    finish(bm,f'sleepers_{tn}','sleeper','static')
    for s in (-1,1):
        x=cx+s*.5335; prof=[(-.06,0),(-.06,.012),(-.012,.026),(-.010,.095),(-.034,.105),(-.034,.128),(-.028,.134),(.028,.134),(.034,.128),(.034,.105),(.010,.095),(.012,.026),(.06,.012),(.06,0)]; bm=bmesh.new(); a=[bm.verts.new((x+p,y0,-.765+q)) for p,q in prof]; b=[bm.verts.new((x+p,y1,-.765+q)) for p,q in prof]
        for k in range(len(prof)): j=(k+1)%len(prof); bm.faces.new((a[k],a[j],b[j],b[k]))
        finish(bm,f'rail_{tn}{s}','rail','static',smooth=30)
# loose stones give the ballast a real silhouette
bm=bmesh.new()
for i in range(2600):
    x=rng.uniform(-9.6,PX0-.05); y=-9+rng.beta(1.1,2.2)*34; r=rng.uniform(.018,.042); z=bed(x,y).z; r_=bmesh.ops.create_icosphere(bm,subdivisions=1,radius=r); M=tr(x,y,z+r*.25,rng.uniform(0,360),rng.uniform(0,360),0)@Matrix.Diagonal((1,rng.uniform(.6,1),rng.uniform(.5,.9),1))
    for v in r_['verts']: v.co=M@(v.co*rng.uniform(.8,1.15))
finish(bm,'ballast_stones','ballast','static')
# ------------------------------------------------------------ station walls (front wing wall with the doorway, long right wall)
DX0,DX1,DZ=-.22,1.32,2.62; ARC=.46
def wallpiece(name,axis,at,u0,u1,z0,z1,thick,m,holes=(),cl='static',res=.10):
    """wall in the plane axis=at, front face toward the viewer (−axis); rectangular / arched holes with reveals. holes=(u0,u1,z0,z1,arc)"""
    us=sorted(set(np.round(np.r_[np.arange(u0,u1,res),u1,[h for q in holes for h in q[:2]]],4))); zs=sorted(set(np.round(np.r_[np.arange(z0,z1,res),z1,[h for q in holes for h in q[2:4]],[q[3]+q[4]*k/6 for q in holes for k in range(7) if q[4]]],4)))
    us=[u for u in us if u0<=u<=u1]; zs=[z for z in zs if z0<=z<=z1]; bm=bmesh.new(); vd={}
    P=lambda u,z,d:Vector((u,at+d,z)) if axis=='y' else Vector((at+d,u,z))
    def V(u,z,d):
        k=(round(u,4),round(z,4),d); 
        if k not in vd: vd[k]=bm.verts.new(P(u,z,d))
        return vd[k]
    def inside(u,z):
        for a,b,c,e,arc in holes:
            if a<u<b and c<z<e: return True
        return False
    def cut(i,j):      # every cell the arch touches goes; the curved lining below closes the gap
        for a,b,c,e,arc in holes:
            if arc and zs[j]>=e-1e-6 and any(((u-(a+b)/2)/((b-a)/2))**2+((z-e)/arc)**2<.9999 for u in (us[i]+1e-5,us[i+1]-1e-5) for z in (zs[j]+1e-5,zs[j+1]-1e-5)): return True
        return False
    full=lambda i,j:not inside((us[i]+us[i+1])/2,(zs[j]+zs[j+1])/2) and not cut(i,j)
    for j in range(len(zs)-1):
        for i in range(len(us)-1):
            if not full(i,j): continue
            a,b,c,d=us[i],us[i+1],zs[j],zs[j+1]; bm.faces.new((V(a,c,0),V(b,c,0),V(b,d,0),V(a,d,0))); bm.faces.new((V(b,c,thick),V(a,c,thick),V(a,d,thick),V(b,d,thick)))
            for di,dj,e in ((-1,0,((a,d),(a,c))),(1,0,((b,c),(b,d))),(0,-1,((a,c),(b,c))),(0,1,((b,d),(a,d)))):
                ii,jj=i+di,j+dj
                if not(0<=ii<len(us)-1 and 0<=jj<len(zs)-1) or not full(ii,jj): (p,q),(r,s)=e; bm.faces.new((V(p,q,0),V(p,q,thick),V(r,s,thick),V(r,s,0)))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    for a,b,c,e,arc in holes:
        if not arc: continue
        n=40; R=[]; O=[]
        for k in range(n+1):
            t=math.pi*k/n; ux,uz=math.cos(t),math.sin(t); hw_=(b-a)/2; R.append([bm.verts.new(P((a+b)/2+(hw_+w_)*ux,e+(arc+w_)*uz,d)) for d,w_ in ((.004,.17),(.004,0),(thick-.004,0),(thick-.004,.17))])
        for k in range(n):
            for q in range(3): f=bm.faces.new((R[k][q],R[k+1][q],R[k+1][q+1],R[k][q+1])); f.normal_update(); mid=f.calc_center_median(); cen=P((a+b)/2,e,thick/2); want=[P(0,0,-1)-P(0,0,0),cen-mid,P(0,0,1)-P(0,0,0)][q]; f.normal.dot(want)<0 and f.normal_flip()
    return finish(bm,name,m,cl,uvoff=False)
wallpiece('wall_front','y',WY,-1.75,PX1,0,4.75,.24,'wall_ext',[(DX0,DX1,-1,DZ,ARC)])
wallpiece('wall_front_side','x',-1.75,WY,30,0,4.75,.24,'wall_ext',[(4.2,5.3,1.0,2.6,0),(7.0,8.1,1.0,2.6,0),(10.0,11.1,1.0,2.6,0)])
wallpiece('wall_right','x',PX1,-15,WY,0,4.75,.24,'wall_ext',[(-11.2,-10.0,-1,2.5,0),(-7.6,-6.5,1.0,2.6,0),(-4.6,-3.4,1.05,2.05,0),(-1.6,-.4,-1,2.5,0)])
bm=bmesh.new()      # plinth + moulding + arch surround
for a,b in ((-1.79,DX0-.13),(DX1+.13,PX1)): addbox(bm,(a,WY-.045,0),(b,WY+.02,.24),.012); addbox(bm,(a,WY-.03,1.18),(b,WY+.02,1.24),.012)
addbox(bm,(-1.83,WY-.09,4.28),(PX1,WY+.02,4.40),.02); addbox(bm,(-1.86,WY-.14,4.40),(PX1,WY+.02,4.52),.02); addbox(bm,(PX1-.045,-15,0),(PX1+.02,WY,.24),.012); addbox(bm,(PX1-.03,-15,1.18),(PX1+.02,-11.35,1.24),.01)
for a,b in ((-9.85,-7.75),(-6.35,-4.75),(-3.25,-1.75),(-.25,WY)): addbox(bm,(PX1-.03,a,1.18),(PX1+.02,b,1.24),.01)
finish(bm,'mouldings','wall_ext','static',smooth=40)
bm=bmesh.new(); cx=(DX0+DX1)/2; hw=(DX1-DX0)/2
for s in (-1,1): addbox(bm,(cx+s*(hw+.065)-.065,WY-.05,0),(cx+s*(hw+.065)+.065,WY+.02,DZ),.012)
n=18
for k in range(n):
    a0,a1=math.pi*k/n,math.pi*(k+1)/n; q=[]
    for y in (WY-.05,WY+.02):
        for (rx,rz),a in (((hw,ARC),a0),((hw+.13,ARC+.13),a0),((hw+.13,ARC+.13),a1),((hw,ARC),a1)): q.append(bm.verts.new((cx+rx*math.cos(a),y,DZ+rz*math.sin(a))))
    for f in ((0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)): bm.faces.new([q[i] for i in f])
bmesh.ops.recalc_face_normals(bm,faces=bm.faces); finish(bm,'door_surround','concrete','static',smooth=40)
# door frame, fanlight bars, two louvred leaves (one hangs ajar inward, one broken from its lower hinge)
bm=bmesh.new()
for s in (-1,1): addbox(bm,(cx+s*(hw-.035)-.035,WY+.06,0),(cx+s*(hw-.035)+.035,WY+.17,DZ+.02),.006)
addbox(bm,(DX0,WY+.06,DZ-.03),(DX1,WY+.17,DZ+.05),.006)
for k in range(1,6): a=math.pi*k/6; tube(bm,[(cx+.10*math.cos(a),WY+.115,DZ+.05+.07*math.sin(a)),(cx+(hw-.03)*math.cos(a),WY+.115,DZ+.02+(ARC-.03)*math.sin(a))],.011,6)
tube(bm,[(cx+.11*math.cos(a),WY+.115,DZ+.05+.08*math.sin(a)) for a in np.linspace(0,math.pi,14)],.012,6); tube(bm,[(cx+(hw-.02)*math.cos(a),WY+.115,DZ+.03+(ARC-.02)*math.sin(a)) for a in np.linspace(0,math.pi,24)],.020,6)
finish(bm,'door_frame','wood_door','static',smooth=40)
def leaf(name,w,h,M,cl='static',m='wood_door',missing=()):
    bm=bmesh.new(); t=.038
    for a,b in ((0,.10),(w-.10,w)): addbox(bm,(a,-t/2,0),(b,t/2,h),.004)
    for a,b in ((0,.20),(h*.42,h*.42+.13),(h-.12,h)): addbox(bm,(.10,-t/2,a),(w-.10,t/2,b),.004)
    k=0
    for z0,z1 in ((.21,h*.42-.01),(h*.42+.14,h-.13)):
        for z in np.arange(z0+.02,z1,.043):
            k+=1
            if k in missing: continue
            addbox(bm,(.098,-.024,-.004),(w-.098,.024,.004),.0015,tr(0,0,z,38+rng.normal(0,1.2),rng.normal(0,.35),0))
    return finish(bm,name,m,cl,M,smooth=40)
W2=hw-.075; H2=DZ-.05
leaf('door_leaf_L',W2,H2,tr(DX0+.075,WY+.15,.02,0,0,78),missing=(4,5,11,27,28,29)); leaf('door_leaf_R',W2,H2,tr(DX1-.075,WY+.15,.015,0,1.6,74)@tr(0,0,0),missing=(8,17,18,19,33))
# windows/doors on the long wall
for (a,b,z0,z1,door) in ((-11.2,-10.0,0,2.5,1),(-7.6,-6.5,1.0,2.6,0),(-1.6,-.4,0,2.5,1)):
    bm=bmesh.new(); addbox(bm,(PX1+.03,a,z0),(PX1+.13,a+.06,z1),.005); addbox(bm,(PX1+.03,b-.06,z0),(PX1+.13,b,z1),.005); addbox(bm,(PX1+.03,a,z1-.06),(PX1+.13,b,z1),.005); addbox(bm,(PX1-.06,a-.05,z0-.05),(PX1+.13,b+.05,z0),.008) if not door else None; finish(bm,f'frame_{a}','wood_door','static',smooth=40)
    w=(b-a-.12)/2; leaf(f'leaf_{a}a',w,z1-z0-.08,tr(PX1+.08,a+.06,z0+.01,0,0,90+rng.uniform(-1,2)),missing=(3,9,10,21)); leaf(f'leaf_{a}b',w,z1-z0-.08,tr(PX1+.08,a+.06+w,z0+.01,0,0,90+rng.uniform(-1,3)),missing=(6,14,25,26))
# ticket window
bm=bmesh.new(); addbox(bm,(PX1-.18,-4.7,.98),(PX1+.2,-3.3,1.05),.01); 
for y in np.arange(-4.5,-3.45,.1): tube(bm,[(PX1+.06,y,1.05),(PX1+.06,y,2.05)],.008,8)
for z in (1.35,1.75): addbox(bm,(PX1+.05,-4.6,z),(PX1+.07,-3.4,z+.02))
finish(bm,'loket_grille','steel_green','static',smooth=50); box('loket_dark',(PX1+.225,-4.7,1.0),(PX1+.235,-3.3,2.1),'black','static',0)
for a,b,z0,z1 in ((-7.6,-6.5,1.0,2.6),(-11.2,-10,0,2.5),(-1.6,-.4,0,2.5)): box(f'dark_{a}',(PX1+.225,a-.05,z0),(PX1+.235,b+.05,z1),'black','static',0)
# ------------------------------------------------------------ canopy: riveted columns, scrolled brackets, trusses, rusted sheets with gaps
ROOF=lambda x:3.18+.115*(x+3.2)*.9
COLY=[-13,-9,-5,-1]; CXC=-1.72
for i,y in enumerate(COLY):
    bm=bmesh.new(); lathe(bm,[(0,.150),(.05,.150),(.06,.115),(.30,.105),(.33,.125),(.37,.125),(.40,.085),(2.55,.070),(2.58,.092),(2.62,.092),(2.66,.072),(ROOF(CXC)-.16,.066)],20,tr(CXC,y,0))
    addbox(bm,(CXC-.17,y-.17,-.01),(CXC+.17,y+.17,.022),.004)
    for s,ax_ in ((1,'x'),(-1,'x'),(1,'y'),(-1,'y')):
        L=.62; pts=[]
        for t in np.linspace(0,1,14): a=t*math.pi/2; pts.append((L*(1-math.cos(a)),2.62+.02+(ROOF(CXC)-2.62-.16)*math.sin(a)))
        cur=[(.10+.085*math.cos(a)*(1-a/9),ROOF(CXC)-.33+.085*math.sin(a)*(1-a/9)) for a in np.linspace(0,6.6,22)]
        for P in (pts,cur): tube(bm,[(CXC+s*p,y,q) if ax_=='x' else (CXC,y+s*p,q) for p,q in P],.013,6)
    finish(bm,f'column_{i}','steel_green','static',smooth=45)
bm=bmesh.new()
for y in COLY+[.75]:
    a=(-3.25,y,ROOF(-3.25)-.10); b=(PX1,y,ROOF(PX1)-.10)
    for dz,h_ in ((0,.10),): 
        for sgn in (-1,1): addbox(bm,(0,sgn*.028-.004,-.05),((Vector(b)-Vector(a)).length,sgn*.028+.004,.05),0,tr(*a)@Matrix.Rotation(-math.atan2(b[2]-a[2],b[0]-a[0]),4,'Y'))
for x in np.linspace(-3.1,3.2,8): addbox(bm,(x-.025,-15,ROOF(x)-.052),(x+.025,.95,ROOF(x)-.004),.003)
addbox(bm,(CXC-.04,-15,ROOF(CXC)-.20),(CXC+.04,.80,ROOF(CXC)-.10),.004); finish(bm,'canopy_frame','steel_green','static',smooth=40)
HOLES=[(-2.9,-1.0,-.4,1.15),(-6.9,-5.2,1.3,2.4),(-.55,.9,-1.9,-.5),(-11,-9.3,-2.2,-.9),(-4.4,-3.6,-3.2,-2.2)]       # y0,y1,x0,x1
k=0; bmA=bmesh.new()
for y in np.arange(-15,.9,.78):
    for j,x0 in enumerate((-3.32,-1.62,.10,1.80)):
        x1=min(x0+1.86,PX1+.02); yc=y+.4; xc=(x0+x1)/2; hole=any(a<yc<b and c<xc<d for a,b,c,d in HOLES)
        if hole and rng.uniform()<.93: continue
        k+=1; nx=5; ny=66; w=.86; tilt=rng.normal(0,.5); lift=rng.uniform(0,.006)+(.012 if j%2 else 0); droop=(.0 if rng.uniform()>.12 else rng.uniform(.03,.12)); vs=[]
        for b in range(ny+1):
            yy=y+w*b/ny; row=[]
            for a in range(nx+1):
                xx=x0+(x1-x0)*a/nx; e=abs(a/nx-.0); z=ROOF(xx)+.010+lift+.0095*math.sin(2*math.pi*yy/.076)+math.tan(math.radians(tilt))*(yy-yc)*.25-droop*(1-a/nx)**2+.003*fbm(xx,yy,k,3); row.append(bmA.verts.new((xx,yy,z)))
            vs.append(row)
        for b in range(ny):
            for a in range(nx): bmA.faces.new((vs[b][a],vs[b][a+1],vs[b+1][a+1],vs[b+1][a]))
o=finish(bmA,'canopy_sheets','roof_sheet','static',smooth=80)
def sheet(name,w,l,M,bend=.1):
    bm=bmesh.new(); ny=int(w/.0127); vs=[[bm.verts.new((l*a/8-l/2,w*b/ny-w/2,.0095*math.sin(2*math.pi*w*b/ny/.076)+bend*(a/8-.5)**2*4*(.6+.4*math.sin(b/ny*3))+.01*fbm(a,b*.1,l,1))) for a in range(9)] for b in range(ny+1)]
    [bm.faces.new((vs[b][a],vs[b][a+1],vs[b+1][a+1],vs[b+1][a])) for b in range(ny) for a in range(8)]; return finish(bm,name,'roof_sheet','static',M,smooth=80)
sheet('fallen_sheet_1',.8,1.7,tr(2.45,-1.9,.10,4,-3,37),.09); sheet('fallen_sheet_3',.8,1.5,tr(2.75,1.25,.62,0,-64,75),.05)
# ------------------------------------------------------------ gutter with a broken end over the forecourt, downpipe
bm=bmesh.new(); tube(bm,[(3.28,1.95,4.2),(3.28,1.95,3.0),(3.27,1.95,.35),(3.18,1.86,.16)],.042,12); [tube(bm,[(3.28,1.95,z),(3.28,1.95,z+.035)],.050,12) for z in (.9,2.0,3.1)]; finish(bm,'downpipe','rust','static',smooth=50)
# ------------------------------------------------------------ practical lamps
bm=bmesh.new(); LX,LY,LZ=cx,WY-.52,3.62; tube(bm,[(LX,WY,3.72),(LX,WY-.10,3.80),(LX,WY-.25,3.90),(LX,WY-.42,3.90),(LX,LY,3.83),(LX,LY,3.72)],.011,8); lathe(bm,[(0,.060),(.02,.055)],20,tr(LX,WY,3.72,90)); lathe(bm,[(.13,.018),(.115,.036),(.07,.040),(.06,.060),(.035,.120),(0,.185),(-.004,.186),(.030,.118),(.055,.056)],36,tr(LX,LY,LZ)); finish(bm,'door_lamp_shade','white_enamel','static',smooth=50)
bm=bmesh.new(); lathe(bm,[(-.045,.0),(-.040,.016),(-.022,.029),(0,.031),(.022,.024),(.045,.014),(.06,.013)],20,tr(LX,LY,LZ+.012)); finish(bm,'door_lamp_bulb','lamp_glow','dynamic',smooth=60)
def tubelamp(n,x,y,z,ry=0,rz=0,on=True):
    M=tr(x,y,z,0,ry,rz); bm=bmesh.new(); addbox(bm,(-.045,-.64,.03),(.045,.64,.085),.006); [addbox(bm,(-.02,s*.615-.012,-.018),(.02,s*.615+.012,.035),.003) for s in (-1,1)]; finish(bm,f'tube_housing_{n}','white_enamel','static',M,smooth=40)
    bm=bmesh.new(); tube(bm,[(0,-.60,0),(0,.60,0)],.0135,14); finish(bm,f'tube_glow_{n}','tube_glow' if on else 'glass','dynamic',M,smooth=60)
    bm=bmesh.new(); [tube(bm,[M@Vector((0,s*.45,.085)),(x+.02*s,y+s*.45,ROOF(x)-.03)],.003,5) for s in (-1,1)]; finish(bm,f'tube_wire_{n}','black','static')
tubelamp(0,.55,-3.55,2.86,2.5,0); tubelamp(1,.55,-10.5,2.90,0,0); 
# hanging double-faced clock, stopped at 11:47
M=tr(-.62,-.35,2.72); bm=bmesh.new(); lathe(bm,[(-.055,.0),(-.055,.17),(-.062,.185),(-.05,.205),(.05,.205),(.062,.185),(.055,.17),(.055,0)],48,tr(0,0,0,90)); tube(bm,[(0,0,.2),(0,0,.42)],.012,8); finish(bm,'clock_body','steel_green','static',M,smooth=40)
# ------------------------------------------------------------ props on the platform
def bench(n,M,L=1.75,broken=False):
    bm=bmesh.new()
    for x in (-L/2+.10,L/2-.10): addbox(bm,(x-.03,-.02,0),(x+.03,.04,.86),.005,tr(0,-.02,0,-7)); addbox(bm,(x-.03,.36,0),(x+.03,.42,.43),.005); addbox(bm,(x-.028,.0,.38),(x+.028,.44,.43),.005); addbox(bm,(x-.03,.0,.60),(x+.03,.40,.635),.006); addbox(bm,(x-.025,.36,.43),(x+.025,.40,.61),.004)
    for k,y in enumerate((.05,.145,.24,.335,.41)):
        if broken and k==2: continue
        addbox(bm,(-L/2,y-.04,.43),(L/2,y+.04,.455),.005,tr(0,0,0,0,rng.normal(0,.25),rng.normal(0,.2)))
    for z in (.55,.66,.77): addbox(bm,(-L/2,-.075,z-.038),(L/2,-.052,z+.038),.005,tr(0,-.0-(z-.43)*.1,0))
    return finish(bm,f'bench_{n}','wood_bench','static',M,smooth=40)
bench('p1',tr(PX1-.13,-2.45,0,0,0,90)); bench('p2',tr(PX1-.13,-8.9,0,0,0,90),broken=True)
def crate(n,s,M):
    bm=bmesh.new(); a,b,c=s; [addbox(bm,(-a/2,-b/2+i*b/4+.004,0),(a/2,-b/2+(i+1)*b/4-.004,.014),.002) for i in range(4)]
    for z0 in np.arange(0,c-.05,c/4): 
        for sg in (-1,1): addbox(bm,(-a/2,sg*b/2-.008,z0+.006),(a/2,sg*b/2+.008,z0+c/4-.006),.002,jit=.0015); addbox(bm,(sg*a/2-.008,-b/2,z0+.006),(sg*a/2+.008,b/2,z0+c/4-.006),.002,jit=.0015)
    for sx in (-1,1):
        for sy in (-1,1): addbox(bm,(sx*(a/2-.02)-.02,sy*(b/2-.02)-.02,0),(sx*(a/2-.02)+.02,sy*(b/2-.02)+.02,c),.003)
    [addbox(bm,(-a/2,-b/2+i*b/5+.004,c),(a/2,-b/2+(i+1)*b/5-.004,c+.014),.002) for i in range(5) if i!=3]; return finish(bm,f'crate_{n}','wood_dark','static',M,smooth=40)
crate(0,(.62,.46,.42),tr(-1.32,1.62,0,0,0,12)); crate(1,(.50,.40,.34),tr(-1.28,1.66,.436,0,0,-9)); crate(2,(.55,.42,.36),tr(2.95,-6.0,0,0,0,80))
# luggage trolley
bm=bmesh.new(); 
for y in (-.55,.55): addbox(bm,(-.9,y-.03,.42),(.9,y+.03,.49),.005)
for x in np.linspace(-.86,.86,11): addbox(bm,(x-.07,-.62,.49),(x+.07,.62,.515),.004)
for x in (-.88,): [addbox(bm,(x-.03,y-.03,.5),(x+.03,y+.03,1.25),.005) for y in (-.55,-.18,.18,.55)]; addbox(bm,(x-.03,-.6,1.18),(x+.03,.6,1.25),.005)
finish(bm,'trolley_wood','wood_dark','static',tr(2.55,-11.6,0,0,0,82),smooth=40); bm=bmesh.new()
for x,r in ((-.5,.30),(.55,.20)):
    for y in (-.66,.66): tube(bm,[(x+r*math.cos(a),y,r+r*math.sin(a)) for a in np.linspace(0,2*math.pi,29)],.022,8,False); [tube(bm,[(x,y,r),(x+r*math.cos(a),y,r+r*math.sin(a))],.010,6) for a in np.linspace(0,2*math.pi,8,endpoint=False)]
    tube(bm,[(x,-.68,r),(x,.68,r)],.02,8)
finish(bm,'trolley_iron','rust','static',tr(2.55,-11.6,0,0,0,82),smooth=50)
# rubble: plaster, tile shards, leaves, paper
def rubble(n,cx_,cy_,sx,sy,cnt,m,rmin,rmax,cl='static'):
    bm=bmesh.new()
    for i in range(cnt):
        x=cx_+rng.normal()*sx; y=cy_+rng.normal()*sy
        if m!='floor_int' and (y>WY-.05 and y<WY+.3): y=WY-.1
        r=rmin+(rmax-rmin)*rng.beta(1,4); q=bmesh.ops.create_icosphere(bm,subdivisions=1,radius=r); M=tr(x,y,r*.28,rng.uniform(-14,14),rng.uniform(-14,14),rng.uniform(0,360))@Matrix.Diagonal((rng.uniform(.8,1.4),rng.uniform(.6,1),rng.uniform(.25,.5),1))
        for v in q['verts']: v.co=M@(v.co*rng.uniform(.72,1.25))
    return finish(bm,n,m,cl)
rubble('rubble_door',-1.0,1.9,.35,.12,70,'plaster_chunk',.008,.05); rubble('rubble_hole',.4,-1.95,.6,.6,46,'plaster_chunk',.004,.018); rubble('rubble_right',3.0,.2,.18,1.0,60,'plaster_chunk',.006,.045); rubble('rubble_in',.9,3.4,.9,.7,110,'plaster_chunk',.005,.04); rubble('rubble_in2',3.6,6.5,1.4,1.8,200,'plaster_chunk',.008,.09)
bm=bmesh.new()
for i in range(230):
    x=rng.uniform(PX0+.3,PX1-.1); y=rng.uniform(-13,WY-.05); 
    if abs(x)<.55 and rng.uniform()<.8: x=PX1-.1-rng.exponential(.35)
    L=rng.uniform(.03,.075); M=tr(x,y,.004,rng.normal(0,9),rng.normal(0,9),rng.uniform(0,360)); c_=rng.uniform(.004,.018); P=[(-L,0,0),(-.3*L,.3*L,c_),(.45*L,.24*L,c_),(L,0,0),(.45*L,-.24*L,c_),(-.3*L,-.3*L,c_)]; vs=[bm.verts.new(M@Vector(p)) for p in P]; m1=bm.verts.new(M@Vector((-.3*L,0,0))); m2=bm.verts.new(M@Vector((.45*L,0,0)))
    for f in ((vs[0],m1,vs[1]),(vs[1],m1,m2,vs[2]),(vs[2],m2,vs[3]),(vs[0],vs[5],m1),(vs[5],vs[4],m2,m1),(vs[4],vs[3],m2)): bm.faces.new(f)
finish(bm,'wet_leaves','leaf','static')
# ------------------------------------------------------------ waiting hall (interior)
IY0,IY1,IX0,IX1,IZ=WY+.24,14.2,-1.51,6.6,4.5
grid('floor_hall',np.linspace(IX0,IX1,18),np.linspace(WY,IY1,30),fz,'floor_int','interior')
wallpiece('hall_back','y',IY1,IX0,IX1,0,IZ,.24,'wall_int',[(.2,1.8,-1,2.5,0),(3.4,4.5,1.0,2.7,0)],'interior'); wallpiece('hall_right','x',IX1,IY0,IY1,0,IZ,.2,'wall_int',[(5.2,7.6,1.05,2.2,0)],'interior')
bm=bmesh.new(); vs=[bm.verts.new(p) for p in ((IX0,IY0,0),(IX0,IY1,0),(IX0,IY1,IZ),(IX0,IY0,IZ))]; 
def quadgrid(name,p0,du,dv,nu,nv,m,cl,hole=None):
    bm=bmesh.new(); p0,du,dv=Vector(p0),Vector(du),Vector(dv); g_=[[bm.verts.new(p0+du*(i/nu)+dv*(j/nv)) for i in range(nu+1)] for j in range(nv+1)]
    for j in range(nv):
        for i in range(nu):
            if hole and hole((i+.5)/nu,(j+.5)/nv): continue
            bm.faces.new((g_[j][i],g_[j][i+1],g_[j+1][i+1],g_[j+1][i]))
    return finish(bm,name,m,cl,uvoff=False)
bm.free(); quadgrid('hall_left',(IX0,IY0,0),(0,IY1-IY0,0),(0,0,IZ),110,45,'wall_int','interior',lambda u,v:any(a<IY0+u*(IY1-IY0)<b and 1.0<v*IZ<2.6 for a,b in ((4.2,5.3),(7.0,8.1),(10.0,11.1))))
quadgrid('hall_front_in',(PX1,IY0,0),(IX1-PX1,0,0),(0,0,IZ),12,16,'wall_int','interior')
quadgrid('hall_ceiling',(IX0,IY0,IZ),(0,IY1-IY0,0),(IX1-IX0,0,0),40,28,'wood_paint','interior',lambda u,v:((u-.52)/.10)**2+((v-.62)/.13)**2<1+.4*fbm(u*9,v*9))
bm=bmesh.new()
for y in np.arange(IY0+.8,IY1,1.6): addbox(bm,(IX0,y-.07,IZ-.20),(IX1,y+.07,IZ-.005),.008)
for i in range(7): x=3.1+rng.normal(0,.35); y=8.6+rng.normal(0,.5); addbox(bm,(-.9,-.045,-.012),(.9,.045,.012),.003,tr(x,y,.12+rng.uniform(0,.5),rng.uniform(-14,14),rng.uniform(-24,24),rng.uniform(0,180)))
finish(bm,'hall_beams','wood_dark','interior',smooth=40)
for i,(x,y) in enumerate(((2.35,5.0),(2.35,8.2),(2.35,11.4),(-.55,8.2),(-.55,11.4))):
    bm=bmesh.new(); addbox(bm,(x-.20,y-.20,0),(x+.20,y+.20,.42),.015); lathe(bm,[(.42,.165),(.46,.155),(.50,.135),(IZ-.62,.118),(IZ-.58,.15),(IZ-.52,.15),(IZ-.50,.13),(IZ-.36,.19),(IZ-.30,.19)],28,tr(x,y,0)); addbox(bm,(x-.22,y-.22,IZ-.30),(x+.22,y+.22,IZ-.20),.01); finish(bm,f'hall_column_{i}','wall_int','interior',smooth=40)
def hallbench(n,M): o=bench(n,M,2.0,rng.uniform()<.4); coll('static').objects.unlink(o); coll('interior').objects.link(o); return o
hallbench('h1',tr(-.35,5.15,0,0,0,176)); hallbench('h2',tr(-.42,6.75,0,0,0,183)); hallbench('h3',tr(3.9,5.6,0,0,0,171)); hallbench('h4',tr(4.3,7.2,.22,-92,0,24)); hallbench('h5',tr(3.7,9.4,0,0,0,184)); hallbench('h6',tr(-.30,9.9,0,0,0,181))
bm=bmesh.new(); addbox(bm,(IX1-.55,4.9,0),(IX1,7.9,1.02),.01); addbox(bm,(IX1-.62,4.85,1.02),(IX1,7.95,1.07),.01); [addbox(bm,(IX1-.57,y-.03,.05),(IX1-.545,y+.03,1.0),.004) for y in np.arange(4.95,7.95,.42)]; finish(bm,'counter','wood_paint','interior',smooth=40)
bm=bmesh.new(); tube(bm,[(1.1,7.0,IZ),(1.12,7.0,3.35)],.012,8); lathe(bm,[(0,.05),(.02,.11),(.12,.12),(.16,.06)],24,tr(1.12,7.0,3.25)); 
for k in range(4):
    if k==2: continue
    a=k*90+17; addbox(bm,(.10,-.07,-.003),(.62,.07,.003),.002,tr(1.12,7.0,3.27,9,rng.uniform(2,9),a))
finish(bm,'ceiling_fan','steel_green','interior',smooth=40)
leaf('hall_back_leaf',.76,2.4,tr(.22,IY1+.1,.02,0,0,64),'interior')
bm=bmesh.new()                                             # papers and tickets scattered over the hall floor
for i in range(75):
    x=rng.normal(1.2,1.4); y=rng.uniform(3.0,11); a,b=rng.uniform(.05,.11),rng.uniform(.07,.15); M=tr(np.clip(x,IX0+.2,IX1-.8),y,.006,rng.normal(0,3),rng.normal(0,3),rng.uniform(0,360)); g_=[[bm.verts.new(M@Vector((a*(i_-1)/1,b*(j-1)/1,.010*rng.uniform()*((i_!=1)+(j!=1))))) for i_ in range(3)] for j in range(3)]
    [bm.faces.new((g_[j][i_],g_[j][i_+1],g_[j+1][i_+1],g_[j+1][i_])) for j in range(2) for i_ in range(2)]
finish(bm,'papers','paper','interior',smooth=80)
box('hall_outside_dark',(IX0-.3,IY1+2.5,-.2),(IX1,IY1+2.55,4),'wall_int','interior',0)
# ------------------------------------------------------------ signs: flat boards with their own 0..1 UVs
def sign(name,w,h,M,t=.022,cl='static',double=False):
    mat(name); bm=bmesh.new(); uv=bm.loops.layers.uv.new('uv'); q=[bm.verts.new(p) for p in ((-w/2,-t/2,-h/2),(w/2,-t/2,-h/2),(w/2,-t/2,h/2),(-w/2,-t/2,h/2))]; r=[bm.verts.new((v.co.x,t/2,v.co.z)) for v in q]
    f=bm.faces.new(q); [setattr(l[uv],'uv',c) for l,c in zip(f.loops,((0,0),(1,0),(1,1),(0,1)))]
    f=bm.faces.new(r[::-1]); [setattr(l[uv],'uv',c) for l,c in zip(f.loops,((0,1),(1,1),(1,0),(0,0)) if not double else ((0,0),(1,0),(1,1),(0,1))[::1])]
    if double: [setattr(l[uv],'uv',c) for l,c in zip(f.loops,((0,1),(1,1),(1,0),(0,0)))]
    for i in range(4): j=(i+1)%4; f=bm.faces.new((q[j],q[i],r[i],r[j])); [setattr(l[uv],'uv',(.01,.01)) for l in f.loops]
    bm.normal_update(); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(mat(name)); o=bpy.data.objects.new(name,me); coll(cl).objects.link(o); o.matrix_world=M; return o
def clock_disc():
    mat('clock_face'); bm=bmesh.new(); uv=bm.loops.layers.uv.new('uv'); a=np.linspace(0,2*math.pi,48,endpoint=False); f=bm.faces.new([bm.verts.new((.169*math.cos(t),0,.169*math.sin(t))) for t in a]); [setattr(l[uv],'uv',(.5+.5*math.cos(t),.5+.5*math.sin(t))) for l,t in zip(f.loops,a)]
    bm.normal_update(); me=bpy.data.meshes.new('clock_face'); bm.to_mesh(me); bm.free(); me.materials.append(mat('clock_face')); o=bpy.data.objects.new('clock_face',me); coll('static').objects.link(o); o.matrix_world=tr(-.62,-.35-.0575,2.72)
sign('sign_ruang',1.30,.27,tr(cx,WY-.035,3.33,0,.8)); sign('sign_nama',1.42,.56,tr(2.42,WY-.03,2.42,0,-1.2)); sign('sign_larang',.40,.52,tr(1.72,WY-.02,1.62,0,2.0)); sign('sign_loket',.70,.20,tr(PX1-.03,-4.0,2.32,0,0,-90)); sign('poster_a',.46,.66,tr(-.92,WY-.012,1.80,0,-1.5),.003); sign('sign_jalur',.62,.26,tr(-2.35,-1.55,2.62,0,0,0),.02,double=True)
sign('sign_jadwal',1.9,1.15,tr(IX1-.03,9.6,1.95,0,0,-90),.03,'interior'); clock_disc(); sign('poster_b',.5,.7,tr(IX0+.012,6.2,1.75,0,2,90),.003,'interior')
bm=bmesh.new(); [tube(bm,[(-2.35+s*.25,-1.55,2.75),(-2.35+s*.25,-1.55,ROOF(-2.35)-.05)],.004,5) for s in (-1,1)]; finish(bm,'jalur_wire','black','static')
# ------------------------------------------------------------ abandoned carriage on track 2
bm=bmesh.new(); Lc,x0,x1=17.5,-9.25,-6.55; y0c=1.2; mats=['carriage','carriage_cream','black','rust']
def cb(lo,hi,mi,bev=0,M=None):
    n0=set(bm.faces); addbox(bm,lo,hi,bev,M); [setattr(f,'material_index',mi) for f in bm.faces if f not in n0]
zf=.35; cb((x0,y0c,zf),(x1,y0c+Lc,zf+.95),0,.02); cb((x0,y0c,zf+1.75),(x1,y0c+Lc,zf+2.35),0,.02); 
wy=np.arange(y0c+1.6,y0c+Lc-1.4,1.18); prev=y0c
for w_ in wy: cb((x1-.05,prev,zf+.95),(x1,w_,zf+1.75),1); cb((x0,prev,zf+.95),(x0+.05,w_,zf+1.75),1); prev=w_+.88
cb((x1-.05,prev,zf+.95),(x1,y0c+Lc,zf+1.75),1); cb((x0,y0c,zf+.95),(x1,y0c+.06,zf+1.75),1); cb((x0+.1,y0c+.1,zf+.96),(x1-.6,y0c+Lc-.1,zf+.98),2)
for w_ in wy: cb((x1-.02,w_+.42,zf+.95),(x1-.005,w_+.46,zf+1.75),3)
cb((x1-.005,y0c+.02,zf+.86),(x1+.012,y0c+Lc-.02,zf+.92),3,.003); cb((x1-.01,y0c+.55,zf+.1),(x1+.02,y0c+1.3,zf+2.1),0,.01)
nr=14
for k in range(nr):
    a0,a1=math.pi*k/nr,math.pi*(k+1)/nr; xc=(x0+x1)/2; rw=(x1-x0)/2+.05; p=[Vector((xc+rw*math.cos(a),y,zf+2.33+.42*math.sin(a))) for a in (a0,a1) for y in (y0c-.1,y0c+Lc+.1)]; v=[bm.verts.new(q) for q in p]; f=bm.faces.new((v[0],v[1],v[3],v[2])); f.material_index=3; f.smooth=True
for by in (y0c+2.6,y0c+Lc-2.6):
    cb((x0+.35,by-1.2,-.30),(x1-.35,by+1.2,-.02),2,.02)
    for wy_ in (by-.85,by+.85):
        for xx in (-7.85-.5335,-7.85+.5335): n0=set(bm.faces); lathe(bm,[(-.06,.40),(.05,.40),(.06,.44),(.075,.44),(.075,0),(-.06,0)],28,tr(xx,wy_,-.23,0,90,0)); [setattr(f,'material_index',3) for f in bm.faces if f not in n0]
cb((x0+.2,y0c-.05,.05),(x1-.2,y0c+Lc+.05,.35),2,.02); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); boxuv(bm,2.0); bm.normal_update(); me=bpy.data.meshes.new('carriage'); bm.to_mesh(me); bm.free(); [me.materials.append(mat(k)) for k in mats]; coll('static').objects.link(bpy.data.objects.new('carriage',me))
# ------------------------------------------------------------ far side: lamp post, signal, telegraph line, bank, trees, weeds
bm=bmesh.new(); tube(bm,[(-10.4,7.4,-.9),(-10.4,7.4,5.6),(-10.3,7.35,6.05),(-9.9,7.2,6.3),(-9.5,7.05,6.32)],[.075,.055,.05,.045,.045],12); lathe(bm,[(.10,.05),(.05,.12),(0,.22),(-.02,.22),(-.005,.10)],24,tr(-9.42,7.02,6.27)); finish(bm,'lamp_post','rust','static',smooth=50)
bm=bmesh.new(); lathe(bm,[(-.075,0),(-.065,.05),(-.03,.075),(.01,.07),(.03,.04)],20,tr(-9.42,7.02,6.27)); finish(bm,'post_bulb','lamp_glow','dynamic',smooth=60)
bm=bmesh.new(); tube(bm,[(-5.95,31,-.9),(-5.95,31,4.6)],.07,10); addbox(bm,(-6.13,30.88,3.55),(-5.77,30.95,4.65),.01); [lathe(bm,[(0,.10),(.12,.11)],16,tr(-5.95,30.88,z,90)) for z in (3.82,4.35)]; finish(bm,'signal','black','static',smooth=50)
bm=bmesh.new(); lathe(bm,[(0,0),(.001,.085)],20,tr(-5.95,30.86,4.35,90)); finish(bm,'signal_lens','signal_red','dynamic')
bm=bmesh.new()
for k,y in enumerate((-8,8,24,40)): tube(bm,[(-12.2,y,-1),(-12.2,y,6.4)],[.11,.08],10); addbox(bm,(-12.95,y-.05,5.75),(-11.45,y+.05,5.87),.006)
finish(bm,'telegraph_poles','wood_dark','static',smooth=50); bm=bmesh.new()
for ya,yb in ((-24,-8),(-8,8),(8,24),(24,40)):
    for x in (-12.85,-12.45,-11.95,-11.55): sag=rng.uniform(.35,.6); tube(bm,[(x,ya+(yb-ya)*t,5.93-sag*4*t*(1-t)) for t in np.linspace(0,1,13)],.0065,4)
for pts in (((3.3,-4.8,3.7),(.55,-3.9,ROOF(.55)-.06)),((LX+.1,WY-.01,4.15),(3.3,WY-.02,4.05)),((-1.72,-1,3.05),(-1.70,-5,3.02)),((-1.72,-5,3.02),(-1.70,-9,3.05)),((cx-.4,WY-.02,4.1),(-1.72,-1,3.06))): a,b=Vector(pts[0]),Vector(pts[1]); L=(b-a).length; tube(bm,[a.lerp(b,t)-Vector((0,0,.045*L*4*t*(1-t)*.6)) for t in np.linspace(0,1,14)],.0055,5)
finish(bm,'cables','cable','static')
grid('bank',np.linspace(-38,-11.2,40),np.linspace(-20,60,70),lambda x,y:Vector((x,y,-.95+max(0,(-11.6-x))*.16+.25*fbm(x,y,3,.35))),'ground','static')
grid('ground_far',np.linspace(-12,30,12),np.linspace(41.5,75,10),lambda x,y:Vector((x,y,-.9+.3*fbm(x,y,5,.2))),'ground','static')
def leafcards(name,pts,s,m,asp=2.2,cl='foliage',droop=.4):
    bm=bmesh.new(); uv=bm.loops.layers.uv.new('uv')
    for p in pts:
        L=s*rng.uniform(.6,1.4); M=tr(*p,rng.uniform(-60,60),rng.uniform(-60,60),rng.uniform(0,360)); w=L/asp; v=[bm.verts.new(M@Vector(q)) for q in ((-w*.1,0,0),(-w*.5,L*.45,.03*L),(0,L,-droop*L*.4),(w*.5,L*.45,.03*L),(w*.1,0,0))]; f=bm.faces.new(v); [setattr(l[uv],'uv',c) for l,c in zip(f.loops,((.4,0),(0,.5),(.5,1),(1,.5),(.6,0)))]
    return finish(bm,name,m,cl,uv=None)
for t,(tx,ty,tz,R_,n_) in enumerate(((-19,17,6.2,4.6,4200),(-25,2,7.5,5.5,3800),(-17,36,6.5,5.0,3000),(-14.8,-3.5,3.4,2.2,1500),(6,48,7,6.5,3000))):
    pts=[]
    for c_ in range(16): d=rng.normal(size=3); d/=np.linalg.norm(d); ce=np.array([tx,ty,tz])+d*R_*rng.uniform(.3,.8)*[1,1,.6]; q=rng.normal(size=(n_//16,3)); q/=np.linalg.norm(q,axis=1)[:,None]; pts+=list(ce+q*R_*.34*rng.uniform(.6,1.1,(n_//16,1))*[1,1,.75])
    leafcards(f'tree_{t}',pts,.34,'bush'); bm=bmesh.new(); tube(bm,[(tx,ty,-1),(tx+.2,ty,tz*.4),(tx-.1,ty+.2,tz)],[.38,.27,.12],10); [tube(bm,[(tx,ty,tz*.35),(tx+R_*.4*math.cos(a),ty+R_*.4*math.sin(a),tz*.8),(tx+R_*.7*math.cos(a),ty+R_*.7*math.sin(a),tz*1.05)],[.14,.08,.03],7) for a in rng.uniform(0,6.28,5)]; finish(bm,f'trunk_{t}','wood_dark','foliage',smooth=60)
def banana(n,x,y,z,h):
    bm=bmesh.new(); tube(bm,[(x,y,z),(x+.04,y,z+h*.55)],[.13,.08],10); finish(bm,f'banana_stem_{n}','leaf','foliage',smooth=60); bm=bmesh.new(); uv=bm.loops.layers.uv.new('uv')
    for k in range(9):
        a=k*2.4+rng.uniform(-.3,.3); L=h*rng.uniform(.65,.95); el=rng.uniform(.75,1.25); prev=None; p=Vector((x+.04,y,z+h*.55)); seg=11; w0=.26
        for i in range(seg+1):
            t=i/seg; e=el-1.75*t*t; d=Vector((math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e))); side=Vector((-math.sin(a),math.cos(a),0)); w=w0*(math.sin(math.pi*min(1,.12+t*.88))**.6)*(h/2.2)*(.72 if rng.uniform()<.22 else 1); cur=(bm.verts.new(p-side*w-Vector((0,0,w*.35))),bm.verts.new(p),bm.verts.new(p+side*w-Vector((0,0,w*.35))))
            if prev: [f_ for f_ in (bm.faces.new((prev[0],prev[1],cur[1],cur[0])),bm.faces.new((prev[1],prev[2],cur[2],cur[1])))]
            prev=cur; p=p+d*(L/seg)
    finish(bm,f'banana_leaves_{n}','leaf','foliage',smooth=80)
for n,(x,y,h) in enumerate(((-12.6,11.5,3.2),(-13.5,13.2,2.7),(-12.9,15,3.6),(-11.9,-1.8,2.6),(-13.2,-4.2,3.1),(-12.4,23,3.4))): banana(n,x,y,-.9,h)
bm=bmesh.new(); uv=bm.loops.layers.uv.new('uv')
def tuft(x,y,z,n,h):
    for _ in range(n):
        a=rng.uniform(0,6.28); l=h*rng.uniform(.5,1.2); b=rng.uniform(.2,.75); w=rng.uniform(.0025,.006); p=Vector((x+rng.normal(0,.03),y+rng.normal(0,.03),z)); s=Vector((-math.sin(a),math.cos(a),0)); d=Vector((math.cos(a),math.sin(a),0)); pr=None
        for i in range(5):
            t=i/4; q=p+d*(b*l*t*t)+Vector((0,0,l*t*(1-.35*b*t))); ww=w*(1-t*.92); c=(bm.verts.new(q-s*ww),bm.verts.new(q+s*ww))
            if pr: f=bm.faces.new((pr[0],pr[1],c[1],c[0])); f.smooth=True
            pr=c
for i in range(190): x=rng.uniform(-10.5,PX0-.12); y=-8+rng.beta(1.1,1.8)*36; tuft(x,y,bed(x,y).z-.01,int(rng.uniform(10,28)),rng.uniform(.10,.42))
for i in range(46): y=-9+rng.beta(1,1.5)*24; tuft(PX0+.0+rng.uniform(-.06,.0),y,-.10,int(rng.uniform(6,16)),rng.uniform(.08,.26))
for i in range(9): tuft(PX1-.05-abs(rng.normal(0,.03)),rng.uniform(-9,1.8),0,int(rng.uniform(5,12)),rng.uniform(.05,.16))
for i in range(5): tuft(rng.uniform(-1.7,-.5),WY-.06,0,int(rng.uniform(5,12)),rng.uniform(.05,.15))
finish(bm,'weeds','grass','foliage',uv=None)
sc.unit_settings.system='METRIC'; tris=0
for o in bpy.data.objects:
    if o.type=='MESH': o.data.calc_loop_triangles(); tris+=len(o.data.loop_triangles)
print('objects',len(bpy.data.objects),'tris',tris); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(WORK+'/station.blend'))
