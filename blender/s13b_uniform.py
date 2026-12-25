"""Stage 13b: tailoring for the station master, who ends up close to the lens. Closes the coat at the neck and sews on a stand-up collar with tabs, placket, brass buttons,
breast pockets, shoulder boards, cuffs and a belt that goes round the body only. work/figure_base.npz -> work/figure.npz"""
import numpy as np,os,collections; W=os.path.dirname(os.path.abspath(__file__))+'/../work/'; Z=np.load(W+'figure_base.npz'); parts=[[str(a),str(b)] for a,b in Z['parts']]; out={k:Z[k] for k in Z.files if k not in('parts','HEADPIVOT')}
nrm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12); S=lambda x,a,b:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1))
def normals(V,T):
    k=np.round(V*2e4).astype(int); _,inv=np.unique(k,axis=0,return_inverse=True); inv=inv.ravel(); c=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); n=np.zeros((inv.max()+1,3)); [np.add.at(n,inv[T[:,j]],c) for j in range(3)]; return nrm(n)[inv]
def add(n,V,F,mat,flat=False):
    F=np.asarray(F); T=np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]]) if F.shape[1]==4 else F; V=np.asarray(V,float)
    if flat: V=V[T].reshape(-1,3); T=np.arange(len(V)).reshape(-1,3); N=np.repeat(nrm(np.cross(V[1::3]-V[::3],V[2::3]-V[::3])),3,0)
    else: N=normals(V,T)
    out[n+'/V'],out[n+'/T'],out[n+'/N']=V.astype(np.float32),T.astype(np.int32),N.astype(np.float32); parts.append([n,mat])
def merge(L): o=0; V=[];F=[]; [(V.append(v),F.append(np.asarray(f)+sum(len(x) for x in V[:-1]))) for v,f in L]; return np.concatenate(V),np.concatenate(F)
V,T=Z['coat/V'].astype(float),Z['coat/T']; H=Z['head_skin/V'].astype(float)
# ---- neck frame: the neck leans forward
a=nrm(np.array([0,.36,.933])); f=nrm(np.array([0,.933,-.36])); x=np.array([1.,0,0]); c0=np.array([0,.030,1.497]); n=96; th=np.linspace(0,2*np.pi,n,endpoint=False)
def neck(s):      # smooth radius of the neck by angle at height s along its axis (0 = towards +x, 90 deg = front)
    d=H-c0; k=abs(d@a-s)<.009; q=d[k]; an=np.arctan2(q@f,q@x); r=np.hypot(q@f,q@x); r=np.where(r<.075,r,np.nan); k=~np.isnan(r); A=np.stack([np.ones(k.sum())]+[g(m*an[k]) for m in(1,2) for g in(np.cos,np.sin)],1); c=np.linalg.lstsq(A,r[k],rcond=None)[0]; return np.stack([np.ones(n)]+[g(m*th) for m in(1,2) for g in(np.cos,np.sin)],1)@c
pt=lambda s,r:c0+a*np.asarray(s)[...,None]+(np.cos(th)*r)[:,None]*x+(np.sin(th)*r)[:,None]*f
r0=np.maximum(neck(.012),.050); print('neck radius mm %.0f-%.0f'%(r0.min()*1e3,r0.max()*1e3)); fr=np.exp(-((th-np.pi/2)/.55)**2); base=pt(-.004-.010*fr,r0+.013+.005*fr)
# ---- close the neck opening of the coat onto the collar seam
k=np.round(V*1e5).astype(int); _,first,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); U=V[first].copy(); t=inv[T]; e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u,c=np.unique(e,axis=0,return_counts=True); b=np.unique(u[c==1]); b=b[U[b][:,2]>1.45]; L=U[b]; d=L-c0; an=np.arctan2(d@f,d@x)%(2*np.pi)
tg=np.stack([np.interp(an,np.r_[th,2*np.pi],np.r_[base[:,j],base[0,j]]) for j in range(3)],1); mv=tg-L; D=np.linalg.norm(U[:,None]-L[None],axis=2); w=1/(D+.004)**3; mv=(w[...,None]*mv).sum(1)/w.sum(1,keepdims=True); U=U+mv*(1-S(D.min(1),.0,.105))[:,None]; V=U[inv]; print('neckline moved up to %.0f mm'%(np.linalg.norm(mv,axis=1).max()*1e3))
out['coat/V']=V.astype(np.float32); out['coat/N']=normals(V,T).astype(np.float32)
hT=Z['head_skin/T']; q=H-c0; s_=q@a; rr=np.hypot(q@f,q@x); ok=(s_>.004)&~((s_<.030)&(rr>np.interp(np.arctan2(q@f,q@x)%(2*np.pi),np.r_[th,2*np.pi],np.r_[r0,r0[0]])+.010)&(q@f<.03)); hT=hT[ok[hT].all(1)]; u_,i_=np.unique(hT,return_inverse=True); out['head_skin/T']=i_.reshape(-1,3).astype(np.int32); out['head_skin/V'],out['head_skin/N']=Z['head_skin/V'][u_],Z['head_skin/N'][u_]; print('skin hidden by the collar: %d vertices'%(len(H)-len(u_)))      # nothing below the collar seam
# ---- surface queries
tri=V[T]; fn=nrm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]))
def cast(O,d,far=.6):      # first hit of rays O + t d with the coat
    d=nrm(np.asarray(d,float)); o=[]
    for p in np.atleast_2d(O):
        e1,e2=tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]; h=np.cross(d,e2); aa=(e1*h).sum(1); s=p-tri[:,0]; uu=(s*h).sum(1)/(aa+1e-15); q=np.cross(s,e1); vv=q@d/(aa+1e-15); tt=(e2*q).sum(1)/(aa+1e-15); ok=(uu>=-1e-6)&(vv>=-1e-6)&(uu+vv<=1+1e-6)&(tt>0)&(tt<far); o.append(tt[ok].min() if ok.any() else np.nan)
    return np.array(o)
