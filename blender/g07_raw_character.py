"""Game stage 7: the main character on its own, for use elsewhere. Rig, 22 parts, textures, game clips (with cloth folds) and the film take -> OUT/penjelajah.blend, penjelajah.glb, textures/
python3 blender/g07_raw_character.py [OUT, a folder that does not exist yet]"""
import bpy,numpy as np,os,shutil,math,sys; from mathutils import Matrix; from PIL import Image
R=os.path.abspath(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path.insert(0,R+'/blender'); from explorer import load; OUT=os.path.abspath(sys.argv[1] if len(sys.argv)>1 else R+'/work/karakter_utama'); os.makedirs(OUT+'/textures')
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.name='Penjelajah'; bpy.context.preferences.filepaths.save_version=0; FPS=30; sc.render.fps=FPS; sc.unit_settings.system='METRIC'
C=load(); K=np.load(R+'/work/game/clips.npz'); names=[str(n) for n in C['names']]; P=C['P'].astype(int); nb=len(names); BH=C['bindH'].astype(float); H=C['H'].astype(float); T=C['T']; D,Q=C['D'].astype(float),C['Q'].astype(float); ix=names.index
assert names==[str(n) for n in K['names']]
# ---- clips back to global deltas, Blender axes
M=np.array([[1,0,0],[0,0,1],[0,-1,0]],float); from scipy.spatial.transform import Rotation as Ro
def clip(k):
    r=Ro.from_quat(K[k+'/rot'].reshape(-1,4)).as_matrix().reshape(-1,nb,3,3); r=np.einsum('ji,fbjk,kl->fbil',M,r,M); p=K[k+'/pos'].astype(float)@M; d=np.zeros_like(r); q=np.zeros_like(p); done=set()
    while len(done)<nb:
        for b in range(nb):
            a=P[b]
            if b in done or (a>=0 and a not in done): continue
            if a<0: d[:,b],q[:,b]=r[:,b],p[:,b]
            else: d[:,b]=d[:,a]@r[:,b]; q[:,b]=q[:,a]+np.einsum('fij,fj->fi',d[:,a],p[:,b])
            done.add(b)
    return d,q
# ---- armature. The torch is stored around its own origin; at rest it goes where the right hand holds it
wd,wq=clip('walk'); f,w=ix('flashlight'),ix('wrist.R'); X4=lambda A,b:np.vstack([np.c_[A,b],[0,0,0,1]]); G4=lambda d,q,b,h:X4(d[b],q[b]-d[b]@h[b])
hold=np.linalg.inv(G4(wd[0],wq[0],w,BH))@X4(wd[0,f],wq[0,f]); held=[f,ix('switch')]; assert P[held[1]]==f and np.allclose(BH[f],0)
hd=H.copy(); hd[f]=0; hd[held[1]]=BH[held[1]]; kids=[[j for j in range(nb) if P[j]==i and names[j] not in('pack','flashlight','switch')] for i in range(nb)]
cx=bpy.data.collections.new('Penjelajah'); sc.collection.children.link(cx); arm=bpy.data.objects.new('Rig',bpy.data.armatures.new('Rig')); cx.objects.link(arm); bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT'); B=[]
for i,n in enumerate(names):
    e=arm.data.edit_bones.new(n); ch=[hd[j] for j in kids[i] if np.linalg.norm(hd[j]-hd[i])>.012]; d=(np.mean(ch,0)-hd[i]) if ch else (np.array([0,0,.06]) if n in('head','pack','flashlight','switch') else hd[i]-hd[P[i]]); ln=np.linalg.norm(d); d=d/ln*max(min(ln,.45),.018); a,b=hd[i],hd[i]+d
    if i in held: a,b=[(hold@np.r_[v,1])[:3] for v in(a,b)]
    e.head=a; e.tail=b; B.append(e)
for i in range(nb):
    if P[i]>=0: B[i].parent=B[P[i]]
bpy.ops.object.mode_set(mode='OBJECT'); arm.show_in_front=True; arm.data.display_type='STICK'; RM=np.array([np.array(arm.data.bones[n].matrix_local) for n in names]); HI=np.linalg.inv(hold)
def poses(d,q):      # global deltas -> bone channels
    n=len(d); G=np.zeros((n,nb,4,4)); G[...,3,3]=1; G[...,:3,:3]=d; G[...,:3,3]=q-np.einsum('fbij,bj->fbi',d,BH)
    for b in held: G[:,b]=G[:,b]@HI
    PM=G@RM; A=np.zeros_like(PM)
    for i in range(nb): p=P[i]; A[:,i]=np.linalg.inv(RM[i])@PM[:,i] if p<0 else np.linalg.inv(np.linalg.inv(RM[p])@RM[i])@(np.linalg.inv(PM[:,p])@PM[:,i])
    return A
arm['lipatan']=-1.; arm.id_properties_ui('lipatan').update(min=-1.,max=200.,description='Lipatan kain mana yang tampil (diisi oleh tiap Action)')
for n in names: arm.pose.bones[n].rotation_mode='QUATERNION'
def action(name,d,q,frames,fold=None,loop=False):
    A=poses(d,q)
    if loop: A=np.concatenate([A,A[:1]]); 
    n=len(A); a=bpy.data.actions.new(name); a.use_fake_user=True; a.use_frame_range=True; a.frame_start,a.frame_end=float(frames[0]),float(frames[-1]); a.use_cyclic=loop; arm.animation_data_create(); arm.animation_data.action=a; s=a.slots.new(id_type='OBJECT',name='Rig') if not len(a.slots) else a.slots[0]; arm.animation_data.action_slot=s
    def curve(path,k,fr,v,g):
        c=a.fcurve_ensure_for_datablock(arm,path,index=k,group_name=g) if k>=0 else a.fcurve_ensure_for_datablock(arm,path,group_name=g); m=len(fr); c.keyframe_points.add(m); co=np.empty(m*2,np.float32); co[::2]=fr; co[1::2]=v; c.keyframe_points.foreach_set('co',co); c.keyframe_points.foreach_set('interpolation',np.full(m,1,np.int32)); c.update()
    for i,nm in enumerate(names):
        qu=np.array([Matrix(A[j,i,:3,:3].tolist()).to_quaternion()[:] for j in range(n)])
        for j in range(1,n):
            if qu[j]@qu[j-1]<0: qu[j]=-qu[j]
        pt=f'pose.bones["{nm}"].'; [curve(pt+'rotation_quaternion',k,frames,qu[:,k],nm) for k in range(4)]; lo=A[:,i,:3,3]
        if abs(lo).max()>2e-5 or P[i]<0: [curve(pt+'location',k,frames,lo[:,k],nm) for k in range(3)]
    curve('["lipatan"]',-1,*(fold or ([frames[0]],[-1.])),'Kain'); return a
# ---- materials: plain PBR, one image set each
TX=OUT+'/textures/'; lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); enc=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.clip(c,0,None)**(1/2.4)-.055)
def scan(src,name):      # the game's formula: colour = tint x (0.45 + 1.1 x clamp(3.2 x brightness)); the image holds the bracket / 1.88
    p=R+'/godot/textures/'+src; c=lin(np.asarray(Image.open(p+'_col.jpg').convert('RGB'),np.float32)/255); v=(.45+1.1*np.clip(c.mean(-1)*3.2,0,1.3))/1.88; Image.fromarray((np.clip(enc(v),0,1)*255+.5).astype(np.uint8)).convert('RGB').save(TX+name+'_col.jpg',quality=95,subsampling=0)
    r=np.asarray(Image.open(p+'_rha.jpg').convert('RGB')); Image.fromarray(np.dstack([r[...,2],r[...,0],np.zeros_like(r[...,0])])).save(TX+name+'_orm.jpg',quality=95,subsampling=0); shutil.copy(p+'_nrm.jpg',TX+name+'_nrm.jpg')
