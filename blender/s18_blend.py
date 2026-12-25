"""Stage 18: the editable scene. station + explorer (armature, baked action, cloth caches) + station master + lamps + camera -> blender/stasiun_scene.blend
Textures stay linked by relative path (../godot/textures); cloth caches are PC2 files in blender/cache."""
import bpy,numpy as np,json,struct,os,re,math,sys; from mathutils import Matrix,Vector
R=os.path.abspath(os.path.dirname(os.path.abspath(__file__))+'/..'); W=R+'/work/'; OUT=R+'/blender/stasiun_scene.blend'; TX='//../godot/textures/'; os.makedirs(R+'/blender/cache',exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=W+'station.blend'); bpy.ops.wm.save_as_mainfile(filepath=OUT); sc=bpy.context.scene; FPS=30; sc.render.fps=FPS; sc.frame_start=0; sc.frame_end=929; START,END=-6.5,24.5; t2f=lambda t:(t-START)*FPS      # shot time t=0 is frame 195
C=np.load(W+'char.npz'); T=C['T']; MJ=json.load(open(R+'/shared/materials.json')); GD=open(R+'/godot/scripts/director.gd').read(); DOOR,CELL=[np.array(eval(re.search(r'const '+k+r' := (\[\[.*?\]\])',GD).group(1))) for k in('DOOR','CELL')]; BEAM=[(START,0),(7.915,0),(7.945,1)]+[(t,v) for t,v in CELL]
def coll(n):
    c=bpy.data.collections.get(n) or bpy.data.collections.new(n)
    if c.name not in sc.collection.children: sc.collection.children.link(c)
    return c
def img(f,data=False):
    i=bpy.data.images.get(f) or bpy.data.images.load(R+'/godot/textures/'+f); i.filepath=TX+f; i.colorspace_settings.name='Non-Color' if data else 'sRGB'; return i
def node(nt,t,x,y,**k):
    n=nt.nodes.new(t); n.location=(x,y)
    for a,b in k.items(): setattr(n,a,b)
    return n
# ---------------------------------------------------------------- materials: same scans, tints and wetness as the Godot shaders
def principled(m):
    m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); o=node(nt,'ShaderNodeOutputMaterial',900,0); b=node(nt,'ShaderNodeBsdfPrincipled',600,0); nt.links.new(b.outputs[0],o.inputs[0]); return nt,b
def soaked(nt,b,cs,rs,wet,dark=.45,film=.16):      # water darkens the colour and glazes the surface where the noise says it stands
    L=nt.links; geo=node(nt,'ShaderNodeNewGeometry',-900,-500); nz=node(nt,'ShaderNodeTexNoise',-700,-500); nz.inputs['Scale'].default_value=.9; L.new(geo.outputs['Position'],nz.inputs['Vector']); rp=node(nt,'ShaderNodeMapRange',-500,-500); rp.inputs['From Min'].default_value=.38; rp.inputs['From Max'].default_value=.62; rp.inputs['To Min'].default_value=.45*wet; rp.inputs['To Max'].default_value=wet; L.new(nz.outputs[0],rp.inputs['Value'])
    mc=node(nt,'ShaderNodeMix',200,150,data_type='RGBA',blend_type='MULTIPLY'); mc.inputs[7].default_value=(dark,dark*.98,dark*.95,1); L.new(rp.outputs[0],mc.inputs[0]); L.new(cs,mc.inputs[6]); L.new(mc.outputs[2],b.inputs['Base Color'])
    mr=node(nt,'ShaderNodeMix',200,-150); L.new(rp.outputs[0],mr.inputs[0]); L.new(rs,mr.inputs[2]); mr.inputs[3].default_value=film; L.new(mr.outputs[0],b.inputs['Roughness']); return rp
