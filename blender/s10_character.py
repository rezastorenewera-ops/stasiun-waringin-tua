"""Stage 10: gather the finished character - skeleton, skinned parts, gear bones with secondary motion, simulated cloth - into work/char.npz (Blender axes, metres).
Cloth is stored as  linear-blend-skinned position + simulated offset, so the same data drives Blender and Godot."""
import sys,os; sys.path[:0]=[os.path.dirname(os.path.abspath(__file__))]
import numpy as np, json; from rig import *; from scipy.spatial import cKDTree; from scipy.ndimage import gaussian_filter1d; import scipy.sparse as sp
R=Rig(); A=np.load(WORK+'/anim.npz'); T=A['T']; D=A['D'].astype(float); Q=A['Q'].astype(float); nT=len(T); names=list(R.names); H=R.H.copy(); P=R.P.copy(); out={}
def bind(V,W0=None,k=6):
    d,i=cKDTree(R.V).query(V,k=k); w=1/(d+1e-3)**2; w/=w.sum(1,keepdims=True); return np.einsum('nk,nkb->nb',w,R.W[i])
def top8(W):
    i=np.argsort(-W,axis=1)[:,:8]; w=np.take_along_axis(W,i,1); w=np.where(w<.004,0,w); w/=w.sum(1,keepdims=True); w=np.round(w*65535)/65535; w[:,0]+=1-w.sum(1); return i.astype(np.int32),w
def vnorm(V,F):
    n=np.zeros_like(V); t=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]) if F.shape[1]==4 else F; c=np.cross(V[t[:,1]]-V[t[:,0]],V[t[:,2]]-V[t[:,0]]); [np.add.at(n,t[:,k],c) for k in range(3)]; return norm(n+1e-15)
# ------------------------------------------------ gear bones: pack on a damped spring behind the spine, flashlight in the fist, its switch
s=R.ix['spine01']; Hp=np.array([0,-.10,1.25]); pt=Q[:,s]+np.einsum('tij,j->ti',D[:,s],Hp-H[s]); dt=1/60
def spring(x,f,z):       # displacement of a mass hung on x (critically realistic lag), sub-stepped
    y=x[0].copy(); v=(x[1]-x[0])/dt; w=2*np.pi*f; o=[y.copy()]
    for i in range(1,len(x)):
        for k in range(8): tgt=x[i-1]+(x[i]-x[i-1])*(k+1)/8; vt=(x[i]-x[i-1])/dt; a=w*w*(tgt-y)-2*z*w*(v-vt*.35)-w*0; v=v+a*dt/8; y=y+v*dt/8
        o.append(y.copy())
    return np.array(o)
def bounce(pt): l=spring(pt,4.2,.42)-pt; return l-gaussian_filter1d(l,45,axis=0,mode='nearest')
lag=bounce(pt); a_,b_=[int(np.argmin(abs(T-t))) for t in (-1.,12.)]; l12=bounce(pt[a_:b_+1]); sm5=lambda u:(lambda u:u*u*u*(10-15*u+6*u*u))(np.clip(u,0,1)); w_=sm5(T[a_:b_+1]+1)[:,None]; tl_=l12[-1]-lag[b_]; lag[a_:b_+1]=lag[a_:b_+1]*(1-w_)+l12*w_; lag[b_+1:]+=tl_*(1-sm5((T[b_+1:]-12)/1.5))[:,None]      # seconds 0-12 keep the bounce they were finished with
lz=np.clip(lag[:,2],-.014,.014); lx=np.clip(lag[:,0],-.010,.010); print('pack bounce mm: vertical %.1f lateral %.1f'%(np.ptp(lz)*1e3,np.ptp(lx)*1e3))
Dpk=np.array([D[i,s]@Rx(-lz[i]*120)@Ry(lx[i]*170) for i in range(nT)]); Qpk=pt+np.stack([lx*.7,0*lz,lz],1)
hR=R.ix['wrist.R']; ax,tl,press=A['axis'],A['tail'],A['press']; g=json.load(open(WORK+'/grip.json')); Fr=[]
hx=np.array([1.,0,0]) if abs(np.dot(np.array(g['axis']),[1,0,0]))<.8 else np.array([0,1.,0]); a0=norm(np.array(g['axis'])); M0=frame(a0,hx)[:,[1,2,0]]          # columns: x,y,beam axis (gear local +Z)
Dfl=np.einsum('tij,jk->tik',D[:,hR],M0); e=np.degrees(np.arccos(np.clip((Dfl[:,:,2]*ax).sum(1),-1,1))).max(); print('flashlight bone vs beam axis: max %.4f deg'%e)
gb=[('pack','spine01',Hp,Dpk,Qpk),('flashlight','wrist.R',R.h('wrist.R'),Dfl,tl),('switch','flashlight',R.h('wrist.R'),Dfl,tl+ax*(press[:,None]*.0016))]      # flashlight bones: bind space = gear-local space
for n,p,h,d,q in gb: names.append(n); P=np.r_[P,names.index(p)]; H=np.r_[H,[h]]; D=np.concatenate([D,d[:,None]],1); Q=np.concatenate([Q,q[:,None]],1)
nb=len(names); bindH=H.copy(); bindH[names.index('flashlight')]=0; bindH[names.index('switch')]=0      # vertex -> D(v-bindH)+Q
def skin(i,V,bi,bw): 
    o=np.zeros_like(V)
    for k in range(bi.shape[1]): b=bi[:,k]; o+=bw[:,k,None]*(np.einsum('nij,nj->ni',D[i][b],V-bindH[b])+Q[i][b])
    return o
