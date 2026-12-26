"""Light picture, step 1 (graphics mode "Sangat Rendah"): light versions of the station and both characters. Simplification only drops vertices, never moves them, so UVs, skin weights and cloth indices stay valid.
-> work/lite/station.npz, work/lite/chars.npz"""
import numpy as np, os, sys, ctypes as ct, meshoptimizer as mo, meshoptimizer.simplifier as ms
_u,_f,_z=ct.POINTER(ct.c_uint),ct.POINTER(ct.c_float),ct.c_size_t; ms.lib.meshopt_simplifyWithAttributes.argtypes=[_u,_u,_z,_f,_z,_z,_f,_z,_f,_z,ct.POINTER(ct.c_ubyte),_z,ct.c_float,ct.c_uint,_f]; ms.lib.meshopt_simplify.argtypes=[_u,_u,_z,_f,_z,_z,_z,ct.c_float,ct.c_uint,_f]
B=os.path.dirname(os.path.abspath(__file__))+'/..'; W=B+'/work'; O=W+'/lite'; GM=W+'/game'; os.makedirs(O,exist_ok=True)
def simplify(V,T,ratio,err,attr=None,lock=False):
    """err in metres"""
    V=np.ascontiguousarray(V,np.float32); idx=np.ascontiguousarray(T.ravel(),np.uint32); dst=np.zeros_like(idx); op=mo.SIMPLIFY_ERROR_ABSOLUTE; tgt=max(int(len(idx)*ratio)//3*3,36)
    if attr is None: n=mo.simplify(dst,idx,V,target_index_count=tgt,target_error=err,options=op|(mo.SIMPLIFY_LOCK_BORDER if lock else 0))
    else: A,w=attr; n=mo.simplify_with_attributes(dst,idx,V,np.ascontiguousarray(A,np.float32),np.asarray(w,np.float32),target_index_count=tgt,target_error=err,options=op)
    return dst[:n].reshape(-1,3).astype(np.int32)
def compact(T,*arr):
    u,i=np.unique(T,return_inverse=True); return (i.reshape(-1,3).astype(np.int32),)+tuple(a[u] for a in arr)
def pieces(T,nv):      # connected pieces
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
    g=sp.coo_matrix((np.ones(len(T)*2),(np.r_[T[:,0],T[:,1]],np.r_[T[:,1],T[:,2]])),(nv,nv)); return cc(g,directed=False)[1]
def thin(V,T,keep,grow,seed,near=None):      # fewer, slightly larger leaves / stones
    c=pieces(T,len(V)); k=c.max()+1; rng=np.random.default_rng(seed); cen=np.stack([np.bincount(c,V[:,j],k) for j in range(3)],1)/np.bincount(c,minlength=k)[:,None]; p=np.full(k,keep)
    if near is not None: p=np.where(near(cen),min(1,keep*1.9),keep*.8)
    ok=rng.random(k)<p; V=cen[c]+(V-cen[c])*grow; return V.astype(np.float32),T[ok[c[T[:,0]]]]
def boxes(V,T):      # sleepers: one plain box each, without the underside
    c=pieces(T,len(V)); o=[[],[],[],[]]; q=0
    import collections; from scipy.spatial import cKDTree
    lab=np.zeros(len(V),int); k=c.max()+1; cy=np.bincount(c,V[:,1],k)/np.bincount(c); order=np.argsort(cy); g=np.cumsum(np.r_[0,np.diff(cy[order])>.25]); gid=np.zeros(k,int); gid[order]=g; lab=gid[c]
    for i in range(lab.max()+1):
        P=V[lab==i]; a,b=P.min(0),P.max(0)
        for n,u,v in (((0,0,1),0,1),((1,0,0),1,2),((-1,0,0),1,2),((0,1,0),0,2),((0,-1,0),0,2)):
            n=np.array(n); w=int(np.argmax(abs(n))); C=np.zeros((4,3)); C[:,w]=b[w] if n[w]>0 else a[w]; C[:,u]=[a[u],b[u],b[u],a[u]]; C[:,v]=[a[v],a[v],b[v],b[v]]; t=np.array([[0,1,2],[0,2,3]]); e=np.cross(C[1]-C[0],C[2]-C[0]); t=t if e@n>0 else t[:,::-1]
            o[0].append(C); o[1].append(np.tile(n,(4,1))); o[2].append(np.c_[C[:,u]*.45,C[:,v]*.45+i*.37]); o[3].append(t+q); q+=4
    return [np.concatenate(x).astype(np.float32 if j<3 else np.int32) for j,x in enumerate(o)]
def divide(V,N,UV,T,far):      # light is stored per vertex: no edge may be longer than the light takes to change
    for _ in range(40):
        e=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1); ln=np.linalg.norm(V[e[:,0]]-V[e[:,1]],axis=1).astype(np.float32); most=np.tile(ln.reshape(3,-1).max(0),3); cut=(ln>=most)&(ln>far((V[e[:,0]]+V[e[:,1]])/2)); key=e[:,0].astype(np.int64)*len(V)+e[:,1]; long=np.isin(key,key[cut])      # each triangle asks for its longest side only, or slivers would multiply
        if not long.any(): break
        u,inv=np.unique(e[long],axis=0,return_inverse=True); m=np.full(len(e),-1); m[long]=len(V)+inv.ravel(); m=m.reshape(3,-1).T; h=lambda x:(x[u[:,0]]+x[u[:,1]])/2; n=h(N); V=np.r_[V,h(V)]; N=np.r_[N,n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)]; UV=np.r_[UV,h(UV)]; out=[]
        for a,b,c,x,y,z in np.c_[T,m]:
            k=(x>=0)+(y>=0)+(z>=0)
            if k==0: out.append((a,b,c)); continue
            if k==3: out+=[(a,x,z),(x,b,y),(z,y,c),(x,y,z)]; continue
            while x<0 or (k==2 and z<0 and y<0): a,b,c,x,y,z=b,c,a,y,z,x
            if k==1: out+=[(a,x,c),(x,b,c)]
            else:
                if y<0: a,b,c,x,y,z=c,a,b,z,x,y      # the uncut edge last
                out+=[(x,b,y),(a,x,y),(a,y,c)]
        T=np.array(out,np.int32)
    return V.astype(np.float32),N.astype(np.float32),UV.astype(np.float32),T
