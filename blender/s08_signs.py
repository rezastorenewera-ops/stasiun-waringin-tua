"""Stage 8: signage of the fictional halt 'Waringin Tua' - painted, enamelled, printed, then weathered. Original artwork (PIL)."""
import numpy as np, os, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot','textures'); os.makedirs(OUT,exist_ok=True); rng=np.random.default_rng(4)
def F(n,s): return ImageFont.truetype({'b':'/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf','m':'/usr/share/fonts/opentype/inter/InterDisplay-Medium.otf','k':'/usr/share/fonts/opentype/inter/InterDisplay-ExtraBold.otf','l':L,'lb':LB,'s':SE}[n],s)
import glob
def find(p): return glob.glob('/usr/share/fonts/**/'+p,recursive=True)[0]
L,LB,SE=find('LiberationSans-Regular.ttf'),find('LiberationSans-Bold.ttf'),find('LiberationSerif-Bold.ttf')
def noise(w,h,s,o=5,seed=0):
    r=np.random.default_rng(seed); a=np.zeros((h,w),np.float32); amp=1; t=0
    for k in range(o):
        c=max(2,int(s*2**k)); g=r.random((max(2,int(c*h/w)+2),c+2)).astype(np.float32); a+=amp*cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC); t+=amp; amp*=.55
    a/=t; return (a-a.min())/(a.max()-a.min())
def text(d,xy,s,f,fill,an='mm',sp=0,sx=1.):
    if sp==0: d.text(xy,s,font=f,fill=fill,anchor=an); return
    w=sum(d.textlength(c,font=f)+sp for c in s)-sp; x=xy[0]-(w/2 if an[0]=='m' else 0)
    for c in s: d.text((x,xy[1]),c,font=f,fill=fill,anchor='l'+an[1]); x+=d.textlength(c,font=f)+sp
def finish(im,name,rust=.5,chip=.5,streak=.5,rough=.35,metal=0.,seed=0,edge=1.,base=(.105,.048,.026)):
    """im: clean sRGB art -> weathered albedo + ORM-ish (rough in G, metal in B) + height normal"""
    a=(np.asarray(im.convert('RGB')).astype(np.float32)/255)**2.2; h,w=a.shape[:2]; n1=noise(w,h,5,6,seed+1); n2=noise(w,h,22,5,seed+2); yy,xx=np.mgrid[0:h,0:w].astype(np.float32); ed=np.minimum.reduce([xx,yy,w-1-xx,h-1-yy])/min(w,h); e=np.exp(-ed/.05)*edge
    m=np.clip((n1*.62+n2*.38+e*.30-(.86-.32*rust))/.035,0,1); halo=np.clip((cv2.GaussianBlur(m,(0,0),w/110)*1.6),0,1)
    st=np.zeros_like(m); src=cv2.GaussianBlur(m,(0,0),2); acc=np.zeros(w,np.float32); wob=noise(w,h,60,2,seed+3)
    for y in range(h): acc=np.maximum(acc*(1-1.0/(h*.45)),src[y]*(.4+.6*wob[y])); st[y]=acc
    st=cv2.GaussianBlur(st,(0,0),1.2)*streak; g=noise(w,h,9,5,seed+7); grime=np.clip(g*.9-.15,0,1)[...,None]
    a=a*(1-.22*grime)*(.82+.18*noise(w,h,3,3,seed+9)[...,None]); r=np.array(base,np.float32)*(.55+.9*n2[...,None]); stc=np.array([.21,.10,.045],np.float32)
    a=a*(1-.55*st[...,None])+a*stc*2.2*.55*st[...,None]; a=a*(1-.5*halo[...,None])+stc*.8*.5*halo[...,None]*(.5+a); a=a*(1-m[...,None])+r*m[...,None]
    ro=np.clip(rough+.25*g*.6+.45*m+.15*st,0,1); H=-m*1.2-.25*n2*m; H=cv2.GaussianBlur(H.astype(np.float32),(0,0),.8); gx=cv2.Sobel(H,cv2.CV_32F,1,0,ksize=3)/8*w/300; gy=cv2.Sobel(H,cv2.CV_32F,0,1,ksize=3)/8*w/300; N=np.stack([-gx,gy,np.full_like(gx,.6)],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True)
    Image.fromarray((np.clip(a,0,1)**(1/2.2)*255).astype(np.uint8)).save(f'{OUT}/{name}_col.png'); Image.fromarray(np.stack([np.full_like(ro,255),ro*255,(metal*(1-m))*255],-1).astype(np.uint8)).save(f'{OUT}/{name}_orm.png'); Image.fromarray(((N*.5+.5)*255).astype(np.uint8)).save(f'{OUT}/{name}_nrm.png')