def part(name,V,F,W=None,bone=None,UV=None,N=None,mat='',idx=None):
    if bone is not None: bi=np.zeros((len(V),8),np.int32); bi[:,0]=names.index(bone); bw=np.zeros((len(V),8)); bw[:,0]=1
    else: bi,bw=top8(W)
    F=np.asarray(F); T3=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]) if F.shape[1]==4 else F; T3=T3[(T3[:,0]!=T3[:,1])&(T3[:,1]!=T3[:,2])&(T3[:,0]!=T3[:,2])]
    out.update({name+'/V':V.astype(np.float32),name+'/T':T3.astype(np.int32),name+'/N':(vnorm(V,F) if N is None else N).astype(np.float32),name+'/BI':bi,name+'/BW':bw.astype(np.float32),name+'/UV':(np.zeros((len(V),2)) if UV is None else UV).astype(np.float32)}); parts.append([name,mat]); return bi,bw
parts=[]
# ------------------------------------------------ head, gloves
grp=lambda pre:R.W[:,[i for i,n in enumerate(R.names) if n[:6] in pre]].sum(1)
VN=vnorm(R.V,R.F); hz=R.V[:,2]; hd=(R.W[:,[R.ix[n] for n in R.names if n.startswith(('head','neck'))]].sum(1)>.35)&(hz>1.42); F=R.F[hd[R.F].all(1)]; u=np.unique(F); m=np.zeros(len(R.V),int); m[u]=np.arange(len(u)); part('head',R.V[u],m[F],R.W[u],mat='skin')
hand=grp(('finger','metaca','wrist.')); wrp=lambda s_:(np.linalg.norm(R.V-R.h('wrist.'+s_),axis=1)<.085)&(np.sign(R.V[:,0])==(1 if s_=='R' else -1)); hm=(hand>.02)|wrp('R')|wrp('L'); F=R.F[hm[R.F].all(1)]; u=np.unique(F); m[u]=np.arange(len(u))
Vg=R.V+VN*.0013; lt=np.abs(R.V[:,0]); part('glove',Vg[u],m[F],R.W[u],mat='glove')
# ------------------------------------------------ boots
b=np.load(WORK+'/g_boots.npz')
for n,mt in (('boot','boot'),('sole','sole')):
    V=np.concatenate([b[n+'V'],b[n+'V']*[-1,1,1]]); F=np.concatenate([b[n+'F'],b[n+'F'][:,::-1]+len(b[n+'V'])]); part(n,V,F,bind(V),mat=mt)
# ------------------------------------------------ pack + flashlight
def soften(V,F,N,it):      # volume-keeping smoothing of over-sharp creases in stiff canvas
    import scipy.sparse as sp; e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); A=sp.coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(len(V),)*2).tocsr(); A.data[:]=1; d=np.asarray(A.sum(1)); V=V.copy()
    for k in range(it): V+=.55*(A@V/d-V); V-=.57*(A@V/d-V)
    fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); n=np.zeros_like(V); [np.add.at(n,F[:,j],fn) for j in range(3)]; n/=np.linalg.norm(n,axis=1,keepdims=True); return V,n[F]
