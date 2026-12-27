"""What is solid against what is seen, for every world.   python3 tools/padat.py [stasiun|kereta|kali]
Lays a 4 cm grid over the floor, notes how high the drawn things reach there and what the collision shapes block, and lists the patches where the two disagree within reach of the player."""
import json,sys,numpy as np
from scipy import ndimage as nd
B='/home/user/stasiun/work/'; H=.04; R=.27
W=dict(stasiun=(B+'lite/station.npz',B+'game/chapter.json',(-9.5,-15.2,8.5,20.),[(.6,-13.),(3,8)]),kereta=(B+'dunia/kereta.npz',B+'dunia/kereta.json',(-1.9,-1.,1.9,62.),[(0,2.6)]),kali=(B+'dunia/kali.npz',B+'dunia/kali.json',(-6.,-8.,9.5,58.),[(2.35,-1.6),(0,20.)]))
def ground(C,X,Y):
    z=np.zeros_like(X); done=np.zeros(X.shape,bool)
    for g in C['height']:
        m=(X>=g[0])&(X<=g[2])&(Y>=g[1])&(Y<=g[3])&~done; z[m]=(g[4]+(g[5]-g[4])*np.clip((X-g[0])/max(g[2]-g[0],.01),0,1))[m]; done|=m
    return z
def run(w):
    f,j,(x0,y0,x1,y1),starts=W[w]; Z=np.load(f,allow_pickle=True); C=json.load(open(j)); nx,ny=int((x1-x0)/H),int((y1-y0)/H); X,Y=np.meshgrid(x0+(np.arange(nx)+.5)*H,y0+(np.arange(ny)+.5)*H); G=ground(C,X,Y)
    top=np.full(X.shape,-9.); who=np.full(X.shape,-1); P=Z['parts']
    for i,p in enumerate(P):
        q=str(p[0]); zone=str(p[2])
        if zone.startswith('prop') and zone!='prop': continue      # doors and things that move are checked by playing
        V=Z[q+'/V']; T=Z[q+'/T']
        if len(T)==0: continue
        A=V[T]; lo=A.min(1); hi=A.max(1); k=(hi[:,0]>x0)&(lo[:,0]<x1)&(hi[:,1]>y0)&(lo[:,1]<y1)&(lo[:,2]<2.2)
        for t in A[k]:
            e=max(np.linalg.norm(t[1]-t[0]),np.linalg.norm(t[2]-t[0]),np.linalg.norm(t[2]-t[1])); n=min(int(e/(H*.7))+1,400); u=np.arange(n+1)/n; a,b=np.meshgrid(u,u); m=a+b<=1.0001; a=a[m]; b=b[m]; q3=t[0]+a[:,None]*(t[1]-t[0])+b[:,None]*(t[2]-t[0])
            ix=((q3[:,0]-x0)/H).astype(int); iy=((q3[:,1]-y0)/H).astype(int); m=(q3[:,0]>=x0)&(q3[:,1]>=y0)&(ix<nx)&(iy<ny); ix=ix[m]; iy=iy[m]; z=q3[m][:,2]-G[iy,ix]; m=(z>.02)&(z<1.6); ix=ix[m]; iy=iy[m]; z=z[m]
            o=np.argsort(z); ix=ix[o]; iy=iy[o]; z=z[o]; m=z>top[iy,ix]; top[iy[m],ix[m]]=z[m]; who[iy[m],ix[m]]=i
    solid=np.zeros(X.shape,bool); sname=np.full(X.shape,'',object)
    for n,b in enumerate(C['box']+C.get('edge',[])):
        m=(X>=b[0])&(X<=b[3])&(Y>=b[1])&(Y<=b[4])&(b[2]<G+1.7)&(b[5]>G+.02); solid|=m; sname[m]='kotak %d'%n
    for h in C['hull']:
        p=np.array(h['p']); c=p.mean(0); m=np.ones(X.shape,bool); o=np.argsort(np.arctan2(p[:,1]-c[1],p[:,0]-c[0])); p=p[o]
        for a,b in zip(p,np.roll(p,-1,0)): m&=((b[0]-a[0])*(Y-a[1])-(b[1]-a[1])*(X-a[0]))>=0
        m&=G+.02<h['z']; solid|=m; sname[m]=h['name']
    d=nd.distance_transform_edt(~solid)*H; free=d>R; lab,_=nd.label(free); reach=np.zeros(X.shape,bool)
    for s in starts:
        l=lab[int((s[1]-y0)/H),int((s[0]-x0)/H)]
        if l: reach|=lab==l
    near=nd.distance_transform_edt(~reach)*H<R+.10; names=[str(p[1]) for p in P]
    def show(mask,what,least):
        l,n=nd.label(mask,np.ones((3,3)))
        for i,s in enumerate(nd.find_objects(l)):
            m=l[s]==i+1
            if m.sum()*H*H<least: continue
            t=top[s][m]; w_=who[s][m]; w_=w_[w_>=0]; nm=[names[k] for k,_ in sorted(zip(*np.unique(w_,return_counts=True)),key=lambda q:-q[1])[:3]] if len(w_) else []; sn=[q for q in set(sname[s][m]) if q][:3]
            print('  %s x %.2f..%.2f y %.2f..%.2f  %.2f m2  tinggi gambar maks %.2f median %.2f  padat %s  gambar %s'%(what,X[0,s[1].start],X[0,s[1].stop-1],Y[s[0].start,0],Y[s[0].stop-1,0],m.sum()*H*H,t.max(),np.median(t),sn,nm))
    print(w,'terjangkau %.0f m2'%(reach.sum()*H*H)); near2=nd.binary_dilation(top>.30,iterations=2)
    show(solid&near&~near2,'PADAT TAPI RATA',.02); show(~solid&reach&(top>.30),'TEMBUS (di jalur)',.004); show(~solid&~reach&near&(top>.30)&(d>.10),'terlihat, dipagari',9)
for w in sys.argv[1:] or W: run(w)