scan('denim_fabric_04','kanvas'); scan('brown_leather','kulit_sepatu'); scan('fabric_leather_02','sarung_tangan')
for k,n in(('jacket','jaket'),('pants','celana')):
    for s in('col','nrm','orm'): shutil.copy(f'{R}/godot/textures/{k}_{s}.png',f'{TX}{n}_{s}.png')
for s in('col','nrm','orm'): shutil.copy(f'{R}/work/face/face_{s}.png',f'{TX}muka_{s}.png')
shutil.copy(R+'/work/face/hair.png',TX+'rambut_col.png')
def node(nt,t,x,y): n=nt.nodes.new(t); n.location=(x,y); return n
def img(f,data): i=bpy.data.images.get(f) or bpy.data.images.load(TX+f); i.colorspace_settings.name='Non-Color' if data else 'sRGB'; return i
def mat(n,tex=None,ext='jpg',tint=None,nk=.8,rgb=(1,1,1),ro=.5,me=0.,emit=0.):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); L=nt.links; o=node(nt,'ShaderNodeOutputMaterial',700,0); b=node(nt,'ShaderNodeBsdfPrincipled',400,0); L.new(b.outputs[0],o.inputs[0]); m.diffuse_color=(*[min(x,1) for x in(tint or rgb)],1); b.inputs['Metallic'].default_value=me; b.inputs['Base Color'].default_value=(*rgb,1); b.inputs['Roughness'].default_value=ro
    if emit: b.inputs['Emission Color'].default_value=(*rgb,1); b.inputs['Emission Strength'].default_value=emit
    if tex:
        c,r,k=[node(nt,'ShaderNodeTexImage',-500,y) for y in(300,0,-300)]; c.image=img(f'{tex}_col.{ext}',False); r.image=img(f'{tex}_orm.{ext}',True); k.image=img(f'{tex}_nrm.{ext}',True); src=c.outputs[0]
        if tint: x=node(nt,'ShaderNodeMix',-150,300); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; L.new(src,x.inputs[6]); x.inputs[7].default_value=(*tint,1); src=x.outputs[2]
        L.new(src,b.inputs['Base Color']); s=node(nt,'ShaderNodeSeparateColor',-150,0); L.new(r.outputs[0],s.inputs[0]); L.new(s.outputs['Green'],b.inputs['Roughness']); u=node(nt,'ShaderNodeNormalMap',-150,-300); u.inputs['Strength'].default_value=nk; L.new(k.outputs[0],u.inputs['Color']); L.new(u.outputs[0],b.inputs['Normal'])
    return m
