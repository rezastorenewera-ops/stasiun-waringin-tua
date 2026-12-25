"""Stage 12: bake the indirect light of every lamp into two irradiance volumes (platform side, waiting-hall side).
godot/assets/gi_<vol>.bin : float16 [4 groups][z][y][x][4]  L0,L1x,L1y,L1z in Blender axes; groups: door lamp, tubes, post lamp, sky. Units: engine light_energy = 1."""
import numpy as np, ctypes, json, os, time; from scipy import ndimage as nd
B=os.path.dirname(os.path.abspath(__file__))+'/..'; S=dict(np.load(B+'/work/station.npz')); OUT='/game/assets' if os.environ.get('GAME') else '/godot/assets'
if os.environ.get('GAME'): X=np.load(B+'/work/game/rooms.npz'); S.update({k:X[k] for k in X.files if k!='parts'}); S['parts']=np.concatenate([S['parts'],np.stack([X['parts'][:,0],np.full(len(X['parts']),'static'),X['parts'][:,3]],1)])      # the game's own additions
M=json.load(open(B+'/shared/materials.json')); tri=[];alb=[]
for n,c,m in S['parts']:
    if c in('foliage','dynamic') and not n.startswith('trunk'): continue
    V,T=S[n+'/V'],S[n+'/T']; tri.append(V[T].reshape(-1,9)); a=np.mean(M[m]['mean']) if m in M else .25; alb.append(np.full(len(T),a*(.85 if m in M and M[m]['kind'] in('floor',) else 1.),np.float32))
tri=np.ascontiguousarray(np.concatenate(tri).astype(np.float32)); alb=np.concatenate(alb); c=lambda d:float(np.cos(np.radians(d)))
L=np.array([[0,.55,1.63,3.60,.55,1.63,3.60,c(80),c(62),1.],[1,.55,-4.15,2.85,.55,-2.95,2.85,c(89),c(60),1.],[1,.55,-11.1,2.89,.55,-9.9,2.89,c(89),c(60),1.],[2,-9.42,7.02,6.22,-9.42,7.02,6.22,c(86),c(70),1.]],np.float32)
lib=ctypes.CDLL(B+'/work/libgi.so'); f=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float)); meta={}; os.makedirs(B+OUT,exist_ok=True)
for name,lo,hi,h in (('ext',(-4.6,-15.,.06),(5.4,2.07,4.9),.27),('int',(-1.43,2.47,.06),(6.5,14.1,4.42),.27)):
    t0=time.time(); n=np.ceil((np.array(hi)-lo)/h).astype(int)+1; ax=[np.linspace(lo[k],hi[k],n[k]) for k in range(3)]; P=np.ascontiguousarray(np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3).astype(np.float32)); o=np.zeros((len(P),16),np.float32); bk=np.zeros(len(P),np.float32); ds=np.zeros(len(P),np.float32)
    lib.bake(len(tri),f(tri),f(alb),len(L),f(L),len(P),f(P),160,4,f(o),f(bk),f(ds)); G=o.reshape(*n,4,4); bad=(bk>.22).reshape(*n)
    if bad.any(): i=nd.distance_transform_edt(bad,return_distances=False,return_indices=True); G=G[tuple(i)]
    G=nd.gaussian_filter(G,(.7,.7,.7,0,0)); meta[name]=dict(lo=list(lo),hi=list(hi),n=n.tolist()); G.transpose(3,2,1,0,4).astype(np.float16).tofile(B+OUT+f'/gi_{name}.bin'); print(name,n,'probes',len(P),'invalid',int(bad.sum()),'mean L0 per group',G[...,0].reshape(-1,4).mean(0).round(5),f'{time.time()-t0:.0f}s',flush=True)
json.dump(meta,open(B+OUT+'/gi.json','w'))
