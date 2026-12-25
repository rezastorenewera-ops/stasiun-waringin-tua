"""Stage 17: soundtrack, synthesised from nothing but noise, sines and the performance's own timing. No samples, no music. -> godot/audio/stasiun_mix.wav (48 kHz stereo)"""
import numpy as np, os; from scipy.signal import butter,sosfilt,fftconvolve; from scipy.io import wavfile
W=os.path.dirname(os.path.abspath(__file__))+'/..'; A=np.load(W+'/work/anim.npz'); T=A['T']; SR=48000; START,END=-6.5,24.5; N=int(SR*(END-START)); rng=np.random.default_rng(7); tt=np.arange(N)/SR+START      # all times are shot times: t=0 is the first frame of the original twelve seconds
def wob(step): g=np.arange(START-1,END+2,step); return np.interp(tt,g,rng.standard_normal(len(g)))
def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),x,axis=0)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x,axis=0)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x,axis=0)
S=lambda x,a,b:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1)); pan=lambda p:np.array([np.cos((p+1)*np.pi/4),np.sin((p+1)*np.pi/4)])
mix=np.zeros((N,2)); send=np.zeros((N,2)); hall=np.zeros((N,2))
def add(b,t,s,p=0.,g=1.,rv=.15,hl=0.):
    i=int((t-START)*SR); s=s[max(0,-i):]; i=max(i,0); n=min(len(s),N-i)
    if n<=0: return
    q=s[:n,None]*pan(p)*g; b[i:i+n]+=q; send[i:i+n]+=q*rv; hall[i:i+n]+=q*hl
env=lambda n,a,d:(1-np.exp(-np.arange(n)/SR/a))*np.exp(-np.arange(n)/SR/d)
# ---- rain: open yard on the left, sheet-iron roof overhead, gutters
wn=lambda:rng.standard_normal((N,2)); yard=bp(wn(),500,7500)*[.9,.45]+.6*lp(wn(),380)*[.8,.5]; slow=1+.16*wob(.5)[:,None]; mix+=.030*yard*slow
roof=np.zeros((N+4000,2)); k=24500; at=rng.integers(0,N,k); am=rng.pareto(2.6,k)*.4+.15; pp=rng.uniform(-.9,.9,k)
kern=[]
for j in range(24):
    f=rng.uniform(900,4200); n=int(SR*rng.uniform(.006,.022)); x=np.arange(n)/SR; kern.append((np.sin(2*np.pi*f*x)+.5*np.sin(2*np.pi*f*1.83*x+1)+.8*rng.standard_normal(n))*np.exp(-x/(n/SR/4.5)))
for a,m,p in zip(at,am,pp): q=kern[rng.integers(24)]; roof[a:a+len(q)]+=q[:,None]*pan(p)*min(m,2.2)
roof=bp(roof[:N],420,5200); mix+=.021*roof; send+=.010*roof
# ---- drips into standing water
def drop(f0,l=.09): n=int(SR*l); x=np.arange(n)/SR; return np.sin(2*np.pi*np.cumsum(f0*(1+1.1*x/l))/SR)*np.exp(-x/(l*.22))*(1-np.exp(-x/.0012))+.18*rng.standard_normal(n)*np.exp(-x/.004)
for t in np.sort(rng.uniform(START,END,88)): add(mix,t,drop(rng.uniform(620,1750),rng.uniform(.05,.11)),rng.uniform(-.8,.8),rng.uniform(.012,.040),.6)
for t in (8.95,10.02,11.18,13.02,15.05,16.72,18.61,20.55,24.18): add(mix,t,drop(840,.12),.25,.030,.2,1.6)         # single drops far inside the hall
# ---- boots on soaked tile: heel, roll, forefoot, water squeezed out; weight taken from the clip
def boot(g,wet=1.,seed=0):
    r=np.random.default_rng(seed); n=int(SR*.42); x=np.arange(n)/SR; f=r.uniform(64,78); heel=np.sin(2*np.pi*(f*x+14*np.exp(-x/.018)/60))*np.exp(-x/.045)*.9+lp(r.standard_normal(n),900)*np.exp(-x/.013)*1.4+bp(r.standard_normal(n),1500,4200)*np.exp(-x/.004)*.7
    toe=np.zeros(n); d=int(SR*r.uniform(.115,.14)); m=n-d; toe[d:]=(lp(r.standard_normal(m),700)*np.exp(-x[:m]/.022)*.65+np.sin(2*np.pi*92*x[:m])*np.exp(-x[:m]/.03)*.25)
    sq=bp(r.standard_normal(n),1100,6200)*((1-np.exp(-x/.010))*np.exp(-x/.060)*.55+.40*np.exp(-((x-.16)/.035)**2)); gr=(r.random(n)>.9972)*r.standard_normal(n)*np.exp(-((x-.10)/.07)**2)*3; return g*(heel+toe+wet*sq+.35*bp(gr,1800,7000))
