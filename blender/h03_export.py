"""Light picture, step 3: small textures and raw buffers for game/tools/build_lite.gd.  usage: h03_export.py [tex] [geo]   -> game/lite/textures, work/lite/build.json + geo.bin"""
import numpy as np, json, os, sys, concurrent.futures as cf; from PIL import Image; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
B=os.path.dirname(os.path.abspath(__file__))+'/..'; W=B+'/work/lite/'; GM=B+'/work/game/'; G=B+'/game/lite/'; TX=B+'/godot/textures/'; M=json.load(open(B+'/shared/materials.json')); M['papan_hijau']=dict(flat=[.02,.13,.05],mean=[.02,.13,.05],rough=.55,kind='flat',wet=.2); what=sys.argv[1:] or ['tex','geo']
g3=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1).astype(np.float32)
SIGNS=['sign_nama','sign_ruang','sign_larang','sign_loket','sign_jalur','sign_jadwal','poster_a','poster_b','clock_face','sign_kantor','sign_genset','peta_jalur','kalender']
SETS=sorted({m['tex'] for m in M.values() if m.get('tex')}|{'denim_fabric_04','fabric_leather_02','brown_leather'}); BIG={}
def rs(p,n,mode='RGB'): return np.asarray(Image.open(p).convert(mode).resize((n,n) if isinstance(n,int) else n,Image.LANCZOS))
def scan(n):      # colour + roughness, normal xy + height + cavity
    c,nr,r=[rs(TX+n+x,BIG.get(n,1024)) for x in('_col.jpg','_nrm.jpg','_rha.jpg')]; Image.fromarray(np.dstack([c,r[...,0]])).save(G+f'textures/{n}_a.png'); Image.fromarray(np.dstack([nr[...,:2],r[...,1:]])).save(G+f'textures/{n}_b.png'); return n
def cloth(a):
    n,z=a; c,nr,o=[rs(TX+n+x,z) for x in('_col.png','_nrm.png','_orm.png')]; Image.fromarray(np.dstack([c,o[...,1]])).save(G+f'textures/{n}_a.png'); Image.fromarray(np.dstack([nr[...,:2],o[...,0],o[...,2]])).save(G+f'textures/{n}_b.png'); return n
RECT={}
def face():      # the head of f01_face.py
    F=B+'/work/face/'; c,nr,o=[rs(F+'face'+x,1024) for x in('_col.png','_nrm.png','_orm.png')]; Image.fromarray(np.dstack([c,o[...,1]])).save(G+'textures/face_a.png'); Image.fromarray(np.dstack([nr[...,:2],o[...,0],np.zeros((1024,1024),np.uint8)])).save(G+'textures/face_b.png'); Image.open(F+'hair.png').resize((512,512),Image.LANCZOS).save(G+'textures/hair_a.png')
