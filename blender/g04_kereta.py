"""World of chapter two: train 63 from the inside.  Third class -> dining car -> first class -> locomotive, floor at z=0, running towards +y.  -> work/dunia/kereta.npz + .json"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from g00_bangun import *
import g00_bangun as G
from jembatan import rangka
X=1.34; ZT=2.20; ARC=.36; DW=.37; DH=2.0      # half width inside, top of the side walls, rise of the ceiling, half a doorway, its height
BAHAN=dict(beludru=dict(flat=[.085,.016,.014],mean=[.085,.016,.014],rough=.85,kind='flat',wet=.1),kain=dict(flat=[.34,.32,.26],mean=[.34,.32,.26],rough=.8,kind='flat',wet=.1),kuningan=dict(flat=[.30,.19,.065],mean=[.30,.19,.065],rough=.36,kind='flat',wet=.1),karet=dict(flat=[.016,.016,.017],mean=[.016,.016,.017],rough=.6,kind='flat',wet=.3),porselen=dict(flat=[.42,.42,.40],mean=[.42,.42,.40],rough=.22,kind='flat',wet=.1),genang=dict(flat=[.010,.009,.008],mean=[.010,.009,.008],rough=.07,kind='flat',wet=0.),karung=dict(flat=[.17,.125,.075],mean=[.17,.125,.075],rough=.9,kind='flat',wet=.2),kaca=dict(flat=[.02,.02,.02],mean=[.02,.02,.02],rough=.1,kind='flat',wet=0.),anyam=dict(flat=[.20,.13,.06],mean=[.20,.13,.06],rough=.8,kind='flat',wet=.1),panel=dict(tex='wood_table_worn',tint=[.95,.80,.66],kind='solid',wet=.35,nrm=.7,sat=.85,mean=[.074,.024,.008]))
for k in BAHAN: SIZE.setdefault(k,1.4 if k=='panel' else 1.)
WZ=(.95,1.72)
def shell(z,y0,y1,wl,wr,lower='wood_paint',upper='carriage_cream',floor='wood_dark',front=True,back=True,split=.93):
    """floor, side walls with their windows, vaulted ceiling, end walls with a doorway"""
    plane(f'lantai_{z}',z,'z',0,1,-X,X,y0,y1,floor)
    for s,w,n in((-1,wl,'kiri'),(1,wr,'kanan')):
        H=[(a,b,*WZ) for a,b in w]; plane(f'bawah_{n}_{z}',z,'x',s*X,-s,y0,y1,0,split,lower); plane(f'atas_{n}_{z}',z,'x',s*X,-s,y0,y1,split,ZT,upper,H)
        L=[]
        for a,b in w: L+=[((s*X-.03 if s>0 else s*X-.09,a-.05,WZ[0]-.045),(s*X+.09 if s>0 else s*X+.03,b+.05,WZ[0])),((s*X-.02 if s>0 else s*X-.09,a-.05,WZ[1]),(s*X+.09 if s>0 else s*X+.02,b+.05,WZ[1]+.04))]+[((s*X-.02 if s>0 else s*X-.09,q-.02,WZ[0]),(s*X+.09 if s>0 else s*X+.02,q+.02,WZ[1])) for q in(a-.015,b+.015,(a+b)/2)]
        L+=[((min(s*X,s*(X-.018)),y0,split-.02),(max(s*X,s*(X-.018)),y1,split+.03))]; many(f'bingkai_{n}_{z}',z,'wood_dark',L,.004)
        bm=bmesh.new()      # panes: their own shader, rain running along them
        for a,b in w: v=[bm.verts.new((s*(X+.045),q,h)) for q,h in((a,WZ[0]),(b,WZ[0]),(b,WZ[1]),(a,WZ[1]))]; bm.faces.new(v if s<0 else v[::-1])
        if w: finish(bm,f'kaca_{n}_{z}','kaca',z,uv='box',uvoff=False)
        prev=y0
        for a,b in sorted(w): wall(*((s*X if s>0 else -X-.12),prev,0,(X+.12 if s>0 else -X),a,ZT)); wall((s*X if s>0 else -X-.12),a,0,(X+.12 if s>0 else -X),b,WZ[0]); wall((s*X if s>0 else -X-.12),a,WZ[1],(X+.12 if s>0 else -X),b,ZT); wall((s*X+.05 if s>0 else -X-.12),a,WZ[0],(X+.12 if s>0 else -X-.05),b,WZ[1]); prev=b
        wall((s*X if s>0 else -X-.12),prev,0,(X+.12 if s>0 else -X),y1,ZT)
    q=np.linspace(0,math.pi,9); ys=np.linspace(y0,y1,int((y1-y0)/.5)+1); bm=bmesh.new(); g=[[bm.verts.new((X*math.cos(a),y,ZT+ARC*math.sin(a))) for y in ys] for a in q]
    for i in range(8):
        for j in range(len(ys)-1): f=bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j])); f.normal_update(); f.normal.z>0 and f.normal_flip()
    finish(bm,f'plafon_{z}',upper,z,smooth=60); wall(-X,y0,ZT+.20,X,y1,ZT+.5)
    bm=bmesh.new()
    for y in np.arange(y0+.8,y1-.3,1.62):      # ribs of the vault
        P=[(X*.995*math.cos(a),y,ZT+(ARC-.012)*math.sin(a)) for a in np.linspace(.0,math.pi,9)]; tube(bm,P,.016,5)
    finish(bm,f'rusuk_{z}','wood_dark',z,smooth=60)
    for y,sd,on in((y0,1,back),(y1,-1,front)):
        if on is None: continue
        plane(f'ujung_{"b" if sd>0 else "d"}_{z}',z,'y',y,sd,-X,X,0,ZT+ARC,lower,[(-DW,DW,-1,DH)] if on else [])
        if on: wall(-X,y-(.05 if sd>0 else 0),0,-DW,y+(.0 if sd>0 else .05),ZT+.4); wall(DW,y-(.05 if sd>0 else 0),0,X,y+(.0 if sd>0 else .05),ZT+.4); wall(-DW,y-(.05 if sd>0 else 0),DH,DW,y+(.0 if sd>0 else .05),ZT+.4); yb=y-.055 if sd>0 else y+.0; many(f'kusen_{"b" if sd>0 else "d"}_{z}',z,'wood_dark',[((-DW-.05,yb-.02,0),(-DW,yb+.075,DH+.05)),((DW,yb-.02,0),(DW+.05,yb+.075,DH+.05)),((-DW,yb-.02,DH),(DW,yb+.075,DH+.05))],.004)
        else: wall(-X,y-(.12 if sd>0 else 0),0,X,y+(.0 if sd>0 else .12),ZT+.4)
def sambung(z,y0,y1):      # the bellows between two cars
    w,h=.50,2.12; many(f'sambung_lantai_{z}',z,'rust',[((-w,y0-.02,-.03),(w,y0+(y1-y0)*.55,.006)),((-w+.02,y0+(y1-y0)*.45,-.03),(w-.02,y1+.02,.014))],.002)
    bm=bmesh.new(); n=7
    ys=np.linspace(y0+.05,y1-.05,2*n+1); R=[]
    for i,y in enumerate(ys): d=.055 if i%2 else 0.; R.append([bm.verts.new(p) for p in((-w-d,y,0),(-w-d,y,h-.1),(-w-d+.1,y,h+d),(w+d-.1,y,h+d),(w+d,y,h-.1),(w+d,y,0))])
    for a,b in zip(R,R[1:]):
        for k in range(5): f=bm.faces.new((a[k],a[k+1],b[k+1],b[k])); f.normal_update(); c=f.calc_center_median(); (f.normal.x*c.x+f.normal.z*(c.z-1.))>0 and f.normal_flip()
    finish(bm,f'sambung_{z}','karet',z,smooth=None); wall(-w-.2,y0,0,-w,y1,2.3); wall(w,y0,0,w+.2,y1,2.3); wall(-w,y0,h,w,y1,2.5)
def door(name,y,m='wood_door',glass=True,x=-DW+.01,w=.88,open=88,rz=0,M=None):      # car door with a small pane, opening into the bellows
    z=dyn(name,(x,y+.028,0),rz,open=open,size=leaf_(w,1.97)); t=.036; L=[((0,-t/2,0),(.10,t/2,1.97)),((w-.10,-t/2,0),(w,t/2,1.97)),((.10,-t/2,0),(w-.10,t/2,.95)),((.10,-t/2,1.60),(w-.10,t/2,1.97))]; many(name,z,m,L,.004); many(name+'_isi',z,m,[((.16,-t/2-.006,.12),(w-.16,t/2+.006,.84))],.01)
    if glass: many(name+'_kaca',z,'glass',[((.10,-.004,.95),(w-.10,.004,1.60))],0)
    bm=bmesh.new(); [(lathe(bm,[(0,.012),(.040,.012),(.045,.024),(.060,.026),(.068,.014),(.070,0)],12,tr(w-.06,0,.98,90*s)),addbox(bm,(w-.085,min(0,-s*.022),.90),(w-.035,max(0,-s*.022),1.05),.002)) for s in(1,-1)]; finish(bm,name+'_gagang','kuningan' if m!='steel_green' else 'rust',z,smooth=50)
def bowl(name,z,P):      # ceiling lamps of one switch: brass ring, glass bowl
    bm=bmesh.new(); [lathe(bm,[(.0,.10),(.02,.115),(.035,.10),(.10,.03),(.17,.022)],20,tr(x,y,zz)) for x,y,zz in P]; finish(bm,name+'_dudukan','kuningan',z,smooth=50); bm=bmesh.new(); [lathe(bm,[(.022,.095),(0,.098),(-.03,.085),(-.055,.055),(-.066,.02),(-.067,0)],16,tr(x,y,zz)) for x,y,zz in P]; finish(bm,'bola_'+name,'lamp_glow',z,smooth=60); J['lamps'][name]=[[x,y,zz-.03] for x,y,zz in P]
def puddle(name,z,L):
    bm=bmesh.new()
    for x,y,r in L: v=[bm.verts.new((x+r*(1+.35*math.sin(3*a+x*7)+.18*math.sin(5*a+y*5))*math.cos(a),y+r*1.3*(1+.3*math.sin(2*a+y*9))*math.sin(a),.0035)) for a in np.linspace(0,2*math.pi,18,endpoint=False)]; bm.faces.new(v)
    finish(bm,name,'genang',z,smooth=None)
ORANG=[]      # who rides: [x, y, height of the seat, yaw in degrees (0 = facing forward), zone, pose]
def sit(x,y,d,z,pose='duduk',h=.445): ORANG.append([float(x),float(y),float(h),0. if d>0 else 180.,z,pose])
def stand(x,y,yaw,z): ORANG.append([float(x),float(y),0.,float(yaw),z,'berdiri'])

# ================================================================ third class, y 0..14
z='tiga'; UN=[2.4+1.62*k for k in range(6)]; W3=[(c-.43,c+.43) for c in [1.59]+[u+.81 for u in UN]]
shell(z,0,14,W3+[(12.62,13.2)],W3,back=False); door('pintu_tiga',14.0)
many('pintu_buntu',z,'wood_door',[((-.36,.0,0),(.36,.03,1.98)),((-.27,.03,.14),(.27,.045,.86)),((-.27,.03,1.02),(.27,.045,1.84))],.006); many('pintu_buntu_palang',z,'rust',[((-.62,.045,1.02),(.62,.075,1.10)),((-.60,.04,1.0),(-.54,.09,1.12)),((.54,.04,1.0),(.60,.09,1.12))],.004)
L=[]; bw=.92; seats=[]
for k,y in enumerate(UN):
    for s in(-1,1):
        x0,x1=(-X,-X+bw) if s<0 else (X-bw,X); L+=[((x0,y-.018,.52),(x1,y+.018,1.12))]+[((x0,y-.026,.52+j*.155),(x1,y+.026,.52+j*.155+.10)) for j in range(4)]
        for d in(-1,1):
            L+=[((x0,min(y+d*(.045+j*.096),y+d*(.122+j*.096)),.42),(x1,max(y+d*(.045+j*.096),y+d*(.122+j*.096)),.445)) for j in range(4)]
            for i,x in enumerate((.655,1.09)):
                seats.append((k,s,d,i,s*x,y+d*.115))
        xe=x1-.05 if s<0 else x0; L+=[((xe,y-.43,0),(xe+.05,y-.38,.42)),((xe,y+.38,0),(xe+.05,y+.43,.42)),((xe,y-.03,0),(xe+.05,y+.03,1.17)),((xe,y-.43,.36),(xe+.05,y+.43,.42))]; wall(x0,y-.44,0,x1,y+.44,.46); wall(x0,y-.04,.4,x1,y+.04,1.14)
many('bangku',z,'wood_bench',L,.0025)
EMPTY=(0,1,1,0); NONE={(3,1,-1,0),(3,1,-1,1),(5,-1,1,0)}      # his own seat; two under luggage, one under a sack
for k,s,d,i,x,y in seats:
    if (k,s,d,i)==EMPTY: J['kursi']=[x,y,.445]; continue
    if (k,s,d,i) in NONE: continue
    sit(x+rng.normal(0,.012),y+rng.normal(0,.008),d,z)
bm=bmesh.new()      # luggage racks and straps
for s in(-1,1):
    for j in range(4): tube(bm,[(s*(X-.05-j*.10),1.0,1.86+.012*j),(s*(X-.05-j*.10),11.9,1.86+.012*j)],.007,5)
    for y in np.arange(1.0,12,1.56): tube(bm,[(s*X,y,1.78),(s*(X-.38),y,1.90)],.009,5)
    tube(bm,[(s*.36,1.0,2.12),(s*.36,11.9,2.12)],.011,6); [tube(bm,[(s*.36,y,2.12),(s*.36,y,2.50)],.007,5) for y in(1.2,4.6,8.0,11.6)]
finish(bm,'rak_bagasi',z,z,smooth=50) if 0 else finish(bm,'rak_bagasi','rust',z,smooth=50)
for s,n in((-1,'kiri'),(1,'kanan')):      # one row swings as one
    q=dyn('gantungan_'+n,(s*.36,0,2.12)); bm=bmesh.new()
    for y in np.arange(1.5,11.8,.81): addbox(bm,(-.004,y-.014,-.20),(.004,y+.014,.012),.0); tube(bm,[(0,y+.062*math.cos(a),-.255+.062*math.sin(a)) for a in np.linspace(0,2*math.pi,11)],.009,5,cap=False)
    finish(bm,'gantungan_'+n,'karet',q,smooth=60)
def suitcase(bm,x,y,h,w,l,t,rz=0): addbox(bm,(-w/2,-l/2,0),(w/2,l/2,t),.02,tr(x,y,h,0,0,rz))
bm=bmesh.new(); [suitcase(bm,*q) for q in((-1.12,2.2,1.895,.36,.56,.17,3),(1.13,4.7,1.895,.34,.62,.19,-4),(-1.14,7.5,1.895,.33,.50,.16,0),(1.12,9.4,1.895,.36,.55,.18,6),(1.10,6.80,.45,.42,.60,.20,8),(1.12,6.84,.65,.36,.52,.17,-5))]; finish(bm,'koper','carriage',z,smooth=40)
bm=bmesh.new(); [lathe(bm,[(0,0),(0,.17),(.10,.20),(.20,.205),(.21,.195),(.15,.17),(.15,0)],14,tr(x,y,h)) for x,y,h in((-1.12,4.4,1.895),(1.12,2.9,1.895),(.62,6.82,.445),(-1.12,10.3,1.895))]; finish(bm,'bakul','anyam',z,smooth=50)
def sack(bm,x,y,h,r,t): lathe(bm,[(0,0),(.0,r*.85),(.06,r),(t*.55,r*.96),(t*.8,r*.62),(t*.9,r*.25),(t*.96,r*.30),(t,r*.12),(t,0)],14,tr(x,y,h,4,-5,30))
bm=bmesh.new(); sack(bm,-.655,10.62,.445,.19,.52); sack(bm,.58,.62,0,.24,.62); sack(bm,1.02,.50,0,.26,.58); sack(bm,.86,.98,0,.22,.50); finish(bm,'karung','karung',z,smooth=60); wall(.34,.0,0,X,1.16,.6)
many('peti',z,'wood_dark',[((-1.28,.20,0),(-.72,.78,.42)),((-1.24,.26,.42),(-.80,.70,.76))],.012); wall(-X,.0,0,-.70,.80,.8)
bowl('tiga1',z,[(0,2.9,ZT+ARC-.04),(0,6.1,ZT+ARC-.04)]); bowl('tiga2',z,[(0,9.3,ZT+ARC-.04),(0,12.7,ZT+ARC-.04)])
# toilet cabin at the front right, conductor's board at the front left
plane('kakus_samping',z,'x',.44,-1,11.95,14,0,2.42,'wood_paint'); plane('kakus_belakang',z,'y',11.95,-1,.44,X,0,2.48,'wood_paint',[(.62,1.20,-1,1.92)]); many('kakus_pintu',z,'wood_door',[((.62,11.955,.02),(1.20,11.985,1.92)),((.70,11.94,.15),(1.12,11.96,.85))],.005); wall(.44,11.95,0,X,14,2.4)
many('papan_kondektur',z,'wood_dark',[((-1.24,13.965,1.02),(-.50,14.0,1.95)),((-1.24,13.80,.98),(-.50,14.0,1.02))],.005); sign('daftar',.50,.72,tr(-.93,13.955,1.52,0,0,0),.006,z); sign('sign_tiga',.62,.155,tr(0,13.985,2.14,0,0,0),.008,z)
q=dyn('tang',(-.62,13.86,1.045),24); bm=bmesh.new(); addbox(bm,(-.012,-.085,-.018),(.012,.02,-.006),.003,tr(0,0,0,7)); addbox(bm,(-.012,-.085,.006),(.012,.02,.018),.003,tr(0,0,0,-7)); addbox(bm,(-.016,.0,-.014),(.016,.075,.014),.004); lathe(bm,[(-.02,0),(-.02,.010),(.02,.010),(.02,0)],10,tr(0,.05,0)); finish(bm,'tang','kuningan',q,smooth=40)
bm=bmesh.new(); tube(bm,[(-.62,13.90,1.04),(-.60,13.955,.90),(-.585,13.97,1.05),(-.58,13.985,1.30)],.003,4); finish(bm,'tang_rantai','rust',z)
q=dyn('karcis',(J['kursi'][0]+.02,J['kursi'][1]+.10,.447),18); many('karcis',q,'paper',[((-.032,-.017,0),(.032,.017,.0022))],0)
puddle('genang_tiga',z,[(rng.uniform(-.28,.28),y+rng.uniform(-.3,.3),rng.uniform(.07,.16)) for y in np.arange(1.2,13.2,.95)]+[(s*rng.uniform(.5,1.1),y+.78+rng.uniform(-.1,.1),rng.uniform(.10,.20)) for y in UN for s in(-1,1)])
bm=bmesh.new()
for i in range(16): a_,b_=rng.uniform(.04,.09),rng.uniform(.05,.12); M=tr(rng.uniform(-1.2,1.2),rng.uniform(.9,13.5),.009,rng.normal(0,3),rng.normal(0,3),rng.uniform(0,360)); bm.faces.new([bm.verts.new(M@Vector(p)) for p in((-a_,-b_,0),(a_,-b_,.004),(a_,b_,0),(-a_,b_,.006))])
finish(bm,'kertas_tiga','paper',z)

# ================================================================ dining car, y 15..31
z='makan'; Y=15.; TB=[16.35+1.75*k for k in range(3)]; WM=[(t+.05,t+1.05) for t in TB]
sambung(z,14.06,15.0); shell(z,15,31,WM+[(22.9,23.9),(24.6,25.6),(27.9,28.7)],WM+[(22.9,23.9),(24.6,25.6),(26.9,27.9),(28.5,29.4)],lower='panel',split=.93); door('pintu_makan',31.0)
L=[]; Lv=[]; Lk=[]; bmc=bmesh.new(); bmp=bmesh.new(); bmb=bmesh.new()
for k,t in enumerate(TB):
    for s in(-1,1):
        x0,x1=(-X,-X+.90) if s<0 else (X-.90,X); c=t+.55
        for d,yb in((1,t-.32),(-1,t+1.42)):      # seat, back
            L+=[((x0,min(yb,yb+d*.05),.30),(x1,max(yb,yb+d*.05),1.16)),((x0,min(yb,yb+d*.46),.10),(x1,max(yb,yb+d*.46),.36))]; Lv+=[((x0+.02,min(yb+d*.05,yb+d*.10),.46),(x1-.02,max(yb+d*.05,yb+d*.10),1.10)),((x0+.01,min(yb+d*.06,yb+d*.47),.36),(x1-.01,max(yb+d*.06,yb+d*.47),.445))]; wall(x0,min(yb,yb+d*.47),0,x1,max(yb,yb+d*.47),.46); wall(x0,min(yb,yb+d*.10),.4,x1,max(yb,yb+d*.10),1.14)
        L+=[((x0 if s<0 else x0+.04,c-.27,.71),(x1-.04 if s<0 else x1,c+.27,.735)),((x1-.12 if s<0 else x0+.08,c-.03,0),(x1-.06 if s<0 else x0+.14,c+.03,.71))]; Lk+=[((x0 if s<0 else x0+.03,c-.29,.735),(x1-.03 if s<0 else x1,c+.29,.742)),((x1-.034 if s<0 else x0+.028,c-.285,.60),(x1-.028 if s<0 else x0+.034,c+.285,.742))]; wall(x0,c-.27,0,x1,c+.27,.75)
        xc=(x0+x1)/2-s*.12
        for dy in(-.13,.13):
            lathe(bmp,[(0,0),(0,.062),(.004,.075),(.013,.10),(.016,.104),(.013,.098),(.005,.06),(.005,0)],20,tr(xc,c+dy,.742)); lathe(bmp,[(0,0),(0,.028),(.07,.034),(.07,.030),(.006,.024),(.006,0)],12,tr(xc+s*.17,c+dy*.6,.742))
        lathe(bmb,[(0,0),(0,.034),(.05,.036),(.11,.030),(.17,.014),(.22,.013),(.225,0)],12,tr(xc+s*.28,c,.742))
many('meja_makan',z,'panel',L,.006); many('meja_jok',z,'beludru',Lv,.02); many('taplak',z,'kain',Lk,.002); finish(bmp,'piring','porselen',z,smooth=50); finish(bmb,'botol_meja','glass',z,smooth=50); bmc.free()
for k,s,d in((0,-1,1),(0,1,-1),(1,1,1),(1,-1,-1),(2,-1,1),(2,1,1)): t=TB[k]; sit(s*(X-.46),(t-.32+.17) if d>0 else (t+1.42-.17),d,z)      # six of them eat nothing
# bar in the middle, two ways round it
B0,B1=22.6,26.0; many('bar',z,'panel',[((-.27,B0+.05,.0),(.27,B1-.05,1.02))],.01); many('bar_isi',z,'panel',[((sx-.012 if sx<0 else sx-.0,B0+.14+k*.80,.12),(sx if sx<0 else sx+.012,B0+.14+k*.80+.68,.92)) for sx in(-.27,.27) for k in range(4)],.006); many('bar_atas',z,'wood_dark',[((-.34,B0,1.02),(.34,B1,1.06))],.012); wall(-.30,B0+.02,0,.30,B1-.02,1.06)
bm=bmesh.new(); [tube(bm,[(s*.34,B0+.05,.22),(s*.34,B1-.05,.22)],.014,7) for s in(-1,1)]; [tube(bm,[(s*.27,y,.22),(s*.34,y,.22)],.009,5) for s in(-1,1) for y in(B0+.3,(B0+B1)/2,B1-.3)]; [tube(bm,[(x,y,2.5),(x,y,1.96)],.008,5) for x in(-.2,.2) for y in(B0+.5,B1-.5)]; [tube(bm,[(x,B0+.5,1.96),(x,B1-.5,1.96)],.008,5) for x in(-.2,-.07,.07,.2)]; finish(bm,'bar_pipa','kuningan',z,smooth=50)
bm=bmesh.new(); [lathe(bm,[(0,.0),(0,.030),(-.006,.030),(-.008,.005),(-.07,.005),(-.09,.026),(-.14,.036),(-.17,.031),(-.17,.029),(-.14,.034),(-.09,.022),(-.085,0)],10,tr(x,y,1.965)) for x in(-.135,0,.135) for y in np.arange(B0+.62,B1-.55,.21) if rng.uniform()<.8]; finish(bm,'gelas_gantung','glass',z,smooth=50)
bm=bmesh.new(); [lathe(bm,[(0,0),(0,.036),(.15,.038),(.20,.015),(.27,.013),(.275,0)],12,tr(x,y,1.06)) for x,y in((-.16,23.3),(-.06,23.36),(.15,23.9),(.05,24.7),(-.18,25.3),(-.09,25.42),(.02,25.38))]; finish(bm,'botol_bar','steel_green',z,smooth=50)
many('tiang_saklar',z,'wood_dark',[((-.07,B0-.09,0),(.07,B0+.03,2.5))],.006); wall(-.07,B0-.09,0,.07,B0+.03,2.5); sign('sign_saklar',.30,.15,tr(0,B0-.094,1.62,0,0,0),.005,z)
for i,(n,x) in enumerate((('depan',-.075),('dapur',.075))): many('kotak_'+n,z,'karet',[((x-.045,B0-.115,1.34),(x+.045,B0-.088,1.46))],.006); q=dyn('saklar_'+n,(x,B0-.115,1.40)); many('saklar_'+n,q,'porselen',[((-.010,-.028,-.012),(.010,.004,.012))],.004)
# kitchen on the left, passage on the right
K0,K1,KX=26.6,29.6,.29; t=.05; plane('dapur_luar',z,'x',KX+t,1,K0,K1,0,2.42,'panel'); plane('dapur_dalam',z,'x',KX,-1,K0+t,K1-t,0,2.42,'white_enamel'); plane('dapur_muka_luar',z,'y',K0,-1,-X,KX+t,0,2.48,'panel',[(-.80,-.08,-1,2.0)]); plane('dapur_muka_dalam',z,'y',K0+t,1,-X,KX,0,2.48,'white_enamel',[(-.80,-.08,-1,2.0)]); plane('dapur_ujung_dalam',z,'y',K1-t,-1,-X,KX,0,2.48,'white_enamel'); plane('dapur_ujung_luar',z,'y',K1,1,-X,KX+t,0,2.48,'panel')
many('dapur_kusen',z,'wood_dark',[((-.85,K0-.02,0),(-.80,K0+t+.02,2.05)),((-.08,K0-.02,0),(-.03,K0+t+.02,2.05)),((-.80,K0-.02,2.0),(-.08,K0+t+.02,2.05))],.004); wall(KX,K0,0,KX+t,K1,2.6); wall(-X,K0,0,-.80,K0+t,2.6); wall(-.08,K0,0,KX+t,K0+t,2.6); wall(-.80,K0,2.0,-.08,K0+t,2.6); wall(-X,K1-t,0,KX+t,K1,2.6)
many('kompor',z,'rust',[((-X+.01,27.05,.0),(-X+.56,28.35,.84)),((-X+.0,27.02,.84),(-X+.60,28.38,.88))],.01); many('kompor_pintu',z,'karet',[((-X+.56,27.15,.20),(-X+.575,27.62,.62)),((-X+.56,27.74,.20),(-X+.575,28.24,.62))],.004); wall(-X,27.0,0,-X+.60,28.4,.9); many('dapur_rak',z,'wood_dark',[((-X+.0,28.55,.80),(-X+.5,29.5,.84)),((-X+.0,28.62,.0),(-X+.04,28.66,.8)),((-X+.45,28.62,0),(-X+.5,28.66,.8)),((KX-.20,27.0,1.62),(KX,29.3,1.645)),((KX-.20,27.0,1.30),(KX,29.3,1.325))],.004); wall(-X,28.5,0,-X+.5,29.55,.85)
bm=bmesh.new(); [lathe(bm,[(0,0),(0,r),(h,r*1.02),(h+.008,r*1.05),(h+.008,r*.98),(h*.4,r*.96),(h*.4,0)],16,tr(x,y,zz)) for x,y,zz,r,h in((-X+.30,27.40,.88,.15,.18),(-X+.30,28.02,.88,.12,.12),(-X+.26,29.0,.84,.11,.15))]; [lathe(bm,[(0,0),(0,.045),(.12,.045),(.12,0)],10,tr(KX-.10,y,zz)) for zz in(1.325,1.645) for y in np.arange(27.1,29.2,.17) if rng.uniform()<.75]; finish(bm,'panci','rust',z,smooth=50)
many('gantungan_kunci',z,'wood_dark',[((-.46,K1-t-.018,1.46),(-.06,K1-t,1.56))],.003); q=dyn('kunci_gerbong',(-.26,K1-t-.03,1.50)); bm=bmesh.new(); tube(bm,[(.018*math.cos(a),0,-.030+.022*math.sin(a)) for a in np.linspace(0,2*math.pi,10)],.0035,5,cap=False); tube(bm,[(0,0,-.052),(0,0,-.135)],.004,6); addbox(bm,(0,-.003,-.135),(.022,.003,-.112),.001); addbox(bm,(-.018,-.002,-.235),(.018,.002,-.15),.002); tube(bm,[(0,0,-.052),(-.004,0,-.15)],.002,4); finish(bm,'kunci_gerbong','kuningan',q,smooth=40)
bowl('depan',z,[(.12,30.25,ZT+ARC-.04)]); bowl('dapur',z,[(-.50,28.1,ZT+ARC-.05)]); sign('sign_makan',.62,.155,tr(0,15.012,2.14,0,0,180),.008,z); cell('baterai_1',(-1.12,TB[1]+.72,.744)); note('catatan_1',(.10,23.05,1.062),-12)
puddle('genang_makan',z,[(rng.uniform(-.3,.3),y+rng.uniform(-.3,.3),rng.uniform(.07,.15)) for y in np.arange(15.6,22.2,.9)]+[(.12,30.25,.26),(.0,30.0,.16),(.75,27.6,.13),(.85,28.9,.10)])

# ================================================================ first class, y 32..48
z='satu'; C0=[33.2,36.35,39.5,42.65]; CL=3.10; CX=.27; WC=[(c+1.0,c+2.15) for c in C0]; WR=[(32.7+1.62*k,32.7+1.62*k+1.0) for k in range(9)]
sambung(z,31.06,32.0); shell(z,32,48,WC,WR,lower='panel',upper='panel',floor='wood_dark'); door('pintu_satu',48.0,m='steel_green')
DR=[(c+CL-.95,c+CL-.23) for c in C0]; holes=[(a,b,-1,2.0) for a,b in DR]; plane('sekat_lorong',z,'x',CX+.05,1,C0[0],C0[3]+CL,0,2.44,'panel',holes); plane('sekat_kamar',z,'x',CX,-1,C0[0],C0[3]+CL,0,2.44,'panel',holes)
for k,c in enumerate(C0+[C0[3]+CL+.05]):
    if k: plane(f'sekat_b{k}',z,'y',c-.05,-1,-X,CX,0,2.46,'panel')
    if k<4: plane(f'sekat_a{k}',z,'y',c,1,-X,CX,0,2.46,'panel')
    wall(-X,c-.05,0,CX+.05,c,2.6)
plane('sekat_muka',z,'y',C0[0]-.05,-1,-X,CX+.05,0,2.46,'panel'); plane('sekat_akhir',z,'y',C0[3]+CL+.05,1,-X,CX+.05,0,2.46,'panel'); prev=C0[0]
for a,b in DR: wall(CX,prev,0,CX+.05,a,2.6); wall(CX,a,2.0,CX+.05,b,2.6); prev=b
wall(CX,prev,0,CX+.05,C0[3]+CL,2.6)
many('kusen_kamar',z,'wood_dark',[q for a,b in DR for q in(((CX-.02,a-.045,0),(CX+.07,a,2.045)),((CX-.02,b,0),(CX+.07,b+.045,2.045)),((CX-.02,a,2.0),(CX+.07,b,2.045)))],.004); many('pegangan',z,'kuningan',[((X-.075,32.4,.99),(X-.05,47.6,1.015))]+[((X-.06,y,.99),(X,y+.02,1.01)) for y in np.arange(32.5,47.6,1.62)],.004)
many('karpet',z,'beludru',[((.52,32.2,.0),(1.14,47.8,.006))],0)
for k,c in enumerate(C0):      # a sofa on either side, table under the window
    L=[];Lv=[]
    for d,y in((1,c),(-1,c+CL-.05)):
        x1_=CX-.02 if d>0 else CX-.62
        if d<0: x1_=-.36
        L+=[((-X,min(y,y+d*.05),.10),(x1_,max(y,y+d*.05),1.30)),((-X,min(y,y+d*.56),.0),(x1_,max(y,y+d*.56),.33))]; Lv+=[((-X+.02,min(y+d*.05,y+d*.14),.46),(x1_-.02,max(y+d*.05,y+d*.14),1.22)),((-X+.01,min(y+d*.08,y+d*.58),.33),(x1_-.01,max(y+d*.08,y+d*.58),.455))]; wall(-X,min(y,y+d*.58),0,x1_,max(y,y+d*.58),.47); wall(-X,min(y,y+d*.14),.4,x1_,max(y,y+d*.14),1.28)
    L+=[((-X,c+1.30,.70),(-X+.42,c+1.86,.725)),((-X+.05,c+1.55,.0),(-X+.10,c+1.61,.70))]; many(f'sofa_kayu_{k}',z,'panel',L,.008); many(f'sofa_{k}',z,'beludru',Lv,.03); wall(-X,c+1.30,0,-X+.42,c+1.86,.73); sign(f'kamar_{k+1}',.13,.13,tr(CX+.054,DR[k][0]-.20,1.55,0,0,90),.004,z)
# doors of the rooms: three stand open, the fourth can be shut from the corridor
for k,(a,b) in enumerate(DR): door(f'pintu_kamar_{k+1}',0,m='panel',x=0,w=.715,rz=90,open=266.); J['props'][f'pintu_kamar_{k+1}'].update(at=[CX+.025,a+.003,0.],rz=90.,open=266.)
many('kotak_lampu4',z,'karet',[((CX+.05,DR[3][0]-.20,1.20),(CX+.072,DR[3][0]-.11,1.32))],.005); q=dyn('saklar_kamar',(CX+.074,DR[3][0]-.155,1.26),90); many('saklar_kamar',q,'porselen',[((-.010,-.028,-.012),(.010,.004,.012))],.004)
c=C0[0]; bowl('kondektur',z,[(-.55,c+1.55,ZT+ARC-.05)]); bowl('kamar4',z,[(-.55,C0[3]+1.55,ZT+ARC-.05)]); note('catatan_2',(-X+.22,c+1.52,.727),70)      # Karsa's letter
sign('sign_kondektur',.46,.115,tr(CX+.054,DR[0][0]-.62,1.78,0,0,90),.004,z)
many('telepon_kotak',z,'wood_dark',[((-.62,c+CL-.13,1.10),(-.38,c+CL-.05,1.48))],.008); bm=bmesh.new(); [lathe(bm,[(0,0),(0,.030),(.018,.026),(.022,0)],14,tr(x,c+CL-.13,1.43,90)) for x in(-.55,-.45)]; lathe(bm,[(0,.026),(.03,.018),(.05,.030),(.052,0)],14,tr(-.50,c+CL-.13,1.24,90)); addbox(bm,(-.655,c+CL-.115,1.36),(-.62,c+CL-.085,1.375),.002); finish(bm,'telepon_logam','kuningan',z,smooth=50)
q=dyn('gagang',(-.665,c+CL-.10,1.28)); bm=bmesh.new(); tube(bm,[(0,0,-.10),(0,0,.09)],.012,8); lathe(bm,[(.08,.0),(.08,.020),(.115,.030),(.118,0)],14); lathe(bm,[(-.13,0),(-.125,.026),(-.10,.020),(-.10,0)],14); finish(bm,'gagang','karet',q,smooth=50)
many('gantung_engkol',z,'wood_dark',[((-.20,c+CL-.075,1.30),(.16,c+CL-.05,1.40))],.004); q=dyn('engkol',(-.02,c+CL-.095,1.33)); 
def crank_(bm): tube(bm,[(0,0,0),(0,-.0,-.22),(0,-.02,-.235),(0,-.13,-.24)],.012,8); lathe(bm,[(-.02,0),(-.02,.022),(.02,.022),(.02,0)],12,tr(0,0,0,90)); tube(bm,[(0,-.05,-.239),(0,-.14,-.240)],.017,8)
shape('engkol',q,'rust',crank_,50); cell('baterai_2',(-X+.20,C0[1]+1.72,.726))
bm=bmesh.new(); [suitcase(bm,*q) for q in((-.95,c+.33,.455,.50,.34,.16,4),)]; finish(bm,'koper_kondektur','carriage',z,smooth=40)
for k in(1,2):
    for x,y,yaw in((-.98,C0[k]+.95,88),(-.96,C0[k]+2.02,94),(-.56,C0[k]+1.50,90),(-.30,C0[k]+.86,84)): stand(x,y,yaw,z)      # yaw 90 = facing the glass on the left
for y in(37.05,40.35,43.4): stand(X-.27,y,-90,z)
stand(-.62,47.2,60,z)
puddle('genang_satu',z,[(rng.uniform(.6,1.1),y+rng.uniform(-.3,.3),rng.uniform(.06,.14)) for y in np.arange(32.5,47.5,1.1)]+[(-.6,C0[k]+1.4,.3) for k in(1,2)])

# ================================================================ locomotive, y 49..57
z='loko'; sambung(z,48.06,49.0); LX=1.34
plane('lantai_loko',z,'z',0,1,-X,X,49,57,'rust'); q=np.linspace(0,math.pi,9); ys=np.linspace(49,57,14); bm=bmesh.new(); g=[[bm.verts.new((X*math.cos(a),y,2.05+.30*math.sin(a))) for y in ys] for a in q]
for i in range(8):
    for j in range(13): f=bm.faces.new((g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j])); f.normal_update(); f.normal.z>0 and f.normal_flip()
finish(bm,'plafon_loko','steel_green',z,smooth=60); wall(-X,49,2.32,X,57,2.6); plane('loko_belakang',z,'y',49,1,-X,X,0,2.35,'steel_green',[(-DW,DW,-1,DH)]); wall(-X,48.95,0,-DW,49,2.5); wall(DW,48.95,0,X,49,2.5); wall(-DW,48.95,DH,DW,49,2.5)
plane('loko_kiri',z,'x',-X,1,49,57,0,2.05,'steel_green',[(55.35,56.35,1.12,1.80)]); plane('loko_kanan',z,'x',X,-1,49,57,0,2.05,'steel_green',[(55.35,56.35,1.12,1.80)]); wall(-X-.1,49,0,-X,57,2.5); wall(X,49,0,X+.1,57,2.5)
# engine: two blocks, a gangway between them
for s,n in((-1,'kiri'),(1,'kanan')):
    x0,x1=sorted((s*.46,s*(X-.02))); many('mesin_'+n,z,'steel_green',[((x0,49.35,.0),(x1,53.55,1.28)),((x0+.04,49.6,1.28),(x1-.02,53.2,1.52))],.02); many('mesin_tutup_'+n,z,'rust',[((min(s*.445,s*.47),49.55+k*.66,.22),(max(s*.445,s*.47),49.55+k*.66+.54,1.05)) for k in range(6)],.01); wall(x0,49.35,0,x1,53.6,2.4)
    bm=bmesh.new(); [tube(bm,[(s*(.62+.17*j),49.4,1.66+.09*j),(s*(.62+.17*j),51.2+.4*j,1.66+.09*j),(s*(.62+.17*j),51.35+.4*j,1.52),(s*(.62+.17*j),51.4+.4*j,1.40)],.028+.008*j,8) for j in range(3)]; tube(bm,[(s*.50,49.1,1.95),(s*.50,54.0,1.95)],.03,8); [lathe(bm,[(0,0),(0,.075),(.05,.075),(.055,.03),(.09,.03),(.09,0)],12,tr(s*.72,49.95+k*.8,1.52)) for k in range(5)]; finish(bm,'pipa_'+n,'rust',z,smooth=50)
plane('kabin_sekat_b',z,'y',53.95,-1,-X,X,0,2.35,'steel_green',[(-DW,DW,-1,DH)]); plane('kabin_sekat_d',z,'y',54.0,1,-X,X,0,2.35,'steel_green',[(-DW,DW,-1,DH)]); wall(-X,53.95,0,-DW,54,2.5); wall(DW,53.95,0,X,54,2.5); wall(-DW,53.95,DH,DW,54,2.5)
FW=[(-1.12,-.07,1.18,1.86),(.07,1.12,1.18,1.86)]; plane('kabin_depan',z,'y',57,-1,-X,X,0,2.35,'steel_green',FW); wall(-X,57,0,X,57.1,1.18); wall(-X,57,1.86,X,57.1,2.5); wall(-X,57.05,1.0,X,57.12,2.)
many('kabin_bingkai',z,'karet',[q for a,b,c_,d_ in FW for q in(((a-.03,56.97,c_-.03),(b+.03,57.08,c_)),((a-.03,56.97,d_),(b+.03,57.08,d_+.03)),((a-.03,56.97,c_),(a,57.08,d_)),((b,56.97,c_),(b+.03,57.08,d_)))],.004); bm=bmesh.new()
for a,b,c_,d_ in FW: bm.faces.new([bm.verts.new(p) for p in((a,57.04,c_),(a,57.04,d_),(b,57.04,d_),(b,57.04,c_))])
for s in(-1,1): v=[bm.verts.new((s*(X+.03),q_,h)) for q_,h in((55.35,1.12),(56.35,1.12),(56.35,1.80),(55.35,1.80))]; bm.faces.new(v if s<0 else v[::-1])
finish(bm,'kaca_loko','kaca',z,uvoff=False)
many('meja_masinis',z,'steel_green',[((-1.32,56.45,0),(.30,56.98,.86)),((-1.32,56.40,.86),(.32,56.99,.90))],.012); bm=bmesh.new(); v=[bm.verts.new(p) for p in((-1.28,56.62,.90),(.26,56.62,.90),(.26,56.94,1.14),(-1.28,56.94,1.14))]; bm.faces.new(v); finish(bm,'meja_miring','karet',z,smooth=None); wall(-X,56.40,0,.32,57,1.0)
tilt=-(90-math.degrees(math.atan2(.24,.32)))
for k,x in enumerate((-1.02,-.66,-.30,.06)): sign('clock_face',.20,.20,tr(x,56.775,1.022,tilt,0,0),.012,z); bm=bmesh.new(); lathe(bm,[(-.004,.118),(.016,.116),(.018,.104),(.004,.10)],24,tr(x,56.768,1.030,90+tilt,0,0)); finish(bm,f'jam_cincin_{k}','kuningan',z,smooth=50)
bm=bmesh.new(); lathe(bm,[(0,0),(0,.05),(.03,.05),(.035,.02),(.05,.018)],14,tr(-.95,56.50,.90)); tube(bm,[(-.95,56.50,.94),(-.90,56.40,1.02),(-.84,56.30,1.05)],.011,7); lathe(bm,[(-.02,0),(-.018,.020),(.018,.020),(.02,0)],12,tr(-.84,56.30,1.055)); finish(bm,'tuas_gas','kuningan',z,smooth=50)
many('kursi_masinis',z,'karet',[((-.92,55.72,.42),(-.48,56.12,.47)),((-.92,55.70,.55),(-.48,55.75,1.02))],.015); bm=bmesh.new(); lathe(bm,[(0,0),(0,.16),(.03,.15),(.04,.04),(.42,.035),(.42,0)],14,tr(-.70,55.92,0)); finish(bm,'kursi_kaki','rust',z,smooth=50); wall(-.92,55.70,0,-.48,56.12,1.0)
sit(-.70,55.86,1,z,'masinis',.47); J['masinis']=len(ORANG)-1
# hand brake: a spindle on the right; the crank goes on its square end
bm=bmesh.new(); lathe(bm,[(0,0),(0,.13),(.04,.12),(.06,.06),(.92,.045),(.96,.07),(1.00,.07),(1.01,.03),(1.03,.03),(1.03,0)],16,tr(.86,56.35,0)); addbox(bm,(.845,56.335,1.02),(.875,56.365,1.10),.002); finish(bm,'rem_tiang','rust',z,smooth=50); wall(.72,56.22,0,1.0,56.6,1.0); sign('sign_rem',.34,.17,tr(.86,56.985,1.02,0,0,0),.005,z)
q=dyn('engkol_rem',(.86,56.35,1.085),hidden=True); bm=bmesh.new(); lathe(bm,[(-.025,0),(-.025,.028),(.025,.028),(.025,0)],12); tube(bm,[(0,0,0),(0,-.20,.0),(0,-.215,.015),(0,-.22,.12)],.013,8); tube(bm,[(0,-.22,.03),(0,-.22,.125)],.018,8); finish(bm,'engkol_rem','rust',q,smooth=50)
bm=bmesh.new(); tube(bm,[(0,51.4,2.33),(0,51.4,2.22)],.012,6); lathe(bm,[(0,.05),(-.02,.055),(-.03,.02)],14,tr(0,51.4,2.23)); finish(bm,'lampu_mesin_dudukan','rust',z,smooth=50); bm=bmesh.new(); lathe(bm,[(0,.034),(-.06,.040),(-.10,.026),(-.115,0)],12,tr(0,51.4,2.21)); finish(bm,'bola_mesin','lamp_glow',z,smooth=60); J['lamps']['mesin']=[[0,51.4,2.14]]
bowl('kabin',z,[(.30,55.3,2.31)]); note('catatan_3',(.12,56.52,.902),12)
# ---- the broken bridge that comes closer in front (moved by the world's script; its near end at y=0)
q=dyn('jembatan',(0,220,-1.25),hidden=True); rangka(G,q,0,16.,34.,far=(44.,70.),light=True)
rows=lambda n:J['lamps'][n]
J['urutan']=['luar','tiga','makan','satu','loko']; J['lamps']['sorot']=[[0,57.3,1.4]]; J['tanpa_halo']=['sorot','mesin']; J['halo']=dict(tiga1=1.5,tiga2=1.5); J['basah']=.35; J['sosok']=['peci','topi','pemuda','kerudung','sanggul','nenek','b_peci','b_kerudung','b_pemuda','masinis','penelepon']
J['luar']=[dict(jenis='tanah',ukuran=[70,230],di=[0,70,-1.3])]+[dict(jenis='pohon',ukuran=[230,9],di=[s*x,70,3.2],tinggi=h,benih=b) for s,x,h,b in((-1,6.5,2.1,.3),(1,6.8,2.0,.7),(-1,12,5.5,1.1),(1,13,5.8,1.7),(-1,24,8.5,2.3),(1,26,8.5,2.9))]
J['zona']=dict(luar=[['sorot',1.],None,None,'langit'],tiga=[['tiga1',.7],['tiga2',.27],None,'langit'],makan=[['depan',.8],['dapur',.30],None,'langit'],satu=[['kondektur',.8],['kamar4',.30],None,'langit'],loko=[['kabin',.5],['mesin',.30],None,'langit'])
J['langit_zona']=dict(satu=8.,makan=3.,loko=1.6,tiga=1.4); J['rumah']=dict(jembatan='loko',engkol_rem='loko',pintu_tiga='tiga',pintu_makan='makan',pintu_satu='satu'); J['udara']=dict(tiga=[(-1.28,.06,.08),(1.28,13.94,2.35),.27],makan=[(-1.28,14.1,.08),(1.28,30.95,2.35),.27],satu=[(-1.28,31.1,.08),(1.28,47.95,2.35),.27],loko=[(-1.28,48.1,.08),(1.28,56.9,2.2),.27])
# ================================================================ roomier than the real thing.  Everything above is drawn at the width of a real carriage (2.7 m); a camera that follows somebody
# through it needs more, so the finished model is let out: what stands along a wall moves out with it unchanged, the way between is stretched.  Places written in game/core/bab2.gd follow by hand
LEBAR=.28; TINGGI=.16
RUAS=[      # y from, y to, [x as drawn, x in the game].. (in between: a straight line)
    (-9.,14.03,[-1.34,-.42,.42,1.34],[-1.62,-.70,.70,1.62]),(14.03,15.0,[-.37,.37],[-.45,.45]),(15.0,22.4,[-1.34,-.42,.42,1.34],[-1.62,-.70,.70,1.62]),(22.4,26.3,[-1.34,-.60,-.34,.34,.60,1.34],[-1.62,-.88,-.34,.34,.88,1.62]),
    (26.3,31.03,[-1.34,-.70,-.08,.34,.60,1.34],[-1.62,-.98,-.08,.34,.88,1.62]),(31.03,32.0,[-.37,.37],[-.45,.45]),(32.0,48.03,[-1.34,-.36,.27,.32,.60,1.34],[-1.62,-.64,.27,.32,.88,1.62]),(48.03,49.0,[-.37,.37],[-.45,.45]),
    (49.0,53.9,[-1.34,-.42,.42,1.34],[-1.62,-.70,.70,1.62]),(53.9,99.,[-1.34,.32,.70,1.34],[-1.62,.04,.98,1.62])]
UJUNG=[0.,14.,15.,31.,32.,48.,49.,53.975]      # end walls: their doorways grow from .74 to .90 m
def lega(P):
    P=np.array(P,float,copy=True).reshape(-1,3); x,y,z=P[:,0].copy(),P[:,1],P[:,2]; o=x.copy()
    for a,b,q,r in RUAS: k=(y>=a)&(y<b); v=x[k]; w=np.interp(v,q,r); w=np.where(v<q[0],v+r[0]-q[0],np.where(v>q[-1],v+r[-1]-q[-1],w)); o[k]=w
    d=np.min(np.abs(y[:,None]-np.array(UJUNG)),1)<.085; k=d&(np.abs(x)<=.4205); v=np.abs(x[k]); o[k]=np.sign(x[k])*np.where(v<=.37,v*.45/.37,v+.08)
    P[:,0]=o; P[:,2]=z+TINGGI*np.clip((z-1.90)/.15,0,1)*(y<14.03)+TINGGI*np.clip((z-2.03)/.09,0,1)*(y>=14.03); return P
G.GESER=lega
def lega_kotak(b): c=[(b[0]+b[3])/2,(b[1]+b[4])/2]; q=lega([[b[0],y,b[2]] for y in(b[1]+1e-3,b[4]-1e-3,c[1])]+[[b[3],y,b[5]] for y in(b[1]+1e-3,b[4]-1e-3,c[1])]); return [float(q[2,0]),b[1],b[2],float(q[5,0]),b[4],float(q[5,2])]
J['box']=[lega_kotak(b) for b in J['box']]
for n,q in J['props'].items(): y_=5. if n.startswith('gantungan') else q['at'][1]; q['at']=[*[float(v) for v in lega([[q['at'][0],y_,q['at'][2]]])[0]]]; q['at'][1]=y_ if y_!=5. else 0.
for n in J['lamps']: J['lamps'][n]=[[float(v) for v in p] for p in lega(J['lamps'][n])] if n!='sorot' else J['lamps'][n]
for o in ORANG: o[0]=float(lega([[o[0],o[1],0]])[0,0])
J['kursi']=[float(v) for v in lega([J['kursi']])[0]]
J['udara']={k:[(-1.56,lo[1],lo[2]),(1.56,hi[1],hi[2]+TINGGI),st] for k,(lo,hi,st) in J['udara'].items()}; X=1.62
J['floor']=[[-X,-.1,-.12,X,57.1,0]]; J['height']=[[-9,-9,9,99,0,0]]; J['orang']=ORANG; J['bahan']=BAHAN; J['kursi_yaw']=0.
print('orang',len(ORANG),{z_:sum(o[4]==z_ for o in ORANG) for z_ in('tiga','makan','satu','loko')}); simpan('kereta')