def textured(m,col,nrm,rgh,tint=(1,1,1),sat=1.,wet=.6,nk=1.,tile=None,ch='Red',dark=.45,film=.16):
    nt,b=principled(m); L=nt.links; vec=None
    if tile:      # object-space box projection for gear
        tc=node(nt,'ShaderNodeTexCoord',-1300,0); mp=node(nt,'ShaderNodeMapping',-1100,0); mp.inputs['Scale'].default_value=(tile,)*3; L.new(tc.outputs['Object'],mp.inputs[0]); vec=mp.outputs[0]
    def tex(f,y,data):
        n=node(nt,'ShaderNodeTexImage',-800,y); n.image=img(f,data)
        if tile: n.projection='BOX'; n.projection_blend=.3; L.new(vec,n.inputs[0])
        return n
    c=tex(col,300,False); hs=node(nt,'ShaderNodeHueSaturation',-450,300); hs.inputs['Saturation'].default_value=sat; L.new(c.outputs[0],hs.inputs['Color']); tn=node(nt,'ShaderNodeVectorMath',-250,300,operation='MULTIPLY'); tn.inputs[1].default_value=tint; L.new(hs.outputs[0],tn.inputs[0])
    r=tex(rgh,-200,True); sp=node(nt,'ShaderNodeSeparateColor',-450,-200); L.new(r.outputs[0],sp.inputs[0]); n=tex(nrm,0,True); nm=node(nt,'ShaderNodeNormalMap',350,-350); nm.inputs['Strength'].default_value=nk; L.new(n.outputs[0],nm.inputs['Color']); L.new(nm.outputs[0],b.inputs['Normal']); soaked(nt,b,tn.outputs[0],sp.outputs[ch],wet,dark,film); return nt,b
def flat(m,rgb,ro,metal=0.,emit=0.,wet=.3):
    nt,b=principled(m); b.inputs['Base Color'].default_value=(*rgb,1); b.inputs['Roughness'].default_value=ro; b.inputs['Metallic'].default_value=metal
    if emit: b.inputs['Emission Color'].default_value=(*rgb,1); b.inputs['Emission Strength'].default_value=emit
    return nt,b
have=set(os.listdir(R+'/godot/textures'))
for m in list(bpy.data.materials):
    j=MJ.get(m.name)
    if m.name+'_col.png' in have: textured(m,m.name+'_col.png',m.name+'_nrm.png',m.name+'_orm.png',wet=.35,ch='Green',dark=.8)
    elif j and 'tex' in j:
        t=j['tex']; nt,b=textured(m,t+'_col.jpg',t+'_nrm.jpg',t+'_rha.jpg',j['tint'],j.get('sat',1),j.get('wet',.6),j.get('nrm',1),film=.055 if j['kind']=='floor' else .22)
        if 'band' in j:      # painted wainscot
            L=nt.links; bd=j['band']; g=node(nt,'ShaderNodeNewGeometry',-600,700); s=node(nt,'ShaderNodeSeparateXYZ',-400,700); L.new(g.outputs['Position'],s.inputs[0]); lt=node(nt,'ShaderNodeMath',-200,700,operation='LESS_THAN'); lt.inputs[1].default_value=bd[0]; L.new(s.outputs[2],lt.inputs[0]); mx=node(nt,'ShaderNodeMix',0,500,data_type='RGBA'); mx.inputs[7].default_value=(*bd[1:4],1); fa=node(nt,'ShaderNodeMath',-50,700,operation='MULTIPLY'); fa.inputs[1].default_value=.8; L.new(lt.outputs[0],fa.inputs[0]); L.new(fa.outputs[0],mx.inputs[0]); src=[l for l in L if l.to_node.bl_idname=='ShaderNodeMix' and l.to_socket==l.to_node.inputs[6] and l.to_node!=mx][0]; a,z=src.from_socket,src.to_socket; L.remove(src); L.new(a,mx.inputs[6]); L.new(mx.outputs[2],z)
    elif j: flat(m,j['flat'],j.get('rough',.6),emit={'lamp_glow':40,'tube_glow':9,'signal_red':12}.get(m.name,0))
