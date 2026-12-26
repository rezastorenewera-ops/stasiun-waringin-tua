"""Game stage 8: the chapter's own sounds - generator, telephone, doors, lever, whistle, the last train, gravel and boards underfoot, and what announces him. Same tools as g06_sound.py: noise and sines only. -> game/audio/*.wav"""
import re, os, numpy as np
src=open(os.path.dirname(os.path.abspath(__file__))+'/g06_sound.py').read(); head=src[:src.index('L=24*SR')].replace('__file__',repr(os.path.abspath(__file__))); exec(head); rng=np.random.default_rng(31)
i=src.index('def boot('); exec(src[i:src.index('\nfor j in range(8)',i)]); i=src.index('def click('); exec(src[i:src.index("save('switch_on'")])
X=lambda s:np.arange(int(SR*s))/SR; N_=lambda s:rng.standard_normal(int(SR*s)); fade=lambda y,a=.004,b=.02:y*np.minimum(1,np.arange(len(y))/(SR*a))*np.minimum(1,(len(y)-np.arange(len(y)))/(SR*b))
def ring(f,l,parts=((1,1,1),(2.76,.5,.6),(5.4,.25,.35),(8.9,.12,.2)),s=None): x=X(s or l*5); return sum(a*np.sin(2*np.pi*f*r*x+r)*np.exp(-x/(l*d)) for r,a,d in parts)
def mono(y,n):      # seamless loop of n samples
    f=len(y)-n; k=np.linspace(0,np.pi/2,f); z=y[:n].copy(); z[:f]=y[:f]*np.sin(k)+y[n:n+f]*np.cos(k); return z
def curve(n,step,lo=-1,hi=1): g=np.arange(0,n/SR+2*step,step); return np.interp(np.arange(n)/SR,g,rng.uniform(lo,hi,len(g)))
def creak(s,f0,f1,rough=.5,seed=0):      # wood or iron that sticks and slips: a train of little knocks through resonances
    r=np.random.default_rng(seed); n=int(SR*s); y=np.zeros(n+4000); t=0; 
    while t<s:
        u=t/s; f=f0+(f1-f0)*u+r.normal(0,(f0+f1)*.06*rough); k=int(t*SR); y[k]+=r.uniform(.5,1)*np.sin(np.pi*min(u*1.15,1))**.5; t+=1/max(f,12)
    q=np.zeros(n+4000); 
    for f,a,d in((430,1,.010),(790,.8,.008),(1430,.55,.006),(2350,.3,.004)): x=X(.05); q+=a*fftconvolve(y,np.sin(2*np.pi*f*x)*np.exp(-x/d))[:n+4000]
    return fade(q[:n])
