"""close look at the right hand and the flashlight from the shot camera's direction, the side and the front. args: out t..."""
import sys; sys.path[:0]=['/home/user/stasiun/blender','/home/user/stasiun/tools']
import numpy as np, glview as g, view_char as v
C=v.C; cam=np.load('/home/user/stasiun/work/camera.npz'); nm=list(C['names']); k=nm.index('flashlight'); ims=[]
for t in map(float,sys.argv[2:]):
    i=np.argmin(abs(C['T']-t)); m=v.meshes(i); p=C['Q'][i][k]; c=cam['pos'][i]; d=(c-p)/np.linalg.norm(c-p); s=np.cross([0,0,1],d); s/=np.linalg.norm(s)
    for e in (d,s*.9+d*.3,-s*.9+d*.2,-d+s*.3): e=e/np.linalg.norm(e); ims.append(g.render(m,p+e*.75,p,30,(520,520)))
    print(t,'torch',p.round(3),'axis',C['axis'][i].round(2),'press',round(float(C['press'][i]),2))
g.sheet(ims,4,sys.argv[1])
