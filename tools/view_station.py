import sys; sys.path[:0]=['/home/user/stasiun/tools']
import bpy, numpy as np, glview as g
bpy.ops.wm.open_mainfile(filepath='/home/user/stasiun/work/station.blend')
C=dict(floor_tile=(.30,.30,.29),concrete=(.4,.39,.36),wall_ext=(.62,.60,.54),wall_int=(.55,.5,.42),roof_sheet=(.35,.18,.12),steel_green=(.2,.3,.22),rust=(.4,.22,.12),wood_dark=(.28,.2,.15),wood_door=(.18,.3,.3),wood_paint=(.45,.42,.35),wood_bench=(.35,.22,.13),floor_int=(.38,.17,.12),ballast=(.33,.27,.23),ground=(.2,.24,.13),black=(.02,.02,.02),leaf=(.15,.3,.1),grass=(.25,.36,.12),bush=(.08,.16,.06),lamp_glow=(3,2.4,1.5),tube_glow=(2,2.4,2.3),carriage=(.4,.14,.1),carriage_cream=(.65,.6,.45),yellow_line=(.7,.55,.1),sleeper=(.22,.16,.12),rail=(.35,.25,.2))
M=[]
for o in bpy.data.objects:
    if o.type!='MESH': continue
    me=o.data; me.calc_loop_triangles(); V=np.zeros(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',V); V=V.reshape(-1,3).astype(float); mw=np.array(o.matrix_world); V=V@mw[:3,:3].T+mw[:3,3]; F=np.array([t.vertices[:] for t in me.loop_triangles]); mi=np.array([t.material_index for t in me.loop_triangles])
    for k,m in enumerate(me.materials):
        f=F[mi==k]
        if len(f): u,i=np.unique(f,return_inverse=True); M.append((V[u],i.reshape(-1,3),C.get(m.name,(.8,.8,.75))))
S=(960,540); ims=[g.render(M,e,t,f,S,(.05,.06,.09)) for e,t,f in (((.55,-8.6,1.6),(.35,0,1.25),42),((.5,-1.7,1.5),(.55,4,1.45),42),((.5,2.6,1.6),(1.0,12,1.3),55),((-7,-9,5),(1,2,.5),50))]
g.sheet(ims,2,'/tmp/w/st.jpg')
