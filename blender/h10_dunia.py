"""Light picture for a world of chapters two and three, all steps in one: lighter meshes -> four baked lamp channels per zone -> buffers for game/tools/build_dunia.gd.
usage: h10_dunia.py <world> [quality 0..1 | geo]     reads work/dunia/<world>.npz/.json (g04_kereta.py, g05_kali.py), work/orang.npz;  writes work/dunia/<world>/build.json + geo.bin
The rooms describe themselves in the .json: zona = {zone: [channel 0, 1, 2, sky]}, udara = {zone: [lo, hi, step]}, lamps = {name: [[x,y,z]..]}, sorot = {lamp: [outer, inner degrees]} for lamps that shine forwards"""
import numpy as np, ctypes, json, os, sys, time; from scipy import ndimage as nd; from scipy.spatial import cKDTree
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); import h01_meshes as h1; from g01_clips_util import tangents,rapi,jauh,looks,datar; import meshoptimizer as mo
B=H+'/..'; NAME=sys.argv[1]; O=f'{B}/work/dunia/{NAME}/'; os.makedirs(O,exist_ok=True); q_=sys.argv[2] if len(sys.argv)>2 else '1'; GEO=q_=='geo'; q=1. if GEO else float(q_)
J=json.load(open(f'{B}/work/dunia/{NAME}.json')); M=json.load(open(B+'/shared/materials.json')); M['papan_hijau']=dict(flat=[.02,.13,.05],mean=[.02,.13,.05],rough=.55,kind='flat',wet=.2); M.update(J.get('bahan',{})); K=np.load(f'{B}/work/dunia/{NAME}.npz'); MP=json.loads(str(K['maps'])); ZONA=J['zona']; t0=time.time()
LP=np.array([p for L in J['lamps'].values() for p in L],float); DIV=J.get('jarak',{})
def reach(m): d=np.min([np.linalg.norm(m-p,axis=1) for p in LP],0); return np.clip(.22+.16*d,.38,1.2)
# ---- lighter meshes
S={}; parts=[]; tot=[0,0]
for r,b,z,m,k in K['parts']:
    r,b,z,m,k=map(str,(r,b,z,m,k)); V,N,UV,T=[K[r+x] for x in('/V','/N','/UV','/T')]; tot[0]+=len(T); prop=z.startswith('prop.')
    if m=='kaca': k='kaca'
    elif k=='vert' and len(T)>200 and m not in('leaf','grass','bush'): T=h1.simplify(V,T,J.get('sederhana',{}).get(b,.62 if prop else .42),.0025 if prop else .004,(np.c_[N,UV*.5],[.35,.35,.35,.4,.4]))
    if m in('leaf','grass','bush'): k='leaf'
    T,V,N,UV=h1.compact(T,V,N,UV)
    if prop: k='prop' if k!='glow' else 'glow'
    elif k=='vert':
        f=DIV.get(b) or (6. if b.startswith(('kertas','rak_','gelas','botol','panci','bar_pipa','pipa','piring')) else 3. if b.startswith(('bangku','kusen','bingkai','meja','sofa','koper','bakul','karung','pegangan','rusuk')) else 1.3); far=DIV.get('*'+z)
        V,N,UV,T=h1.divide(V,N,UV,T,(lambda p:np.full(len(p),far)) if far and b not in DIV else (lambda p:reach(p)*f))
    p=f'{len(parts)}'; S[p+'/V'],S[p+'/N'],S[p+'/UV'],S[p+'/T']=V,N,UV,T; parts.append((p,b,z,m,k)); tot[1]+=len(T)
print('%s: %d -> %d tris, %.0f s'%(NAME,*tot,time.time()-t0)); t0=time.time()
c=lambda d:float(np.cos(np.radians(d))); WT=[.8,.35,.35]; SOROT=J.get('sorot',{})
def rows(ch,g):
    o=[]
    for e in ([ch] if isinstance(ch[0],str) else ch):
        n,w=e[0],e[1] if len(e)>1 and e[1] else WT[g]
        for p in J['lamps'][n]: a=[4+c(SOROT[n][0]),4+c(SOROT[n][1])] if n in SOROT else [-1,-1] if n in J.get('segala',[]) else [c(87),c(60)]; o.append([g,*p,*p,*a,w])
    return o
