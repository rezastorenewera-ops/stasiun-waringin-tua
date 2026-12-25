"""helper: quick clay render of npz/ply meshes with Workbench-free Cycles."""
import bpy, numpy as np, math
from mathutils import Vector
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mesh(name,V,F,mat=None,smooth=True):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V],[],[tuple(int(i) for i in f) for f in F]); me.update()
    if smooth: me.shade_smooth()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    if mat: me.materials.append(mat)
    return o
def clay(c=(.5,.5,.5),r=.6,m=0):
    k=bpy.data.materials.new('clay'); k.use_nodes=True; b=k.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m; return k
def render(path,loc,target,lens=50,res=(700,900),spp=24,sun=(50,0,30),energy=3.0,world=.35):
    sc=bpy.context.scene
    cam=bpy.data.objects.get('pcam') or bpy.data.objects.new('pcam',bpy.data.cameras.new('pcam'))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    cam.location=loc; cam.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); cam.data.lens=lens; cam.data.clip_start=.01; sc.camera=cam
    s=bpy.data.objects.get('psun') or bpy.data.objects.new('psun',bpy.data.lights.new('psun','SUN'))
    if s.name not in sc.collection.objects: sc.collection.objects.link(s)
    s.rotation_euler=[math.radians(a) for a in sun]; s.data.energy=energy; s.data.angle=.15
    if not sc.world: sc.world=bpy.data.worlds.new('w')
    sc.world.use_nodes=True; sc.world.node_tree.nodes['Background'].inputs[1].default_value=world; sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.8,.85,1,1)
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.max_bounces=3
    sc.render.resolution_x,sc.render.resolution_y=res; sc.render.filepath=path; sc.view_settings.view_transform='AgX'
    bpy.ops.render.render(write_still=True)
