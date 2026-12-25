"""how closely does a longer performance reproduce the original first twelve seconds? args: old.npz new.npz"""
import sys,numpy as np; a,b=np.load(sys.argv[1]),np.load(sys.argv[2]); Ta,Tb=a['T'],b['T']; i=np.where((Ta>-1e-6)&(Ta<12+1e-6))[0]; j=np.array([np.argmin(abs(Tb-t)) for t in Ta[i]]); print('time match',abs(Ta[i]-Tb[j]).max())
for k in ('Q','D','axis','tail','press'): d=abs(a[k][i]-b[k][j]).reshape(len(i),-1).max(1); print(k,'max diff %.6f at t=%.2f; first second %.6f'%(d.max(),Ta[i][d.argmax()],d[:60].max()))
