"""Stage 5b: the shot grew from 12 to 31 seconds. Seconds 0-12 keep the cloth they were finished with (work/shot12); the longer simulation is eased into and out of it so no fold jumps.
usage: s05b_splice.py jacket pants"""
import numpy as np,sys,os; W=os.path.dirname(os.path.abspath(__file__))+'/../work/'; S=lambda t,a,b:(lambda u:u*u*u*(10-15*u+6*u*u))(np.clip((t-a)/(b-a),0,1))
T=np.load(W+'anim.npz')['T']; To=np.load(W+'shot12/anim.npz')['T']; k0=int(np.argmin(abs(T-To[0])))
for g in sys.argv[1:]:
    old=np.load(W+f'shot12/sim_{g}.npy',mmap_mode='r'); new=np.load(W+f'sim_{g}.npy'); assert len(new)==len(T),(len(new),len(T)); i0=int(np.argmin(abs(T))); i1=int(np.argmin(abs(T-12))); d0=np.linalg.norm(new[i0]-old[i0-k0],axis=1); tail=np.array(old[i1-k0])-new[i1]
    print(g,'simulated vs finished folds at the joins, mm: t=0 median %.1f max %.0f | t=12 median %.1f max %.0f'%(np.median(d0)*1e3,d0.max()*1e3,np.median(np.linalg.norm(tail,axis=1))*1e3,np.linalg.norm(tail,axis=1).max()*1e3))
    for i in range(k0,i0): w=S(T[i],-1,0); new[i]=new[i]*(1-w)+old[i-k0]*w
    new[i0:i1+1]=old[i0-k0:i1-k0+1]
    for i in range(i1+1,len(T)):
        w=1-S(T[i],12,13.6)
        if w<=0: break
        new[i]+=tail*w
    np.save(W+f'sim_{g}.npy',new); a=np.linalg.norm(np.diff(new[i0-90:i1+130],2,axis=0),axis=2)*1e3; q=lambda c:(np.quantile(a[c-3:c+3],.999),np.quantile(a[c-40:c+40],.999)); print('  change of vertex step per 1/60 s (99.9 %% of cloth), mm: at t=0 %.1f, around it %.1f | at t=12 %.1f, around it %.1f'%(*q(90),*q(90+i1-i0)))
