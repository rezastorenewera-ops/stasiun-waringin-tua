"""The bridge over Kali Lawang: riveted trusses on both sides, sleepers and planks between; the middle span is gone.  Used from a distance in chapter two and on foot in chapter three."""
import math, numpy as np
def rangka(G,zone,y0,L1,L2=0,far=None,light=False,deck=True):
    """near part from y0 to y0+L1 (ends torn off), far part from y0+far[0] to y0+far[1]; track level z=0"""
    import bmesh; from mathutils import Vector; tube,many,finish=G.tube,G.many,G.finish; HW,HT=2.05,3.3; m='rust'
    def beam(bm,a,b,w=.09,h=.12):
        a,b=Vector(a),Vector(b); d=b-a; t=d.normalized(); s=t.cross(Vector((0,0,1)) if abs(t.z)<.9 else Vector((1,0,0))).normalized(); u=s.cross(t); v=[bm.verts.new(p+s*(i*w)+u*(j*h)) for p in(a,b) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; [bm.faces.new((v[k],v[(k+1)%4],v[4+(k+1)%4],v[4+k])) for k in range(4)]; bm.faces.new(v[:4][::-1]); bm.faces.new(v[4:])
    def part(n,a,b,torn):      # panels of 4 m; torn: the end that hangs over the river
        bm=bmesh.new(); P=4.; ys=list(np.arange(a,b-.01,P))+[b]
        for s in(-1,1):
            beam(bm,(s*HW,a,-.35),(s*HW,b,-.35),.07,.16); e=b-2.6 if torn>0 else b; e0=a+2.6 if torn<0 else a; beam(bm,(s*HW,e0,HT),(s*HW,e,HT),.07,.12)
            for i,(p,q) in enumerate(zip(ys,ys[1:])):
                if e0<=p<=e: beam(bm,(s*HW,p,-.3),(s*HW,p,HT),.05,.07)
                if e0<=p and q<=e: beam(bm,(s*HW,p if i%2 else q,-.3),(s*HW,q if i%2 else p,HT),.045,.06)
            if torn: k=b if torn>0 else a; beam(bm,(s*HW,k-torn*2.6,HT),(s*(HW+.25),k-torn*.4,HT-1.5+.3*s),.06,.09); beam(bm,(s*HW,k-torn*.1,-.35),(s*(HW-.2),k+torn*1.1,-1.2),.06,.12)
        for p in ys:
            beam(bm,(-HW,p,-.45),(HW,p,-.45),.08,.16)
            if (a+2.6 if torn<0 else a)<=p<=(b-2.6 if torn>0 else b): beam(bm,(-HW,p,HT),(HW,p,HT),.05,.08)
        for x in(-.62,.62): beam(bm,(x,a,-.30),(x,b,-.30),.06,.13)
        finish(bm,'rangka_'+n,m,zone,smooth=None)
        if light: many('bantalan_'+n,zone,'sleeper',[((-1.25,y,-.17),(1.25,y+.22,-.01)) for y in np.arange(a+.1,b-.2,.62)],0); bm=bmesh.new(); [beam(bm,(x,a,.07),(x,b+(1.4 if torn>0 else 0),.07 if torn<=0 else -.05),.035,.07) for x in(-.5335,.5335)]; finish(bm,'rel_'+n,'rail',zone,smooth=None)
    part('dekat',y0,y0+L1,1)
    if far: part('jauh',y0+far[0],y0+far[1],-1)