def front(X,Zz): P=np.stack([X,0*X+.5,Zz],1); return .5-cast(P,[0,-1,0])
def patch(X,Zz,h,edge=1):      # cloth lying on the chest: grid (rows, cols) lifted by h with its rim turned down
    m,k_=X.shape; y=front(X.ravel(),Zz.ravel()).reshape(m,k_); y=np.where(np.isnan(y),np.nanmean(y),y); from_=np.stack([X,y,Zz],2); gx=np.gradient(from_,axis=1); gz=np.gradient(from_,axis=0); N=nrm(np.cross(gx,gz)); N=np.where(N[...,1:2]<0,-N,N); h_=np.full((m,k_),h); h_[0]=h_[-1]=-.001; h_[:,0]=h_[:,-1]=-.001; P=from_+N*h_[...,None]; F=np.array([[i*k_+j,i*k_+j+1,(i+1)*k_+j+1,(i+1)*k_+j] for i in range(m-1) for j in range(k_-1)]); q=P.reshape(-1,3); nn=np.cross(q[F[:,1]]-q[F[:,0]],q[F[:,2]]-q[F[:,0]]); F=F if nn[:,1].mean()>0 else F[:,::-1]; return q,F
rim=lambda v,e:np.r_[v[0],v[0]+e,v[1:-1],v[-1]-e,v[-1]]
def button(p,nv,r):
    nv=nrm(nv); s=nrm(np.cross(nv,[0,0,1.])); q=np.cross(s,nv); t_=np.linspace(0,2*np.pi,20,endpoint=False); R=[]; [R.append(p+nv*h+(np.cos(t_)[:,None]*s+np.sin(t_)[:,None]*q)*r*k_) for k_,h in((1,-.001),(1,.0022),(.86,.0034),(.80,.0027),(.62,.0036),(.05,.0052))]; Vv=np.concatenate(R); F=np.array([[i*20+j,i*20+(j+1)%20,(i+1)*20+(j+1)%20,(i+1)*20+j] for i in range(5) for j in range(20)]); nn=np.cross(Vv[F[:,1]]-Vv[F[:,0]],Vv[F[:,2]]-Vv[F[:,0]]); return Vv,(F if (nn@nv).mean()>0 else F[:,::-1])
def surfn(X,Zz,e=.006): y=lambda a_,b_:front(np.array([a_]),np.array([b_]))[0]; return nrm(np.array([-(y(X+e,Zz)-y(X-e,Zz))/(2*e),1,-(y(X,Zz+e)-y(X,Zz-e))/(2*e)]))
def onchest(X,Zz,h): return np.array([X,front(np.array([X]),np.array([Zz]))[0],Zz])+surfn(X,Zz)*h
# ---- placket and buttons
zz=rim(np.linspace(1.445,.848,70),0); zz=np.linspace(1.448,.846,72); xx=np.array([-.006,-.0045,.004,.014,.0225,.024]); X,Zg=np.meshgrid(xx,zz); add('placket',*patch(X,Zg,.0030),'fig_coat')
B=[button(onchest(.009,z,.0030),surfn(.009,z),.0105) for z in np.linspace(1.405,1.085,5)]+[button(onchest(.009,.945,.0030),surfn(.009,.945),.0105)]
# ---- breast pockets: bellows pocket, pleat, pointed flap
Pk=[]
for sg in(1,-1):
    xc=.092*sg; cols=np.array([-.051,-.049,-.03,-.012,-.010,.010,.012,.03,.049,.051]); rows=np.r_[1.296,1.294,np.linspace(1.28,1.18,9),1.172,1.170]; X,Zg=np.meshgrid(xc+cols,rows); v,F=patch(X,Zg,.0030); Pk.append((v,F)); X,Zg=np.meshgrid(xc+np.array([-.0115,-.010,0,.010,.0115]),rows); Pk.append(patch(X,Zg,.0052))
    c_=np.array([-.055,-.053,-.036,-.018,0,.018,.036,.053,.055]); d_=.040+.013*(1-abs(c_)/.055); q=np.array([0,.05,.35,.7,.95,1.]); X=np.repeat((xc+c_)[None],6,0); Zg=1.306-q[:,None]*d_[None]; Pk.append(patch(X,Zg,.0068)); B.append(button(onchest(xc,1.268,.0068),surfn(xc,1.268),.0085))