def new(n): return bpy.data.materials.new(n)
SCAN=dict(glove=('fabric_leather_02',(1.3,.92,.6),5),boot=('brown_leather',(.6,.45,.35),4),sole=('brown_leather',(.18,.17,.16),5),canvas=('denim_fabric_04',(.75,.78,.48),3.6),canvas_lid=('denim_fabric_04',(.62,.65,.4),3.6),webbing=('denim_fabric_04',(.22,.21,.18),6),webbing_pad=('denim_fabric_04',(.25,.24,.21),5)); X={}
for k,(t,c,s) in SCAN.items(): X[k]=new('chr_'+k); textured(X[k],t+'_col.jpg',t+'_nrm.jpg',t+'_rha.jpg',c,.6,.6,.8,s,film=.3)
for k in('jacket','pants'): X[k]=new('chr_'+k); textured(X[k],k+'_col.png',k+'_nrm.png',k+'_orm.png',wet=.8,ch='Green',dark=.55,film=.42)
for k,(c,r,me) in dict(plastic=((.018,.018,.019),.42,0),skin=((.30,.17,.11),.5,0),torch_button=((.30,.075,.02),.55,0),torch_reflector=((.8,.8,.8),.1,1)).items(): X[k]=new('chr_'+k); flat(X[k],c,r,me)
nt,b=flat(X.setdefault('torch_body',new('chr_torch_body')),(.55,.32,.03),.34); tc=node(nt,'ShaderNodeTexCoord',-900,0); s=node(nt,'ShaderNodeSeparateXYZ',-700,0); nt.links.new(tc.outputs['Generated'],s.inputs[0]); lt=node(nt,'ShaderNodeMath',-500,0,operation='LESS_THAN'); lt.inputs[1].default_value=.157; nt.links.new(s.outputs[2],lt.inputs[0]); mx=node(nt,'ShaderNodeMix',-200,0,data_type='RGBA'); mx.inputs[6].default_value=(.55,.32,.03,1); mx.inputs[7].default_value=(.02,.02,.02,1); nt.links.new(lt.outputs[0],mx.inputs[0]); nt.links.new(mx.outputs[2],b.inputs['Base Color'])
for k,e in(('torch_lens',3.),('torch_led',90.)):
    X[k]=new('chr_'+k); nt,b=flat(X[k],(1,.95,.86),.1,emit=e); p=b.inputs['Emission Strength']
    for t,v in BEAM: p.default_value=v*e; p.keyframe_insert('default_value',frame=t2f(t))
FIG=dict(fig_trousers=((.03,.034,.05),.8),fig_coat=((.05,.06,.10),.75),fig_skin=((.36,.21,.14),.5),fig_hair=((.015,.012,.01),.5),fig_shoe=((.02,.018,.016),.35),fig_black=((.015,.015,.017),.35),fig_red=((.42,.018,.014),.6),fig_gold=((.6,.42,.12),.35),fig_wood=((.2,.11,.05),.5),fig_green=((.02,.20,.07),.4),fig_white=((.62,.6,.54),.45))
for k,(c,r) in FIG.items(): X[k]=new(k); flat(X[k],c,r)
# ---------------------------------------------------------------- explorer
cx=coll('Explorer')
def mesh(n,V,F,mt,uv=None,c=cx):
    me=bpy.data.meshes.new(n); me.vertices.add(len(V)); me.vertices.foreach_set('co',np.asarray(V,np.float32).ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.astype(np.int32).ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,3,dtype=np.int32)); me.update(calc_edges=True)
    if uv is not None: l=me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv',np.asarray(uv,np.float32)[F.ravel()].ravel())
    me.polygons.foreach_set('use_smooth',np.ones(len(F),bool)); me.materials.append(mt); me.validate(); o=bpy.data.objects.new(n,me); c.objects.link(o); return o