W,K,B,G,R,CR=(226,222,208),(24,24,26),(22,46,84),(30,74,56),(150,30,24),(214,204,176)
def panel(w,h,bg,bd=None,b=0,ins=0):
    im=Image.new('RGB',(w,h),bg); d=ImageDraw.Draw(im)
    if bd: d.rounded_rectangle([ins,ins,w-1-ins,h-1-ins],radius=int(h*.05),outline=bd,width=b)
    return im,d
im,d=panel(2048,425,B,W,10,24); text(d,(1024,176),'RUANG TUNGGU',F('lb',206),W,sp=18); text(d,(1024,342),'WAITING ROOM',F('l',74),W,sp=16); finish(im,'sign_ruang',.40,streak=.8,seed=1)
im,d=panel(2048,808,W,K,14,30); text(d,(1024,330),'WARINGIN TUA',F('lb',236),K,sp=6); d.line([(210,520),(1838,520)],fill=K,width=8); text(d,(1024,640),'+ 214 M',F('lb',132),K,sp=8); finish(im,'sign_nama',.60,streak=.9,seed=2)
im,d=panel(1000,1300,W,R,26,26); text(d,(500,250),'DILARANG',F('lb',150),R); text(d,(500,420),'MASUK',F('lb',208),R); d.line([(120,560),(880,560)],fill=R,width=8); text(d,(500,690),'SELAIN PETUGAS',F('lb',84),K); text(d,(500,900),'BANGUNAN',F('l',88),K); text(d,(500,1010),'TIDAK AMAN',F('l',88),K); finish(im,'sign_larang',.55,streak=.8,seed=3)
im,d=panel(1536,439,G,W,9,20); text(d,(768,222),'LOKET',F('lb',270),W,sp=26); finish(im,'sign_loket',.6,streak=.7,seed=4)
im,d=panel(1240,520,B,W,9,20); text(d,(620,262),'JALUR 1',F('lb',250),W,sp=8); finish(im,'sign_jalur',.65,streak=.8,seed=5)
# timetable board, white chalk-paint on black
im,d=panel(2048,1240,(26,28,27),(120,112,92),16,14); text(d,(1024,110),'JADWAL PERJALANAN KERETA',F('lb',86),W,sp=4)
for x,s in ((110,'NO'),(300,'KERETA'),(860,'TUJUAN'),(1450,'DATANG'),(1700,'BERANGKAT')): d.text((x,214),s,font=F('lb',46),fill=(196,170,92),anchor='lm')
rows=[('11','LOKAL','KALI BENING','04.52','04.55'),('14','LOKAL','TEGAL ARUM','06.10','06.14'),('27','CAMPURAN','SUMBER WUNGU','09.33','09.45'),('38','LOKAL','KALI BENING','12.20','12.23'),('41','BARANG','RANDU SARI','15.05','15.40'),('52','LOKAL','TEGAL ARUM','17.48','17.52'),('63','MALAM','SUMBER WUNGU','23.41','23.47')]
for i,r in enumerate(rows):
    y=322+i*118; d.line([(60,y+58),(1988,y+58)],fill=(92,90,82),width=3)
    for x,s in zip((110,300,860,1470,1740),r):
        if i==5 and x>1400: continue
        d.text((x+rng.integers(-3,3),y+rng.integers(-3,3)),s,font=F('l',66),fill=(206,204,192),anchor='lm')
finish(im,'sign_jadwal',.38,streak=.35,rough=.6,seed=6,base=(.12,.075,.045))
# posters: letterpress-style travel poster + notice of closure
im=Image.new('RGB',(920,1320),(196,176,128)); d=ImageDraw.Draw(im); d.rectangle([40,40,880,900],fill=(52,92,96))
for i,(y,c) in enumerate(((430,(206,120,62)),(520,(96,104,72)),(610,(60,82,58)),(700,(38,60,46)))):
    pts=[(40,900)]+[(40+840*t,y-150*np.exp(-((t-.3-.14*i)/.13)**2)-60*np.sin(t*5+i)) for t in np.linspace(0,1,60)]+[(880,900)]; d.polygon(pts,fill=c)