v,F=merge(Pk); add('pockets',v,F,'fig_coat')
# ---- collar with tabs
rt=np.maximum(neck(.040),.050); lo=.013+.005*fr; rings=[pt(-.012-.010*fr,r0+lo+.003),pt(-.002-.010*fr,r0+lo+.0045),pt(.014-.010*fr,(r0*.6+rt*.4)+lo+.004),pt(.032-.012*fr,rt+lo+.002),pt(.0345-.012*fr,rt+lo+.0005),pt(.032-.012*fr,rt+lo-.0015),pt(.010-.010*fr,r0+lo-.001),pt(-.010-.010*fr,r0+lo-.001)]
F=np.array([[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(len(rings)-1) for j in range(n)]); add('collar',np.concatenate(rings),F,'fig_coat')
tabs=[]
for s in(1,-1):
    j=[int(round((np.pi/2-s*q)/(2*np.pi)*n))%n for q in np.linspace(.10,.78,11)]; g=[]
    for u_,h in((.16,.0),(.17,.0016),(.5,.0020),(.83,.0016),(.84,.0)): P=np.array([rings[1][i]*(1-u_)+rings[3][i]*u_ for i in j]); mid=np.array([rings[2][i] for i in j]); P=P*(1-4*u_*(1-u_))+(4*u_*(1-u_))*(mid*.92+P*.08); o=nrm(P-(c0+((P-c0)@a)[:,None]*a)); h_=np.full(11,h); h_[0]=h_[-1]=0; g.append(P+o*(h_[:,None]+.0008))
    v=np.concatenate(g); F=np.array([[i*11+q,i*11+q+1,(i+1)*11+q+1,(i+1)*11+q] for i in range(4) for q in range(10)]); nn=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); cc=v[F].mean(1)-c0; F=F if (nn*cc).sum(1).mean()>0 else F[:,::-1]; tabs.append((v,F)); p=g[2][6]; B.append(button(p,nrm(p-(c0+((p-c0)@a)*a)),.0062))
v,F=merge(tabs); add('collar_tabs',v,F,'fig_red')
# ---- belt, buckle, cuffs: bands that hug a cross-section
def hug(cen,ax,X_,Y_,sel,half,lift,m=72):
    d=V[sel]-cen; s=d@ax; k=abs(s)<half+.016; an=np.arctan2(d[k]@Y_,d[k]@X_); r=np.hypot(d[k]@Y_,d[k]@X_); t_=np.linspace(-np.pi,np.pi,m,endpoint=False); R_=np.array([np.quantile(r[abs((an-q+np.pi)%(2*np.pi)-np.pi)<.10],.9) if (abs((an-q+np.pi)%(2*np.pi)-np.pi)<.10).any() else np.nan for q in t_]); ok=~np.isnan(R_); R_=np.interp(t_,t_[ok],R_[ok],period=2*np.pi); kf=np.fft.rfft(R_); kf[9:]=0; R_=np.fft.irfft(kf,m)
    P=lambda s_,l:cen+ax*s_+((R_+l)*np.cos(t_))[:,None]*X_+((R_+l)*np.sin(t_))[:,None]*Y_; g=[P(-half,-.004),P(-half,lift),P(-half+.002,lift+.0014),P(half-.002,lift+.0014),P(half,lift),P(half,-.004)]; F=np.array([[i*m+j,i*m+(j+1)%m,(i+1)*m+(j+1)%m,(i+1)*m+j] for i in range(5) for j in range(m)]); v=np.concatenate(g); nn=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); cc=v[F].mean(1)-cen; F=F if (nn*cc).sum(1).mean()>0 else F[:,::-1]; return v,F,P
