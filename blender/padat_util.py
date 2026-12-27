"""What stands in the player's way in the station, corrected against what is drawn (see tools/padat.py).
rebah()  lays the fallen iron flat on the floor; benahi()  takes it out of the solid things and gives its height to the feet instead, and makes the debris solid that he used to walk through"""
import numpy as np
from scipy.spatial import ConvexHull
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
SHEET='fallen_sheet_1'; AT=(2.45,-1.9,37.,.85,.40)      # middle, angle, half length, half width: as laid down in s07_station.py
def rebah(V): V=V.copy(); V[:,2]=.015+(V[:,2]-V[:,2].min())*.42; return V
def pieces(V,T):
    k=np.unique(V.round(4),axis=0,return_inverse=True)[1].ravel(); n=k.max()+1; e=np.r_[T[:,:2],T[:,1:]]; l=connected_components(coo_matrix((np.ones(len(e)),(k[e[:,0]],k[e[:,1]])),(n,n)),False)[1][k]; return [V[l==c] for c in range(l.max()+1)]
def foot(name,V): p=V[ConvexHull(V[:,:2]).vertices][:,:2]; return dict(name=name,z=round(max(float(V[:,2].max()),.35),3),p=p.round(3).tolist())
def benahi(C,S):
    P={str(p[1]):str(p[0]) for p in S['parts']}; get=lambda n:(S[P[n]+'/V'].astype(float),S[P[n]+'/T'])
    H=[h for h in C['hull'] if h['name'] not in(SHEET,'fallen_sheet_3')]; V,_=get('fallen_sheet_3'); H.append(foot('fallen_sheet_3',V[V[:,2]>.10]))
    V,T=get('hall_beams'); q=[v for v in pieces(V,T) if v[:,2].min()<1.5]      # the fallen beams lie in two heaps and one alone: heaps, or he gets caught between them
    lie=[v for v in q if np.ptp(v[:,0])>np.ptp(v[:,1]) and v[:,1].min()>8]; stand=[v for v in q if np.ptp(v[:,0])<np.ptp(v[:,1])]; rest=[v for v in q if not any(v is w for w in lie+stand)]
    H+=[foot(f'balok_{i}',np.concatenate(g)) for i,g in enumerate([lie,stand,*[[r] for r in rest]])]
    V,T=get('kursi_tamu'); H.append(foot('kursi_tamu',V)); C['hull']=H
    for b in C['box']:
        if abs(b[1]-17.7)<.01 and abs(b[4]-19.8)<.01 and b[5]==1.9: b[3]=-.64      # the store's shelf, all of it
        if abs(b[0]-7.52)<.01 and abs(b[1]-.05)<.01 and b[5]==1.0: b[0]=7.68      # the corridor bench, no more than it
    V,_=get(SHEET); V=rebah(V); A=np.c_[V[:,:2],np.ones(len(V))]; c=np.linalg.lstsq(A,V[:,2],rcond=None)[0]; C['lembar']=[[*AT[:2],float(np.radians(AT[2])),*AT[3:],*[round(float(q),5) for q in c]]]; return C