def pack(Z,N=2048,gap=8):      # each sheet goes as low as it can on the skyline; orders are tried until all of them fit
    r=np.random.default_rng(1); o=sorted(Z,key=lambda n:-Z[n][1])
    for t in range(20000):
        top=np.zeros(N//4,int); at={}
        for n in o:
            w,h=[(v+gap+3)//4 for v in Z[n]]; m=np.lib.stride_tricks.sliding_window_view(top,w).max(1) if w<=N//4 else [9**9]; x=int(np.argmin(m)); y=int(m[x]); at[n]=(x*4,y*4); top[x:x+w]=y+h
            if y*4+Z[n][1]>N: break
        else: return at
        o=sorted(Z,key=lambda n:-Z[n][1]*r.uniform(.4,1.6))
    raise SystemExit('signs do not fit')
def signs():      # every sign and poster on one sheet
    SZ=dict(sign_nama=(1500,592),sign_ruang=(1500,311),sign_larang=(520,None),sign_loket=(760,None),sign_jalur=(420,None),sign_jadwal=(640,None),poster_a=(460,None),poster_b=(460,None),clock_face=(440,440),sign_kantor=(460,None),sign_genset=(300,None),peta_jalur=(620,None),kalender=(290,None)); A=np.zeros((2048,2048,4),np.uint8); Bb=np.zeros((2048,2048,4),np.uint8); Bb[...,:2]=128; size=lambda n:(SZ[n][0],SZ[n][1] or round(SZ[n][0]*np.divide(*Image.open(TX+n+'_col.png').size[::-1])))
    AT=pack({n:size(n) for n in SIGNS})
    for n in SIGNS:
        (w,h),(x,y)=size(n),AT[n]
        c,nr,o=[np.asarray(Image.open(TX+n+k).convert('RGB').resize((w,h),Image.LANCZOS)) for k in('_col.png','_nrm.png','_orm.png')]; A[y:y+h,x:x+w]=np.dstack([c,o[...,1]]); Bb[y:y+h,x:x+w]=np.dstack([nr[...,:2],np.full((h,w),128,np.uint8),o[...,0]]); RECT[n]=(x/2048,y/2048,w/2048,h/2048)
    Image.fromarray(A).save(G+'textures/signs_a.png'); Image.fromarray(Bb).save(G+'textures/signs_b.png'); json.dump(RECT,open(W+'signs.json','w'))
def ripples(n=256):      # drops: distance to the ring centre, direction, start time
    rng=np.random.default_rng(4); o=np.zeros((n,n,4)); o[...,1:3]=.5; Y,X=np.mgrid[0:n,0:n]; put=[]
    for r in (30,26,22,19,17,15,13,12,11,10,10,9,9,8,8,8,7,7,7,7)*3:
        for _ in range(200):
            c=rng.uniform(0,n,2)
            if all(np.hypot(*((c-p+n/2)%n-n/2))>r+q for p,q in put): break
        else: continue
        put.append((c,r)); dx,dy=(X-c[0]+n/2)%n-n/2,(Y-c[1]+n/2)%n-n/2; d=np.hypot(dx,dy); k=d<r; o[k]=np.stack([1-d/r,dx/(d+1e-6)*.5+.5,dy/(d+1e-6)*.5+.5,np.full_like(d,rng.random())],-1)[k]
    Image.fromarray((o*255).round().astype(np.uint8)).save(G+'textures/ripples.png')
def wetmaps():      # how much water stands where: the film's own formula, worked out once
    L=np.load(W+'light.npz') if os.path.exists(W+'light.npz') else None; nz=np.asarray(Image.open(TX+'noise.png').convert('RGB')).astype(np.float32)/255; H=np.fromfile(B+'/godot/assets/rain_height.bin',np.float32).reshape(1280,832)
    def smp(u,v,c): u,v=(u%1)*1024-.5,(v%1)*1024-.5; i,j=np.floor(u).astype(int),np.floor(v).astype(int); a,b=u-i,v-j; g=lambda y,x:nz[y%1024,x%1024,c]; return (g(j,i)*(1-a)+g(j,i+1)*a)*(1-b)+(g(j+1,i)*(1-a)+g(j+1,i+1)*a)*b
    top=lambda x,y:H[np.clip(((y+16)/40*1280).astype(int),0,1279),np.clip(((x+18)/26*832).astype(int),0,831)]
    def hollows(x,y):
        s=np.zeros_like(x)
        for cx,cy,sx,sy,r in ((.62,.86,.72,1.35,.8),(-.72,-1.1,1.1,.62,.75),(.95,-2.65,.8,.75,.95),(-.55,-4.55,.9,.6,.9),(.75,-5.9,.85,.7,.7),(2.6,.3,.7,1,.8),(-.6,-8.2,.8,.7,.95),(1.5,-10.1,.7,.9,.9),(.2,-12.6,.75,.8,.85)): s=np.maximum(s,1-np.hypot((x-cx)*sx,(y-cy)*sy)/r)
        return np.maximum(np.maximum(s,.8-np.hypot((x-.45)*.9,(y-2.85)*1.1)/.7),-.6)
    for z,b,(w,h) in (('peron','floor_platform',(1024,512)),('hall','floor_hall',(1024,704))):
        u,v,lu,lv,tx,ax,ay,_,_=RC[b]; X,Y=np.meshgrid(np.arange(w),np.arange(h)); p=[0,0]; p[int(u)]=lu+(X-ax+.5)*tx; p[int(v)]=lv+(Y-ay+.5)*tx; x,y=p; op=sum((top(x+a,y+c)<.10).astype(np.float32) for a in(-.05,.05) for c in(-.05,.05))/4; m=smp((x+y*.37)*.16,(y*.61)*.16,0); l=np.maximum(hollows(x,y),-.25)*.8+.45*op+(m-.5)*.7+(smp(x*.43,y*.43,1)-.5)*.55+.17
        if z=='hall': l-=.42+.25*np.clip((y-3)/2.5,0,1)
        Image.fromarray(np.dstack([np.clip((l+1)/2.5,0,1)*255,op*255,np.zeros_like(l)]).round().astype(np.uint8)).save(G+f'textures/wet_{z}.png')
if 'tex' in what:
    os.makedirs(G+'textures',exist_ok=True); RC={k[5:]:v for k,v in np.load(W+'light.npz').items() if k.startswith('rect_')}
    with cf.ProcessPoolExecutor(3) as ex: list(ex.map(scan,SETS)); list(ex.map(cloth,[('jacket',2048),('pants',1024)]))
    face(); signs(); ripples(); wetmaps(); Image.open(TX+'noise.png').convert('RGB').resize((512,512),Image.LANCZOS).save(G+'textures/noise.png'); Image.open(TX+'torch_cookie.png').convert('L').resize((256,256),Image.LANCZOS).convert('RGB').save(G+'textures/torch_cookie.png'); print('textures',len(os.listdir(G+'textures')),SETS)
if 'geo' in what:
    from g01_clips_util import tangents,potong,rapi,jauh,looks,datar; from padat_util import benahi,rebah,SHEET
    RECT=json.load(open(W+'signs.json')); blob=open(W+'geo.bin','wb'); J={'meshes':[]}; pos=0
    def put(a):
        global pos; a=np.ascontiguousarray(a); b=a.tobytes(); blob.write(b); r=[pos,len(b)]; pos+=len(b); return r
    norm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
    def mesh(group,name,shader,mat,s):
        T=s['T'][:,::-1].astype(np.int32); t=s['TAN'] if 'TAN' in s else np.c_[tangents(s['V'].astype(float),norm(s['N'].astype(float)),s['UV'].astype(float),s['T'])]; t=np.c_[g3(t[:,:3]),t[:,3]].astype(np.float32); s['UV2']=s['UV2'].copy()
        if shader.startswith('chr_') and shader!='chr_flat': s['UV2'][:,1]+=2.*(t[:,3]<0)      # the engine would drop the sign of the frame: carry it here
        lumps=potong(s['V'],T) if group in('peron','yard','hall','wing','shed','car') and shader!='glow' else [np.arange(len(T))]
        for k,sel in enumerate(lumps):
            u,inv=np.unique(T[sel],return_inverse=True); T_=inv.reshape(-1,3).astype(np.int32); far=[]
            if group!='explorer' and shader not in('glow','torch_glass'):
                o,T_=rapi(s['V'][u],T_,[norm(s['N'][u]),t[u],s['UV'][u],s['UV2'][u],s['TINT'][u]]+[s[q][u] for q in('COL','BI','BW') if q in s]); u=u[o]
                if not shader.startswith('depth') and 'BI' not in s: q=(norm(s['N'][u]),looks(shader,s,u)); T_=datar(s['V'][u],T_,*q); w=np.unique(T_); u=u[w]; T_=np.searchsorted(w,T_).astype(np.int32); far=jauh(s['V'][u],T_,norm(s['N'][u]),looks(shader,s,u))
            V_=s['V'][u]
            d=dict(group=group,name=name if len(lumps)==1 else f'{name}_{k}',look=name,shader=shader,mat=mat,verts=len(V_),tris=len(T_),v=put(g3(V_)),n=put(g3(norm(s['N'][u]))),t=put(t[u]),i=put(T_.ravel()),uv=put(s['UV'][u].astype(np.float32)),uv2=put(s['UV2'][u].astype(np.float32)),c0=put(s['TINT'][u].astype(np.float32)))
            if far: d['far']=[[e,put(q.ravel()),len(q)] for e,q in far]
            if 'COL' in s: d['col']=put(np.c_[s['COL'][u]].astype(np.float32))
            if 'BI' in s: o=np.argsort(-s['BW'],1)[:,:4]; w=np.take_along_axis(s['BW'],o,1); d['b']=put(np.take_along_axis(s['BI'],o,1).astype(np.float32)); d['w']=put((w/w.sum(1,keepdims=True)).astype(np.float32))      # the four strongest bones; the shader does the skinning
            J['meshes'].append(d)
    def cat(L): 
        o={k:np.concatenate([x[k] for x in L]) for k in L[0] if k!='T'}; n=np.cumsum([0]+[len(x['V']) for x in L[:-1]]); o['T']=np.concatenate([x['T']+a for x,a in zip(L,n)]); return o
    # ---- station: one mesh per zone and texture set. TINT = colour factor, saturation (or roughness).  UV2 = place in the light texture, or wetness + relief
    S=np.load(W+'station.npz'); Li=np.load(W+'light.npz'); SC=np.array([1.,.2,.2,1.]); bag={}; CH=benahi(json.load(open(GM+'chapter.json')),S); enc=lambda e:np.sqrt(np.clip(e/SC,0,1))
    for p,b,z,m,k in S['parts']:
        V,N,UV,T=[S[p+x] for x in('/V','/N','/UV','/T')]; V=rebah(V) if b==SHEET else V; n=len(V); q=M.get(m,{}); UV=np.c_[UV[:,0],1-UV[:,1]]; tint=q.get('tint') or q.get('flat') or [1,1,1]; s=dict(V=V,N=N,T=T,UV=UV,TINT=np.tile([*tint,q.get('sat',1) if q.get('tex') else q.get('rough',.6)],(n,1)),UV2=np.tile([q.get('wet',.6),q.get('nrm',1.)],(n,1)))
        if k=='glow': bag.setdefault((z,'glow',b),[]).append(s); continue
        if k=='prop': bag.setdefault((z,'chr_gear' if q.get('tex') else 'chr_flat',q.get('tex','')),[]).append(s); s['UV2'][:]=0; s['COL']=np.ones((n,4)); s['TINT'][:,3]=.35*q.get('wet',.5) if q.get('tex') else q.get('rough',.6); s['TINT'][:,:3]=np.array(q['mean'])*(1.05 if q.get('tex') else 1.); continue
        if k=='map':
            u,v,lu,lv,tx,ax,ay,w,h=Li['rect_'+b]; s['UV2']=np.c_[((V[:,int(u)]-lu)/tx+ax)/w,((V[:,int(v)]-lv)/tx+ay)/h]; s['COL']=np.ones((n,4)); kind='floor' if b.startswith('floor') else 'wall_map' if m.startswith('wall') else 'solid_map'
        else:
            s['COL']=enc(Li['vc_'+p]); kind='leaf' if k=='leaf' else 'flat' if q.get('kind')=='flat' else 'wall' if q.get('kind')=='wall' else 'solid'
        if m in RECT: x,y,w,h=RECT[m]; s['UV']=np.c_[x+np.clip(UV[:,0],0,1)*w,y+np.clip(UV[:,1],0,1)*h]; tx_='signs'; s['UV2'][:]=[.5,1]
        else: tx_=q.get('tex','')
        bag.setdefault((z,kind,tx_),[]).append(s)
    for (z,kind,tx_),L in bag.items(): mesh(z,f'{z}_{kind}_{tx_}'.rstrip('_'),kind,tx_,cat(L))
    # ---- explorer
    C=np.load(W+'chars.npz'); K=np.load(GM+'clips.npz'); MAT=dict(canvas=('chr_gear','denim_fabric_04',(.110,.112,.068),3.6,.55),canvas_lid=('chr_gear','denim_fabric_04',(.092,.094,.056),3.6,.8),webbing=('chr_gear','denim_fabric_04',(.035,.033,.028),6.,.6),webbing_pad=('chr_strap','denim_fabric_04',(.040,.038,.034),5.,.6),glove=('chr_gear','fabric_leather_02',(.21,.14,.08),8.,.4),boot=('chr_gear','brown_leather',(.09,.056,.034),4.,.9),sole=('chr_gear','brown_leather',(.022,.021,.02),5.,1.),
        face=('chr_face','face',(1,1,1),0,0),hair=('chr_hair','hair',(1,1,1),0,0),plastic=('chr_flat','',(.018,.018,.019),.42,.3),skin=('chr_flat','',(.30,.17,.11),.5,.3),torch_body=('chr_flat','',(.62,.36,.03),.34,.1),torch_button=('chr_flat','',(.30,.075,.02),.55,.3),torch_reflector=('chr_flat','',(.7,.7,.7),.12,0),torch_led=('torch_glass','',(1,1,1),90.,0),torch_lens=('torch_glass','',(1,1,1),7.,0),jacket=('chr_cloth','jacket',(1,1,1),9.,.9),pants=('chr_cloth','pants',(1,1,1),9.,.9),
        fig_coat=('chr_gear','denim_fabric_04',(.013,.016,.029),4.,.25),fig_trousers=('chr_gear','denim_fabric_04',(.017,.018,.024),4.,.35),fig_skin=('chr_flat','',(.12,.074,.05),.55,.2),fig_hair=('chr_flat','',(.016,.014,.013),.6,0),fig_shoe=('chr_flat','',(.02,.018,.017),.35,.3),fig_black=('chr_flat','',(.012,.012,.013),.3,0),fig_red=('chr_flat','',(.34,.018,.014),.7,0),fig_gold=('chr_flat','',(.60,.40,.13),.36,0),fig_wood=('chr_flat','',(.14,.085,.045),.6,0),fig_green=('chr_flat','',(.02,.13,.05),.55,0),fig_white=('chr_flat','',(.52,.50,.42),.6,0))
    def boxuv(s,rest,scale):      # planar projection by the main axis of each triangle; splits vertices where the axis changes
        T=s['T']; fn=np.cross(rest[T[:,1]]-rest[T[:,0]],rest[T[:,2]]-rest[T[:,0]]); a=np.argmax(abs(fn),1); key=T*3+a[:,None]; u,i=np.unique(key,return_inverse=True); v,ax=u//3,u%3; o={k:x[v] for k,x in s.items() if k!='T'}; o['T']=i.reshape(-1,3).astype(np.int32); r=rest[v]; o['UV']=np.stack([np.where(ax==0,r[:,1],r[:,0]),np.where(ax==2,r[:,1],r[:,2])],1)*scale; return o
    USED=np.unique(np.concatenate([K[n+'/ID'][C[n+'/SEL']] for n in('jacket','pants','strap')]).astype(int)); newid=lambda i:np.searchsorted(USED,i.astype(int))      # only the rows of the fold tables these meshes still use
    bag={}
    for n,m in C['parts']:
        sh,tx_,t,k,wt=MAT[str(m)]; nv=len(C[n+'/V']); s=dict(V=C[n+'/V'],N=C[n+'/N'],T=C[n+'/T'],UV=C[n+'/UV'].astype(np.float32),BI=C[n+'/BI'],BW=C[n+'/BW'],TINT=np.tile([*t,wt if sh in('chr_gear','chr_strap','chr_cloth') else k],(nv,1)).astype(float),UV2=np.zeros((nv,2)))
        s['COL']=np.c_[C[n+'/OPEN'].clip(.04,1),np.ones(nv)]
        if sh=='torch_glass': s['UV2'][:,0]=k
        if n=='torch_body': y=C[n+'/REST'][:,2] if n+'/REST' in C else C[n+'/V'][:,2]; r=np.linalg.norm(C[n+'/V'][:,:2],axis=1); s['TINT'][y<.0322]=[.022,.022,.022,.6]
        if sh in('chr_face','chr_hair'): s['UV']=np.c_[s['UV'][:,0],1-s['UV'][:,1]]
        if sh=='chr_cloth': s['UV']=np.c_[s['UV'][:,0],1-s['UV'][:,1]]; s['TAN']=K[n+'/TAN'][C[n+'/SEL']]
        if sh in('chr_cloth','chr_strap'): s['UV2']=np.c_[newid(K[n+'/ID'][C[n+'/SEL']]),K[n+'/ARM'][C[n+'/SEL']]]
        if sh=='chr_gear': s=boxuv(s,C[n+'/REST'] if n+'/REST' in C else C[n+'/V'],k)
        if sh=='chr_strap': s['TAN']=K[n+'/TAN'][C[n+'/SEL']]; s['UV']=C[n+'/REST'][:,[1,2]]*k if n+'/REST' in C else C[n+'/V'][:,[1,2]]*k
        bag.setdefault((sh,tx_),[]).append(s)
    for (sh,tx_),L in bag.items(): mesh('explorer',f'{sh}_{tx_}'.rstrip('_'),sh,tx_,cat(L))
    # ---- outlines for the flashlight's shadow map
    import meshoptimizer as mo
    def outline(V,T,e):
        _,first,inv=np.unique(np.round(V,5),axis=0,return_index=True,return_inverse=True); i=inv.ravel()[T]; i=i[(i[:,0]!=i[:,1])&(i[:,1]!=i[:,2])&(i[:,0]!=i[:,2])]; P_=np.ascontiguousarray(V[first],np.float32); src=np.ascontiguousarray(i.ravel(),np.uint32); d=np.zeros_like(src); n=mo.simplify(d,src,P_,target_index_count=12,target_error=e,options=mo.SIMPLIFY_ERROR_ABSOLUTE); u,k=np.unique(d[:n],return_inverse=True); return first[u],k.reshape(-1,3).astype(np.int32)
    def shade(group,name,shader,L,e):
        o=[]
        for x in L:
            f,T=outline(x['V'],x['T'],e)
            if len(T): o.append({k:(T if k=='T' else v[f]) for k,v in x.items()})
        s=cat(o); n=len(s['V']); s.setdefault('UV',np.zeros((n,2))); s.setdefault('UV2',np.zeros((n,2))); s['TINT']=np.zeros((n,4)); s.setdefault('TAN',np.tile([1.,0,0,1],(n,1))); mesh(group,name,shader,'',s); print('   shadow %-12s %d tris'%(name,len(s['T'])))
    seg={}
    for p,b,z,m,k in S['parts']:
        if z.startswith('prop.') and z[5:].startswith(('pintu','gerbang','palang')): shade(z,'bayang_'+b,'depth',[dict(V=S[p+'/V'],N=S[p+'/N'],T=S[p+'/T'])],.004)
        if z in('hall','peron','wing','shed','car') and k not in('leaf','glow') and not b.startswith(('floor','canopy','hall_ceiling','lantai','plafon','kertas','tiket','kabel','lis_','bola','hall1','hall2','tumpukan','buku')) and len(S[p+'/T']): V=S[p+'/V']; seg.setdefault(int(np.floor(np.median(V[:,1])/5))+(100 if z=='wing' else 200 if z=='shed' else 300 if z=='car' else 0),[]).append(dict(V=V,N=S[p+'/N'],T=S[p+'/T']))
    for k,L in seg.items(): shade('depth','senter_%d'%k,'depth',L,.005)
    for h in(0,1): shade(['master','master_head'][h],['dia_badan','dia_kepala'][h],'depth_skin',[dict(V=C['fig_'+n+'/V'],N=C['fig_'+n+'/N'],T=C['fig_'+n+'/T']) for n in map(str,C['fig'][:,0]) if n.startswith('head_')==bool(h)],.004)
    bag={}
    for n,m in C['fig']:
        sh,tx_,t,k,wt=MAT[str(m)]; q='fig_'+n; nv=len(C[q+'/V']); s=dict(V=C[q+'/V'],N=C[q+'/N'],T=C[q+'/T'],UV=C[q+'/V'][:,[0,2]].astype(np.float32),TINT=np.tile([*t,wt if sh=='chr_gear' else k],(nv,1)).astype(float),UV2=np.zeros((nv,2))); s=boxuv(s,C[q+'/V'],k) if sh=='chr_gear' else s; bag.setdefault(('master_head' if n.startswith('head_') else 'master',sh,tx_),[]).append(s)
    for (g,sh,tx_),L in bag.items(): mesh(g,f'{sh}_{tx_}'.rstrip('_'),sh,tx_,cat(L))
    # ---- skeleton, clips, folds
    Mx=np.array([[1,0,0],[0,0,1],[0,-1,0]],float); H=K['H']@Mx.T; P=K['parents']; J['skeleton']=dict(names=[str(x) for x in K['names']],parents=P.tolist(),rest=(H-np.where((P>=0)[:,None],H[np.maximum(P,0)],0)).tolist(),bind=(K['bindH']@Mx.T).tolist()); J['clips']={}
    for c in[k[:-4] for k in K.files if k.endswith('/rot')]: r=K[c+'/rot']; J['clips'][c.rstrip('_')]=dict(frames=len(r),length=float(K[c+'/len'][0]),loop=bool(K[c+'/len'][1]),vat=K[c+'/vat'].tolist(),rot=put(r),pos=put(K[c+'/pos']))
    J['walk_speed']=float(K['walk_speed']); A=K['vat'][:,USED]; f,n,_=A.shape; wd=2048; rows=int(np.ceil(n/wd)); a=np.zeros((f,rows*wd,4),np.float16); a[:,:n,:3]=A[...,:3]; b=np.zeros((f,rows*wd,4),np.uint8); b[:,:n,:3]=np.clip(A[...,3:]*.5+.5,0,1)*255; J['vat']=dict(frames=f,rows=rows,width=wd,off=put(a),nrm=put(b)); J['pivot']=g3(C['HEADPIVOT']).tolist()
    # ---- light
    J['scale']=SC.tolist(); CS=np.array([.25,.05,.02,1.]); J['cube_scale']=CS.tolist(); from scipy.ndimage import gaussian_filter,median_filter
    for z in('wing','shed','car','rel'):
        if 'map_'+z in Li: a=(enc(Li['map_'+z])*255).round().astype(np.uint8); J['map_'+z]=dict(w=a.shape[1],h=a.shape[0],d=put(a))
        v=Li['vol_'+z]; J['vol_'+z]=dict(n=[v.shape[3],v.shape[2],v.shape[1]],box=Li['box_'+z].tolist(),d=put(v.reshape(-1,*v.shape[2:])))
    for z in('peron','hall'):
        a=(enc(Li['map_'+z])*255).round().astype(np.uint8); J['map_'+z]=dict(w=a.shape[1],h=a.shape[0],d=put(a)); v=Li['vol_'+z]; J['vol_'+z]=dict(n=[v.shape[3],v.shape[2],v.shape[1]],box=Li['box_'+z].tolist(),d=put(v.reshape(-1,*v.shape[2:])))
        F=Li['cube_'+z]; F=np.stack([median_filter(x,(3,3,1)) for x in F]); faces=[[] for _ in range(6)]; n=128
        while n>=1:
            k=128//n; g=F.reshape(6,n,k,n,k,4).mean((2,4)); 
            if n<128 and n>2: g=np.stack([gaussian_filter(x,(1.1,1.1,0),mode='nearest') for x in g])
            [faces[i].append((np.sqrt(np.clip(g[i]/CS,0,1))*255).round().astype(np.uint8).tobytes()) for i in range(6)]; n//=2
        J['cube_'+z]=dict(n=128,faces=[put(np.frombuffer(b''.join(x),np.uint8)) for x in faces])
    N=np.load(B+'/work/rain.npz'); J['splash']=put(g3(N['splash'])); J['drip']=put(g3(N['drip'])); J['chapter']=CH; R=Li['rain_top']; J['rain_top']=dict(w=R.shape[1],h=R.shape[0],d=put(R.astype(np.float16))); json.dump(J,open(W+'build.json','w')); blob.close(); z={}
    for m in J['meshes']: z.setdefault(m['group'],[]).append((m['tris'],m['name']))
    print('geometry MB',pos>>20); [print(' ',k,len(v),'draws',sum(t for t,_ in v),'tris',sorted(v,reverse=True)[:4]) for k,v in z.items()]
