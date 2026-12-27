"""World of chapter three: the engine standing in the rain, the guard's hut, the switch, the broken bridge over Kali Lawang.  Track along +y, engine front at y=0.  -> work/dunia/kali.npz + .json"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from g00_bangun import *
import g00_bangun as G
from jembatan import rangka
BAHAN=dict(kuningan=dict(flat=[.30,.19,.065],mean=[.30,.19,.065],rough=.36,kind='flat',wet=.1),karet=dict(flat=[.016,.016,.017],mean=[.016,.016,.017],rough=.6,kind='flat',wet=.3),porselen=dict(flat=[.42,.42,.40],mean=[.42,.42,.40],rough=.22,kind='flat',wet=.2),kaca_gelap=dict(flat=[.010,.013,.016],mean=[.010,.013,.016],rough=.12,kind='flat',wet=.3),topi_merah=dict(flat=[.34,.018,.014],mean=[.34,.018,.014],rough=.7,kind='flat',wet=0.),topi_emas=dict(flat=[.6,.4,.13],mean=[.6,.4,.13],rough=.36,kind='flat',wet=0.),topi_hitam=dict(flat=[.012,.012,.013],mean=[.012,.012,.013],rough=.3,kind='flat',wet=0.),merah=dict(flat=[.20,.018,.014],mean=[.20,.018,.014],rough=.4,kind='flat',wet=.4))
for k in BAHAN: SIZE.setdefault(k,1.)
L_='luar'; YW,RW=10.,17.; BR,END=28.,58.      # the switch, the bend of the siding; the bridge from here to there
def siding(s):      # metres beyond the switch -> x, y, heading (0 = along +y, growing to the left)
    a=min(s/RW,math.pi/2); e=max(s-RW*math.pi/2,0.); return (-RW+RW*math.cos(a)-e,YW+RW*math.sin(a),a)
# ---- the ground: trodden mud beside the ballast, the ballast itself, a bank that falls away to the river
plane('tanah_dekat',L_,'z',0,1,-9,10,-12,BR,'ground',holes=[(-1.9,1.9,-12,BR)],step=1.6); plane('tanah_balas',L_,'z',.0,1,-1.9,1.9,-12,BR,'ballast',step=1.6)
bm=bmesh.new(); XS=np.r_[np.arange(-44,-9,5),np.arange(-9,10.1,1.6),np.arange(14,46,5)]; YS=np.r_[np.arange(-20,BR,6),BR,29,30,31.5,33,35,38,42]
def ground_z(x,y):
    out=max(abs(x)-9.,0.); z=-.25*min(out,3)*(1 if y<BR else 0)+.5*mnoise.noise((x*.16,y*.16,0))*min(out/4,1.)
    if y>BR: t=min((y-BR)/9.,1.); z+=-9.4*(t*t*(3-2*t))+.8*mnoise.noise((x*.4,y*.4,3))*min((y-BR)/2,1.)
    return z
g_=[[bm.verts.new((x,y,ground_z(x,y))) for x in XS] for y in YS]
for j in range(len(YS)-1):
    for i in range(len(XS)-1):
        if YS[j+1]<=BR+.01 and -9.01<=XS[i] and XS[i+1]<=10.6 and YS[j]>=-12.01: continue
        bm.faces.new((g_[j][i],g_[j][i+1],g_[j+1][i+1],g_[j+1][i]))
finish(bm,'tanah_tebing','ground',L_,smooth=80)
# the land goes on behind and to both sides as far as the fog lets one see; coarse, it only has to be there
bm=bmesh.new(); XF=np.array([-120,-90,-66,-44,-20,0,20,44,66,90,120.]); YF=np.array([-140,-100,-70,-45,-20,-10,0,10,20,BR,33,38,42.])
g_=[[bm.verts.new((x,y,(-.80 if y<=BR else -.80-9.4*min((y-BR)/9.,1.))+(-.35 if abs(x)<44 and y>-20 else 0))) for x in XF] for y in YF]
for j in range(len(YF)-1):
    for i in range(len(XF)-1): bm.faces.new((g_[j][i],g_[j][i+1],g_[j+1][i+1],g_[j+1][i]))
finish(bm,'tanah_jauh','ground',L_,smooth=80)
many('pangkal',L_,'brick',[((-2.7,BR-.55,-6.),(2.7,BR+.05,-.50)),((-2.7,BR-.75,-.5),(-1.45,BR+.05,.18)),((1.45,BR-.75,-.5),(2.7,BR+.05,.18))],.01); many('pilar',L_,'brick',[((-2.3,END-15.6,-12),(2.3,END-14.4,-.62)),((-2.5,END-15.8,-.9),(2.5,END-14.2,-.55))],.02)
for y in(BR-.75,): wall(-2.7,y,0,-1.45,BR,.9); wall(1.45,y,0,2.7,BR,.9)
# ---- track: straight on, and the siding that leaves it
many('bantalan',L_,'sleeper',[((-1.02,y,-.10),(1.02,y+.22,.025)) for y in np.arange(-11.8,BR-.2,.62) if not YW+1.<y<YW+7],0)
many('bantalan_wesel',L_,'sleeper',[((-1.02+siding(y-YW)[0]*1.02,y,-.10),(1.02,y+.22,.025)) for y in np.arange(YW+1.,YW+7,.62)],0)
bm=bmesh.new()
for s in np.arange(7.6,40,.64):
    x,y,a=siding(s); c,d=math.cos(a),math.sin(a); q=[bm.verts.new((x+u*c-v*d,y+u*d+v*c,z)) for z in(-.10,.025) for u,v in((-1.0,-.11),(1.0,-.11),(1.0,.11),(-1.0,.11))]
    for f in((4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)): bm.faces.new([q[k] for k in f])
finish(bm,'bantalan_belok','sleeper',L_,smooth=None)
def rel(bm,P):      # a rail along points: head, web, foot
    prof=[(-.033,.125),(.033,.125),(.033,.095),(.012,.085),(.012,.035),(.055,.022),(-.055,.022),(-.012,.035),(-.012,.085),(-.033,.095)]; R=[]
    for i,p in enumerate(P):
        d=Vector(P[min(i+1,len(P)-1)])-Vector(P[max(i-1,0)]); d.normalize(); r=Vector((d.y,-d.x,0)); R.append([bm.verts.new(Vector(p)+r*u+Vector((0,0,v))) for u,v in prof])
    for a,b in zip(R,R[1:]): [bm.faces.new((a[k],a[(k+1)%10],b[(k+1)%10],b[k])) for k in range(10)]
bm=bmesh.new(); [rel(bm,[(x,y,0) for y in np.linspace(-12,BR,9)]) for x in(-.5335,.5335)]
for o in(-.5335,.5335): rel(bm,[(siding(s)[0]+o*math.cos(siding(s)[2]),siding(s)[1]+o*math.sin(siding(s)[2]),0) for s in np.arange(.6 if o>0 else .2,42,1.1)])
bmesh.ops.recalc_face_normals(bm,faces=bm.faces); finish(bm,'rel_darat','rail',L_,smooth=None)
# ---- the bridge
CER=[(1,39.0,41.0),(-1,48.8,50.8)]      # the bays where one steps aside for a train
rangka(G,L_,BR,END-BR,0,far=(54.,80.),light=True,gaps=CER)
P=[]
for y in np.arange(BR,END-1.2,2.05):
    for x in(-.40,-.13,.14,.41):
        if rng.random()<.10 and 32<y<54: continue
        e=rng.uniform(-.02,.03); P.append(((x-.125,y+e,-.012),(x+.125,y+2.0+e*2,.018+rng.uniform(0,.006))))
many('papan_jembatan',L_,'sleeper',P,.004)
for i,(s,a,b) in enumerate(CER):
    X=lambda u:s*u; lo=lambda u,v:(min(X(u),X(v)),max(X(u),X(v)))
    x0,x1=lo(1.2,2.72); many(f'ceruk_{i}',L_,'sleeper',[((x0,a+k*.255,-.04),(x1,a+k*.255+.235,.012)) for k in range(int((b-a)/.255))]+[((x0,a+.05,-.20),(x1,a+.15,-.05)),((x0,b-.15,-.20),(x1,b-.05,-.05))],.004)
    x0,x1=lo(2.66,2.72); bm=bmesh.new(); [tube(bm,[(X(2.68),y,-.15),(X(2.68),y,1.08)],.022,7) for y in(a+.04,(a+b)/2,b-.04)]; [tube(bm,[(X(2.10),a+.04,h),(X(2.68),a+.04,h),(X(2.68),b-.04,h),(X(2.10),b-.04,h)],.017,7) for h in(.55,1.06)]; finish(bm,f'pagar_ceruk_{i}','rust',L_,smooth=50)
# nobody falls: the edges of the deck and of the bays, felt by the feet only
Z=(0,1.2); e=lambda x0,y0,x1,y1:J['edge'].append([x0,y0,0,x1,y1,1.2])
for s in(-1,1):
    ys=[BR]+[v for S_,a,b in CER if S_==s for v in(a,b)]+[END]
    for a,b in zip(ys[::2],ys[1::2]): e(*sorted((s*1.30,s*1.42)),a,b) if False else e(min(s*1.30,s*1.42),a,max(s*1.30,s*1.42),b)
    for S_,a,b in CER:
        if S_==s: e(min(s*2.52,s*2.64),a,max(s*2.52,s*2.64),b); e(min(s*1.3,s*2.6),a-.12,max(s*1.3,s*2.6),a+.02); e(min(s*1.3,s*2.6),b-.02,max(s*1.3,s*2.6),b+.12)
e(-1.4,57.05,1.4,57.2); e(-9.,BR-.1,-1.4,BR); e(1.4,BR-.1,10.,BR); e(-4.4,-12,-4.2,BR); e(8.6,-12,8.8,BR); e(-4.4,-7.2,-1.3,-7.); e(1.3,-7.2,8.8,-7.)
J['tirai']=[[min(s*2.0,s*2.12),BR,-.5,max(s*2.0,s*2.12),END+2,3.4] for s in(-1,1)]+[[-2.1,BR,3.0,2.1,END+2,3.2],[-1.42,-24,-.1,-1.30,.3,3.4],[1.30,-24,-.1,1.42,.3,3.4]]
J['floor']=[[-12,-14,-.14,12,BR,0],[-1.35,BR,-.14,1.35,END,0]]+[[min(s*1.2,s*2.7),a,-.14,max(s*1.2,s*2.7),b,0] for s,a,b in CER]
# ---- lantern at the torn end: a leaning stake, a storm lantern, the key on its hook
z=L_; LX,LY=-1.02,56.4; bm=bmesh.new(); addbox(bm,(LX-.045,LY+.12,-.3),(LX+.045,LY+.21,1.86),.006); addbox(bm,(LX-.03,LY-.10,1.76),(LX+.03,LY+.16,1.82),.004); finish(bm,'tiang_lentera','sleeper',z)
bm=bmesh.new(); tube(bm,[(LX,LY,1.76),(LX,LY,1.66)],.004,5); lathe(bm,[(.0,0),(.0,.075),(.03,.08),(.05,.055),(.055,.0)],14,tr(LX,LY,1.16)); lathe(bm,[(.0,.05),(.02,.062),(.05,.055),(.09,.03),(.13,.026),(.14,0)],14,tr(LX,LY,1.42)); [tube(bm,[(LX+s*.078,LY,1.18),(LX+s*.082,LY,1.32),(LX+s*.055,LY,1.45)],.006,6) for s in(-1,1)]; tube(bm,[(LX-.05,LY,1.50),(LX-.02,LY,1.64),(LX,LY,1.66),(LX+.02,LY,1.64),(LX+.05,LY,1.50)],.004,5); finish(bm,'lentera_rangka','rust',z,smooth=50)
bm=bmesh.new(); lathe(bm,[(.0,.0),(.0,.018),(.03,.026),(.07,.012),(.10,.0)],12,tr(LX,LY,1.24)); finish(bm,'bola_lentera','lamp_glow',z,smooth=60); J['lamps']['lentera']=[[LX,LY,1.30]]
def key_(bm): lathe(bm,[(-.004,.012),(-.004,.021),(.004,.021),(.004,.012),(-.004,.012)],14,Matrix.Rotation(math.pi/2,4,'X')); tube(bm,[(0,0,-.02),(0,0,-.095)],.005,7); addbox(bm,(0,-.003,-.094),(.026,.003,-.066),.001); tube(bm,[(0,0,.02),(0,0,.075)],.0016,4)
shape('kunci_wesel',dyn('kunci_wesel',(LX,LY-.09,1.68)),'kuningan',key_,50); wall(LX-.07,LY+.08,0,LX+.07,LY+.24,1.9)
# ---- the switch: weights, a lever as tall as a child, two enamel plates, a padlock
WX=2.05; many('wesel_kaki',z,'rust',[((1.72,YW-.42,-.05),(2.38,YW-.34,.09)),((1.72,YW+.34,-.05),(2.38,YW+.42,.09)),((1.80,YW-.45,.09),(1.88,YW+.45,.17)),((2.22,YW-.45,.09),(2.30,YW+.45,.17)),((1.86,YW-.12,.10),(2.24,YW+.12,.42)),((.60,YW-.03,.02),(1.86,YW+.03,.06))],.006)
bm=bmesh.new(); tube(bm,[(2.30,YW-.52,0),(2.30,YW-.52,1.52)],.024,8); tube(bm,[(2.30,YW+.52,0),(2.30,YW+.52,1.52)],.024,8); finish(bm,'wesel_tiang','rust',z,smooth=50)
# a plate faces the player who comes from the engine (looks along +y): its picture faces -y
sign('sign_lurus',.40,.20,tr(2.30,YW+.49,1.36,0,0,0),.006,z); sign('sign_belok',.40,.20,tr(2.30,YW-.55,1.36,0,0,0),.006,z); many('sign_punggung',z,'rust',[((2.30-.205,YW+e+.007,1.36-.105),(2.30+.205,YW+e+.013,1.36+.105)) for e in(.49,-.55)],.0); wall(1.72,YW-.45,0,2.38,YW+.45,.5)
q=dyn('tuas',(WX,YW,.34)); bm=bmesh.new(); tube(bm,[(0,0,0),(0,0,1.02)],.021,9); tube(bm,[(0,0,.86),(0,0,1.05)],.027,10); tube(bm,[(0,.03,.62),(0,.055,.90)],.007,6); finish(bm,'tuas_batang','rust',q,smooth=50); bm=bmesh.new(); lathe(bm,[(-.05,0),(-.05,.13),(.05,.13),(.05,0)],18,Matrix.Translation((.0,.0,.16))@Matrix.Rotation(math.pi/2,4,'Y')); finish(bm,'tuas_beban','merah',q,smooth=40)
q=dyn('gembok',(WX,YW-.145,.40)); bm=bmesh.new(); addbox(bm,(-.032,-.016,-.05),(.032,.016,.005),.004); tube(bm,[(-.02,0,.0),(-.02,0,.03),(0,0,.045),(.02,0,.03),(.02,0,0)],.0055,6); finish(bm,'gembok_badan','kuningan',q,smooth=40)
# ---- Darmin's hut: boards on a brick foot, a door towards the track, a window towards the bridge
z='gardu'; HX,HY,HA,HB,HH=5.6,15.,1.36,1.56,2.45; x0,x1,y0,y1=HX-HA,HX+HA,HY-HB,HY+HB; DO=(HY-.98,HY-.20); WI=(HX-.62,HX+.40)
plane('lantai_gardu',z,'z',.02,1,x0,x1,y0,y1,'wood_dark'); plane('plafon_gardu',z,'z',HH,-1,x0,x1,y0,y1,'wood_dark')
for nm,ax,at,sd,u0,u1,ho in(('kiri','x',x0,1,y0,y1,[(*DO,-1,2.02),(HY+.35,HY+1.15,1.0,1.75)]),('kanan','x',x1,-1,y0,y1,[]),('dekat','y',y0,1,x0,x1,[]),('jauh','y',y1,-1,x0,x1,[(*WI,1.0,1.75)])): plane('gardu_dalam_'+nm,z,ax,at,sd,u0,u1,.02,HH,'wood_paint',ho); plane('gardu_luar_'+nm,L_,ax,at-sd*.09,-sd,u0-.09,u1+.09,-.02,HH+.12,'wood_dark',ho)
many('gardu_kusen',L_,'wood_dark',[((x0-.12,DO[0]-.07,0),(x0+.03,DO[0],2.09)),((x0-.12,DO[1],0),(x0+.03,DO[1]+.07,2.09)),((x0-.12,DO[0]-.07,2.02),(x0+.03,DO[1]+.07,2.10)),((x0-.10,DO[0],-.02),(x0+.02,DO[1],.035))]+[((x0-.12,a,b),(x0+.03,c,d)) for a,b,c,d in((HY+.29,.94,HY+1.21,1.0),(HY+.29,1.75,HY+1.21,1.81),(HY+.29,1.0,HY+.35,1.75),(HY+1.15,1.0,HY+1.21,1.75),(HY+.735,1.0,HY+.765,1.75))]+[((a,y1-.03,b),(c,y1+.12,d)) for a,b,c,d in((WI[0]-.06,.94,WI[1]+.06,1.0),(WI[0]-.06,1.75,WI[1]+.06,1.81),(WI[0]-.06,1.0,WI[0],1.75),(WI[1],1.0,WI[1]+.06,1.75),((WI[0]+WI[1])/2-.015,1.0,(WI[0]+WI[1])/2+.015,1.75))],.004)
wall(x0-.09,y0-.09,0,x0+.02,DO[0],2.6); wall(x0-.09,DO[1],0,x0+.02,y1+.09,2.6); wall(x0-.09,DO[0],2.02,x0+.02,DO[1],2.6); wall(x1-.02,y0-.09,0,x1+.09,y1+.09,2.6); wall(x0,y0-.09,0,x1,y0+.02,2.6); wall(x0,y1-.02,0,x1,y1+.09,2.6); wall(x0,y0,HH,x1,y1,2.7); J['floor'].append([x0,y0,-.1,x1,y1,.02])
bm=bmesh.new()      # the roof: two sheets of iron over a ridge along y
for s in(-1,1):
    n=26; g_=[[bm.verts.new((HX+s*(u*(HA+.42)),y0-.45+(y1-y0+.90)*k/n,HH+.62-u*.62+.018*math.sin(k*math.pi*.99+u))) for k in range(n+1)] for u in(0,.5,1)]
    for a,b in zip(g_,g_[1:]): [bm.faces.new((a[k],a[k+1],b[k+1],b[k]) if s<0 else (a[k],b[k],b[k+1],a[k+1])) for k in range(n)]
finish(bm,'gardu_atap','roof_sheet',L_,smooth=None); many('gardu_reng',L_,'wood_dark',[((x0-.40,y,HH-.02),(x1+.40,y+.06,HH+.06)) for y in(y0-.40,y0+.7,HY,y1-.7,y1+.34)],.004); rect('gardu_gewel',L_,'wood_dark',[((x0-.05,y0-.09,HH),(0,0,.62),(2*HA+.1,0,0),1,1)]) if False else None
bm=bmesh.new()
for y,s in((y0-.085,-1),(y1+.085,1)): v=[bm.verts.new(p) for p in((x0-.3,y,HH+.02),(x1+.3,y,HH+.02),(HX,y,HH+.58))]; bm.faces.new(v if s<0 else v[::-1])
finish(bm,'gardu_gewel','wood_dark',L_,smooth=None); sign('sign_gardu',.62,.206,tr(x0-.13,HY+.02,2.26,0,0,-90),.006,L_); sign('sign_kali',.92,.342,tr(2.62,26.9,1.62,0,0,0),.008,L_); wall(2.14,26.90,0,3.10,26.98,2.); many('tiang_kali',L_,'rust',[((2.24,26.93,0),(2.29,26.98,1.80)),((2.95,26.93,0),(3.00,26.98,1.80))],.004)
z='gardu'; many('meja_gardu',z,'wood_bench',[((x1-.62,HY-.55,.74),(x1-.03,HY+.75,.785)),((x1-.60,HY-.53,0),(x1-.55,HY-.48,.74)),((x1-.60,HY+.68,0),(x1-.55,HY+.73,.74)),((x1-.10,HY-.53,0),(x1-.05,HY-.48,.74)),((x1-.10,HY+.68,0),(x1-.05,HY+.73,.74)),((x1-.60,HY-.53,.60),(x1-.55,HY+.73,.74))],.004); wall(x1-.62,HY-.55,0,x1,HY+.75,.78)
many('dipan',z,'wood_dark',[((x0+.10,y1-.72,.34),(x1-.05,y1-.04,.40)),((x0+.10,y1-.72,0),(x0+.16,y1-.66,.34)),((x1-.12,y1-.72,0),(x1-.06,y1-.66,.34))],.005); many('tikar',z,'carriage_cream',[((x0+.16,y1-.68,.40),(x1-.12,y1-.08,.425))],.01); wall(x0+.10,y1-.72,0,x1,y1,.42)
many('kursi_gardu',z,'wood_bench',[((x1-1.12,HY-.12,.43),(x1-.72,HY+.28,.46)),((x1-1.12,HY-.12,0),(x1-1.08,HY-.08,.92)),((x1-1.12,HY+.24,0),(x1-1.08,HY+.28,.92)),((x1-.76,HY-.12,0),(x1-.72,HY-.08,.43)),((x1-.76,HY+.24,0),(x1-.72,HY+.28,.43)),((x1-1.115,HY-.08,.70),(x1-1.085,HY+.24,.88))],.004); wall(x1-1.12,HY-.12,0,x1-.72,HY+.28,.6)
# telephone on the near wall, its handset hanging down
TX=HX+.35; many('telepon_kotak',z,'wood_dark',[((TX-.12,y0+.02,1.22),(TX+.12,y0+.12,1.60))],.008); bm=bmesh.new(); [lathe(bm,[(0,0),(0,.030),(.018,.026),(.022,0)],14,tr(TX+s*.05,y0+.12,1.54)@Matrix.Rotation(-math.pi/2,4,'X')) for s in(-1,1)]; lathe(bm,[(0,.026),(.03,.018),(.05,.030),(.052,0)],14,tr(TX,y0+.12,1.36)@Matrix.Rotation(-math.pi/2,4,'X')); finish(bm,'telepon_bel','kuningan',z,smooth=50)
q=dyn('gagang',(TX-.15,y0+.10,.78)); bm=bmesh.new(); tube(bm,[(0,0,-.10),(0,0,.09)],.012,8); lathe(bm,[(.08,.0),(.08,.020),(.115,.030),(.118,0)],14); lathe(bm,[(-.13,0),(-.125,.026),(-.10,.020),(-.10,0)],14); finish(bm,'gagang','karet',q,smooth=50); bm=bmesh.new(); tube(bm,[(TX-.12,y0+.09,1.28),(TX-.14,y0+.10,1.10),(TX-.15,y0+.10,.90)],.0035,5); finish(bm,'telepon_kabel','karet',z,smooth=50)
note('catatan_1',(x1-.34,HY+.12,.787),92,.11,.15); cell('baterai_1',(x1-.30,HY+.52,.787)); bm=bmesh.new(); lathe(bm,[(0,0),(0,.033),(.075,.036),(.075,.031),(.006,.028)],14,tr(x1-.20,HY-.32,.786)); finish(bm,'gelas_gardu','porselen',z,smooth=50)
lamp('gardu',z,HX-.20,HY,HH,.10,.15); J['lamps']['gardu']=[[HX-.20,HY,HH-.12]]
bm=bmesh.new(); addbox(bm,(0,-.018,0),(.76,.018,1.96),.004); [addbox(bm,(.03,-.03,h),(.73,-.018,h+.09),.003) for h in(.25,1.0,1.65)]; finish(bm,'pintu_gardu','wood_paint',L_,tr(x0-.09,DO[1]+.02,.02,0,0,100),smooth=40)
# ---- telegraph poles and their wires; tufts of grass; stones
P=[(4.3,-6),(7.9,8.4),(3.5,25.6)]; bm=bmesh.new(); [tube(bm,[(x,y,-.3),(x,y,5.6)],.075,8) for x,y in P]; [addbox(bm,(x-.5,y-.04,5.2),(x+.5,y+.04,5.30),.004) for x,y in P]; finish(bm,'tiang_kawat','sleeper',L_,smooth=50); [wall(x-.09,y-.09,0,x+.09,y+.09,3) for x,y in P]
bm=bmesh.new(); W_=lambda a,b,o:tube(bm,[(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t,5.36-.7*4*t*(1-t)) for t in np.linspace(0,1,9)],.007,4); [W_(a,b,o) for a,b in zip(P,P[1:]) for o in(-.42,.42)]; W_(P[1],(HX,y0),.0); finish(bm,'kawat','cable',L_,smooth=50)
def tufts(n,where):
    V=[];T=[];N=[]
    for _ in range(n):
        x,y=where(); z0=ground_z(x,y) if abs(x)>9 or y>BR else 0.; h=rng.uniform(.22,.62)
        for k in range(8):
            a=rng.uniform(0,2*math.pi); r=rng.uniform(.0,.14); b=(x+r*math.cos(a),y+r*math.sin(a)); w=rng.uniform(.008,.016); l=rng.uniform(.12,.34)*h/.4; d=(math.cos(a),math.sin(a)); s=(-d[1]*w,d[0]*w); i=len(V)
            V+=[(b[0]-s[0],b[1]-s[1],z0-.02),(b[0]+s[0],b[1]+s[1],z0-.02),(b[0]+d[0]*l*.35-s[0]*.8,b[1]+d[1]*l*.35-s[1]*.8,z0+h*.65),(b[0]+d[0]*l*.35+s[0]*.8,b[1]+d[1]*l*.35+s[1]*.8,z0+h*.65),(b[0]+d[0]*l,b[1]+d[1]*l,z0+h*rng.uniform(.75,1.))]; T+=[(i,i+1,i+3),(i,i+3,i+2),(i+2,i+3,i+4)]; N+=[(d[0]*.3,d[1]*.3,.95)]*5
    return np.array(V),np.array(N),np.array(T)
def beside():
    while True:
        x=rng.uniform(-8.8,9.8); y=rng.uniform(-11,BR+6); s=math.hypot(x+RW,y-YW)
        if abs(x)<2.1+.5*rng.random() and y<BR+.3 or abs(s-RW)<1.5 and y>YW or x0-1.1<x<x1+.2 and y0-.4<y<y1+.3 or 1.4<x<4.4 and y0-6<y<y1 or abs(x)<3 and y>BR-1: continue
        return x,y
V,N,T=tufts(620,beside); RAW.append((L_,'rumput_tepi','grass',V,N,V[:,:2]*.3,T))
for i in range(26): x,y=beside(); r=rng.uniform(.05,.17); bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=r); [setattr(v,'co',Vector((v.co.x*1.3+x,v.co.y+y,v.co.z*.7+(ground_z(x,y) if y>BR or abs(x)>9 else 0)))+Vector([rng.uniform(-.2,.2)*r for _ in range(3)])) for v in bm.verts]; finish(bm,f'batu_{i}','ballast',L_,smooth=None)
# ---- the train from outside: engine and one carriage, as things that can move (fronts at y=0, floor 1.25 above the rails)
q=dyn('loko',(0,0,0)); LL=10.4; H1=1.36
many('loko_badan',q,'steel_green',[((-H1,-LL,1.02),(H1,-.55,3.05)),((-H1+.08,-.55,1.02),(H1-.08,-.02,2.02))],.05); many('loko_atap',q,'rust',[((-H1+.10,-LL,3.05),(H1-.10,-.70,3.28)),((-.55,-LL+1,3.28),(.55,-2.6,3.42))],.05); many('loko_strip',q,'carriage_cream',[((-H1-.012,-LL,1.62),(H1+.012,-.56,1.78)),((-H1+.07,-.562,1.62),(H1-.07,-.008,1.78))],.004)
many('loko_kaca',q,'kaca_gelap',[((-1.12,-.560,2.18),(-.10,-.535,2.82)),((.10,-.560,2.18),(1.12,-.535,2.82))]+[((s*H1-.012,-2.0,2.12),(s*H1+.012,-1.0,2.78)) for s in(-1,1)],.0); many('loko_bingkai',q,'karet',[((a-.04,-.553,b-.04),(c+.04,-.528,d)) for a,b,c,d in((-1.12,2.18,-.10,2.18),(-1.12,2.86,-.10,2.86),(.10,2.18,1.12,2.18),(.10,2.86,1.12,2.86))],.0)
many('loko_bemper',q,'merah',[((-1.25,-.02,.74),(1.25,.10,1.02))],.01); bm=bmesh.new(); [lathe(bm,[(0,.05),(.20,.05),(.20,.17),(.24,.16),(.25,0)],18,tr(s*.82,.10,.88)@Matrix.Rotation(-math.pi/2,4,'X')) for s in(-1,1)]; [tube(bm,[(s*.18,.10,.86),(s*.10,.24,.70),(0,.26,.62)],.02,7) for s in(-1,1)]; finish(bm,'loko_penyangga','rust',q,smooth=50)
bm=bmesh.new(); lathe(bm,[(0,.19),(.10,.20),(.12,.165),(.03,.150)],22,tr(0,-.03,1.55)@Matrix.Rotation(-math.pi/2,4,'X')); finish(bm,'lampu_sorot_kap','kuningan',q,smooth=50); bm=bmesh.new(); lathe(bm,[(.055,0),(.055,.158),(.050,.158)],22,tr(0,-.03,1.55)@Matrix.Rotation(-math.pi/2,4,'X')); finish(bm,'bola_sorot','lamp_glow',q,smooth=60)
def roda(bm,ys):
    for y in ys:
        for s in(-1,1): lathe(bm,[(-.06,0),(-.06,.46),(-.03,.50),(.0,.50),(.0,.44),(.035,.43),(.035,.10),(.06,.09),(.06,0)],20,Matrix.Translation((s*.56,y,.56))@Matrix.Rotation(math.pi/2*s,4,'Y'))
bm=bmesh.new(); roda(bm,(-1.6,-3.0,-7.6,-9.0)); finish(bm,'loko_roda','rust',q,smooth=40); many('loko_bogie',q,'karet',[((s*.80-.06,a,.40),(s*.80+.06,b,.86)) for s in(-1,1) for a,b in((-3.7,-.9),(-9.7,-6.9))]+[((-1.05,-LL,.86),(1.05,-.3,1.04))],.01)
many('loko_sisi',q,'karet',[((s*H1-.014,a,1.98),(s*H1+.014,a+.05,2.86)) for s in(-1,1) for g0_ in(-4.6,-6.4,-8.2) for a in np.arange(g0_,g0_+1.12,.14)]+[((s*H1-.010,a,b),(s*H1+.010,c,d)) for s in(-1,1) for a,b,c,d in((-3.10,1.10,-3.07,2.90),(-2.36,1.10,-2.33,2.90),(-3.10,2.88,-2.33,2.91),(-9.9,1.10,-9.87,2.9))],.0); many('loko_kaca_sisi',q,'kaca_gelap',[((s*H1-.012,-2.96,2.12),(s*H1+.012,-2.48,2.74)) for s in(-1,1)],.0); many('loko_pegangan',q,'kuningan',[((s*H1+(-.05 if s<0 else .03),y,1.12),(s*H1+(-.03 if s<0 else .05),y+.02,2.2)) for s in(-1,1) for y in(-3.20,-2.26)]+[((s*H1-.016,-5.9,1.28),(s*H1+.016,-5.0,1.50)) for s in(-1,1)],.0)
many('loko_nomor',q,'kuningan',[((-.30,-.014,1.88),(.30,-.004,2.0))],.0); wall(-1.42,-LL-14,0,1.42,.36,3.4)
q=dyn('gerbong',(0,-LL-.7,0)); LG=11.2; WY=[(-LG+1.1+1.62*k,-LG+1.1+1.62*k+1.0) for k in range(6)]; seg_=[]; prev=-LG
for a,b in WY+[(0,0)]: seg_+= [(prev,a)] if a>prev else []; prev=b
side=[]; DA,DB=-.92,-.18      # the open door, on the side of the platform
for s in(-1,1):
    x_=(s*1.34-.04,s*1.34+.04); side+=[((x_[0],-LG,2.92),(x_[1],0,3.22))]+[((x_[0],a,2.18),(x_[1],b,2.92)) for a,b in(seg_ if s<0 else [q for q in seg_ if q[1]<-.5]+[(-1.0,DA),(DB,0)])]+[((x_[0],a,1.02),(x_[1],b,2.18)) for a,b in([(-LG,0)] if s<0 else [(-LG,DA),(DB,0)])]
many('gerbong_badan',q,'carriage',side+[((-1.38,-LG,1.02),(1.38,-LG+.06,3.4)),((-1.38,-.06,1.02),(1.38,0,3.4)),((-1.38,-LG,1.00),(1.38,0,1.12))],.0); bm=bmesh.new(); A=np.linspace(0,math.pi,9); g_=[[bm.verts.new((1.44*math.cos(a),y,3.20+.42*math.sin(a))) for y in(-LG-.1,-LG/2,.1)] for a in A]; [bm.faces.new((g_[i][j],g_[i][j+1],g_[i+1][j+1],g_[i+1][j])) for i in range(8) for j in range(2)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
if sum(f.normal.z for f in bm.faces)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
finish(bm,'gerbong_atap','rust',q,smooth=60); many('gerbong_strip',q,'carriage_cream',[((s*1.385-.01,-LG,2.02),(s*1.385+.01,0,2.12)) for s in(-1,1)],.0); bm=bmesh.new(); roda(bm,(-1.4,-2.7,-8.5,-9.8)); finish(bm,'gerbong_roda','rust',q,smooth=40); many('gerbong_bogie',q,'karet',[((s*.80-.06,a,.40),(s*.80+.06,b,.86)) for s in(-1,1) for a,b in((-3.4,-.7),(-10.5,-7.8))]+[((-1.05,-LG,.86),(1.05,0,1.0)),((-.2,-.0,.9),(.2,.72,1.1))],.01)
many('gerbong_bangku',q,'wood_bench',[((x-.42,y-.03,1.12),(x+.42,y+.03,2.10)) for y in np.arange(-LG+.9,-1.3,1.62) for x in(-.86,.86)]+[((x-.42,y-.45,1.50),(x+.42,y+.45,1.56)) for y in np.arange(-LG+.9,-1.3,1.62) for x in(-.86,.86)],.0); many('gerbong_kusen',q,'wood_dark',[((1.28,DA-.05,1.10),(1.40,DA,2.96)),((1.28,DB,1.10),(1.40,DB+.05,2.96)),((1.28,DA,2.90),(1.40,DB,2.96))]+[((s*1.34-.055,a-.03,h),(s*1.34+.055,b+.03,h+.04)) for s in(-1,1) for a,b in WY for h in(2.14,2.92)]+[((s*1.34-.05,(a+b)/2-.02,2.18),(s*1.34+.05,(a+b)/2+.02,2.92)) for s in(-1,1) for a,b in WY],.0)
many('gerbong_tangga',q,'rust',[((1.36,DA+.04,.44),(1.62,DB-.04,.48)),((1.36,DA+.04,.78),(1.58,DB-.04,.82))],.0); bm=bmesh.new(); [tube(bm,[(1.40,y,1.20),(1.45,y,1.24),(1.45,y,2.30),(1.40,y,2.34)],.014,7) for y in(DA-.12,DB+.10)]; finish(bm,'gerbong_pegangan','kuningan',q,smooth=50)
bm=bmesh.new()      # what the lit inside looks like from the track: a warm wall behind the heads
for s in(-1,1): v=[bm.verts.new((s*.10,y,h)) for y,h in((-LG+.08,1.2),(-.08,1.2),(-.08,3.5),(-LG+.08,3.5))]; bm.faces.new(v if s>0 else v[::-1])
finish(bm,'bola_jendela','lamp_glow',q,smooth=None,uvoff=False)
q=dyn('papan_tangan',(0,0,0),hidden=True); bm=bmesh.new(); lathe(bm,[(-.004,0),(-.004,.115),(.004,.115),(.004,0)],26,Matrix.Rotation(math.pi/2,4,'X')); finish(bm,'papan_piring','papan_hijau',q,smooth=40); bm=bmesh.new(); tube(bm,[(0,0,-.10),(0,0,-.32)],.012,8); finish(bm,'papan_gagang','wood_bench',q,smooth=50)
# ---- the station master's cap, taken off his figure (it lies beside the book in the last scene)
C_=json.load(open(W+'/lite/build.json')); b_=open(W+'/lite/geo.bin','rb').read(); m_=[m for m in C_['meshes'] if m['group']=='master_head' and m['name']=='chr_flat'][0]; g=lambda r,t:np.frombuffer(b_[r[0]:r[0]+r[1]],t)
V_,N_,T_,I_=g(m_['v'],np.float32).reshape(-1,3),g(m_['n'],np.float32).reshape(-1,3),g(m_['c0'],np.float32).reshape(-1,4),g(m_['i'],np.int32).reshape(-1,3); q=dyn('topi',(0,0,0),hidden=True); up=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)
for nm,cl in(('topi_merah',.34),('topi_emas',.60),('topi_hitam',.012)):
    k=I_[np.all(np.abs(T_[I_][:,:,0]-cl)<.004,1)&np.all(V_[I_][:,:,1]>(1.70 if cl<.02 else 1.6),1)]; u_,i_=np.unique(k,return_inverse=True); RAW.append((q,nm,nm,up(V_[u_])-np.array([0,.12,1.70]),up(N_[u_]),up(V_[u_])[:,:2],i_.reshape(-1,3)[:,::-1]))
# ---- light, air, weather
J['lamps']['sorot']=[[0,.12,1.55]]; J['sorot']=dict(sorot=[27.,6.]); J['segala']=['lentera']; J['tanpa_halo']=[]; J['halo']=dict(sorot=2.6,gardu=1.2,lentera=1.3); J['urutan']=['luar','gardu']; J['zona']=dict(luar=[['sorot',1.],['gardu',.8],['lentera',.55],'langit'],gardu=[['gardu',.8],None,None,'langit'])
J['udara']=dict(luar=[(-9,-7,.15),(9,58.2,3.6),.6],gardu=[(x0+.06,y0+.06,.10),(x1-.06,y1-.06,HH-.08),.27]); J['titik']=.055; J['jarak']={'*luar':1.35,'rangka_dekat':5.,'rangka_jauh':12.,'rel_dekat':2.6,'rel_jauh':12.,'rel_darat':2.0,'bantalan_jauh':9.,'bantalan_dekat':4.,'tiang_kawat':5.,'kawat':12.,'wesel_tiang':3.,'pagar_ceruk_0':3.,'pagar_ceruk_1':3.,'lentera_rangka':3.,'pilar':5.,'pangkal':2.,'tanah_tebing':4.,'tanah_jauh':40.,'bantalan_belok':3.}; J['langit']=[[-12,-14],[12,60]]; J['basah']=1.; J['basah_zona']=dict(gardu=.12); J['sosok']=['peci','topi','pemuda','kerudung','sanggul','nenek']; J['hujan']=6000
J['luar']=[dict(jenis='sungai',ukuran=[300,150],di=[0,112,-9.0])]+[dict(jenis='pohon',ukuran=[90,14],di=[x,-2,5.5],tinggi=h,benih=b) for x,h,b in((-9.5,5.2,.3),(-14,8.5,1.1),(-21,11.,2.3),(11,5.0,.7),(16,8.5,1.7),(24,11.,2.9))]+[dict(jenis='pohon',ukuran=[190,22],di=[0,y,-1.],tinggi=h,benih=b,putar=0.) for y,h,b in((112,11.,3.1),(122,15.,3.7))]+[dict(jenis='pohon',ukuran=[120,14],di=[0,-22,5.5],tinggi=9.,benih=4.1,putar=0.)]
J['tambahan']=[]; J['rumah']=dict(gagang='gardu',catatan_1='gardu',baterai_1='gardu',kunci_wesel='luar',loko='luar',gerbong='luar',tuas='luar',gembok='luar',papan_tangan='luar',topi='luar'); J['height']=[[-20,-20,20,70,0,0]]; J['bahan']=BAHAN; J['ceruk']=CER; simpan('kali')