steps=[]
for s,p in (('L',-.10),('R',.10)):
    c=A['con'+s]; on=T[1:][(c[1:]>.5)&(c[:-1]<=.5)]; steps+=[(t,p) for t in on if t>START-.2]
for j,(t,p) in enumerate(sorted(steps)): g={True:.17,False:.12}[t<4.0]*(.62 if t>4.5 else 1); add(mix,t-.012,boot(g,.95 if t<4.5 else 1.2,j),p,1,.30); print('step %.2f'%t)
# ---- cloth, pack webbing: follows the speed of the arms and the pelvis
nm=[str(n) for n in A['names']]; w=A['Q'][:,nm.index('wrist.R')]; sp=np.linalg.norm(np.gradient(w-A['pel'],1/60,axis=0),axis=1); sp2=np.linalg.norm(np.gradient(A['Q'][:,nm.index('wrist.L')]-A['pel'],1/60,axis=0),axis=1); e=np.interp(tt,T,np.convolve(sp**1.4+.6*sp2**1.4,np.ones(5)/5,'same')); r=bp(rng.standard_normal(N),900,5200)*(1+.7*lp(rng.standard_normal(N),24)*18); mix+=.0125*(r*e)[:,None]*[.62,.78]
for t in [t+.06 for t,_ in steps]+[6.9,7.35,14.2,15.9,21.66,21.8]: n=int(SR*.07); add(mix,t,bp(rng.standard_normal(n),1800,3800)*env(n,.012,.018),.15,.045,.1)
# ---- electricity: tubes hum, the lamp over the door gives up
from re import search; D=eval(search(r'const DOOR := (\[\[.*?\]\])',open(W+'/godot/scripts/director.gd').read()).group(1)); d=np.interp(tt,*np.array(D).T)
hum=sum(a*np.sin(2*np.pi*f*tt+q) for f,a,q in ((100,1,0),(200,.55,1),(300,.42,2),(400,.2,.4),(600,.16,1.1),(900,.08,.2))); hum=np.tanh(hum*1.3); mix+=(.0085*hum*(1-.10*np.abs(np.sin(tt*5.3)))*(.75+.25*S(tt,0,1)))[:,None]*[.5,.9]; mix+=(.0075*hum*d*(1+.4*(rng.standard_normal(N)*.3)))[:,None]*[.8,.7]
dd=np.abs(np.diff(d,prepend=d[0]))*SR; ev=[t for t,_ in D if 5.9<t<7.2]+[8.76,14.16,14.34,14.74]
for t in ev: n=int(SR*rng.uniform(.03,.09)); x=np.arange(n)/SR; z=bp(rng.standard_normal(n),1800,9000)*(np.sin(2*np.pi*100*x)>.2)*np.exp(-x/.03); add(mix,t,z,.08,rng.uniform(.05,.11),.35); add(mix,t,np.sin(2*np.pi*3100*x)*np.exp(-x/.006),.08,.03,.35)
n=int(SR*.8); x=np.arange(n)/SR; add(mix,7.1,(np.sin(2*np.pi*2310*x)+.6*np.sin(2*np.pi*3480*x))*np.exp(-x/.16)*(1-np.exp(-x/.02)),.08,.0055,.5)      # filament ticking as it cools
# ---- the switch: rubber boot, spring over-centre, latch
def click(f,l,g): n=int(SR*.05); x=np.arange(n)/SR; return g*(np.sin(2*np.pi*f*x)*np.exp(-x/l)+.6*np.sin(2*np.pi*f*2.63*x+.6)*np.exp(-x/(l*.5))+.7*rng.standard_normal(n)*np.exp(-x/.0011))
add(mix,7.905,click(1650,.0035,.10),.16,1,.5,.10); add(mix,7.921,click(2450,.0045,.20),.16,1,.6,.16); add(mix,8.075,click(1350,.003,.055),.16,1,.4,.05)
# ---- the cell fails: contacts tick at every dip, the body rattles when it is shaken, two more presses, then it catches
C=eval(search(r'const CELL := (\[\[.*?\]\])',open(W+'/godot/scripts/director.gd').read()).group(1)); c_=np.interp(tt,*np.array(C).T)
for (t0,a),(t1,b) in zip(C[:-1],C[1:]):
    if abs(b-a)>.3: add(mix,t1,click(rng.uniform(2600,4200),.0016,.030*abs(b-a)),.16,1,.4,.05)
