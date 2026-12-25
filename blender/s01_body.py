"""Stage 1: shape the explorer's body from the CC0 MakeHuman base mesh and collect rig + weights.
Output: work/body.npz (metres, Z up, character faces +Y)."""
import json, gzip, numpy as np, sys, os, glob
D=sys.argv[1]; OUT=sys.argv[2]
V=[];F=[];VT=[];FT=[];
for l in open(D+'/3dobjs/base.obj'):
    p=l.split()
    if not p: continue
    if p[0]=='v': V.append([float(x) for x in p[1:4]])
    elif p[0]=='vt': VT.append([float(x) for x in p[1:3]])
    elif p[0]=='f':
        a=[q.split('/') for q in p[1:]]; F.append([int(q[0])-1 for q in a]); FT.append([int(q[1])-1 for q in a])
V=np.array(V);
def tgt(name,w):
    for l in gzip.open(f'{D}/targets/{name}.target.gz','rt'):
        if l[0]=='#': continue
        p=l.split()
        if len(p)==4: V[int(p[0])]+=w*np.array([float(x) for x in p[1:]])
tgt('macrodetails/asian-male-young',1.0)
tgt('macrodetails/universal-male-young-averagemuscle-averageweight',1.0)
for n in sys.argv[3:]:
    a,w=n.split('='); tgt(a,float(w))
W=np.stack([-V[:,0],V[:,2],V[:,1]],1)*0.1    # face +Y, Z up (rotate 180 about Z from MakeHuman's -Y)
r=json.load(open(D+'/rigs/standard/rig.default.json')); r=r.get('bones',r)
vg=json.load(open(D+'/mesh_metadata/basemesh_vertex_groups.json'))
def cube(n):
    idx=[i for a,b in vg[n] for i in range(a,b+1)]; return W[idx].mean(0)
def pos(e):
    s=e['strategy']
    if s=='CUBE': return cube(e['cube_name'])
    if s=='VERTEX': return W[e['vertex_index']].copy()
    if s=='MEAN': return W[e['vertex_indices']].mean(0)
    if s=='XYZ': return np.array([W[e['vertex_indices'][k]][k] for k in range(3)])
    raise Exception(s)
bones={}
for n,b in r.items():
    bones[n]=dict(head=pos(b['head']),tail=pos(b['tail']),parent=b['parent'],roll=b['roll'])
w=json.load(open(D+'/rigs/standard/weights.default.json'))['weights']
z0=W[:13380,2].min(); W[:,2]-=z0; S=1.74/W[:13380,2].max(); W*=S
for b in bones.values():
    for k in('head','tail'): b[k]=(b[k]-[0,0,z0])*S
nb=13380
names=list(bones); M=np.zeros((nb,len(names)),np.float32)
for k,l in w.items():
    if k not in names: continue
    j=names.index(k)
    for i,x in l:
        if i<nb: M[i,j]=x
M/=np.maximum(M.sum(1,keepdims=True),1e-8)
Fb=np.array([f for f in F if max(f)<nb and len(f)==4]); FTb=np.array([t for f,t in zip(F,FT) if max(f)<nb and len(f)==4])
eyes=[(i,k) for i,k in vg.items() if k and i.startswith('helper-') and 'eye' in i and 'lash' not in i]
Fall=np.array([f for f in F if len(f)==4])
np.savez_compressed(OUT,V=W[:nb],Vall=W,Fall=Fall,F=Fb,UV=np.array(VT),FT=FTb,W=M,names=np.array(names),
  head=np.array([bones[n]['head'] for n in names]),tail=np.array([bones[n]['tail'] for n in names]),
  parent=np.array([names.index(bones[n]['parent']) if bones[n]['parent'] in names else -1 for n in names]))
print('height',np.ptp(W[:nb,2]),'nfaces',len(Fb))
for n in ['root','spine05','spine01','neck01','head','upperleg01.L','upperleg02.L','lowerleg01.L','foot.L','toe1-1.L','shoulder01.L','upperarm01.L','lowerarm01.L','wrist.L','finger1-1.L','finger1-2.L','finger1-3.L','finger2-1.L','metacarpal1.L','clavicle.L']:
    print(n,bones[n]['head'].round(3),bones[n]['tail'].round(3),bones[n]['parent'])