z0=1.035; tor=(abs(V[:,0])<.195)&(abs(V[:,2]-z0)<.05); v,F,P=hug(np.array([0,V[tor][:,1].mean(),z0]),np.array([0,0,1.]),x,np.array([0,1.,0]),tor,.023,.0040); add('belt',v,F,'fig_black')
yb=max(P(0,.0055)[abs(P(0,0)[:,0])<.03][:,1].max(),0); q=[]
for bx in(((-.031,-.0265),(-.026,.026)),((.0265,.031),(-.026,.026)),((-.031,.031),(.0215,.026)),((-.031,.031),(-.026,-.0215)),((-.003,.028),(-.002,.002))):
    (x0,x1),(q0,q1)=bx; C=np.array([[X,Y,z0+Zz] for X in(x0,x1) for Y in(yb-.004,yb+.0035) for Zz in(q0,q1)]); q.append((C,np.array([[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]])))
v,F=merge(q); add('buckle',v,F,'fig_gold',True)
hd=Z['hands/V'].astype(float); cu=[]
for s in(1,-1):
    arm=(V[:,0]*s>.235)&(V[:,2]<1.12); A=V[arm]; h=hd[hd[:,0]*s>0]; end=A[np.argsort(np.linalg.norm(A-h.mean(0),axis=1))[:60]].mean(0); far=A[A[:,2]>1.06].mean(0); ax=nrm(end-far); Y_=nrm(np.cross(ax,[0,1.,0])); X_=np.cross(Y_,ax); sel=(V[:,0]*s>.20)&(V[:,2]<1.2)
    for off,hf in((-.046,.0035),(-.060,.0035)): ce=end+ax*off; k=abs((V[sel]-ce)@ax)<.012; ce=ce+((V[sel][k]-ce)-((V[sel][k]-ce)@ax)[:,None]*ax).mean(0); v,F,_=hug(ce,ax,X_,Y_,sel,hf,.0012,40); cu.append((v,F))
v,F=merge(cu); add('cuff_braid',v,F,'fig_gold')
# ---- shoulder boards, laid on from above
sb=[];br=[]
for s in(1,-1):
    u_=np.r_[0,.02,np.linspace(.1,.9,9),.98,1]; w_=np.array([-1,-.94,-.4,.4,.94,1]); X=np.zeros((len(u_),6)); Y=X.copy(); 
    for i,uu in enumerate(u_): X[i]=s*(.094+.088*uu); Y[i]=.048-.010*uu+w_*.0235*(1 if uu<.88 else np.sqrt(max(0,1-((uu-.88)/.13)**2))*.75+.25)
    def lay(X,Y,h): O=np.stack([X.ravel(),Y.ravel(),0*X.ravel()+1.75],1); zt=1.75-cast(O,[0,0,-1.]); zt=np.where(np.isnan(zt),np.nanmean(zt),zt).reshape(X.shape); zt=np.polyval(cf_[s],abs(X))+0*zt; hh=np.full(X.shape,h); hh[0]=hh[-1]=-.001; hh[:,0]=hh[:,-1]=-.001; v=np.stack([X,Y,zt+hh],2).reshape(-1,3); m,k_=X.shape; F=np.array([[i*k_+j,i*k_+j+1,(i+1)*k_+j+1,(i+1)*k_+j] for i in range(m-1) for j in range(k_-1)]); nn=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); return v,(F if nn[:,2].mean()>0 else F[:,::-1])
    g_=np.linspace(.090,.188,25); cr=np.array([(1.75-cast(np.stack([0*q+s*xx_,q,0*q+1.75],1),[0,0,-1.])).max() for xx_ in g_ for q in [np.linspace(.022,.066,7)]]); cf_={s:np.polyfit(g_,cr,3)}; print('board fit, mm off the cloth: %.1f'%(abs(np.polyval(cf_[s],g_)-cr).max()*1e3))
    sb.append(lay(X,Y,.0060))
    for uu in(.62,.74): X2,Y2=np.meshgrid(s*(.094+.088*(uu+np.array([-.028,-.022,.022,.028]))),.048-.010*uu+np.linspace(-.0215,.0215,7)); br.append(lay(X2,Y2,.0074))
    v,_=lay(np.array([[s*.105]*3]*3)+np.array([[-.001,0,.001]]*3)*s,np.array([[.044]*3,[.045]*3,[.046]*3]),.006); B.append(button(v.mean(0)+[0,0,.002],np.array([.25*s,0,1.]),.0075))
v,F=merge(sb); add('shoulder_boards',v,F,'fig_black'); v,F=merge(br); add('shoulder_bars',v,F,'fig_gold'); v,F=merge(B); add('buttons',v,F,'fig_gold')
# ---- nickel name plate over the right pocket
X,Zg=np.meshgrid(-.092+np.array([-.030,-.0295,0,.0295,.030]),np.array([1.331,1.3305,1.3155,1.315])); add('nameplate',*patch(X,Zg,.0042),'fig_white')
np.savez(W+'figure.npz',parts=np.array(parts),HEADPIVOT=Z['HEADPIVOT'],**out); bad=[n for n,_ in parts if not np.isfinite(out[n+'/V']).all()]; print('parts',len(parts),'bad',bad)