X=dict(jacket=mat('Jaket','jaket','png',nk=1.),pants=mat('Celana','celana','png',nk=1.),glove=mat('Sarung tangan','sarung_tangan',tint=tuple(1.88*x for x in(.210,.140,.080)),nk=2.),boot=mat('Sepatu','kulit_sepatu',tint=tuple(1.88*x for x in(.090,.056,.034))),sole=mat('Sol','kulit_sepatu',tint=tuple(1.88*x for x in(.022,.021,.020))),canvas=mat('Kanvas ransel','kanvas',tint=tuple(1.88*x for x in(.110,.112,.068))),canvas_lid=mat('Kanvas tutup','kanvas',tint=tuple(1.88*x for x in(.092,.094,.056))),webbing=mat('Webbing','kanvas',tint=tuple(1.88*x for x in(.035,.033,.028))),webbing_pad=mat('Tali bahu','kanvas',tint=tuple(1.88*x for x in(.040,.038,.034))),
 plastic=mat('Plastik',rgb=(.018,.018,.019),ro=.42),torch_body=mat('Senter badan',rgb=(.62,.36,.030),ro=.34),torch_button=mat('Senter tombol',rgb=(.30,.075,.02),ro=.55),torch_reflector=mat('Senter reflektor',rgb=(.7,.7,.7),ro=.12,me=1.),torch_lens=mat('Senter lensa',rgb=(1,.95,.86),ro=.1,emit=1.),torch_led=mat('Senter LED',rgb=(1,.95,.86),ro=.1,emit=8.)); black=mat('Senter karet',rgb=(.022,.022,.022),ro=.6)
