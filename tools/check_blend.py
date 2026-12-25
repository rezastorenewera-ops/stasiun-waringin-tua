"""reopen the delivered .blend and compare every explorer vertex with the solver/engine. args: [render.png frame pct samples]"""
import bpy,sys,os,math,numpy as np; R=os.path.abspath(os.path.dirname(os.path.abspath(__file__))+'/..'); bpy.ops.wm.open_mainfile(filepath=R+'/blender/stasiun_scene.blend'); sc=bpy.context.scene; C=np.load(R+'/work/char.npz'); T=C['T']; D,Q,BH=C['D'].astype(float),C['Q'].astype(float),C['bindH'].astype(float)
def world(n,i):
    V=C[n+'/V'].astype(float); bi,bw=C[n+'/BI'],C[n+'/BW'].astype(float); o=np.zeros_like(V)
    for k in range(8): b=bi[:,k]; o+=bw[:,k,None]*(np.einsum('nij,nj->ni',D[i][b],V-BH[b])+Q[i][b])
    return o+(C[n+'/OFF'][i][C[n+'/SIM']] if n+'/OFF' in C.files else 0)
if len(sys.argv)<2:
    w={}
    for t in (-6.5,-3.,0.,3.4,6.6,7.9,11.5,14.8,18.,21.8,24.4):
        f=round((t+6.5)*30); sc.frame_set(f); dg=bpy.context.evaluated_depsgraph_get(); i=np.argmin(abs(T-(f/30-6.5)))
        for n,_ in C['parts']:
            o=bpy.data.objects[str(n)].evaluated_get(dg); a=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',a); M=np.array(o.matrix_world); a=a.reshape(-1,3)@M[:3,:3].T+M[:3,3]; w[str(n)]=max(w.get(str(n),0),float(np.linalg.norm(a-world(str(n),i),axis=1).max()))
    print('max distance to the performance, mm:',{k:round(v*1000,3) for k,v in w.items()}); miss=[i.filepath for i in bpy.data.images if i.source=='FILE' and not os.path.exists(bpy.path.abspath(i.filepath))]; print('missing images:',miss,' objects',len(bpy.data.objects),'materials',len(bpy.data.materials))
else:
    sc.frame_set(int(sys.argv[2])); r=sc.render; r.resolution_percentage=int(sys.argv[3]); sc.cycles.samples=int(sys.argv[4]); r.use_motion_blur=False; r.filepath=os.path.abspath(sys.argv[1]); bpy.ops.render.render(write_still=True)