# ---- generator: the crank, the first shots, running, dying
def shot(g=1.,f=62): x=X(.16); return g*(np.sin(2*np.pi*(f*x+7*np.exp(-x/.012)/60))*np.exp(-x/.035)+.55*lp(rng.standard_normal(len(x)),420)*np.exp(-x/.022)+.18*bp(rng.standard_normal(len(x)),900,3000)*np.exp(-x/.008))
for j in range(4): save(f'engkol_{j}',put(1.25,[(.02+k*.062*(1+.02*k),click(rng.uniform(900,1300),.003,.10)) for k in range(12)]+[(.10,bp(N_(.8),180,900)*np.sin(np.pi*X(.8)/.8)*.16)]+[(.52+.2*k,shot(.35+.25*(j==3))) for k in range(1+j//2)]),peak=.6)
def engine(times,gains,sec):
    y=np.zeros(int(SR*sec)+9000)
    for t,g in zip(times,gains): s=shot(g*rng.uniform(.8,1.),rng.uniform(56,64)); i=int(t*SR); s=s[:len(y)-i]; y[i:i+len(s)]+=s
    return y[:int(SR*sec)]
R=9.0; sec=4.0; tm=np.arange(0,sec+.6,1/R); y=engine(tm,np.where(np.arange(len(tm))%2,.72,1.),sec+.5); x=X(sec+.5); y+=.10*bp(N_(sec+.5),500,2600)*(1+.6*np.sin(2*np.pi*R*x))+.05*np.sin(2*np.pi*100*x); save('genset',mono(y[:len(x)],int(round(sec*R)/R*SR)),peak=.75)
g=np.cumsum(1/np.linspace(3.2,9,26)); save('genset_hidup',fade(engine(g-g[0],np.linspace(.6,1.1,26),4.2),.004,.5),peak=.8); g=np.cumsum(1/np.linspace(9,1.6,20)); save('genset_mati',engine(g-g[0],np.linspace(1,.25,20),5.2),peak=.75)
# ---- the house lamps going out, and coming on
save('padam',put(2.4,[(.0,click(420,.02,.5)),(.004,lp(N_(.5),260)*np.exp(-X(.5)/.09)*2.),(.03,ring(58,.35)*.5),(.06,np.sin(2*np.pi*np.cumsum(100*np.exp(-X(2.)/.9))/SR)*np.exp(-X(2.)/.5)*.25)]),peak=.8); save('saklar',put(.6,[(0,click(520,.012,.5)),(.05,click(1900,.003,.2)),(.01,lp(N_(.3),400)*np.exp(-X(.3)/.04))]),peak=.75)
# ---- telephone: two gongs and a clapper; the voice in it is only the rhythm of one
bell=lambda f:ring(f,.10,((1,1,1),(2.02,.35,.8),(2.9,.5,.5),(4.3,.2,.3)),.35); ev=[]
for a in(.0,1.35): ev+=[(a+k*.0455,bell(1180 if k%2 else 1490)*.5) for k in range(22)]
save('telepon',put(4.0,ev),peak=.62); save('telepon_angkat',put(.6,[(0,click(700,.01,.3)),(.05,click(1500,.004,.2)),(.02,ring(1180,.12)[:int(SR*.5)]*.10),(.22,click(900,.006,.15))]),peak=.5)
n=int(SR*7.5); hiss=bp(rng.standard_normal(n),350,3100)*(.16+.07*curve(n,.05)); syl=np.zeros(n); t=.9
while t<6.3: d=rng.uniform(.09,.22); i=int(t*SR); m=int(d*SR); syl[i:i+m]=np.maximum(syl[i:i+m],np.sin(np.pi*np.arange(m)/m)**.8*rng.uniform(.5,1)); t+=d+rng.choice([.02,.05,.35],p=[.55,.3,.15])
f0=92+9*curve(n,.35)-6*np.arange(n)/n; ph=np.cumsum(f0)/SR; vo=sum(np.sin(2*np.pi*k*ph)/k**.9 for k in range(1,22)); v=sum(bp(vo,a*(1+0),a*1.35)*w*(.5+.5*curve(n,.13,0,1)) for a,w in((420,1.),(980,.8),(2100,.4)))*syl; save('telepon_suara',fade(np.tanh((bp(v,350,2900)*1.3+hiss)*1.6),.01,.05),peak=.42)
n=int(SR*3); x=X(3); save('telepon_putus',(np.sin(2*np.pi*425*x)*((x%.8)<.4)+.05*rng.standard_normal(n)),peak=.16)
# ---- doors, locks, lever, chain, gate
for j,(a,b) in enumerate(((26,60),(48,24),(34,80))): save(f'pintu_{j}',put(2.0,[(0,click(600,.008,.4)),(.03,click(1700,.003,.2)),(.10,creak(1.5,a,b,.6,j)*.9),(1.62,lp(N_(.25),300)*np.exp(-X(.25)/.05)*1.4)]),peak=.55)
save('terkunci',put(.7,[(t,click(f,.006,.4)+0) for t,f in((0,620),(.07,900),(.17,560),(.25,980),(.38,640))]+[(t,lp(N_(.12),500)*np.exp(-X(.12)/.02)) for t in(.0,.17,.38)]),peak=.6)
save('tuas',put(1.6,[(0,creak(.55,40,90,.4,9)*.5),(.52,click(260,.03,1.)),(.525,lp(N_(.5),500)*np.exp(-X(.5)/.05)*2),(.53,ring(196,.22)[:int(SR*1.)]*.6),(.60,click(1200,.004,.3))]),peak=.8)
ch=[(t,ring(rng.uniform(1500,3600),.018,s=.2)*rng.uniform(.3,1)) for t in np.sort(np.r_[rng.uniform(0,.35,14),rng.uniform(.42,.95,26)])]; save('rantai_jatuh',put(1.8,ch+[(.45,lp(N_(.3),700)*np.exp(-X(.3)/.03)*1.5),(.02,click(900,.01,.6))]),peak=.8)
sq=lambda s,f,sd:(lambda x:sum(np.sin(2*np.pi*np.cumsum(f*k*(1+.05*np.interp(x,np.arange(0,s+.2,.12),np.random.default_rng(sd).normal(0,1,len(np.arange(0,s+.2,.12))))))/SR)/k**1.2 for k in(1,2,3,4))*np.sin(np.pi*x/s)**.6)(X(s)); save('gerbang_buka',put(3.4,[(0,click(300,.03,.8)),(.1,sq(2.6,410,3)*.30),(.1,creak(2.7,30,55,.7,4)*.8),(2.9,ring(140,.2)[:int(SR*.45)]*.8)]),peak=.7)
# ---- small things in the hand
save('ambil',fade(bp(N_(.28),700,5200)*np.sin(np.pi*X(.28)/.28)**2),peak=.32); save('kertas',fade(bp(N_(.55),1400,9000)*np.clip(curve(int(SR*.55),.018,-.6,1),0,1)*np.sin(np.pi*X(.55)/.55)),peak=.4)
save('sekring_masuk',put(.6,[(0,ring(2100,.02,s=.15)*.6),(.09,click(1300,.006,.5)),(.10,ring(1750,.03,s=.2)*.5),(.24,click(700,.012,.6))]),peak=.55); save('baterai',put(.5,[(0,click(1900,.003,.3)),(.12,click(1300,.004,.3)),(.27,click(2300,.003,.4))]),peak=.45)
save('kocok',put(1.2,[(.10+k*.092+rng.uniform(-.01,.01),click(rng.uniform(1100,1900),.005,.5)+0) for k in range(10)]+[(.10+k*.092,ring(rng.uniform(1700,3000),.006,s=.06)*.4) for k in range(10)]),peak=.6)
# ---- a guard's whistle with a pea in it
x=X(1.9); tr=.5+.5*np.sin(2*np.pi*34*x+1.5*np.sin(2*np.pi*5*x)); e=np.minimum(1,x/.03)*np.minimum(1,(1.9-x)/.12); p=np.cumsum(2650+140*tr+30*np.sin(2*np.pi*3*x))/SR; save('peluit',e*((np.sin(2*np.pi*p)+.35*np.sin(4*np.pi*p))*(.45+.55*tr)+.16*bp(rng.standard_normal(len(x)),2200,6000)),peak=.5)
# ---- the last train
n=int(SR*6.6); x=np.arange(n)/SR; rum=lp(rng.standard_normal(n),90)*3+lp(rng.standard_normal(n),240)*1.2+.35*bp(rng.standard_normal(n),300,2600); clack=np.zeros(n)
for b in np.arange(0,6.6,.92):
    for d,g in((0,1),(.10,.9),(.44,.8),(.54,.75)): s=(lp(N_(.12),900)*np.exp(-X(.12)/.012)*2.4+ring(310,.03,s=.12)*.7)*g; i=int((b+d)*SR); s=s[:max(n-i,0)]; clack[i:i+len(s)]+=s
save('kereta',mono(rum*.55+clack,int(SR*5.52)),peak=.8); x=X(3.6); horn=sum(a*np.sin(2*np.pi*f*x*(1-.004*np.exp(-x/.2))+q) for f,a,q in((311,1,0),(370,.9,1),(466,.7,2),(622,.5,.4),(933,.3,1.4),(1244,.18,.2))); save('klakson',np.tanh(horn*1.2)*np.minimum(1,x/.12)*np.minimum(1,(3.6-x)/.5)*(1+.05*np.sin(2*np.pi*6*x)),peak=.55)
x=X(5.); save('rem',np.sin(2*np.pi*np.cumsum(2900-300*x/5+20*curve(len(x),.03))/SR)*np.sin(np.pi*x/5)**2*.6+.2*bp(rng.standard_normal(len(x)),2200,5200)*np.sin(np.pi*x/5)**2,peak=.25)
# ---- gravel and boards
for j in range(6):
    r=np.random.default_rng(70+j); n=int(SR*.40); x=np.arange(n)/SR; g=np.zeros(n)
    for t in np.sort(np.r_[r.gamma(2.2,.014,26),.13+r.gamma(2.,.016,20)]):
        i=int(t*SR)
        if i<n-900: f=r.uniform(900,4200); q=np.arange(900)/SR; g[i:i+900]+=r.uniform(.2,1)*np.sin(2*np.pi*f*q)*np.exp(-q/.0022)
    save(f'step_batu_{j}',(g+.5*bp(r.standard_normal(n),700,4200)*(np.exp(-x/.05)+.6*np.exp(-((x-.16)/.04)**2))+.6*lp(r.standard_normal(n),260)*np.exp(-x/.03))*np.minimum(1,(n-np.arange(n))/(SR*.03)),peak=.52)
    b=boot(.10,120+j)*.5; q=ring(r.uniform(88,120),.05,((1,1,1),(2.4,.5,.6),(4.1,.25,.4)),.4); m=min(len(b),len(q)); b[:m]+=q[:m]*1.1; c=creak(.24,60,95,.6,200+j)*.5*(r.random()<.5); b[:len(c)]+=c[:len(b)]; save(f'step_kayu_{j}',b,peak=.6)
# ---- him: keys on a ring, breath, the hand
for j in range(3): save(f'dia_kunci_{j}',put(.8,[(t,ring(rng.uniform(2600,5200),.02,s=.2)*rng.uniform(.2,.8)) for t in np.sort(rng.uniform(0,.5,7+2*j))]),peak=.34)
x=X(1.5); save('dia_napas',(bp(rng.standard_normal(len(x)),260,1500)*np.sin(np.pi*np.clip(x/.8,0,1))**1.5+.8*bp(rng.standard_normal(len(x)),400,2300)*np.sin(np.pi*np.clip((x-.75)/.75,0,1))**1.6),peak=.4)
save('dia_tangkap',put(2.6,[(0,lp(N_(.6),120)*np.exp(-X(.6)/.12)*7),(.0,ring(43,.7,((1,1,1),(1.5,.6,.8),(2.1,.4,.6)),2.4)*1.6),(.02,bp(N_(.25),600,3500)*np.exp(-X(.25)/.05)*.7),(.12,sum(np.sin(2*np.pi*f*X(2.2)+f)*a for f,a in((233,.5),(247,.5),(370,.3),(392,.3)))*np.exp(-X(2.2)/.6)*.35)]),peak=.85)
save('detak',put(1.0,[(.0,np.sin(2*np.pi*52*X(.18))*np.exp(-X(.18)/.045)),(.24,.7*np.sin(2*np.pi*46*X(.18))*np.exp(-X(.18)/.05))]),peak=.7)
# ---- the recording
n=int(SR*4.4); y=.35*bp(rng.standard_normal(n),900,7800)+.3*lp(rng.standard_normal(n),140)+.10*np.sin(2*np.pi*50*np.arange(n)/SR)+(rng.random(n)>.99985)*rng.uniform(-6,6,n); save('pita',mono(y,int(SR*4)),peak=.22); save('rec',np.sin(2*np.pi*1046*X(.14))*np.minimum(1,(.14-X(.14))/.01),peak=.18)
print(len(os.listdir(O)))
