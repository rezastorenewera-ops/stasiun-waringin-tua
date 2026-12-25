"""jacket, pack and shoulder straps close up from the shot camera and two free angles. args: out t..."""
import sys; sys.path[:0]=['/home/user/stasiun/blender','/home/user/stasiun/tools']
import numpy as np, glview as g; from rig import *
A=np.load(WORK+'/anim.npz'); C=np.load(WORK+'/camera.npz'); H=np.load(WORK+'/char.npz'); R=Rig(); A={k:H[k] for k in ('T','D','Q')}; pk=list(H['names']).index('pack'); bJ=np.load(WORK+'/bind_jacket.npz'); SJ=np.load(WORK+'/sim_jacket.npy',mmap_mode='r'); K=np.load(WORK+'/gear_pack.npz'); ims=[]; bH=H['strap/V']
for t in map(float,sys.argv[2:]):
    i=int(np.argmin(abs(A['T']-t))); D=A['D'][i].astype(float); Q=A['Q'][i].astype(float); off=H['strap/OFF']; it=i
    bh=H['bindH'][pk]; P=lambda V:(V-bh)@D[pk].T+Q[pk]
    ms=[(np.array(SJ[i],float),bJ['F'],(.42,.36,.24)),(P(bH.astype(float))+off[it],H['strap/T'],(.85,.45,.15))]+[(P(H['pack_'+n+'/V'].astype(float)),H['pack_'+n+'/T'],c) for n,c in (('main',(.25,.42,.25)),('lid',(.5,.5,.3)),('pocket',(.3,.3,.5)),('sideR',(.3,.42,.5)),('web',(.2,.2,.2)))]
    tg=P(np.array([[0,-.1,1.40]]))[0]
    for e,f in ((C['pos'][i],None),(tg+np.array([.5,-.6,.45]),32),(tg+np.array([0,-.35,.8]),32)): e=np.array(e,float); ims.append(g.render(ms,e,tg,f or np.degrees(2*np.arctan(.28/np.linalg.norm(e-tg))),(620,620)))
g.sheet(ims,3,sys.argv[1])
