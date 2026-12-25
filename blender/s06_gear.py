"""Stage 6: original hard/soft gear -> work/gear_<part>.npz  (V,F as tris, UV per corner, part ids).  usage: s06_gear.py flashlight|pack"""
import sys,os; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__))]
import numpy as np, bpy, bmesh, math; from rig import *
PART=sys.argv[1]; rng=np.random.default_rng(3)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; out={}
def link(me,name): o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); return o
def store(o,name,uv='smart',ang=66):
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); q=link(me,name+'_f')
    if uv=='smart':
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(ang),island_margin=.004,scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    me=q.data; me.calc_loop_triangles(); V=np.array([v.co[:] for v in me.vertices]); F=np.array([t.vertices[:] for t in me.loop_triangles]); L=np.array([t.loops[:] for t in me.loop_triangles]); U=np.array([d.uv[:] for d in me.uv_layers[0].data])[L]; N=np.array([n.vector[:] for n in me.corner_normals])[L]
    out[name+'_V'],out[name+'_F'],out[name+'_UV'],out[name+'_N']=V,F,U,N; print(name,len(V),len(F)); return q
def lathe(name,prof,n=96,fn=None,uvscale=1,sharp=35):
    bm=bmesh.new(); uvl=bm.loops.layers.uv.new('uv'); rings=[]; L=np.r_[0,np.cumsum(np.hypot(*np.diff(np.array(prof),axis=0).T))]
    for z,r in prof:
        ring=[]
        for k in range(n):
            a=2*np.pi*k/n; rr,zz=(r,z) if fn is None else fn(a,z,r); ring.append(bm.verts.new((rr*math.cos(a),rr*math.sin(a),zz)))
        rings.append(ring)
    for i in range(len(rings)-1):
        for k in range(n):
            j=(k+1)%n; f=bm.faces.new((rings[i][k],rings[i][j],rings[i+1][j],rings[i+1][k])); f.smooth=True
            for l,(u,v) in zip(f.loops,((k,i),(k+1,i),(k+1,i+1),(k,i+1))): l[uvl].uv=(u/n,L[v]/ (2*np.pi*.0135))
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=link(me,name); me.set_sharp_from_angle(angle=math.radians(sharp)); return o
def LX(prof): return [(z+(.055 if z>=.0905 else 0),r*(1+.26*min(1,max(0,(z-.0990)/.0045)))) for z,r in prof]      # longer barrel, bigger head
if PART=='flashlight':      # lathe axis = beam axis (+Z), origin at the tail end, metres
    rb=.0131
    body=[(.0036,.0),(.0036,.0078),(.0006,.0084),(0,.0092),(0,.0112),(.0012,.0124),(.0160,.0126),(.0166,.0118),(.0176,.0118),(.0182,rb-.0002)]
    z=.0182
    for k in range(3): body+=[(z+.0016,rb),(z+.0019,rb-.0008),(z+.0029,rb-.0008),(z+.0032,rb)]; z+=.0032
    body+=[(.032,rb),(.0325,rb-.0003),(.0905,rb-.0003),(.091,rb),(.096,rb),(.0965,.0121),(.0990,.0121),(.0995,.0138),(.1035,.0158)]
    z=.1035
    for k in range(4): body+=[(z+.0004,.0166),(z+.0022,.0166),(z+.0025,.0146),(z+.0037,.0146)]; z+=.0040
    body+=[(z,.0172),(.1255,.0190),(.1445,.0194),(.1452,.0190),(.1500,.0190)]
    def bez(a,z,r):
        if z>.2049: z=z-.0022*(math.cos(a*8)>.35)
        return r,z
    o=lathe('fl_body',LX(body+[(.1500,.0172),(.1462,.0170)]),128,bez); store(o,'body',None)
    o=lathe('fl_button',[(.0040,.0076),(.0012,.0076),(-.0008,.0072),(-.0019,.0058),(-.0024,.0036),(-.0026,.0)],48); store(o,'button',None)
    o=lathe('fl_reflector',LX([(.1462,.0170),(.1440,.0160),(.1400,.0140),(.1360,.0112),(.1330,.0076),(.1318,.0034),(.1318,.0026)]),96,sharp=80); store(o,'reflector',None)
    o=lathe('fl_led',LX([(.1318,.0028),(.1328,.0024),(.1332,.0012),(.1333,0)]),32,sharp=80); store(o,'led',None)
    o=lathe('fl_lens',LX([(.1462,0),(.1465,.0100),(.1466,.0169)]),64,sharp=80); store(o,'lens',None)
