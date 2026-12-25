"""contact sheets of the bare performance (body + flashlight). args: out t0 t1 n view"""
import sys; sys.path[:0]=['/home/user/stasiun/blender','/home/user/stasiun/tools']
import numpy as np, glview as g; from rig import *
R=Rig(); a=np.load(WORK+'/anim.npz'); T=a['T']; out,t0,t1,n,view=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]),int(sys.argv[4]),sys.argv[5]; cols=int(sys.argv[6]) if len(sys.argv)>6 else 10
fl=g.tris([[0,1,2,3]]); ims=[]
def floor(y):
    V=[];F=[];C=[]
    for i in range(-3,4):
        for j in range(-5,6):
            k=len(V); x0=i*.3; y0=(round(y/.3)+j)*.3; V+=[[x0,y0,0],[x0+.3,y0,0],[x0+.3,y0+.3,0],[x0,y0+.3,0]]; F.append([k,k+1,k+2,k+3]); C+=[[.30]*3 if (i+j+round(y/.3))%2 else [.2]*3]*4
    return np.array(V,float),np.array(F),np.array(C)
for t in np.linspace(t0,t1,n):
    i=np.argmin(abs(T-t)); V=R.skin(a['D'][i].astype(float),a['Q'][i].astype(float)); p=a['pel'][i]; tl,ax=a['tail'][i],a['axis'][i]
    M=[(V,R.F,(.5,.38,.3)),floor(p[1]),(*g.cyl(tl,tl+ax*.105,.0131),(.1,.1,.11)),(*g.cyl(tl+ax*.105,tl+ax*.15,.019),(.1,.1,.11)),(*g.cyl(tl-ax*.003,tl,.007),(.8,.3,.1))]
    if T[i]>7.9: M.append((*g.cyl(tl+ax*.151,tl+ax*3.5,.017,.03),(2,1.8,1.2)))
    c=np.array([0,p[1],.9])
    if view=='side': e=c+[4.2,0,.1]; ims.append(g.render(M,e,c,27,(260,420)))
    elif view=='back': e=c+[.7,-4.2,.5]; ims.append(g.render(M,e,c,27,(260,420)))
    elif view=='front': e=c+[-1.0,4,.4]; ims.append(g.render(M,e,c,27,(260,420)))
    elif view=='cam': e=np.array([.55,p[1]-2.0,1.55]); ims.append(g.render(M,e,[.25,p[1]+1,1.35],42,(480,400)))
    elif view=='hand': h=tl+ax*.05; e=h+[.25,-.5,.12]; ims.append(g.render(M,e,h,28,(320,320)))
    elif view=='feet': c=np.array([0,p[1],.2]); e=c+[2.2,-.3,.15]; ims.append(g.render(M,e,c,27,(420,260)))
g.sheet(ims,cols,out)