def corners(V,F,N,U):      # per-corner normals/UVs -> split vertices
    f=F.reshape(-1); key=np.c_[f,np.round(N.reshape(-1,3)*200),np.round(U.reshape(-1,2)*8192)].astype(np.int64); _,i,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); return V[f[i]],inv.reshape(-1,3),N.reshape(-1,3)[i],U.reshape(-1,2)[i]
k=np.load(WORK+'/gear_pack.npz')
def tuck(V,F,L,LF,gap=.006,it=4):      # keep the bag body under its lid: no canvas poking through canvas
    LN=vnorm(L,LF); c=np.array([0,-.17,1.28]); o=((L-c)*LN).sum(1)>.02; tr=cKDTree(L[o]); LV,Ln=L[o],LN[o]; V=V.copy(); hit=np.zeros(len(V),bool); e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); A=sp.coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(len(V),)*2).tocsr(); A.data[:]=1; dg=np.asarray(A.sum(1)).ravel()
    for q in range(it):
        d,i=tr.query(V,k=6); w=1/(d+.002); w/=w.sum(1,keepdims=True); p=np.einsum('nk,nkj->nj',w,LV[i]); n=norm(np.einsum('nk,nkj->nj',w,Ln[i])); r=V-p; h=(r*n).sum(1); lat=np.linalg.norm(r-h[:,None]*n,axis=1); push=np.where((lat<.007)&(h>-gap)&(h<.03),h+gap,0); hit|=push>0; push=np.maximum(push,.8*(A@push)/dg); V-=n*push[:,None]
    fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); n=np.zeros_like(V); [np.add.at(n,F[:,j],fn) for j in range(3)]; n/=np.linalg.norm(n,axis=1,keepdims=True); print('tucked %d of %d'%(hit.sum(),len(V))); return V,n[F]
lid_=soften(k['lid_V'].astype(float),k['lid_F'],k['lid_N'],16)
for n in ('main','pocket','lid','sideR','sideL','web','buckle'):
    Vk,Nk=soften(k[n+'_V'].astype(float),k[n+'_F'],k[n+'_N'],40) if n=='pocket' else tuck(k[n+'_V'].astype(float),k[n+'_F'],lid_[0],k['lid_F']) if n=='main' else lid_ if n=='lid' else (k[n+'_V'].astype(float),k[n+'_N']); v_,f_,n_,u_=corners(Vk,k[n+'_F'],Nk,k[n+'_UV']); part('pack_'+n,v_,f_,bone='pack',UV=u_,N=n_,mat={'web':'webbing','buckle':'plastic','lid':'canvas_lid'}.get(n,'canvas'))
k=np.load(WORK+'/gear_flashlight.npz')
for n in ('body','button','reflector','led','lens'): v_,f_,n_,u_=corners(k[n+'_V'].astype(float),k[n+'_F'],k[n+'_N'],k[n+'_UV']); part('torch_'+n,v_,f_,bone='switch' if n=='button' else 'flashlight',UV=u_,N=n_,mat='torch_'+n)
# ------------------------------------------------ cloth: split at pattern seams, keep simulated offsets per simulation vertex
def octa(n):
    n=n/np.abs(n).sum(-1,keepdims=True); o=np.where(n[...,2:]<0,(1-np.abs(n[...,1::-1]))*np.where(n[...,:2]>=0,1,-1),n[...,:2]); return o
def clothpart(G,S,base,F,W,UV,rest,extraN=None):
    key=np.c_[F.reshape(-1),np.round(UV.reshape(-1,2)*65536)].astype(np.int64); uq,inv=np.unique(key,axis=0,return_inverse=True); vi=uq[:,0]; F2=inv.reshape(-1,4); bi,bw=top8(W); off=np.zeros((nT,len(base),3),np.float32); nn=np.zeros((nT,len(base),2),np.float32)
    for i in range(nT): s_=np.array(S[i],float); N=vnorm(s_,F); s_=s_+N*(extraN[:,None] if extraN is not None else 0); off[i]=s_-skin(i,base,bi,bw); nn[i]=octa(vnorm(s_,F))
    T3=np.concatenate([F2[:,[0,1,2]],F2[:,[0,2,3]]]); t0=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]); T3=T3[(t0[:,0]!=t0[:,1])&(t0[:,1]!=t0[:,2])&(t0[:,0]!=t0[:,2])]
    out.update({G+'/V':base[vi].astype(np.float32),G+'/T':T3.astype(np.int32),G+'/N':vnorm(base,F)[vi].astype(np.float32),G+'/BI':bi[vi],G+'/BW':bw[vi].astype(np.float32),G+'/UV':(uq[:,1:]/65536).astype(np.float32),G+'/SIM':vi.astype(np.int32),G+'/REST':rest[vi].astype(np.float32),G+'/OFF':off.astype(np.float16),G+'/OCT':nn.astype(np.float16)}); parts.append([G,G]); print(G,'verts',len(vi),'offset max %.3f m'%np.abs(off).max())