def reach(m):      # near a lamp light changes fast
    L=np.array([[.55,1.63,3.6],[.55,-3.5,2.85],[.55,-10.5,2.89],[1.,4.,3.6],[3.6,9.6,3.6],[7.5,1.6,2.7],[7.5,-4.3,2.7],[5.,-3.9,2.66],[5.9,-9.,2.7],[1.7,17.2,2.72],[-6.89,16.1,1.23]]); d=np.linalg.norm(m[:,None]-L[None],axis=2).min(1); return np.where((m[:,0]<-3.2)&(m[:,0]>-6.4),3.,np.clip(.25+.16*d,.45,1.2))
MAP=['floor_platform','wall_front','wall_right','floor_hall','hall_back','hall_right','hall_left','hall_front_in','hall_ceiling']      # large plain surfaces: light in a texture; everything else carries it in its vertices
if __name__=='__main__':
    S=np.load(GM+'/station_game.npz'); out={}; parts=[]; tot=[0,0]
    for n,c,m in S['parts']:
        b,k=n.split('|'); V,N,UV,T=[S[n+'/'+x] for x in ('V','N','UV','T')]; t0=len(T); lo,hi=V.min(0),V.max(0); far=hi[0]<-2.75 or lo[1]>9 and c!='interior'
        zone='hall' if c=='interior' or b.startswith('rubble_in') else 'peron' if hi[0]>-2.75 and lo[1]<6 and lo[0]>-4 and c!='foliage' else 'yard'
        if b in('hall_outside_dark',): zone='hall'
        if m in('bush',): V,T=thin(V,T,.34,1.62,len(parts))
        elif m=='grass': V,T=thin(V,T,.30,1.25,3,lambda q:(q[:,0]>-4.2)&(q[:,1]<8))
        elif m=='leaf': pass
        elif b=='ballast_stones': V,T=thin(V,T,.24,1.25,4,lambda q:(q[:,0]>-4.5)&(q[:,1]<6))
        elif b.startswith('rubble'): V,T=thin(V,T,.62,1.1,5)
        elif b.startswith('sleepers'): V,N,UV,T=boxes(V,T)
        elif t0>60:
            r,e=(.30,.004)
            if b.startswith(('wall_','hall_')) and 'leaf' not in b: r,e=.16,.005
            if b=='wall_front_side': r,e=.05,.012
            if b=='canopy_sheets': r,e=.13,.012
            if b in('ballast','bank'): r,e=.10,.05
            if 'leaf_' in b or b=='hall_back_leaf': r,e=.30,.004
            if far: r,e=min(r,.28),max(e,.012)
            if b.startswith('floor'): r,e=1,0
            if b=='cables': r,e=.5,.01
            if r<1: T=simplify(V,T,r,e,(np.c_[N,UV*.5],[.35,.35,.35,.4,.4]))
        T,V,N,UV=compact(T,V,N,UV); kind='map' if b in MAP else 'glow' if c=='dynamic' else 'leaf' if m in('leaf','grass','bush') else 'vert'
        if b=='canopy_sheets': V,N,UV,T=np.r_[V,V-N*.004],np.r_[N,-N],np.r_[UV,UV],np.r_[T,T[:,::-1]+len(V)]      # one is under this roof more often than above it
        if kind=='vert' and zone!='yard': k=3.2 if b=='canopy_sheets' else 2.6 if b.startswith('canopy') or b=='cables' else 1.6 if b in('hall_beams','mouldings') else 1.; V,N,UV,T=divide(V,N,UV,T,lambda m:reach(m)*k)
        q=f'{len(parts)}'; out[q+'/V']=V;out[q+'/N']=N;out[q+'/UV']=UV;out[q+'/T']=T; parts.append((q,b,zone,m,kind)); tot[0]+=t0; tot[1]+=len(T)
    R_=np.load(GM+'/rooms.npz')      # what the game adds
    for r,b,zone,m in R_['parts']:
        if b in('gate_iron','gate_chain'): continue      # those move now: see g03_chapter.py
        q=f'{len(parts)}'; [out.__setitem__(q+'/'+x,a) for x,a in zip(('V','N','UV','T'),(lambda *q:q if b.startswith('tanah_jauh') else divide(*q,reach))(*[R_[str(r)+x] for x in('/V','/N','/UV','/T')]))]; parts.append((q,str(b),str(zone),str(m),'vert')); tot[1]+=len(out[q+'/T'])
    K_=np.load(GM+'/chapter.npz')      # the rooms of the chapter, and what moves in them
    for r,b,zone,m,k in K_['parts']:
        r,b,zone,m,k=map(str,(r,b,zone,m,k)); V,N,UV,T=[K_[r+x] for x in('/V','/N','/UV','/T')]; tot[0]+=len(T); prop=zone.startswith('prop.')
        if k=='vert' and len(T)>200: T=simplify(V,T,.62 if prop else .45,.0025 if prop else .004,(np.c_[N,UV*.5],[.35,.35,.35,.4,.4]))
        T,V,N,UV=compact(T,V,N,UV)
        if prop: k='prop' if k!='glow' else 'glow'
        elif k=='vert' and (zone!='yard' or b.startswith(('gerbong','tangga'))): f=2.2 if zone=='yard' else 5. if b.startswith(('kabel','lis_','tiket','berkas','kertas','papan','gerbong_rak','langit_kisi')) else 3. if b.startswith(('pintu','gudang_balok','balok','kaleng','rak_','jamb','kusen','gerbong_kursi','bench','drum','genset')) else 1.3; V,N,UV,T=divide(V,N,UV,T,(lambda q:np.full(len(q),1.3)) if zone=='yard' else lambda q:reach(q)*f)
        q=f'{len(parts)}'; out[q+'/V']=V;out[q+'/N']=N;out[q+'/UV']=UV;out[q+'/T']=T; parts.append((q,b,zone,m,k)); tot[1]+=len(T)
    np.savez(O+'/station.npz',parts=np.array(parts),**out); z={}
    for q,b,zone,m,kind in parts: z.setdefault(zone,[]).append((len(out[q+'/T']),b))
    print('station %d -> %d tris'%tuple(tot)); [print(' ',a,sum(x for x,_ in v),sorted(v,reverse=True)[:7]) for a,v in z.items()]

    # ---- characters
    sys.path.insert(0,B+'/blender'); from explorer import load; C=load(); KC=np.load(GM+'/clips.npz'); R=dict(jacket=.30,pants=.26,strap=.42,boot=.20,sole=.13,face=.17,eyes=.42,glove=.58,torch_body=.20,torch_button=.4,torch_reflector=.3,pack_main=.30,pack_pocket=.34,pack_lid=.26,pack_web=.6,pack_sideR=.4,pack_sideL=.4,pack_buckle=.5); out={}; parts=[]; a=b_=0
    for n,m in C['parts']:
        n,m=str(n),str(m)
        if n=='brows': continue      # painted ones are enough at this size
        K=['V','N','UV','BI','BW']+[x for x in('SIM','REST') if n+'/'+x in C.files]; D={x:C[n+'/'+x] for x in K}; T=C[n+'/T']; r=R.get(n,1)
        if n in('jacket','pants'):
            t=KC[n+'/TAN']; Nn=D['N']/np.linalg.norm(D['N'],axis=1,keepdims=True); bt=np.cross(Nn,t[:,:3])*t[:,3:]; F_=np.stack([t[:,:3],bt,Nn],1); I=KC[n+'/ID'].astype(int); at=[np.einsum('nk,nkj->nj',KC['vat'][q][I][:,c:c+3].astype(float),F_) for q in(0,8,16,33,36) for c in(0,3)]
            t=simplify(D['V'],T,r,.02,(np.concatenate(at+[D['UV']],1),([1.]*3+[.02]*3)*5+[.02]*2))
        else: t=simplify(D['V'],T,r,.0025 if n in('jacket','pants') else .0016,(np.c_[D['N'],D['UV']],[.05,.05,.05,.1,.1])) if r<1 else T
        w=compact(t,*D.values()); out[n+'/SEL']=np.unique(t); out[n+'/T']=w[0]; [out.__setitem__(n+'/'+x,y) for x,y in zip(K,w[1:])]; parts.append((n,m)); a+=len(T); b_+=len(t); print('   %-16s %6d -> %5d'%(n,len(T),len(t)),end='' if len(parts)%3 else '\n')
    # how open each point is to the air around it, front and back: the baked light knows nothing of the hood, the pack or the arms
    import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
    solid=[n for n,_ in parts if not n.startswith('torch') and n!='hair']; q=np.cumsum([0]+[len(out[n+'/V']) for n in solid]); tree=BVHTree.FromPolygons(np.concatenate([out[n+'/V'] for n in solid]).tolist(),np.concatenate([out[n+'/T']+o for n,o in zip(solid,q)]).tolist()); k=np.arange(24)+.5; ph=np.arccos(1-k/24); th=2.399963*k; ray=np.c_[np.sin(ph)*np.cos(th),np.sin(ph)*np.sin(th),np.cos(ph)]
    def opening(P,N,far=.30):
        o=np.ones(len(P)); up=np.where(abs(N[:,2:])<.9,[[0,0,1.]],[[1.,0,0]]); a=np.cross(N,up); a/=np.linalg.norm(a,axis=1,keepdims=True); b=np.cross(N,a)
        for i in range(len(P)):
            s=Vector((P[i]+N[i]*.004).tolist()); w=0.
            for d,z in zip((ray@np.array([a[i],b[i],N[i]])).tolist(),ray[:,2].tolist()): h=tree.ray_cast(s,d,far)[3]; w+=z*(1. if h is None else (h/far)**.8)
            o[i]=w
        return (o/ray[:,2].sum()).astype(np.float32)
    cone=np.array([[np.sin(a)*np.cos(t),np.sin(a)*np.sin(t),np.cos(a)] for a,m in((.0,1),(.35,6),(.75,9)) for t in np.arange(m)*2*np.pi/m+a]).tolist()
    def above(P,N): return np.array([sum(tree.ray_cast(Vector(p),d,.7)[0] is None for d in cone) for p in (P+N*.005).tolist()],np.float32)/len(cone)      # lamps hang overhead: how much of them the hood, the head and the pack leave
    for n,_ in parts:
        N=out[n+'/N']/np.linalg.norm(out[n+'/N'],axis=1,keepdims=True); f=np.ones(len(N)) if n.startswith('torch') else opening(out[n+'/V'],N); out[n+'/OPEN']=np.c_[f,opening(out[n+'/V'],-N) if n in('jacket','pants','hair','strap') else f,above(out[n+'/V'],N) if not n.startswith('torch') else f]
    F=np.load(W+'/figure.npz',allow_pickle=True); fig=[]; fa=fb=0; big=dict(boot=.12,sole=.12,disc_face=.3,disc_ring=.3)
    for n,m in F['parts']:
        n,m=str(n),str(m); T=F[n+'/T']; V,N=F[n+'/V'],F[n+'/N']; r=big.get(n,.18 if len(T)>4000 else .30 if len(T)>800 else .55); t=simplify(V,T,r,.0022,(N,[.03]*3)); t,V,N=compact(t,V,N); q='fig_'+n; out[q+'/T'],out[q+'/V'],out[q+'/N']=t,V,N; fig.append((n,m)); fa+=len(T); fb+=len(t)
    np.savez(O+'/chars.npz',parts=np.array(parts),fig=np.array(fig),HEADPIVOT=F['HEADPIVOT'],**out); print('\nexplorer %d -> %d | station master %d -> %d tris'%(a,b_,fa,fb))