names=[str(n) for n in C['names']]; P=C['P'].astype(int); H=C['H'].astype(float); BH=C['bindH'].astype(float); D,Q=C['D'].astype(float),C['Q'].astype(float); nb=len(names); hd=H.copy(); k0=np.argmin(abs(T))
for n in('flashlight','switch'): hd[names.index(n)]=0
kids=[[j for j in range(nb) if P[j]==i and names[j] not in('pack','flashlight','switch')] for i in range(nb)]
arm=bpy.data.objects.new('ExplorerRig',bpy.data.armatures.new('ExplorerRig')); cx.objects.link(arm); bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT'); eb=arm.data.edit_bones; B=[]
for i,n in enumerate(names):
    e=eb.new(n); e.head=hd[i]; ch=[hd[j] for j in kids[i] if np.linalg.norm(hd[j]-hd[i])>.012]; d=(np.mean(ch,0)-hd[i]) if ch else ((np.array([0,0,.06])) if n in('head','pack','flashlight','switch') else (hd[i]-hd[P[i]] if P[i]>=0 else np.array([0,0,.1]))); ln=np.linalg.norm(d); d=d/ln*max(min(ln,.45),.018); e.tail=hd[i]+d; e.use_deform=True; B.append(e)
for i in range(nb):
    if P[i]>=0: B[i].parent=B[P[i]]
bpy.ops.object.mode_set(mode='OBJECT'); arm.show_in_front=True; arm.data.display_type='STICK'
RM=np.array([np.array(arm.data.bones[n].matrix_local) for n in names]); keep=np.where((T>=START-1e-6)&(T<=END+1e-6))[0][::2]; nf=len(keep)      # vertex -> D(v-bindH)+Q  ==  bone matrix  T(Q) D T(-bindH) RM
G=np.zeros((nf,nb,4,4)); G[...,3,3]=1; G[...,:3,:3]=D[keep]; G[...,:3,3]=Q[keep]-np.einsum('fbij,bj->fbi',D[keep],BH); PM=np.einsum('fbij,bjk->fbik',G,RM); BA=np.zeros_like(PM)
for i in range(nb):
    if P[i]<0: BA[:,i]=np.linalg.inv(RM[i])@PM[:,i]
    else: p=P[i]; BA[:,i]=np.linalg.inv(np.linalg.inv(RM[p])@RM[i])@(np.linalg.inv(PM[:,p])@PM[:,i])
act=bpy.data.actions.new('Explorer_threshold'); arm.animation_data_create(); arm.animation_data.action=act
try: bag=act.fcurve_ensure_for_datablock
except AttributeError: bag=None
if bag is not None and not arm.animation_data.action_slot: arm.animation_data.action_slot=act.slots.new(id_type='OBJECT',name='ExplorerRig')
fr=np.arange(nf,dtype=np.float32)
def curve(path,ix,v,grp):
    f=act.fcurve_ensure_for_datablock(arm,path,index=ix,group_name=grp) if bag else act.fcurves.new(path,index=ix,action_group=grp); f.keyframe_points.add(nf); co=np.empty(nf*2,np.float32); co[::2]=fr; co[1::2]=v; f.keyframe_points.foreach_set('co',co); f.keyframe_points.foreach_set('interpolation',np.full(nf,1,np.int32)); f.update()
for i,n in enumerate(names):
    arm.pose.bones[n].rotation_mode='QUATERNION'; q=np.array([Matrix(BA[f,i][:3,:3].tolist()).to_quaternion()[:] for f in range(nf)])
    for f in range(1,nf):
        if q[f]@q[f-1]<0: q[f]=-q[f]
    pth=f'pose.bones["{n}"].'; [curve(pth+'rotation_quaternion',k,q[:,k],n) for k in range(4)]; lo=BA[:,i,:3,3]
    if np.abs(lo).max()>2e-5: [curve(pth+'location',k,lo[:,k],n) for k in range(3)]