LAMPS={z:np.ascontiguousarray(np.array([x for g,ch in enumerate(C) if ch and ch!='langit' for x in rows(ch,g)] or [[0,0,0,-99,0,0,-99,-1,-1,0]],np.float32)) for z,C in ZONA.items()}
if not GEO:
    f=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float)); so=f'{O}liblight.so'; os.system(f'g++ -O3 -march=native -ffast-math -fopenmp -shared -fPIC -o {so} {H}/light.cpp'); lib=ctypes.CDLL(so); tri=[];alb=[];own=[]
    for i,(p,b,z,m,k) in enumerate(parts):
        if k in('leaf','glow','prop','kaca'): continue
        V,T=S[p+'/V'],S[p+'/T']; tri.append(V[T].reshape(-1,9)); alb.append(np.full(len(T),np.mean(M[m]['mean']) if m in M else .25,np.float32)); own.append(np.full(len(T),i))
    tri=np.ascontiguousarray(np.concatenate(tri).astype(np.float32)); alb=np.concatenate(alb); own=np.concatenate(own); nT=len(tri); g=np.cross(tri[:,3:6]-tri[:,:3],tri[:,6:9]-tri[:,:3]); g/=np.linalg.norm(g,axis=1,keepdims=True)+1e-20; Z0=next(iter(LAMPS))
    def scene(): d=np.zeros(1,np.float32); lib.bake(nT,f(tri),f(alb),0,f(LAMPS[Z0]),1,f(np.zeros((1,3),np.float32)),1,1,f(np.zeros((1,16),np.float32)),f(d),f(d.copy()))
    def surf(z,P,N,rays,depth=4): P=np.ascontiguousarray(P,np.float32); N=np.ascontiguousarray(N,np.float32); n=len(P); D=np.zeros((n,4),np.float32); I=np.zeros((n,4),np.float32); b=np.zeros(n,np.float32); lib.surf(n,f(P),f(N),len(LAMPS[z]),f(LAMPS[z]),int(max(8,rays*q)),depth,f(D),f(I),f(b)); return D,I,b
    def cast(P,D,tm): P=np.ascontiguousarray(P,np.float32); D=np.ascontiguousarray(D,np.float32); r=np.zeros(len(P),np.float32); h=np.zeros(len(P),np.int32); lib.cast(len(P),f(P),f(D),ctypes.c_float(tm),f(r),h.ctypes.data_as(ctypes.POINTER(ctypes.c_int))); return r,h
    out={}; pend=[]; img={}; TX=J.get('titik',.035)
    for z in ZONA:      # every zone lays out its own sheet
        L=[]
        for i,(p,b,z_,m,k) in enumerate(parts):
            if z_!=z or k!='map': continue
            w,sd=MP[b]; u,v=[(1,2),(0,2),(0,1)][w]; V=S[p+'/V']; d=V.max(0)-V.min(0); u,v=(u,v) if d[u]>=d[v] else (v,u); L.append((int(np.ceil(d[v]/TX))+1,int(np.ceil(d[u]/TX))+1,b,(u,v,w,sd),i))
        if not L: continue
        W_=1024; x=y=h=0; R=[]
        for nv,nu,b,s,i in sorted(L,reverse=True):
            if x+nu>W_: x=0; y+=h+4; h=0
            R.append((b,s,x,y,nu,nv,i)); x+=nu+4; h=max(h,nv)
        H_=(y+h+3)//4*4; img[z]=np.zeros((H_,W_,4),np.float32)
        for b,(u,v,w,sd),ax,ay,nu,nv,i in R:
            V=S[parts[i][0]+'/V']; lo,hi=V.min(0),V.max(0); U,Vv=np.meshgrid(lo[u]+(np.arange(nu)+.5)*TX,lo[v]+(np.arange(nv)+.5)*TX); P=np.zeros((nu*nv,3),np.float32); P[:,u]=np.minimum(U.ravel(),hi[u]-1e-3); P[:,v]=np.minimum(Vv.ravel(),hi[v]-1e-3); P[:,w]=(hi if sd>0 else lo)[w]+sd*.02; d=np.zeros_like(P); d[:,w]=-sd
            one=np.ascontiguousarray(tri[own==i]); lib.setup(len(one),f(one)); r,h_=cast(P,d,.6); ok=r>=0; n=np.where(ok[:,None],g[own==i][np.maximum(h_,0)],0); n*=np.sign((n*-d).sum(1,keepdims=True)); P[ok]+=d[ok]*r[ok,None]; pend.append((z,ax,ay,nu,nv,P+n*.006,n,ok)); out['rect_'+b]=np.array([u,v,lo[u],lo[v],TX,ax,ay,W_,H_])
    scene()
    for z,ax,ay,nu,nv,P,n,ok in pend:
        D,I,bad=surf(z,P[ok],n[ok],56); E=np.zeros((nv*nu,8),np.float32); w=np.zeros(nv*nu,np.float32); E[ok]=np.c_[D,I]; w[ok]=bad<.35; E=(E*w[:,None]).reshape(nv,nu,8); w=w.reshape(nv,nu)
        if w.min()==0 and w.max()>0: ix=nd.distance_transform_edt(w==0,return_distances=False,return_indices=True); E=E[tuple(ix)]
        E[...,4:]=nd.median_filter(E[...,4:],(3,3,1)); E[...,4:]=nd.gaussian_filter(E[...,4:],(1.4,1.4,0)); E[...,:4]=nd.gaussian_filter(E[...,:4],(.6,.6,0)); im=img[z]; im[ay:ay+nv,ax:ax+nu]=E[...,:4]+E[...,4:]
        for e in range(1,4):
            if ay+nv-1+e<im.shape[0]: im[ay+nv-1+e,ax:ax+nu]=im[ay+nv-1,ax:ax+nu]
            if ax+nu-1+e<im.shape[1]: im[ay:ay+nv,ax+nu-1+e]=im[ay:ay+nv,ax+nu-1]
    print('textures %.0f s'%(time.time()-t0),{z:im.shape for z,im in img.items()}); t0=time.time(); P=[];N=[];seg=[]
    for p,b,z,m,k in parts:
        if k in('map','glow','prop','kaca'): continue
        V,n,T=S[p+'/V'],S[p+'/N'].copy(),S[p+'/T']; ce=V[T].mean(1); a=np.zeros_like(V); w=np.zeros(len(V)); [(np.add.at(a,T[:,j],ce),np.add.at(w,T[:,j],1)) for j in range(3)]; a/=np.maximum(w,1)[:,None]; d=a-V; d*=np.minimum(1,.05/(np.linalg.norm(d,axis=1,keepdims=True)+1e-9))
        if k=='leaf': n[:]=0
        P.append(V+d+n*.010); N.append(n); seg.append((p,len(V),z if z in ZONA else Z0))
    E=np.zeros((sum(s[1] for s in seg),4),np.float32); bad=np.zeros(len(E),np.float32); zn=np.concatenate([np.full(s[1],s[2],dtype=object) for s in seg]); P=np.concatenate(P); N=np.concatenate(N); j=0
    for z in ZONA:
        s=zn==z
        if s.any(): D,I,b=surf(z,P[s],N[s],64); E[s]=D+I; bad[s]=b
    for p,nv,_z in seg:
        e=E[j:j+nv]; b=bad[j:j+nv]>.25; V=S[p+'/V']
        if b.any() and (~b).any(): e=e.copy(); _,ix=cKDTree(V[~b]).query(V[b],k=min(3,int((~b).sum()))); e[b]=e[~b][ix].reshape(int(b.sum()),-1,4).mean(1)
        out['vc_'+p]=e; j+=nv
    print('vertices %d in %.0f s'%(len(E),time.time()-t0)); t0=time.time()
    for z,(lo,hi,h) in J['udara'].items():
        L=LAMPS[z if z in LAMPS else Z0]; n=np.ceil((np.array(hi)-lo)/h).astype(int)+1; X=np.stack(np.meshgrid(*[np.linspace(lo[k],hi[k],n[k]) for k in range(3)],indexing='ij'),-1).reshape(-1,3).astype(np.float32); o=np.zeros((len(X),16),np.float32); bk=np.zeros(len(X),np.float32); ds=np.zeros(len(X),np.float32)
        lib.bake(nT,f(tri),f(alb),len(L),f(L),len(X),f(X),int(160*max(q,.3)),4,f(o),f(bk),f(ds)); a=np.zeros_like(o); lib.air(len(X),f(X),len(L),f(L),f(a)); bad=(bk>.22).reshape(*n); G=o.reshape(*n,4,4); A=a.reshape(*n,4,4)
        if bad.any() and not bad.all(): ix=nd.distance_transform_edt(bad,return_distances=False,return_indices=True); G=G[tuple(ix)]; A=A[tuple(ix)]
        out['vol_'+z]=(nd.gaussian_filter(G,(.7,.7,.7,0,0))+A).transpose(3,2,1,0,4).astype(np.float16); out['box_'+z]=np.array([lo,hi],np.float32)
    (x0,y0),(x1,y1)=J.get('langit',[[-18,-16],[10,24]]); w_,h_=int((x1-x0)*16),int((y1-y0)*16); X_,Y_=np.meshgrid(x0+(np.arange(w_)+.5)/16,y0+(np.arange(h_)+.5)/16); r,_=cast(np.stack([X_,Y_,np.full_like(X_,14.)],-1).reshape(-1,3),np.tile(np.float32([0,0,-1]),(w_*h_,1)),40.); out['rain_top']=np.where(r>=0,14-r,-3.).reshape(h_,w_).astype(np.float32)
    for z in img: out['map_'+z]=img[z]
    np.savez(O+'light.npz',**out); pr=lambda a:np.round(np.quantile(a.reshape(-1,4),[.5,.99],axis=0),4).tolist(); [print(k,out[k].shape,pr(out[k])) for k in out if k.startswith('map_')]; print('vert',pr(E),'air %.0f s'%(time.time()-t0))