X['face']=mat('Muka','muka','png',nk=1.); b=X['face'].node_tree.nodes['Principled BSDF']; b.inputs['Subsurface Weight'].default_value=.10; b.inputs['Subsurface Radius'].default_value=(1,.35,.2); b.inputs['Subsurface Scale'].default_value=.004
X['strand']=mat('Alis',rgb=(.018,.013,.0105)); X['hair']=mat('Rambut',ro=.38); nt=X['hair'].node_tree; t=node(nt,'ShaderNodeTexImage',-200,200); t.image=img('rambut_col.png',False); b=nt.nodes['Principled BSDF']; nt.links.new(t.outputs[0],b.inputs['Base Color']); nt.links.new(t.outputs[1],b.inputs['Alpha'])
TILE=dict(glove=8,boot=4,sole=5,canvas=3.6,canvas_lid=3.6,webbing=6,webbing_pad=5)
NAME=dict(face='Kepala',eyes='Mata',brows='AlisBuluMata',hair='Rambut',glove='SarungTangan',boot='Sepatu',sole='Sol',pack_main='Ransel',pack_pocket='RanselSaku',pack_lid='RanselTutup',pack_sideR='RanselSampingKanan',pack_sideL='RanselSampingKiri',pack_web='RanselWebbing',pack_buckle='RanselGesper',torch_body='SenterBadan',torch_button='SenterTombol',torch_reflector='SenterReflektor',torch_led='SenterLED',torch_lens='SenterLensa',jacket='Jaket',pants='Celana',strap='TaliBahu')
# ---- folds of the game clips as shape keys, picked by the rig's property "lipatan", so switching the Action switches the folds
ORDER=[('walk','jalan',32),('idle','diam',3),('aim','menyorot',3),('raise_','angkat_senter',41)]; at={}; n0=0
for k,_,n in ORDER: at[k]=n0; n0+=n+2      # one spare step after each clip: loops return to their first fold there
DUR=dict(walk=35,idle=114,aim=102,raise_=60); globs={k:clip(k) for k,_,_ in ORDER}; EV=dict(idle=(6.26,.19),aim=(11.45,.42)); orth=lambda A:(lambda u,s,v:u@v)(*np.linalg.svd(A)); VAT=K['vat']
def folds(part,V,N,bi,bw):
    ids=K[part+'/ID']; t3,h1=K[part+'/TAN'][:,:3].astype(float),K[part+'/TAN'][:,3:]; nm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12); o={}
    for k,_,n in ORDER:
        d,q=globs[k]; r0=int(K[k+'/vat'][0]); S=len(d)
        for i in range(n):
            x=i*(S/n) if k in('walk',) else (i*S/3 if k!='raise_' else i*2); j=int(x); u=x-j; A=orth(d[j]*(1-u)+d[(j+1)%S]*u) if u>1e-6 else d[j]; L=np.einsum('nk,nkij->nij',bw,A[bi]); n4=nm(np.einsum('nij,nj->ni',L,N)); t4=nm(np.einsum('nij,nj->ni',L,t3)); t4=nm(t4-n4*(t4*n4).sum(1,keepdims=True)); b4=np.cross(n4,t4)*h1; e=VAT[r0+i][ids,:3].astype(float); o[at[k]+i]=np.linalg.solve(L,(t4*e[:,:1]+b4*e[:,1:2]+n4*e[:,2:])[...,None])[...,0]
    return o