def skin(n,i):      # exact world positions of a part at sample i
    V=C[n+'/V'].astype(float); bi,bw=C[n+'/BI'],C[n+'/BW'].astype(float); o=np.zeros_like(V)
    for k in range(8): b=bi[:,k]; o+=bw[:,k,None]*(np.einsum('nij,nj->ni',D[i][b],V-BH[b])+Q[i][b])
    return o
OFF={n:C[n+'/OFF'] for n in('jacket','pants','strap')}; err=[]
for n,m in C['parts']:
    n,m=str(n),str(m); V=C[n+'/V']; o=mesh(n,V,C[n+'/T'],X[m],C[n+'/UV'] if n+'/UV' in C.files else None); o.parent=arm; bi,bw=C[n+'/BI'],C[n+'/BW']
    for b in np.unique(bi[bw>0]):
        g=o.vertex_groups.new(name=names[b])
        for k in range(8):
            ii=np.where((bi[:,k]==b)&(bw[:,k]>0))[0]
            if len(ii)==0: continue
            w=bw[ii,k].round(4)
            if np.ptp(w)<1e-6: g.add(ii.tolist(),float(w[0]),'ADD')
            else: [g.add([int(a)],float(c),'ADD') for a,c in zip(ii,w)]
    md=o.modifiers.new('Armature','ARMATURE'); md.object=arm
    if n in OFF:      # simulated cloth: absolute positions from the solver, one PC2 sample per frame
        f=open(R+f'/blender/cache/{n}.pc2','wb'); f.write(struct.pack('<12siiffi',b'POINTCACHE2\0',1,len(V),0.,1.,nf)); sm=C[n+'/SIM']
        for i in keep: f.write((skin(n,i)+OFF[n][i][sm]).astype('<f4').tobytes())
        f.close(); mc=o.modifiers.new('ClothCache','MESH_CACHE'); mc.cache_format='PC2'; mc.filepath=f'//cache/{n}.pc2'; mc.frame_start=0; mc.interpolation='LINEAR'; md.show_viewport=md.show_render=False
# ---------------------------------------------------------------- station master
cf=coll('StationMaster'); Z=np.load(W+'figure.npz'); hp=Vector(Z['HEADPIVOT'].tolist()); hn=bpy.data.objects.new('MasterHead',None); hn.empty_display_size=.15; hn.location=hp; cf.objects.link(hn); mr=bpy.data.objects.new('MasterRoot',None); mr.empty_display_size=.3; cf.objects.link(mr); hn.parent=mr; mob=[]
for n,m in Z['parts']:
    n,m=str(n),str(m); V=Z[n+'/V']-(np.array(hp) if n.startswith('head') else 0); o=mesh('master_'+n,V,Z[n+'/T'],X[m],c=cf)
    o.parent=hn if n.startswith('head') else mr; mob.append(o)
e5=lambda t,a,b:(lambda u:u*u*u*(10-15*u+6*u*u))(min(max((t-a)/(b-a),0),1)); rad=math.radians
def euler(x,y,z): return (Matrix.Rotation(z,3,'Z')@Matrix.Rotation(-y,3,'Y')@Matrix.Rotation(x,3,'X'))      # director.gd angles (x pitch, z roll) in Blender axes
for f in range(930):      # same acting as director.gd: far in the hall, gone, then close
    t=START+f/FPS; far=t<14.0; mr.location=(.98,9.45,0) if far else (.80,5.30,0)
    mr.rotation_euler=(0,0,rad(-7)) if far else euler(rad(.25)*math.sin(t*1.3),rad(.35)*math.sin(t*.9),rad(176)).to_euler('XYZ')
    hn.rotation_euler=euler(0,rad(2)*e5(t,10.75,12),rad(-46)*e5(t,10.75,12.15)).to_euler('XYZ') if far else euler(rad(-11+7*e5(t,21.9,23.3)),rad(9)*e5(t,22,23.5),0).to_euler('XYZ')
    for o,p in((mr,'location'),(mr,'rotation_euler'),(hn,'rotation_euler')): o.keyframe_insert(p,frame=f)