# ---- buffers
Li=np.load(O+'light.npz'); g3=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1).astype(np.float32); blob=open(O+'geo.bin','wb'); X={'meshes':[],'scale':[1.,.2,.2,1.]}; pos=0; SC=np.array(X['scale']); enc=lambda e:np.sqrt(np.clip(e/SC,0,1)); norm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12); RECT=json.load(open(B+'/work/lite/signs.json')); R2=B+'/work/dunia/signs2.json'; RECT2=json.load(open(R2)) if os.path.exists(R2) else {}
def put(a):
    global pos; b=np.ascontiguousarray(a).tobytes(); blob.write(b); r=[pos,len(b)]; pos+=len(b); return r
def mesh(group,name,shader,mat,s):
    T=s['T'][:,::-1].astype(np.int32); t=s['TAN'] if 'TAN' in s else np.c_[tangents(s['V'].astype(float),norm(s['N'].astype(float)),s['UV'].astype(float),s['T'])]; t=np.c_[g3(t[:,:3]),t[:,3]].astype(np.float32); s['UV2']=s['UV2'].copy()
    if shader.startswith('chr_') and shader not in('chr_flat','chr_crowd'): s['UV2'][:,1]+=2.*(t[:,3]<0)
    crowd=group.startswith('orang.'); far=[]
    if shader not in('glow','sungai','lewat_pohon','lewat_tanah'): o,T=rapi(s['V'],T,[norm(s['N']),t,s['UV'],s['UV2'],s['TINT']]+([s['COL']] if 'COL' in s else [])); t=t[o]; s={k:(v[o] if k!='T' else T) for k,v in s.items()}
    if shader not in('glow','sungai','lewat_pohon','lewat_tanah','kaca') and not shader.startswith('depth') and not crowd: q=(norm(s['N']),looks(shader,s,slice(None))); T=datar(s['V'],T,*q); w=np.unique(T); T=np.searchsorted(w,T).astype(np.int32); t=t[w]; s={k:(v[w] if k!='T' else T) for k,v in s.items()}; far=jauh(s['V'],T,norm(s['N']),looks(shader,s,slice(None)))
    d=dict(group=group,name=name,shader=shader,mat=mat,verts=len(s['V']),tris=len(T),v=put(g3(s['V'])),n=put(g3(norm(s['N']))),t=put(t),i=put(T.ravel()),uv=put(s['UV'].astype(np.float32)),uv2=put(s['UV2'].astype(np.float32)),c0=put(s['TINT'].astype(np.float32)))
    if 'COL' in s: d['col']=put(s['COL'].astype(np.float32))
    if far: d['far']=[[e,put(q.ravel()),len(q)] for e,q in far]
    X['meshes'].append(d)
