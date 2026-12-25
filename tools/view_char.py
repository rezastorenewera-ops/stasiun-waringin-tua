"""final assembled character from work/char.npz. args: out cols 'ex,ey,ez,tx,ty,tz,fov' t..."""
import sys; sys.path[:0]=['/home/user/stasiun/blender','/home/user/stasiun/tools']
import numpy as np, glview as g
Z=np.load('/home/user/stasiun/work/char.npz'); C={k:Z[k] for k in Z.files if not k.endswith(('OFF','OCT'))}; OFF={p[0]:Z[p[0]+'/OFF'] for p in Z['parts'] if p[0]+'/OFF' in Z.files}
COLS=dict(skin=(.5,.36,.28),glove=(.10,.08,.07),boot=(.16,.10,.06),sole=(.05,.05,.05),canvas=(.13,.14,.09),canvas_lid=(.11,.12,.08),webbing=(.05,.05,.05),plastic=(.03,.03,.03),webbing_pad=(.06,.06,.055),jacket=(.26,.18,.09),pants=(.12,.10,.08),torch_button=(.8,.3,.1),torch_reflector=(.8,.8,.8),torch_lens=(.7,.8,.9),torch_led=(1,.9,.5),torch_body=(.05,.05,.055))
def verts(i,n):
    V=C[n+'/V'].astype(float); bi,bw=C[n+'/BI'],C[n+'/BW']; o=np.zeros_like(V); D,Q,H=C['D'][i],C['Q'][i],C['bindH']
    for k in range(8):
        b=bi[:,k]
        if bw[:,k].any(): o+=bw[:,k,None]*(np.einsum('nij,nj->ni',D[b],V-H[b])+Q[b])
    if n in OFF: o+=OFF[n][i][C[n+'/SIM']]
    return o
def meshes(i): return [(verts(i,n),C[n+'/T'],COLS[m]) for n,m in C['parts']]
if __name__=='__main__':
    v=list(map(float,sys.argv[3].split(','))); ims=[]
    for t in map(float,sys.argv[4:]):
        i=np.argmin(abs(C['T']-t)); p=np.array([0,C['pel'][i][1],0]); ims.append(g.render(meshes(i),p+v[:3],p+v[3:6],v[6],(700,760)))
    g.sheet(ims,int(sys.argv[2]),sys.argv[1])