tris=0
for n,m in C['parts']:
    n,m=str(n),str(m); V=C[n+'/V'].astype(float); F=C[n+'/T'].astype(np.int64); bi,bw=C[n+'/BI'].astype(int),C[n+'/BW'].astype(float); bw=bw/bw.sum(1,keepdims=True); uv=C[n+'/UV'][F.ravel()].astype(float); torch=n.startswith('torch'); tris+=len(F)
    if m in TILE:      # box-projected at the film's scale, fixed to the surface
        c=V[F]; fn=np.cross(c[:,1]-c[:,0],c[:,2]-c[:,0]); ax=abs(fn).argmax(1); s=np.sign(fn[np.arange(len(F)),ax]); pick=np.array([[1,2],[0,2],[0,1]])[ax]; uv=np.take_along_axis(c,pick[:,None,:].repeat(3,1),2)*TILE[m]; flip=np.where(ax==1,-s,s); uv[...,0]*=flip[:,None]; uv=uv.reshape(-1,2)
    VR=(np.c_[V,np.ones(len(V))]@hold.T)[:,:3] if torch else V
    me=bpy.data.meshes.new(NAME[n]); me.vertices.add(len(V)); me.vertices.foreach_set('co',VR.astype(np.float32).ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.astype(np.int32).ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,3,dtype=np.int32)); me.update(calc_edges=True); me.uv_layers.new(name='UVMap').data.foreach_set('uv',uv.astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth',np.ones(len(F),bool)); me.materials.append(X[m])
    if n=='torch_body': me.materials.append(black); z=V[F].mean(1)[:,2]; z0,z1=V[:,2].min(),V[:,2].max(); me.polygons.foreach_set('material_index',(z<z0+.157*(z1-z0)).astype(np.int32))
    NO=C[n+'/N'].astype(float); NO/=np.linalg.norm(NO,axis=1,keepdims=True)+1e-12; me.normals_split_custom_set_from_vertices((NO@hold[:3,:3].T if torch else NO).tolist())
    o=bpy.data.objects.new(NAME[n],me); cx.objects.link(o); o.parent=arm
    for b in np.unique(bi[bw>0]):
        g=o.vertex_groups.new(name=names[b])
        for k in range(8):
            ii=np.where((bi[:,k]==b)&(bw[:,k]>1e-5))[0]
            for a,c in zip(ii.tolist(),bw[ii,k].tolist()): g.add([a],c,'ADD')
    md=o.modifiers.new('Armature','ARMATURE'); md.object=arm
    if n in('jacket','pants','strap'):
        fo=folds(n,V,NO,bi,bw); o.shape_key_add(name='Dasar',from_mix=False)
        for k,lab,cnt in ORDER:
            for i in range(cnt):
                sk=o.shape_key_add(name=f'{lab}_{i:02d}',from_mix=False); sk.data.foreach_set('co',(V+fo[at[k]+i]).astype(np.float32).ravel()); dr=sk.driver_add('value').driver; dr.type='SCRIPTED'; v=dr.variables.new(); v.name='x'; v.targets[0].id=arm; v.targets[0].data_path='["lipatan"]'; c=at[k]+i; dr.expression=f'max(0,1-abs(x-{c}))'+(f'+max(0,1-abs(x-{at[k]+cnt}))' if i==0 and k!='raise_' else '')
A={}
for k,lab,cnt in ORDER:
    d,q=globs[k]; n=len(d); L=DUR[k]; loop=k!='raise_'; fr=np.arange(n+1)/n*L if loop else np.arange(n)/(n-1)*L; a0=at[k]
    if loop: fx=np.arange(cnt+1)/cnt*L; fv=a0+np.arange(cnt+1.)
    else: fx=[0,L]; fv=[a0,a0+cnt-1]
    A[k]=action(lab,d,q,fr,(fx,fv),loop)
keep=np.where((T>=-6.5-1e-6)&(T<=24.5+1e-6))[0][::2][:930]; action('film_31_detik',D[keep],Q[keep],np.arange(len(keep)))
arm.animation_data.action=A['walk']; arm.animation_data.action_slot=A['walk'].slots[0]; sc.frame_start=0; sc.frame_end=34; sc.frame_set(0); print('tris',tris,'parts',len(NAME),'bones',nb)
# ---- glTF first (character only, no folds), then a small studio for the .blend
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in cx.objects]
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/penjelajah.blend',compress=True)
bpy.ops.export_scene.gltf(filepath=OUT+'/penjelajah.glb',export_format='GLB',use_selection=True,export_morph=False,export_animation_mode='ACTIONS',export_influence_nb=4,export_tangents=False,export_yup=True,export_force_sampling=True,export_optimize_animation_size=True,export_anim_slide_to_zero=True,export_extras=False)
st=bpy.data.collections.new('Studio'); sc.collection.children.link(st)
def area(n,loc,e,s,col): l=bpy.data.lights.new(n,'AREA'); l.energy=e; l.size=s; l.color=col; o=bpy.data.objects.new(n,l); o.location=loc; o.rotation_euler=(Matrix.Translation((0,0,1)).to_translation()-o.location).to_track_quat('-Z','Y').to_euler(); st.objects.link(o)
area('Kunci',(-2.4,3.0,3.0),330,1.4,(1,.95,.88)); area('Isi',(3.0,2.2,1.6),130,2.2,(.85,.92,1)); area('Tepi',(1.2,-3.0,2.8),260,1.2,(.8,.9,1))
cd=bpy.data.cameras.new('Kamera'); cam=bpy.data.objects.new('Kamera',cd); st.objects.link(cam); cam.location=(-2.4,4.6,1.35); cam.rotation_euler=(Matrix.Translation((0,0,.90)).to_translation()-cam.location).to_track_quat('-Z','Y').to_euler(); cd.lens=70; sc.camera=cam
fl=bpy.data.meshes.new('Lantai'); fl.from_pydata([(-6,-6,0),(6,-6,0),(6,6,0),(-6,6,0)],[],[(0,1,2,3)]); fo=bpy.data.objects.new('Lantai',fl); st.objects.link(fo); fl.materials.append(mat('Lantai studio',rgb=(.12,.12,.125),ro=.8))
w=bpy.data.worlds.new('Studio'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.03,.033,.038,1)
sc.render.engine='CYCLES'; sc.cycles.samples=64; sc.cycles.use_denoising=True; sc.render.resolution_x,sc.render.resolution_y=1080,1350; sc.view_settings.view_transform='AgX'
bpy.ops.file.make_paths_relative(); bpy.ops.wm.save_as_mainfile(filepath=OUT+'/penjelajah.blend',compress=True); print('ok')