def cat(L): o={k:np.concatenate([x[k] for x in L]) for k in L[0] if k!='T'}; n=np.cumsum([0]+[len(x['V']) for x in L[:-1]]); o['T']=np.concatenate([x['T']+a for x,a in zip(L,n)]); return o
bag={}; WETK=J.get('basah',1.)
for p,b,z,m,k in parts:
    V,N,UV,T=[S[p+x] for x in('/V','/N','/UV','/T')]; n=len(V); a=M.get(m,{}); UV=np.c_[UV[:,0],1-UV[:,1]]; tint=a.get('tint') or a.get('flat') or [1,1,1]; s=dict(V=V,N=N,T=T,UV=UV,TINT=np.tile([*tint,a.get('sat',1) if a.get('tex') else a.get('rough',.6)],(n,1)),UV2=np.tile([a.get('wet',.6)*WETK,a.get('nrm',1.)],(n,1)))
    if k=='glow': bag.setdefault((z,'glow',b),[]).append(s); continue
    if k=='kaca': bag.setdefault((z,'kaca',''),[]).append(s); continue
    if k=='prop':
        if m in RECT2 or m in RECT: x,y,w,h=(RECT2.get(m) or RECT[m]); s['UV']=np.c_[x+np.clip(UV[:,0],0,1)*w,y+np.clip(UV[:,1],0,1)*h]
        tx_='signs2' if m in RECT2 else 'signs' if m in RECT else a.get('tex',''); bag.setdefault((z,'chr_gear' if tx_ else 'chr_flat',tx_),[]).append(s); s['UV2'][:]=0; s['COL']=np.ones((n,4)); s['TINT'][:,3]=.35*a.get('wet',.5) if tx_ else a.get('rough',.6); s['TINT'][:,:3]=np.array(a.get('mean',[.3,.3,.28]))*(1.05 if tx_ else 1.); continue
    if k=='map': u,v,lu,lv,tx,ax,ay,w,h=Li['rect_'+b]; s['UV2']=np.c_[((V[:,int(u)]-lu)/tx+ax)/w,((V[:,int(v)]-lv)/tx+ay)/h]; s['COL']=np.ones((n,4)); kind='wall_map' if m.startswith('wall') else 'solid_map'
    else: s['COL']=enc(Li['vc_'+p]); kind='leaf' if k=='leaf' else 'flat' if a.get('kind')=='flat' else 'wall' if a.get('kind')=='wall' else 'solid'
    if m in RECT2 or m in RECT: x,y,w,h=(RECT2.get(m) or RECT[m]); s['UV']=np.c_[x+np.clip(UV[:,0],0,1)*w,y+np.clip(UV[:,1],0,1)*h]; tx_='signs2' if m in RECT2 else 'signs'; s['UV2'][:]=[.3,1]
    else: tx_=a.get('tex','')
    bag.setdefault((z,kind,tx_),[]).append(s)