for o in mob:
    for t,h in((START,False),(14.0,True),(21.0333,False)): o.hide_render=o.hide_viewport=h; o.keyframe_insert('hide_render',frame=round(t2f(t))); o.keyframe_insert('hide_viewport',frame=round(t2f(t)))
# ---------------------------------------------------------------- lamps (Godot values -> watts, matched by eye), camera, air
cl=coll('Lights')
def lamp(n,k,loc,rot,col,W_,**a):
    l=bpy.data.lights.new(n,k); l.color=col; l.energy=W_; [setattr(l,x,y) for x,y in a.items()]; o=bpy.data.objects.new(n,l); o.location=loc; o.rotation_euler=[math.radians(r) for r in rot]; cl.objects.link(o); return o
door=lamp('DoorLamp','SPOT',(.55,1.63,3.60),(0,0,0),(1,.55,.22),150,spot_size=math.radians(158),spot_blend=.4,shadow_soft_size=.03)
for i,(y,z,e) in enumerate(((-3.55,2.84,16),(-10.5,2.88,11))): lamp(['TubeNear','TubeFar'][i],'AREA',(.55,y,z),(0,0,0),(.86,1,.84),e,shape='RECTANGLE',size=.05,size_y=1.2)
lamp('PostLamp','SPOT',(-9.42,7.02,6.18),(0,0,0),(.62,.80,1),900,spot_size=math.radians(166),spot_blend=.4,shadow_soft_size=.05); lamp('SignalGlow','POINT',(-5.95,30.6,4.35),(0,0,0),(1,.03,.01),25)
tl=lamp('Flashlight','SPOT',(0,0,0),(0,0,0),(1,.93,.80),420,spot_size=math.radians(40),spot_blend=.75,shadow_soft_size=.012); cn=tl.constraints.new('CHILD_OF'); cn.target=arm; cn.subtarget='flashlight'; cn.inverse_matrix=Matrix(RM[names.index('flashlight')].tolist()).inverted(); tl.location=(0,0,.206); tl.rotation_euler=(math.pi,0,0)
for t,v in BEAM: tl.data.energy=420*v; tl.data.keyframe_insert('energy',frame=t2f(t))
for t,v in DOOR:
    if t<=END+.1: door.data.energy=150*v; door.data.keyframe_insert('energy',frame=t2f(t))
def linear(idb):
    a=idb.animation_data and idb.animation_data.action
    if not a: return
    try: cs=[f for l in a.layers for s in l.strips for b in s.channelbags for f in b.fcurves]
    except AttributeError: cs=a.fcurves
    for f in cs:
        for k in f.keyframe_points: k.interpolation='LINEAR'
[linear(d) for d in (door.data,tl.data,X['torch_lens'].node_tree,X['torch_led'].node_tree)]
K=np.load(W+'camera.npz'); cd=bpy.data.cameras.new('ShotCamera'); cam=bpy.data.objects.new('ShotCamera',cd); coll('Camera').objects.link(cam); sc.camera=cam; cd.sensor_fit='VERTICAL'; cd.sensor_height=20.25; cd.clip_start=.05; cd.dof.use_dof=True; cd.dof.aperture_fstop=2.0; cam.rotation_mode='XYZ'
for f,i in enumerate(keep[:930]):
    cam.location=K['pos'][i]; Mx=Matrix.Rotation(K['yaw'][i],4,'Z')@Matrix.Rotation(math.pi/2+K['pitch'][i],4,'X')@Matrix.Rotation(K['roll'][i],4,'Z'); cam.rotation_euler=Mx.to_euler('XYZ',cam.rotation_euler); cd.lens=20.25/2/math.tan(math.radians(K['fov'][i]/2)); cd.dof.focus_distance=K['focus'][i]
    cam.keyframe_insert('location',frame=f); cam.keyframe_insert('rotation_euler',frame=f); cd.keyframe_insert('lens',frame=f); cd.dof.keyframe_insert('focus_distance',frame=f)