if PART=='pack':
    BACK=lambda z:np.interp(z,[.98,1.08,1.2,1.32,1.46],[-.098,-.082,-.102,-.122,-.108])-.012       # follows the wearer's back
    def pillow(name,cx,cz,w,h,d,y0,seg=.0095,round_=.03,press=2.2,frames=46,shrink=-.045,taper=.0,back=None,front_pin=False,mass=.3,seedn=0):
        """box pattern inflated + gravity-settled as real cloth so seams pucker and faces crease"""
        nx,ny,nz=[max(3,int(round(a/seg))) for a in (w,d,h)]; bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
        V=[];F=[];idx={}
        def vid(i,j,k):
            if (i,j,k) not in idx: idx[i,j,k]=len(V); V.append((i/nx-.5,j/ny,k/nz-.5))
            return idx[i,j,k]
        for i in range(nx):
            for k in range(nz):
                F.append((vid(i,0,k),vid(i+1,0,k),vid(i+1,0,k+1),vid(i,0,k+1))); F.append((vid(i,ny,k),vid(i,ny,k+1),vid(i+1,ny,k+1),vid(i+1,ny,k)))
            for j in range(ny): F.append((vid(i,j,0),vid(i,j+1,0),vid(i+1,j+1,0),vid(i+1,j,0))); F.append((vid(i,j,nz),vid(i+1,j,nz),vid(i+1,j+1,nz),vid(i,j+1,nz)))
        for k in range(nz):
            for j in range(ny): F.append((vid(0,j,k),vid(0,j,k+1),vid(0,j+1,k+1),vid(0,j+1,k))); F.append((vid(nx,j,k),vid(nx,j+1,k),vid(nx,j+1,k+1),vid(nx,j,k+1)))
        U=np.array(V); P=U.copy(); P[:,0]*=w*(1-taper*(U[:,2]+.5)); P[:,2]*=h
        q=np.stack([np.abs(P[:,0])-(w/2*(1-taper*(U[:,2]+.5))-round_),np.abs(P[:,2])-(h/2-round_)],1); m=(q>0).all(1); l=np.linalg.norm(q[m],axis=1); s=np.minimum(1,round_/np.maximum(l,1e-9)); lim=np.maximum(np.abs(q[m]).max(1)/l,1e-3); sc_=round_/ (round_/np.maximum(np.abs(q[m]).max(1)/l,1e-6))
        n=q[m]/l[:,None]; r=np.abs(q[m]).max(1); P[m,0]=np.sign(P[m,0])*((np.abs(P[m,0])-q[m,0])+n[:,0]*r); P[m,2]=np.sign(P[m,2])*((np.abs(P[m,2])-q[m,1])+n[:,1]*r)
        edge=np.clip(1-np.maximum(q.max(1)+round_,0)/round_,0,1)     # pillow profile
        P[:,1]=U[:,1]*d*(.62+.38*np.sqrt(edge)); zz=P[:,2]+cz; yb=(BACK(zz) if back is None else back(P[:,0],zz)); P=np.stack([P[:,0]+cx,yb-P[:,1],zz],1)+rng.normal(0,.0006,P.shape)
        F=[f[::-1] for f in F] if np.cross(P[F[0][1]]-P[F[0][0]],P[F[0][2]]-P[F[0][0]])[1]<0 else F
        me=bpy.data.meshes.new(name); me.from_pydata(P.tolist(),[],F); me.update(); o=link(me,name); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
        vg=o.vertex_groups.new(name='pin'); ib=[i for i in range(len(P)) if U[i,1]==0]; vg.add(ib,1.0,'REPLACE')
        seam=[i for i in range(len(P)) if U[i,1]==1 and (abs(abs(U[i,0])-.5)<1e-6 or abs(abs(U[i,2])-.5)<1e-6)]; vg.add(seam,.35,'REPLACE')
        c=o.modifiers.new('c','CLOTH'); s=c.settings; s.quality=6; s.mass=mass; s.vertex_group_mass='pin'; s.tension_stiffness=s.compression_stiffness=30; s.shear_stiffness=14; s.bending_stiffness=.8; s.air_damping=4; s.use_pressure=True; s.uniform_pressure_force=press; s.shrink_min=shrink; c.point_cache.frame_end=frames
        for f in range(1,frames+1): sc.frame_set(f); o.evaluated_get(bpy.context.evaluated_depsgraph_get())
        bpy.ops.object.modifier_apply(modifier='c'); o.vertex_groups.clear(); o.data.shade_smooth(); sm=o.modifiers.new('sm','CORRECTIVE_SMOOTH') if False else None; return o
    def on_front(o):       # outer surface of an already simulated bag, to seat pockets on it
        from scipy.interpolate import LinearNDInterpolator,NearestNDInterpolator
        V=np.array([v.co[:] for v in o.data.vertices]); N=np.array([v.normal[:] for v in o.data.vertices]); m=N[:,1]<-.35; a=NearestNDInterpolator(V[m][:,[0,2]],V[m][:,1]); b=LinearNDInterpolator(V[m][:,[0,2]],V[m][:,1]); return lambda x,z:np.where(np.isnan(b(x,z)),a(x,z),b(x,z))+.004
    main=pillow('main',0,1.205,.315,.43,.165,0,round_=.05,press=2.6,taper=.06); store(main,'main'); fr=on_front(main)
    pocket=pillow('pocket',0,1.115,.225,.205,.058,0,round_=.03,press=2.2,back=fr,seg=.0085,frames=40); store(pocket,'pocket')
    def lidback(x,z): return np.where(z>1.36,BACK(np.minimum(z,1.45))-.004,fr(x,np.maximum(z,1.05)))
    # lid: one sheet of canvas, pinned along the back seam, draped over the filled bag, then given thickness and a bound edge
    from scipy.interpolate import CubicSpline
    top=np.array([v.co[2] for v in main.data.vertices]).max(); path=np.array([[BACK(1.40)-.004,top-.040],[BACK(1.42)-.012,top+.010],[BACK(1.42)-.070,top+.026],[BACK(1.42)-.140,top+.018],[BACK(1.42)-.200,top-.030],[BACK(1.42)-.220,top-.090],[BACK(1.42)-.222,top-.150]])
    dl=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]; C=CubicSpline(dl,path); nu,nv=46,52; wd=.345; bm=bmesh.new(); g_=[]
    for j in range(nv+1):
        p=C(dl[-1]*j/nv); r=[]
        for i in range(nu+1):
            a_=(i/nu-.5)*2; drop=max(0,abs(a_)-.80)/.20; rc=max(0,(abs(a_)-.8)/.2)*max(0,(j/nv-.88)/.12); r.append(bm.verts.new((a_*wd/2-np.sign(a_)*drop*.020,p[0]+.02*rc,p[1]-.030*drop**1.5+.012*rc)))
        g_.append(r)
    for j in range(nv):
        for i in range(nu): bm.faces.new((g_[j][i],g_[j+1][i],g_[j+1][i+1],g_[j][i+1]))
    me=bpy.data.meshes.new('lid'); bm.to_mesh(me); bm.free(); lid=link(me,'lid'); main.modifiers.new('col','COLLISION'); main.collision.thickness_outer=.003; main.collision.cloth_friction=30
    vg=lid.vertex_groups.new(name='pin'); vg.add(list(range((nu+1)*2)),1.,'REPLACE'); c=lid.modifiers.new('c','CLOTH'); s_=c.settings; s_.quality=8; s_.mass=.5; s_.vertex_group_mass='pin'; s_.tension_stiffness=s_.compression_stiffness=35; s_.shear_stiffness=12; s_.bending_stiffness=1.6; s_.air_damping=3; s_.shrink_min=-.012; c.collision_settings.distance_min=.003
    for f in range(1,61): sc.frame_set(f); lid.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=lid; lid.select_set(True); bpy.ops.object.modifier_apply(modifier='c')
    m=lid.modifiers.new('sol','SOLIDIFY'); m.thickness=.0032; m.offset=1; bpy.ops.object.modifier_apply(modifier='sol'); lid.data.shade_smooth(); main.modifiers.clear(); lid.data.set_sharp_from_angle(angle=math.radians(60)); store(lid,'lid')
    for sg,nm in ((1,'sideR'),(-1,'sideL')):
        V=np.array([v.co[:] for v in main.data.vertices]); xm=V[(np.abs(V[:,2]-1.12)<.05)][:,0].max()
        s1=pillow(nm,0,0,.115,.20,.040,0,round_=.022,press=1.8,back=lambda x,z:z*0,seg=.0085,frames=32); Q_=np.array([v.co[:] for v in s1.data.vertices]); P=np.stack([sg*(xm-.012-Q_[:,1]),-.185+sg*0-Q_[:,0]*1.,Q_[:,2]+1.095],1)
        [setattr(v,'co',P[i].tolist()) for i,v in enumerate(s1.data.vertices)]
        bm=bmesh.new(); bm.from_mesh(s1.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(s1.data); bm.free(); s1.data.shade_smooth(); store(s1,nm)
    # webbing: ribbons draped over the finished bag silhouette
    import mathutils; from mathutils.bvhtree import BVHTree
    dg=bpy.context.evaluated_depsgraph_get(); bms=bmesh.new()
    for o in (main,lid,pocket): bms.from_mesh(o.data)
    bv=BVHTree.FromBMesh(bms)
    def ribbon(name,pts,w,th=.0016,side=None,samples=60,project=True,push=0.):
        C=CubicSpline(np.linspace(0,1,len(pts)),np.array(pts)); u=np.linspace(0,1,samples); P=C(u); T_=np.gradient(P,axis=0); T_/=np.linalg.norm(T_,axis=1,keepdims=True); S=np.array(side,float); V=[];F=[];UVs=[]
        N=np.cross(T_,S); N/=np.linalg.norm(N,axis=1,keepdims=True); Sd=np.cross(N,T_)
        ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; m=4; grid=np.zeros((samples,m+1,3))
        for i in range(samples):
            for j in range(m+1):
                p=P[i]+Sd[i]*(j/m-.5)*w
                if project:
                    h=bv.ray_cast(mathutils.Vector(p+N[i]*.06),mathutils.Vector(-N[i]),.12)
                    if h[0] is not None: p=np.array(h[0])+N[i]*.0012
                grid[i,j]=p
        grid=np.stack([np.apply_along_axis(lambda a:np.convolve(np.pad(a,2,mode='edge'),[.1,.2,.4,.2,.1],'valid'),0,grid[:,j]) for j in range(m+1)],1); grid=np.maximum(0,0)+grid
        N=N*np.where((N@np.array([0,-1.,.6])).mean()<0,-1,1); grid=grid+N[:,None]*push; top=grid+N[:,None]*th; bot=grid-N[:,None]*.0004; bm=bmesh.new(); uvl=bm.loops.layers.uv.new('uv'); a=[[bm.verts.new(top[i,j]) for j in range(m+1)] for i in range(samples)]; b=[[bm.verts.new(bot[i,j]) for j in range(m+1)] for i in range(samples)]
        def fc(vs,uv): f=bm.faces.new(vs); f.smooth=True; [setattr(l[uvl],'uv',x) for l,x in zip(f.loops,uv)]
        for i in range(samples-1):
            v0,v1=ln[i]/w,ln[i+1]/w
            for j in range(m): fc((a[i][j],a[i][j+1],a[i+1][j+1],a[i+1][j]),((j/m,v0),((j+1)/m,v0),((j+1)/m,v1),(j/m,v1)))
            fc((b[i][0],a[i][0],a[i+1][0],b[i+1][0]),((.0,v0),(.03,v0),(.03,v1),(0,v1))); fc((a[i][m],b[i][m],b[i+1][m],a[i+1][m]),((.97,v0),(1,v0),(1,v1),(.97,v1)))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=link(me,name); me.set_sharp_from_angle(angle=math.radians(50)); return o,grid,N
    webs=[]; from scipy.spatial import ConvexHull; HULL={}
    allV=np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o in (main,lid,pocket)])
    for sx in (-1,1):        # a tensioned strap follows the convex silhouette of whatever it crosses
        x=.070*sx; q=allV[np.abs(allV[:,0]-x)<.013][:,1:]; h=q[ConvexHull(q).vertices]; c=h.mean(0); a_=np.arctan2(h[:,1]-c[1],-(h[:,0]-c[0])); o_=np.argsort(-a_); h=h[o_]; a_=a_[o_]
        k=(a_<np.radians(100))&(a_>np.radians(-78)); h=h[k]; l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(h,axis=0),axis=1))]; u=np.linspace(0,l[-1],70); h=np.stack([np.interp(u,l,h[:,0]),np.interp(u,l,h[:,1])],1)
        for _ in range(3): h[1:-1]=.25*h[:-2]+.5*h[1:-1]+.25*h[2:]
        HULL[sx]=h; o,g_,N_=ribbon('w1',[[x,y,z] for y,z in h],.020,side=[1,0,0],project=False,samples=80,push=.0022); webs.append(o)
    hl,_,_=ribbon('haul',[[-.028,BACK(1.44)-.006,top-.015],[-.026,BACK(1.44)-.014,top+.030],[0,BACK(1.44)-.016,top+.046],[.026,BACK(1.44)-.014,top+.030],[.028,BACK(1.44)-.006,top-.015]],.018,.0022,side=[0,1,0],project=False,samples=40); webs.append(hl)
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in webs]; bpy.context.view_layer.objects.active=webs[0]; bpy.ops.object.join(); store(webs[0],'web',None)
    # side-release buckles
    bk=[]
    for sx in (-1,1):
        x=.070*sx; z=1.262; y=float(np.interp(z,HULL[sx][::-1,1],HULL[sx][::-1,0]))-.001
        for (dx,dz,w,hh,t) in ((0,0,.030,.022,.0065),(0,-.019,.026,.016,.0052),(0,.0165,.030,.007,.0058)):
            bpy.ops.mesh.primitive_cube_add(size=1,location=(x+dx,y-.0045,z+dz)); o=bpy.context.object; o.scale=(w,t,hh); bpy.ops.object.transform_apply(location=True); b=o.modifiers.new('b','BEVEL'); b.width=.0016; b.segments=3; bpy.ops.object.modifier_apply(modifier='b'); bk.append(o)
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in bk]; bpy.context.view_layer.objects.active=bk[0]; bpy.ops.object.join(); bk[0].data.set_sharp_from_angle(angle=math.radians(40)); store(bk[0],'buckle')
np.savez_compressed(WORK+f'/gear_{PART}.npz',**out)