for (z,kind,tx_),L in bag.items(): mesh(z,f'{z}_{kind}_{tx_}'.rstrip('_'),kind,tx_,cat(L))
def outline(V,T,e):
    _,first,inv=np.unique(np.round(V,5),axis=0,return_index=True,return_inverse=True); i=inv.ravel()[T]; i=i[(i[:,0]!=i[:,1])&(i[:,1]!=i[:,2])&(i[:,0]!=i[:,2])]; P_=np.ascontiguousarray(V[first],np.float32); src=np.ascontiguousarray(i.ravel(),np.uint32); d=np.zeros_like(src); n=mo.simplify(d,src,P_,target_index_count=12,target_error=e,options=mo.SIMPLIFY_ERROR_ABSOLUTE); u,k=np.unique(d[:n],return_inverse=True); return first[u],k.reshape(-1,3).astype(np.int32)
def shade(group,name,L,e):
    o=[]
    for x in L:
        fi,T=outline(x['V'],x['T'],e)
        if len(T): o.append({k:(T if k=='T' else v[fi]) for k,v in x.items()})
    if not o: return 0
    s=cat(o); n=len(s['V']); s['UV']=np.zeros((n,2)); s['UV2']=np.zeros((n,2)); s['TINT']=np.zeros((n,4)); s['TAN']=np.tile([1.,0,0,1],(n,1)); mesh(group,name,'depth','',s); return len(s['T'])
