"""contact sheet / crops. args: out cols cellW img[:x0,y0,x1,y1] ..."""
import sys,cv2,numpy as np; c,w=int(sys.argv[2]),int(sys.argv[3]); A=[]
for s in sys.argv[4:]:
    p,_,b=s.partition(':'); i=cv2.imread(p)
    if b: x0,y0,x1,y1=map(int,b.split(',')); i=i[y0:y1,x0:x1]
    A.append(cv2.resize(i,(w,round(i.shape[0]*w/i.shape[1])),interpolation=cv2.INTER_AREA if i.shape[1]>w else cv2.INTER_CUBIC))
h=max(a.shape[0] for a in A); A=[np.pad(a,((0,h-a.shape[0]),(0,0),(0,0))) for a in A]; A+=[np.zeros_like(A[0])]*(-len(A)%c); cv2.imwrite(sys.argv[1],np.concatenate([np.concatenate(A[k:k+c],1) for k in range(0,len(A),c)]),[1,93])