w=sc.world or bpy.data.worlds.new('Night'); sc.world=w; w.use_nodes=True; nt=w.node_tree; nt.nodes.clear(); o=node(nt,'ShaderNodeOutputWorld',300,0); bg=node(nt,'ShaderNodeBackground',0,0); bg.inputs[0].default_value=(.0085,.0125,.019,1); nt.links.new(bg.outputs[0],o.inputs[0])
bm=bpy.data.meshes.new('Mist'); v=[(x,y,z) for x in(-12,7) for y in(-16,32) for z in(-.6,7)]; bm.from_pydata(v,[],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); mo=bpy.data.objects.new('Mist',bm); coll('Atmosphere').objects.link(mo); mm=new('mist'); mm.use_nodes=True; nt=mm.node_tree; nt.nodes.clear(); o=node(nt,'ShaderNodeOutputMaterial',300,0); vs=node(nt,'ShaderNodeVolumeScatter',0,0); vs.inputs['Density'].default_value=.012; vs.inputs['Anisotropy'].default_value=.55; nt.links.new(vs.outputs[0],o.inputs['Volume']); bm.materials.append(mm); mo.display_type='WIRE'
r=sc.render; r.engine='CYCLES'; r.resolution_x,r.resolution_y=1920,1080; r.resolution_percentage=100; r.use_motion_blur=True; r.motion_blur_shutter=.5; sc.cycles.samples=192; sc.cycles.use_denoising=True; sc.cycles.volume_max_steps=128; sc.view_settings.view_transform='AgX'; sc.view_settings.exposure=.6; r.filepath='//render/stasiun_'
for t,n in((START,'approach'),(0,'first frame of the 12 s cut'),(3.4,'slows'),(5.73,'stops'),(6.4,'raises light'),(7.92,'switch'),(9.7,'focus to figure'),(10.75,'he hears'),(13.05,'cell fails'),(14.6,'shakes it'),(15.47,'light back'),(17.6,'steps in'),(19.56,'scrape'),(21.45,'he is close'),(24.02,'dark')): sc.timeline_markers.new(n,frame=round(t2f(t)))
sc.frame_set(0); bpy.ops.wm.save_as_mainfile(filepath=OUT,compress=True)
# ---------------------------------------------------------------- check: the armature must land every vertex where the solver and the engine do
for t in(-5.0,1.0,5.0,7.9,11.5,14.8,18.0,21.7,24.0):
    f=round(t2f(t)); sc.frame_set(f); dg=bpy.context.evaluated_depsgraph_get(); i=keep[f]
    for n in('glove','boot','torch_body','pack_main','jacket'):
        o=bpy.data.objects[n].evaluated_get(dg); a=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',a); a=(np.array(o.matrix_world)[:3,:3]@a.reshape(-1,3).T).T+np.array(o.matrix_world)[:3,3]; e=skin(n,i)+(OFF[n][i][C[n+'/SIM']] if n in OFF else 0); err.append((n,t,float(np.abs(a-e).max())))
    fl=np.array(tl.evaluated_get(dg).matrix_world); ax=C['axis'][i]; print(t,'lamp vs lens %.5f m'%np.linalg.norm(fl[:3,3]-(C['tail'][i]+ax*.206)),'beam angle %.3f deg'%math.degrees(math.acos(min(1,float(-fl[:3,2]@ax)))))
print('largest vertex error (m):',max(err,key=lambda e:e[2])); print('saved',OUT,os.path.getsize(OUT)/1e6,'MB')
