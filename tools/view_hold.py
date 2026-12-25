"""body + flashlight from the actual shot camera. args: out anim.npz[,anim.npz] t..."""
import sys; sys.path[:0]=['/home/user/stasiun/blender','/home/user/stasiun/tools']
import numpy as np, glview as g; from rig import *
R=Rig(); C=np.load(WORK+'/camera.npz'); fl=np.load(WORK+'/gear_flashlight.npz'); ims=[]
for f in sys.argv[2].split(','):
    a=np.load(f); T=a['T']
    for t in map(float,sys.argv[3:]):
        i=np.argmin(abs(T-t)); V=R.skin(a['D'][i].astype(float),a['Q'][i].astype(float)); ax=a['axis'][i]; x=np.cross(ax,[0,0,1.]); x/=np.linalg.norm(x); M=np.stack([x,np.cross(ax,x),ax],1); B=fl['body_V']@M.T+a['tail'][i]
        h=a['Q'][i][R.ix['wrist.R']]; c=C['pos'][i]; ims.append(g.render([(V,np.concatenate([R.F[:,[0,1,2]],R.F[:,[0,2,3]]]),(.42,.36,.30)),(B,fl['body_F'],(.85,.6,.08))],c,h*.6+(a['Q'][i][R.ix['head']])*.4,14,(560,560)))
g.sheet(ims,len(sys.argv)-3,sys.argv[1])