d.ellipse([560,130,700,270],fill=(230,190,110)); d.polygon([(300,900),(620,900),(478,560),(470,560)],fill=(120,96,70))
for t in np.linspace(0,1,14)**.6: y=560+340*t; hw=4+190*t; d.line([(474-hw,y),(474+hw,y)],fill=(60,44,34),width=int(3+9*t))
d.line([(300+34,900),(472,560)],fill=(200,190,170),width=7); d.line([(620-34,900),(476,560)],fill=(200,190,170),width=7)
text(d,(460,1000),'NAIK KERETA',F('k',112),(70,34,26)); text(d,(460,1110),'MENYUSURI LERENG',F('b',66),(70,34,26)); text(d,(460,1210),'Waringin Tua  -  Sumber Wungu',F('m',44),(60,60,52)); finish(im,'poster_a',.36,streak=.5,rough=.75,seed=8,base=(.30,.24,.16))
im=Image.new('RGB',(1000,1400),(206,198,172)); d=ImageDraw.Draw(im); text(d,(500,150),'PENGUMUMAN',F('s',116),K); d.line([(110,240),(890,240)],fill=K,width=6)
for i,s in enumerate(('Terhitung mulai tanggal','1 September 1974','seluruh perjalanan kereta','lintas Waringin Tua','DIHENTIKAN.','','Penumpang dilarang','memasuki bangunan stasiun','setelah matahari terbenam.')): text(d,(500,350+i*86),s,F('s',84 if s.isupper() and s else 62),K)
text(d,(690,1230),'Kepala Stasiun',F('s',48),K); d.line([(560,1330),(840,1330)],fill=K,width=3); xs=np.linspace(560,830,80); d.line([(x,1285+30*np.sin(x*.06)*np.cos(x*.021)) for x in xs],fill=(30,36,90),width=5); finish(im,'poster_b',.34,streak=.5,rough=.78,seed=9,base=(.28,.22,.14))
im=Image.new('RGB',(1024,1024),(222,216,196)); d=ImageDraw.Draw(im); c=512
for i in range(60):
    a=np.radians(i*6); r0=.86 if i%5==0 else .915; w=16 if i%5==0 else 5; d.line([(c+c*r0*np.sin(a),c-c*r0*np.cos(a)),(c+c*.955*np.sin(a),c-c*.955*np.cos(a))],fill=K,width=w)
for i,s in enumerate(('XII','I','II','III','IIII','V','VI','VII','VIII','IX','X','XI')): a=np.radians(i*30); d.text((c+c*.70*np.sin(a),c-c*.70*np.cos(a)),s,font=F('s',104),fill=K,anchor='mm')
text(d,(c,c*.72),'WARINGIN TUA',F('s',34),K)
def hand(deg,l,w): a=np.radians(deg); s,co=np.sin(a),-np.cos(a); p=np.array([co,-s]); d.polygon([tuple(np.array([c,c])-np.array([s,co])*60+p*w),tuple(np.array([c,c])+np.array([s,co])*l*.75+p*w*1.1),tuple(np.array([c,c])+np.array([s,co])*l),tuple(np.array([c,c])+np.array([s,co])*l*.75-p*w*1.1),tuple(np.array([c,c])-np.array([s,co])*60-p*w)],fill=K)
hand((11+47/60)*30,250,15); hand(47*6,400,10); d.ellipse([c-26,c-26,c+26,c+26],fill=K); finish(im,'clock_face',.30,streak=.4,rough=.25,seed=10,edge=.6)