for G in ('jacket','pants'):
    b=np.load(WORK+f'/bind_{G}.npz'); uv=np.load(WORK+f'/uv_{G}.npz')['UV']; V=b['V']; ex=None
    if G=='pants':      # cargo pockets stand proud of the leg
        z=V[:,2]; sd=np.maximum(np.abs(V[:,1])-.075,np.abs(z-.640)-.0925); ex=.0045*np.clip(-sd/.014,0,1)*(np.abs(V[:,0])>.165)
    clothpart(G,np.load(WORK+f'/sim_{G}.npy',mmap_mode='r'),b['base'],b['F'],b['W'],uv,V,ex)
# ------------------------------------------------ shoulder straps: padded ribbons riding on the simulated coat, sewn into the pack below its top edge, crossing the shoulder clear of the hood
from scipy.interpolate import CubicSpline
bj=np.load(WORK+'/bind_jacket.npz'); Jb,Jf=bj['base'],bj['F']; S=np.load(WORK+'/sim_jacket.npy',mmap_mode='r'); ST=bj['STRAP']; ST=np.vstack([[.076,-.113,1.385],ST[0]+[.002,.004,0],ST[1:]+np.array([.018,.020,.013,.006,0,0,0,0,0])[:,None]*[1,0,-.35]]); nu=80; Vs=[];Fs=[];Us=[];anim=[]
tj=np.concatenate([Jf[:,[0,1,2]],Jf[:,[0,2,3]]]); JN=vnorm(Jb,Jf)
prof=np.array([[-.5,0.],[-.485,.55],[-.44,.86],[-.36,1.],[-.18,.94],[0,.96],[.18,.94],[.36,1.],[.44,.86],[.485,.55],[.5,0.],[.3,-.12],[0,-.12],[-.3,-.12]]); m_=len(prof); pk=names.index('pack')
for sg in (1,-1):
    c=CubicSpline(np.arange(len(ST)),ST*[sg,1,1])(np.linspace(0,len(ST)-1,400)); l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))]; C=np.stack([np.interp(np.linspace(0,l[-1],nu),l,c[:,i]) for i in range(3)],1); s_=np.linspace(0,1,nu)
    kd=cKDTree(Jb); dd,ii=kd.query(C,k=10); w=1/(dd+.004)**2; w/=w.sum(1,keepdims=True); width=np.interp(s_,[0,.04,.10,.62,.72,1],[.034,.046,.056,.052,.026,.025]); th=np.interp(s_,[0,.08,.60,.70,1],[.004,.0085,.0085,.003,.0028]); a0=np.array([.076*sg,-.113,1.385]); a1=np.array([.135*sg,-.150,1.030])         # anchor points on the pack
    e0=np.clip(1-s_/.075,0,1)**1.5; e1=np.clip((s_-.90)/.10,0,1)**1.5; pos=np.zeros((nT,nu,3)); nor=np.zeros((nT,nu,3))
    for i in range(nT):
        J=S[i][ii]; n=np.einsum('nk,nkj->nj',w,vnorm_i[i][ii]) if False else None; cen=np.einsum('nk,nkj->nj',w,J)
        pos[i]=cen; q=J-cen[:,None]; 
    # surface normal of the coat under the strap (from its skinned rest normal, corrected by local plane fit)
    for i in range(nT):
        J=np.array(S[i],float); t=tj; n=nrm=None
        J_=J[ii]; q=J_-J_.mean(1,keepdims=True); cv=np.einsum('nki,nkj->nij',q,q); ev,vec=np.linalg.eigh(cv); n=vec[:,:,0]; r=np.einsum('ij,nj->ni',D[i,s],norm(np.einsum('nk,nkj->nj',w,JN[ii]))); n*=np.sign((n*r).sum(1,keepdims=True)); nor[i]=.65*n+.35*r
    nor=norm(gaussian_filter1d(gaussian_filter1d(nor,3.,axis=1,mode='nearest'),1.2,axis=0)); pos=pos+nor*.0035
    A0=np.einsum('tij,j->ti',D[:,pk],a0-bindH[pk])+Q[:,pk]; A1=np.einsum('tij,j->ti',D[:,pk],a1-bindH[pk])+Q[:,pk]; pos=pos*(1-e0-e1)[None,:,None]+A0[:,None]*e0[None,:,None]+A1[:,None]*e1[None,:,None]
    pos=np.concatenate([pos[:,:1],gaussian_filter1d(pos,1.6,axis=1,mode='nearest')[:,1:-1],pos[:,-1:]],1); pos=gaussian_filter1d(pos,.8,axis=0); tg=norm(np.gradient(pos,axis=1)); sd=norm(np.cross(tg,nor)); nn=np.cross(sd,tg)
    X=pos[:,:,None]+sd[:,:,None]*(prof[None,None,:,0,None]*width[None,:,None,None])+nn[:,:,None]*(prof[None,None,:,1,None]*th[None,:,None,None]); anim.append(X.reshape(nT,-1,3)); o=len(Vs)*nu*m_
    f=[[o+i*m_+j,o+i*m_+(j+1)%m_,o+(i+1)*m_+(j+1)%m_,o+(i+1)*m_+j] for i in range(nu-1) for j in range(m_)]; f=np.array(f); Vs.append(C); Fs.append(f if sg==1 else f)
    uu=np.stack(np.meshgrid(s_*l[-1],np.arange(m_)/(m_-1),indexing='ij'),-1)[...,::-1].reshape(-1,2); Us.append(uu)
