"""Stage 11: flatten station.blend to work/station.npz (triangles per object + material) for the light bake and the Godot build."""
import bpy, numpy as np, os; HERE=os.path.dirname(os.path.abspath(__file__)); WORK=HERE+'/../work'; bpy.ops.wm.open_mainfile(filepath=WORK+'/station.blend'); dg=bpy.context.evaluated_depsgraph_get(); out={}; parts=[]
for c in bpy.data.collections:
    for o in c.objects:
        if o.type!='MESH': continue
        me=o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); M=np.array(o.matrix_world); nl=len(me.loops); V=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',V); V=V.reshape(-1,3)@M[:3,:3].T+M[:3,3]
        N=np.zeros(nl*3,np.float32); me.corner_normals.foreach_get('vector',N); N=N.reshape(-1,3)@np.linalg.inv(M[:3,:3]); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; uv=np.zeros(nl*2,np.float32); 
        if me.uv_layers: me.uv_layers[0].data.foreach_get('uv',uv)
        uv=uv.reshape(-1,2); lv=np.zeros(nl,int); me.loops.foreach_get('vertex_index',lv); T=np.zeros(len(me.loop_triangles)*3,int); me.loop_triangles.foreach_get('loops',T); T=T.reshape(-1,3); mi=np.zeros(len(T),int); me.loop_triangles.foreach_get('material_index',mi)
        if np.linalg.det(M[:3,:3])<0: T=T[:,::-1]
        for k in np.unique(mi):
            t=T[mi==k]; key=np.c_[lv[t.ravel()],np.round(N[t.ravel()]*200),np.round(uv[t.ravel()]*8192)].astype(np.int64); _,f,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); L=t.ravel()[f]; n=f'{o.name}|{k}'
            out[n+'/V']=V[lv[L]].astype(np.float32); out[n+'/N']=N[L]; out[n+'/UV']=uv[L]; out[n+'/T']=inv.reshape(-1,3).astype(np.int32); parts.append((n,c.name,o.material_slots[k].material.name))
np.savez(WORK+'/station.npz',parts=np.array(parts),**out); print(len(parts),'surfaces',sum(len(out[p[0]+'/T']) for p in parts),'tris'); print(sorted({p[2] for p in parts}))