# ---- the game's own rooms
im,d=panel(1300,420,B,W,9,20); text(d,(650,150),'KEPALA STASIUN',F('lb',132),W,sp=4); text(d,(650,300),'KETUK SEBELUM MASUK',F('l',74),W,sp=4); finish(im,'sign_kantor',.45,streak=.6,seed=21)
im,d=panel(840,1040,(214,176,40),K,20,22); d.polygon([(420,90),(690,560),(150,560)],outline=K,width=26,fill=(214,176,40)); d.polygon([(440,190),(350,380),(415,380),(380,520),(500,320),(432,320),(478,190)],fill=K); text(d,(420,690),'AWAS',F('lb',150),K,sp=8); text(d,(420,820),'TEGANGAN TINGGI',F('lb',74),K); text(d,(420,930),'RUANG GENSET',F('l',74),K); finish(im,'sign_genset',.55,streak=.8,seed=22)
im,d=panel(1700,1050,(196,186,150),(70,50,34),30,0); text(d,(850,110),'LINTAS WARINGIN TUA',F('s',84),(60,44,30)); pts=[(170,760),(420,640),(700,700),(960,520),(1230,560),(1540,330)]; d.line(pts,fill=(70,50,40),width=12)
for (x,y),s in zip(pts,('RANDU SARI','KALI BENING','TEGAL ARUM','WARINGIN TUA','ALAS PURWA','SUMBER WUNGU')): d.ellipse([x-20,y-20,x+20,y+20],fill=(150,30,24) if s=='WARINGIN TUA' else (60,44,30)); text(d,(x,y+62),s,F('lb',40),(60,44,30))
d.line([(60,900),(500,860),(900,930),(1400,800),(1650,830)],fill=(96,120,130),width=16); text(d,(1200,900),'KALI LIRANG',F('l',40),(70,96,110)); finish(im,'peta_jalur',.40,streak=.5,rough=.7,seed=23,base=(.24,.18,.11))
im=Image.new('RGB',(680,1000),(216,206,178)); d=ImageDraw.Draw(im); d.rectangle([0,0,680,250],fill=(120,34,28)); text(d,(340,90),'AGUSTUS',F('lb',104),(230,220,190)); text(d,(340,190),'1974',F('lb',74),(230,220,190))
for i,s in enumerate('MSSRKJS'): text(d,(80+i*88,320),s,F('lb',50),R if i==0 else K)
for n in range(31): c=(4+n)%7; r=(4+n)//7; x,y=80+c*88,410+r*92; text(d,(x,y),str(n+1),F('l',50),R if c==0 else K)
[d.line([(80+((4+n)%7)*88-30,410+((4+n)//7)*92-30),(80+((4+n)%7)*88+30,410+((4+n)//7)*92+30)],fill=(40,40,120),width=6) for n in range(30)]; x,y=80+((4+30)%7)*88,410+((4+30)//7)*92; d.ellipse([x-42,y-42,x+42,y+42],outline=(170,20,20),width=8); finish(im,'kalender',.30,streak=.4,rough=.8,seed=24,base=(.28,.22,.14))

# ---- the train and the river (chapters two and three)
im=Image.new('RGB',(1000,1440),(206,196,164)); d=ImageDraw.Draw(im); text(d,(500,80),'DAFTAR PENUMPANG',F('s',74),K); text(d,(500,156),'KA 63   31 Agustus 1974',F('s',44),K); d.line([(60,205),(940,205)],fill=K,width=5); r_=np.random.default_rng(63); A_=['Sar','Kar','Pon','Wag','Tuk','Mar','Sum','Su','Dar','Par','Sam','Rat','Was','Jum','Nga','Leg']; Z_=['ti','no','man','iyem','jo','mi','din','sih','to','min','nah','yo']
for n in range(63):
    c,r=n//21,n%21; x,y=70+c*300,252+r*52; last=n==62; nm='Karsa, kondektur' if last else A_[int(r_.integers(16))]+Z_[int(r_.integers(12))]; text(d,(x,y),f'{n+1}. {nm}',F('l',33),K,'lm')
    if not last: d.line([(x-34,y),(x-26,y+10),(x-10,y-14)],fill=(40,44,120),width=5)
    else: d.line([(x-6,y+2),(x+262,y-3)],fill=(150,24,20),width=6); d.line([(x+4,y+8),(x+255,y+2)],fill=(150,24,20),width=4)
text(d,(640,1372),'digantikan cucunya',F('s',46),(30,30,96)); d.line([(660,1400),(655,1428)],fill=(30,30,96),width=5); finish(im,'daftar',.22,streak=.5,rough=.75,seed=31,base=(.26,.20,.13))
def plat(name,l1,l2,bg,fg,seed,w=1024,h=256,f1=130,f2=0,rust=.4):
    im,d=panel(w,h,bg,fg,7,14); text(d,(w/2,h/2 if not l2 else h*.36),l1,F('lb',f1),fg,sp=6)
    if l2: text(d,(w/2,h*.74),l2,F('l' if f2<100 else 'lb',f2),fg,sp=3)
    finish(im,name,rust,streak=.6,seed=seed)
plat('sign_tiga','KA 63  KELAS TIGA','',B,W,32,f1=82); plat('sign_makan','KERETA MAKAN','',G,W,33,f1=108); plat('sign_saklar','DEPAN      DAPUR','LAMPU',W,K,34,1024,512,96,72,.3); plat('sign_kondektur','KONDEKTUR','',B,W,35,f1=128)
for k in range(4): plat(f'kamar_{k+1}',str(k+1),'',W,K,36+k,256,256,190,0,.3)
plat('sign_rem','REM TANGAN','PUTAR TIGA KALI',R,W,41,1024,512,112,84,.3); plat('sign_kali','KALI LAWANG','JEMBATAN 63 M',W,K,42,1400,520,170,96,.6); plat('sign_gardu','GARDU JEMBATAN','DILARANG MASUK',B,W,43,1200,400,118,64,.5); plat('sign_lurus','LURUS','JEMBATAN',W,K,44,800,400,140,96,.5); plat('sign_belok','BELOK','WARINGIN TUA',W,K,45,800,400,140,88,.5)
