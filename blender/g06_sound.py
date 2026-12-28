"""Game stage 6: the film's sounds as separate loops and one-shots, made by the same recipes as s17_sound.py. No samples, no music. -> game/audio/*.wav"""
import numpy as np, os; from scipy.signal import butter,sosfilt,fftconvolve; from scipy.io import wavfile
O=os.path.dirname(os.path.abspath(__file__))+'/../game/audio/'; os.makedirs(O,exist_ok=True); SR=48000; rng=np.random.default_rng(7)
def flt(x,f,k,o=2): return sosfilt(butter(o,f,k,fs=SR,output='sos'),x,axis=0)
bp=lambda x,lo,hi:flt(x,[lo,hi],'band'); lp=lambda x,f:flt(x,f,'low'); hp=lambda x,f:flt(x,f,'high'); pan=lambda p:np.array([np.cos((p+1)*np.pi/4),np.sin((p+1)*np.pi/4)])
def save(n,y,peak=None,loud=None):
    y=np.asarray(y,float)
    if loud is not None: y=y*10**(loud/20)/np.sqrt((y**2).mean()); y=np.tanh(y)
    if peak is not None: y=y*peak/np.abs(y).max()
    # Preserve the field recordings and the RNG sequence of the other cues.
    dither = rng.uniform(-.5, .5, y.shape)
    if n not in ('rain_yard', 'rain_roof'):
        wavfile.write(O+n+'.wav', SR, (np.clip(y,-1,1)*32767+dither).astype(np.int16))
    return y
def loop(y,n):      # the tail melts into the head at equal power, so the join cannot be heard
    f=len(y)-n; k=np.linspace(0,np.pi/2,f)[:,None]; z=y[:n].copy(); z[:f]=y[:f]*np.sin(k)+y[n:n+f]*np.cos(k); return z
L=24*SR; M=L+3*SR; wn=lambda:rng.standard_normal((M,2)); wob=lambda st:np.interp(np.arange(M)/SR,np.arange(0,M/SR+st,st),rng.standard_normal(int(np.ceil((M/SR+st)/st))+1)[:len(np.arange(0,M/SR+st,st))])
# ---- rain: the open yard, and drops on sheet iron
yard=(bp(wn(),500,7500)+.6*lp(wn(),380))*(1+.16*wob(.5)[:,None]); save('rain_yard',loop(yard,L),loud=-23)
kern=[]
for j in range(24): f=rng.uniform(900,4200); n=int(SR*rng.uniform(.006,.022)); x=np.arange(n)/SR; kern.append((np.sin(2*np.pi*f*x)+.5*np.sin(2*np.pi*f*1.83*x+1)+.8*rng.standard_normal(n))*np.exp(-x/(n/SR/4.5)))
roof=np.zeros((M+4000,2))
for a,m,p in zip(rng.integers(0,M,21000),rng.pareto(2.6,21000)*.4+.15,rng.uniform(-.9,.9,21000)): q=kern[rng.integers(24)]; roof[a:a+len(q)]+=q[:,None]*pan(p)*min(m,2.2)
save('rain_roof',loop(bp(roof[:M],420,5200),L),loud=-25); save('rain_inside',loop(lp(bp(roof[:M],200,1500)+.5*lp(yard,420),900),L),loud=-27)
# ---- the room: air and a low pressure; the pressure is its own loop so the game can raise it
save('room_air',loop(lp(wn(),150)*.9+bp(wn(),180,420)*.18,L),loud=-32); t=np.arange(M)/SR
dr=sum(a*np.sin(2*np.pi*f*t+.6*np.sin(2*np.pi*.11*t+q)+q) for f,a,q in ((36.7,1,0),(38.9,.7,1),(55.0,.5,2),(58.3,.42,.7),(77.8,.18,1.9))); save('dread',loop((np.tanh(dr*.6)*(1+.12*np.sin(2*np.pi*.7*t)))[:,None]*[1,.97],L),loud=-22)
bow=sum(a*np.sin(2*np.pi*np.cumsum(f*(1+.0035*wob(.21)))/SR)*(1+.5*wob(.08)) for f,a in ((311,1),(329.6,.8),(622.5,.35),(1108,.16))); save('bow',loop(bow[:,None]*[.7,1],L),loud=-26)
# ---- electricity
n=SR*4; x=np.arange(n)/SR; hum=sum(a*np.sin(2*np.pi*f*x+q) for f,a,q in ((100,1,0),(200,.55,1),(300,.42,2),(400,.2,.4),(600,.16,1.1),(900,.08,.2))); save('hum',np.tanh(hum*1.3),peak=.35)
for j in range(4): n=int(SR*rng.uniform(.05,.11)); x=np.arange(n)/SR; save(f'crackle_{j}',bp(rng.standard_normal(n),1800,9000)*(np.sin(2*np.pi*100*x)>.2)*np.exp(-x/.03)+.12*np.sin(2*np.pi*3100*x)*np.exp(-x/.006),peak=.6)
n=int(SR*.9); x=np.arange(n)/SR; save('filament',(np.sin(2*np.pi*2310*x)+.6*np.sin(2*np.pi*3480*x))*np.exp(-x/.16)*(1-np.exp(-x/.02)),peak=.4)
# ---- boots on soaked tile: heel, roll, forefoot, water squeezed out
def boot(wet,seed):
    r=np.random.default_rng(seed); n=int(SR*.42); x=np.arange(n)/SR; f=r.uniform(64,78); heel=np.sin(2*np.pi*(f*x+14*np.exp(-x/.018)/60))*np.exp(-x/.045)*.9+lp(r.standard_normal(n),900)*np.exp(-x/.013)*1.4+bp(r.standard_normal(n),1500,4200)*np.exp(-x/.004)*.7
    toe=np.zeros(n); d=int(SR*r.uniform(.115,.14)); m=n-d; toe[d:]=lp(r.standard_normal(m),700)*np.exp(-x[:m]/.022)*.65+np.sin(2*np.pi*92*x[:m])*np.exp(-x[:m]/.03)*.25
    sq=bp(r.standard_normal(n),1100,6200)*((1-np.exp(-x/.010))*np.exp(-x/.060)*.55+.40*np.exp(-((x-.16)/.035)**2)); gr=(r.random(n)>.9972)*r.standard_normal(n)*np.exp(-((x-.10)/.07)**2)*3; return (heel+toe+wet*sq+.35*bp(gr,1800,7000))*np.minimum(1,(n-np.arange(n))/(SR*.03))
