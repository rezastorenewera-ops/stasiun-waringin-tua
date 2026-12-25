"""Keeps the finished cloth of seconds 0-12 small enough for the repository. It is an input, not a cache: no script can simulate exactly these folds again.
usage: pack_shot12.py pack | unpack      work/shot12/sim_<garment>.npy <-> work/shot12/sim_<garment>.q.xz   (steps of 0.02 mm)"""
import numpy as np,sys,os,lzma,struct,concurrent.futures as cf; D=os.path.dirname(os.path.abspath(__file__))+'/../work/shot12/'; Q=2e-5
def pack(g):
    a=np.load(D+f'sim_{g}.npy'); q=np.round(a/Q).astype(np.int32); d=q.copy(); d[1:]-=q[:-1]; e=d.copy(); e[2:]-=d[1:-1]; assert abs(e[2:]).max()<32768; h=q[:2].tobytes(); r=e[2:].astype(np.int16).transpose(2,1,0).tobytes(); b=np.frombuffer(r,np.uint8).reshape(-1,2)
    open(D+f'sim_{g}.q.xz','wb').write(lzma.compress(struct.pack('<3i',*a.shape)+h+b[:,0].tobytes()+b[:,1].tobytes(),preset=6)); return g,os.path.getsize(D+f'sim_{g}.q.xz')
def load(g):
    r=lzma.decompress(open(D+f'sim_{g}.q.xz','rb').read()); n,v,c=struct.unpack('<3i',r[:12]); k=2*v*c*4; h=np.frombuffer(r[12:12+k],np.int32).reshape(2,v,c); m=(n-2)*v*c; b=np.frombuffer(r[12+k:],np.uint8); e=np.stack([b[:m],b[m:]],1).tobytes()
    e=np.frombuffer(e,np.int16).reshape(c,v,n-2).transpose(2,1,0).astype(np.int32); d=np.concatenate([(h[1]-h[0])[None],e]).cumsum(0); return np.concatenate([h[:1],h[:1]+d.cumsum(0)]).astype(np.float64)*Q
if __name__=='__main__':
    G=['jacket','pants']
    with cf.ProcessPoolExecutor(2) as ex:
        if sys.argv[1]=='pack': print(*ex.map(pack,G))
        else:
            for g,a in zip(G,ex.map(load,G)):
                f=D+f'sim_{g}.npy'
                if os.path.exists(f): print(g,'already there; largest difference %.4f mm'%(abs(a-np.load(f)).max()*1e3))
                else: np.save(f,a.astype(np.float32)); print(g,'written',a.shape)