seg={}; ns=0; SKIP=('lantai','plafon','kertas','bola','genang','karpet','kaca','rusuk','tumpukan','rumput','semak','daun','tanah','air')
for p,b,z,m,k in parts:
    if z.startswith('prop.') and z[5:].startswith('pintu') and m not in('glass',): ns+=shade(z,'bayang_'+b,[dict(V=S[p+'/V'],N=S[p+'/N'],T=S[p+'/T'])],.004)
    if z in ZONA and k not in('leaf','glow','kaca','prop') and not b.startswith(SKIP) and len(S[p+'/T']):
        V=S[p+'/V']; T=S[p+'/T']; bin_=np.floor(V[T].mean(1)[:,1]/6).astype(int)
        for i in np.unique(bin_): seg.setdefault((z,int(i)),[]).append(dict(V=V,N=S[p+'/N'],T=T[bin_==i]))
for (z,i),L in seg.items(): ns+=shade('depth',f'senter_{z}_{i}',L,.006)
Q=np.load(B+'/work/orang.npz') if os.path.exists(B+'/work/orang.npz') else None
if Q is not None:
    for g_ in J.get('sosok',[]):      # people: [vertex, normal, colour + roughness], already light
        for part in [str(x) for x in Q['daftar'] if str(x).split('/')[0]==g_]:
            V,N,T,C=[Q[part+x] for x in('/V','/N','/T','/C')]; n=len(V); mesh('orang.'+part.replace('/','.'),'badan','chr_crowd','',dict(V=V,N=N,T=T,UV=Q[part+'/UV'],UV2=np.zeros((n,2)),TINT=C,COL=Q[part+'/O'])); ns+=0 if part.endswith('_d') else shade('orang.'+part.replace('/','.'),'bayang',[dict(V=V-N*(.020 if 'badan' in part else .010),N=N,T=T)],.012)      # a little inside the figure, so the coarse outline never throws a shadow on its own folds

    X['leher']={str(k)[6:]:Q[k].tolist() for k in Q.files if k.startswith('pivot/')}
for z in J['udara']:
    if 'map_'+z in Li: a=(enc(Li['map_'+z])*255).round().astype(np.uint8); X['map_'+z]=dict(w=a.shape[1],h=a.shape[0],d=put(a))
    v=Li['vol_'+z]; X['vol_'+z]=dict(n=[v.shape[3],v.shape[2],v.shape[1]],box=Li['box_'+z].tolist(),d=put(v.reshape(-1,*v.shape[2:])))
R=Li['rain_top']; X['rain_top']=dict(w=R.shape[1],h=R.shape[0],d=put(R.astype(np.float16)),box=J.get('langit',[[-18,-16],[10,24]])); X['dunia']=J; json.dump(X,open(O+'build.json','w')); blob.close(); z={}
for m in X['meshes']: z.setdefault(m['group'].split('.')[0],[]).append((m['tris'],m['name']))
print('geometry MB',pos>>20,'shadow tris',ns); [print(' ',k,len(v),'draws',sum(t for t,_ in v),'tris',sorted(v,reverse=True)[:4]) for k,v in z.items()]