X=np.concatenate(anim,1); F=np.concatenate(Fs); n0=vnorm(X[0],F); hk=F[len(F)//4]; 
def sgn(X,F):      # outward winding test per strap
    c=X[F].mean(1); cc=X.reshape(-1,m_,3).mean(1).repeat(1,0); r=c-cc[F[:,0]//m_]; nf=np.cross(X[F[:,1]]-X[F[:,0]],X[F[:,2]]-X[F[:,0]]); return (nf*r).sum(1)
o=sgn(X[0],F); F=np.where((np.array([o[:len(o)//2].sum(),o[len(o)//2:].sum()]).repeat(len(o)//2)<0)[:,None],F[:,::-1],F); base=np.einsum('ij,nj->ni',D[0,pk].T,(X[0]-Q[0,pk]))+bindH[pk]; Wp=np.zeros((len(base),nb)); Wp[:,pk]=1; U=np.concatenate(Us)
off=np.zeros((nT,len(base),3),np.float32); nn=np.zeros((nT,len(base),2),np.float32)
for i in range(nT): off[i]=X[i]-(np.einsum('ij,nj->ni',D[i,pk],base-bindH[pk])+Q[i,pk]); nn[i]=octa(vnorm(X[i],F))
bi,bw=top8(Wp); T3=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]); out.update({'strap/V':base.astype(np.float32),'strap/T':T3.astype(np.int32),'strap/N':vnorm(base,F).astype(np.float32),'strap/BI':bi,'strap/BW':bw.astype(np.float32),'strap/UV':U.astype(np.float32),'strap/SIM':np.arange(len(base),dtype=np.int32),'strap/REST':base.astype(np.float32),'strap/OFF':off.astype(np.float16),'strap/OCT':nn.astype(np.float16)}); parts.append(['strap','webbing_pad']); print('straps offset max %.3f'%np.abs(off).max())
np.savez(WORK+'/char.npz',T=T,D=D.astype(np.float32),Q=Q.astype(np.float32),H=H.astype(np.float32),bindH=bindH.astype(np.float32),P=P,names=names,parts=np.array(parts),press=press,pel=A['pel'],axis=ax,tail=tl,footL=A['footL'],footR=A['footR'],conL=A['conL'],conR=A['conR'],**out)
print('parts',len(parts),'bones',nb,'verts',sum(len(out[p[0]+'/V']) for p in parts),'tris',sum(len(out[p[0]+'/T']) for p in parts))
