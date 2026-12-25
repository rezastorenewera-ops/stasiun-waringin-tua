"""dressed character contact sheet. args: out cols view t..."""
import sys; sys.path[:0]=['/home/user/stasiun/blender','/home/user/stasiun/tools']
import numpy as np, glview as g; from rig import *; from scipy.spatial import cKDTree
R=Rig(); a=np.load(WORK+'/anim.npz'); T=a['T']; J=np.load(WORK+'/sim_jacket.npy',mmap_mode='r'); P=np.load(WORK+'/sim_pants.npy',mmap_mode='r'); jf=np.load(WORK+'/bind_jacket.npz')['F']; pf=np.load(WORK+'/bind_pants.npz')['F']; b=np.load(WORK+'/g_boots.npz'); k=np.load(WORK+'/gear_pack.npz')
def bindW(V): d,i=cKDTree(R.V).query(V,k=6); w=1/(d+1e-3)**2; w/=w.sum(1,keepdims=True); return np.einsum('nk,nkb->nb',w,R.W[i])
boots=[]
for s in (1,-1):
    for n in ('boot','sole'):
        V=b[n+'V']*[s,1,1]; F=b[n+'F'] if s==1 else b[n+'F'][:,::-1]; boots.append((V,F,bindW(V),(.22,.13,.08) if n=='boot' else (.07,.07,.07)))
hand=R.W[:,[i for i,n in enumerate(R.names) if n[:6] in('finger','metaca','wrist.')]].sum(1); HF=R.F[(hand[R.F]>.3).any(1)]; HEAD=R.F[(R.V[:,2][R.F]>1.5).all(1)]
def dressed(i,pack=True):
    D,Q=a['D'][i].astype(float),a['Q'][i].astype(float); B=R.skin(D,Q); tl,ax=a['tail'][i],a['axis'][i]; M=[(B,HF,(.12,.10,.09)),(B,HEAD,(.5,.36,.28)),(np.array(J[i]),jf,(.20,.24,.18)),(np.array(P[i]),pf,(.20,.17,.13))]+[(R.skin(D,Q,V,W),F,c) for V,F,W,c in boots]
    M+=[(*g.cyl(tl,tl+ax*.105,.0131),(.1,.1,.11)),(*g.cyl(tl+ax*.105,tl+ax*.15,.019),(.1,.1,.11)),(*g.cyl(tl-ax*.003,tl,.007),(.8,.3,.1))]
    if pack:
        s=R.ix['spine01']; X=lambda V:(V-R.H[s])@D[s].T+Q[s]; M+=[(X(k[n+'_V']),k[n+'_F'],c) for n,c in {'main':(.2,.17,.1),'pocket':(.2,.17,.1),'lid':(.18,.15,.1),'sideR':(.2,.17,.1),'sideL':(.2,.17,.1),'web':(.05,.05,.05),'buckle':(.03,.03,.03)}.items()]
    return M
if __name__=='__main__':
    ims=[]
    for t in map(float,sys.argv[4:]):
        i=np.argmin(abs(T-t)); M=dressed(i,'nopack' not in sys.argv[3]); p=a['pel'][i]; c=np.array([0,p[1],.95]); v=sys.argv[3]
        e={'back':c+[.9,-3.6,.6],'side':c+[3.6,.3,.3],'front':c+[-1.4,3.2,.5],'left':c+[-3.0,-1.8,.3]}[v.replace('nopack','')]; ims.append(g.render(M,e,c,30,(500,800)))
    g.sheet(ims,int(sys.argv[2]),sys.argv[1])
