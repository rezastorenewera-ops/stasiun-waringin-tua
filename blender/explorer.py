"""The explorer as the game and the raw files use it: work/char.npz with the plain head replaced by the finished one from f01_face.py (face, eyes, brows and lashes, hair)."""
import numpy as np, os
W=os.path.dirname(os.path.abspath(__file__))+'/../work/'
class Explorer(dict):
    files=property(lambda s:list(s.keys()))
def load():
    C=np.load(W+'char.npz',allow_pickle=True); F=np.load(W+'face.npz'); O=Explorer({k:C[k] for k in C.files if not k.startswith('head/')}); O['parts']=np.array([(n,m) for n,m in F['parts']]+[(n,m) for n,m in C['parts'] if n!='head'])
    for k in F.files:
        if '/' in k: O[k]=F[k]
    return O
