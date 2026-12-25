"""Game stage 5: station, game additions, people, clips and folds as raw buffers for game/tools/build.gd. Same axes and layout as the film's s15.  -> work/game/build.json, work/game/geo.bin"""
import numpy as np, json, os; B=os.path.dirname(os.path.abspath(__file__))+'/..'; W=B+'/work'; O=W+'/game'; blob=open(O+'/geo.bin','wb'); J={'meshes':[]}; pos=0
g3=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1).astype(np.float32)
def put(a):
    global pos; a=np.ascontiguousarray(a); b=a.tobytes(); blob.write(b); r=[pos,len(b)]; pos+=len(b); return r
def mesh(group,name,surfs):
    e={'group':group,'name':name,'surfaces':[]}
    for s in surfs:
        T=s['T'][:,::-1].astype(np.int32); V=g3(s['V']); n=len(V); d=dict(material=s['mat'],verts=n,v=put(V),n=put(g3(s['N'])),i=put(T.ravel()),uv=put(np.stack([s['UV'][:,0],1-s['UV'][:,1]],1).astype(np.float32)))
        if 'UV2' in s: d['uv2']=put(s['UV2'].astype(np.float32))
        if 'TAN' in s: d['t']=put(np.c_[g3(s['TAN'][:,:3]),s['TAN'][:,3]].astype(np.float32))
        if 'REST' in s: d['c0']=put(np.c_[g3(s['REST']),np.zeros(n)].astype(np.float32))
        if 'BI' in s: d['b']=put(s['BI'].astype(np.int32)); d['w']=put(s['BW'].astype(np.float32))
        e['surfaces'].append(d)
    J['meshes'].append(e)
S=np.load(W+'/station.npz'); obj={}; R=np.load(O+'/rooms.npz')
for n,c,m in S['parts']: obj.setdefault((c,n.split('|')[0]),[]).append(dict(V=S[n+'/V'],N=S[n+'/N'],UV=S[n+'/UV'],T=S[n+'/T'],mat=m))
for q,n,z,m in R['parts']: obj[('static',n)]=[dict(V=R[q+'/V'],N=R[q+'/N'],UV=R[q+'/UV'],T=R[q+'/T'],mat=m)]
for (c,n),s in obj.items(): mesh(c,n,s)
C=np.load(W+'/char.npz',allow_pickle=True); K=np.load(O+'/clips.npz')
for n,m in C['parts']:
    n=str(n); s=dict(V=C[n+'/V'],N=C[n+'/N'],UV=C[n+'/UV'],T=C[n+'/T'],mat='chr_'+str(m),BI=C[n+'/BI'],BW=C[n+'/BW'],REST=C[n+'/REST'] if n+'/REST' in C.files else C[n+'/V'])
    if n+'/ID' in K.files: s['UV2']=np.c_[K[n+'/ID'],K[n+'/ARM']]; s['TAN']=K[n+'/TAN']      # number of the vertex in the fold tables, share of arm bones
    mesh('character',n,[s])
F=np.load(W+'/figure.npz')
for n,m in F['parts']: mesh('figure_head' if n.startswith('head_') else 'figure',n,[dict(V=F[n+'/V'],N=F[n+'/N'],UV=np.zeros((len(F[n+'/V']),2)),T=F[n+'/T'],mat='chr_'+m,REST=F[n+'/V'])])
J['figure_pivot']=g3(F['HEADPIVOT']).tolist(); M=np.array([[1,0,0],[0,0,1],[0,-1,0]],float); H=K['H']@M.T; P=K['parents']
J['skeleton']=dict(names=[str(x) for x in K['names']],parents=P.tolist(),rest=(H-np.where((P>=0)[:,None],H[np.maximum(P,0)],0)).tolist(),bind=(K['bindH']@M.T).tolist())
J['clips']={c.rstrip('_'):dict(frames=len(K[c+'/rot']),length=float(K[c+'/len'][0]),loop=bool(K[c+'/len'][1]),vat=K[c+'/vat'].tolist(),rot=put(K[c+'/rot']),pos=put(K[c+'/pos'])) for c in [k[:-4] for k in K.files if k.endswith('/rot')]}; J['walk_speed']=float(K['walk_speed']); J['steps']=[[.001,1],[.497,0]]      # share of the stride at which each boot lands: right, left
A=K['vat']; f,n,_=A.shape; wd=2048; rows=int(np.ceil(n/wd)); a=np.zeros((f,rows*wd,4),np.float16); a[:,:n,:3]=A[...,:3]; b=np.zeros((f,rows*wd,4),np.float16); b[:,:n,:3]=A[...,3:]; J['vat']=dict(frames=f,rows=rows,width=wd,off=put(a),nrm=put(b))
N=np.load(W+'/rain.npz'); J['splash']=put(g3(N['splash'])); J['drip']=put(g3(N['drip'])); J['collision']=json.load(open(O+'/collision.json')); J['materials']=json.load(open(B+'/shared/materials.json')); json.dump(J,open(O+'/build.json','w')); blob.close(); print('meshes',len(J['meshes']),'blob MB',pos>>20,'folds',f,'x',rows,'rows; clips',{k:(v['frames'],round(v['length'],3),v['vat']) for k,v in J['clips'].items()})