def rattle(sd): r=np.random.default_rng(sd); n=int(SR*.10); x=np.arange(n)/SR; return sum(np.where(x>d,np.sin(2*np.pi*f*(x-d))*np.exp(-np.maximum(x-d,0)/.006),0)*a for f,d,a in ((1850,0,1),(2930,.004,.6),(1210,.021,.55),(3900,.026,.3),(1700,.047,.25)))
for j,t in enumerate((14.66,14.77,14.885,15.00)): add(mix,t,rattle(j),.16,(.050,.062,.055,.034)[j],.5,.10)
for t in (15.20,15.47): add(mix,t-.015,click(1650,.0035,.10),.16,1,.5,.12); add(mix,t+.001,click(2450,.0045,.19),.16,1,.6,.18); add(mix,t+.135,click(1350,.003,.055),.16,1,.4,.06)
# ---- somebody else's boots, inside: one while the light is dead, a drag off to the right later
def far(sd): b=boot(1,.3,sd); return lp(b,1500)
add(hall,14.93,far(91),-.10,.10); add(mix,14.93,far(91),-.10,.018); add(hall,19.56,far(92),.55,.12); add(mix,19.56,far(92),.55,.026)
n=int(SR*.42); x=np.linspace(0,1,n); add(hall,19.60,bp(rng.standard_normal(n),260,2400)*np.sin(np.pi*x**.6)**1.3*(1+.5*np.sin(2*np.pi*31*x)),.55,.034); add(hall,21.06,far(93),.15,.06)
# ---- breath, held at the threshold
for t,l,g,lo,hi in ((-4.9,.55,.009,500,1700),(-2.2,.70,.009,350,1300),(.6,.6,.009,500,1700),(13.93,.30,.034,1000,3800),(14.36,.62,.022,600,2300),(15.02,.42,.020,900,3000),(15.84,.80,.020,450,1700),(17.12,.62,.014,500,1900),(18.75,.70,.014,400,1500),(21.53,.27,.052,1100,4200),(22.02,.46,.030,600,2300),(22.52,.40,.030,900,3000),(22.98,.44,.030,600,2300),(23.42,.38,.032,900,3000),(23.84,.40,.030,600,2300),(24.20,.26,.036,1000,3600),(3.7,.55,.010,500,1700),(5.2,.75,.012,350,1300),(8.35,.62,.017,700,2600),(10.98,.38,.026,900,3400)): n=int(SR*l); x=np.linspace(0,1,n); add(mix,t,bp(rng.standard_normal(n),lo,hi)*np.sin(np.pi*x**.7)**1.6,.02,g*1.5,.12)
# ---- the room: air, a low pressure that grows, one floorboard, nobody speaking
air=lp(wn(),150)*.9+bp(wn(),180,420)*.18; mix+=.05*air*S(tt,7.6,10.5)[:,None]; ht=int(SR*1.6); x=np.arange(ht)/SR; thud=np.sin(2*np.pi*(34*x+3.2*(1-np.exp(-x/.09))))*np.exp(-x/.42)*(1-np.exp(-x/.004)); add(mix,21.40,thud,.1,.062,.2,.5)      # the pressure drops out with the light, and returns with him
g=S(tt,6.6,11.7)**1.5*(1-S(tt,13.82,13.90))+.95*S(tt,16.6,21.3)**1.7*(1-S(tt,24.0,24.05)); dr=sum(a*np.sin(2*np.pi*f*tt+.6*np.sin(2*np.pi*.11*tt+q)+q) for f,a,q in ((36.7,1,0),(38.9,.7,1),(55.0,.5,2),(58.3,.42,.7),(77.8,.18,1.9))); mix+=(.040*np.tanh(dr*.6)*g*(1+.12*np.sin(2*np.pi*.7*tt)))[:,None]
bow=np.zeros(N)
for f,a in ((311,1),(329.6,.8),(622.5,.35),(1108,.16)): ph=2*np.pi*np.cumsum(f*(1+.0035*wob(.21)))/SR; bow+=a*np.sin(ph)*(1+.5*wob(.08))
b=(bow*(S(tt,9.7,11.95)**2*(1-.5*S(tt,12.1,13.4))*(1-S(tt,13.82,13.89))+1.25*S(tt,21.38,22.5)**.7*(1-S(tt,24.0,24.04))))[:,None]*[.7,1]; mix+=.0030*b; hall+=.0075*b
def creak(l,f0,f1,seed): r=np.random.default_rng(seed); n=int(SR*l); x=np.linspace(0,1,n); rate=np.interp(x,[0,.4,1],[f0,f1,f0*.8])*(1+.12*np.interp(x,np.linspace(0,1,14),r.standard_normal(14))); p=np.diff(np.floor(np.cumsum(rate)/SR),prepend=0); y=sum(sosfilt(butter(2,[f*.94,f*1.06],'band',fs=SR,output='sos'),p*(1+.6*r.standard_normal(n)))*a for f,a in ((410,1),(860,.8),(1390,.5),(2200,.25))); return y*np.sin(np.pi*x)**.6
add(mix,10.78,creak(.62,46,92,3),.10,.16,.1,2.6); add(mix,11.42,creak(.40,38,60,5),.10,.10,.1,2.4)
# ---- spaces
def ir(rt,hf,seed,pre=.008): r=np.random.default_rng(seed); n=int(SR*rt*1.15); x=np.arange(n)/SR; y=r.standard_normal((n,2))*np.exp(-6.9*x/rt)[:,None]; y=.6*lp(y,hf)+.4*lp(y,hf*.35); y=np.r_[np.zeros((int(SR*pre),2)),y]; return y/np.sqrt((y**2).sum(0))
rv=lambda b,h:np.stack([fftconvolve(b[:,c],h[:,c])[:N] for c in (0,1)],1); mix+=.55*rv(send,ir(.7,5200,1))+.60*rv(hall,ir(2.6,2600,2,.026))
mix=hp(mix,24); fade=S(tt,START,START+.5)*(1-S(tt,END-.10,END-.005)); mix*=fade[:,None]; pk=np.abs(mix).max(); mix*=.89/np.quantile(np.abs(mix),.99995); mix=np.tanh(mix*1.02)*.86
rms=lambda a,b:20*np.log10(np.sqrt((mix[int((a-START)*SR):int((b-START)*SR)]**2).mean())+1e-9); print('peak %.2f'%np.abs(mix).max(),'rms dB per 2 s',[round(float(rms(a,a+2)),1) for a in np.arange(START,END-1.9,2)])
wavfile.write(W+'/godot/audio/stasiun_mix.wav',SR,(mix*32767+rng.uniform(-.5,.5,mix.shape)).astype(np.int16))
