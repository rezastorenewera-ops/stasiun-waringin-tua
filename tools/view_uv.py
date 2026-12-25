import numpy as np, cv2, sys; sys.path[:0]=['/home/user/stasiun/tools']; import glview as g
o=[]; W='/home/user/stasiun/work/'; ims=[]
rng=np.random.default_rng(1); c=rng.integers(80,255,(40,3))
for G in ('jacket','pants'):
    d=np.load(W+f'uv_{G}.npz'); b=np.load(W+f'bind_{G}.npz'); im=np.full((900,900,3),40,np.uint8); V,F=b['V'],b['F']
    for f,l in zip(d['UV'],d['lab']): cv2.fillPoly(im,[(f*[900,-900]+[0,900]).astype(np.int32)],c[l].tolist())
    o.append(im); M=[(V,F[d['lab']==l],tuple(c[l][::-1]/255*.7)) for l in np.unique(d['lab'])]; m=V.mean(0)
    for e in ([.5,-4,.6],[2,3.5,.3]): ims.append(g.render(M,m+e,m,22,(450,600)))
cv2.imwrite('/tmp/w/uv.jpg',np.concatenate(o,1)); g.sheet(ims,4,'/tmp/w/uv3.jpg')