for j in range(8): save(f'step_wet_{j}',boot(1.0,j),peak=.62); save(f'step_dry_{j}',boot(.28,40+j),peak=.58)
# ---- the switch, the loose cell, somebody else's boots
def click(f,l,g): n=int(SR*.05); x=np.arange(n)/SR; return g*(np.sin(2*np.pi*f*x)*np.exp(-x/l)+.6*np.sin(2*np.pi*f*2.63*x+.6)*np.exp(-x/(l*.5))+.7*rng.standard_normal(n)*np.exp(-x/.0011))
def put(n,ev): y=np.zeros(int(SR*n)); [y.__setitem__(slice(int(t*SR),int(t*SR)+len(s)),y[int(t*SR):int(t*SR)+len(s)]+s[:len(y)-int(t*SR)]) for t,s in ev]; return y
save('switch_on',put(.30,[(.005,click(1650,.0035,.10)),(.021,click(2450,.0045,.20)),(.175,click(1350,.003,.055))]),peak=.6); save('switch_off',put(.22,[(.005,click(1450,.0035,.10)),(.026,click(2050,.0045,.16))]),peak=.5)
for j in range(3): save(f'contact_{j}',click(rng.uniform(2600,4200),.0016,.03),peak=.28)
def far(sd): return lp(boot(.3,sd),1500)
for j in range(3): save(f'his_step_{j}',far(91+j),peak=.6)
n=int(SR*.55); x=np.linspace(0,1,n); save('his_drag',bp(rng.standard_normal(n),260,2400)*np.sin(np.pi*x**.6)**1.3*(1+.5*np.sin(2*np.pi*31*x)),peak=.4)
n=int(SR*1.8); x=np.arange(n)/SR; save('thud',np.sin(2*np.pi*(34*x+3.2*(1-np.exp(-x/.09))))*np.exp(-x/.42)*(1-np.exp(-x/.004)),peak=.85)
def creak(l,f0,f1,seed):
    r=np.random.default_rng(seed); n=int(SR*l); x=np.linspace(0,1,n); rate=np.interp(x,[0,.4,1],[f0,f1,f0*.8])*(1+.12*np.interp(x,np.linspace(0,1,14),r.standard_normal(14))); p=np.diff(np.floor(np.cumsum(rate)/SR),prepend=0)
    return sum(flt(p*(1+.6*r.standard_normal(n)),[f*.94,f*1.06],'band')*a for f,a in ((410,1),(735,.7),(1180,.5),(1890,.3)))*np.sin(np.pi*x)**.4
save('creak_0',creak(.62,46,92,3),peak=.4); save('creak_1',creak(.40,38,60,5),peak=.35)
for j,(l,lo,hi) in enumerate(((.55,500,1700),(.70,350,1300),(.42,900,3000),(.62,600,2300),(.30,1000,3800))): n=int(SR*l); x=np.linspace(0,1,n); save(f'breath_{j}',bp(rng.standard_normal(n),lo,hi)*np.sin(np.pi*x**.7)**1.6,peak=.3)
for j in range(6): l=rng.uniform(.05,.11); n=int(SR*l); x=np.arange(n)/SR; f0=rng.uniform(620,1750); save(f'drop_{j}',np.sin(2*np.pi*np.cumsum(f0*(1+1.1*x/l))/SR)*np.exp(-x/(l*.22))*(1-np.exp(-x/.0012))+.18*rng.standard_normal(n)*np.exp(-x/.004),peak=.5)
r=np.random.default_rng(3); n=int(SR*.9); x=np.arange(n)/SR; save('gate_rattle',sum(np.where(x>d,np.sin(2*np.pi*f*(x-d))*np.exp(-np.maximum(x-d,0)/l),0)*a for f,d,l,a in [(r.uniform(700,4200),r.uniform(0,.45)**1.3,r.uniform(.008,.05),r.uniform(.2,1)) for _ in range(46)]),peak=.6)
F=sorted(os.listdir(O)); w=[f for f in F if f.endswith('.wav')]; print(len(w),'files, MB',round(sum(os.path.getsize(O+f) for f in w)/1e6,1))
for f in ('rain_yard','rain_roof','rain_inside','room_air','dread','bow'):
    _,y=wavfile.read(O+f+'.wav'); y=y/32767; j=np.abs(y[0]-y[-1]).max(); print(f,'peak %.2f rms %.1f dB, step at the join %.4f (typical %.4f)'%(np.abs(y).max(),20*np.log10(np.sqrt((y**2).mean())),j,np.abs(np.diff(y,axis=0)).mean()))
