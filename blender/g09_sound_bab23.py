"""Game stage 9: sounds of chapters two and three - inside the moving train, wet feet, the ticket punch, the river under the bridge, iron that gives way. -> game/audio/*.wav"""
import os; src=open(os.path.dirname(os.path.abspath(__file__))+'/g08_sound_chapter.py').read(); exec(src[:src.index('# ---- generator')]); rng=np.random.default_rng(63)
n=int(SR*8.4); x=np.arange(n)/SR; rum=lp(rng.standard_normal(n),70)*3.4+lp(rng.standard_normal(n),180)*1.0+.10*bp(rng.standard_normal(n),260,1300)*(1+.4*np.sin(2*np.pi*.6*x)); cl=np.zeros(n)
for b in np.arange(0,8.4,.90):
    for d,g in((0,1),(.11,.85)): s=(lp(N_(.16),420)*np.exp(-X(.16)/.022)*2.6+ring(112,.04,s=.16)*.5)*g; i=int((b+d)*SR); s=s[:max(n-i,0)]; cl[i:i+len(s)]+=s
rat=np.zeros(n)
for t in rng.uniform(0,8.3,26): s=ring(rng.uniform(700,2100),.012,s=.06)*rng.uniform(.03,.12); i=int(t*SR); rat[i:i+len(s)]+=s[:n-i]
save('kereta_dalam',mono(rum*.6+cl*.8+rat,int(SR*7.2)),peak=.62)
for j in range(3):
    m=int(SR*.55); q=np.arange(m)/SR; sl=bp(rng.standard_normal(m),500,3800)*(np.exp(-q/.05)+.7*np.exp(-((q-.17-.02*j)/.05)**2)); dr=put(.55,[(t,np.sin(2*np.pi*(rng.uniform(700,1500)*X(.05)+9*np.exp(-X(.05)/.01)))*np.exp(-X(.05)/.012)*rng.uniform(.1,.35)) for t in rng.uniform(.12,.45,5)]); save(f'dia_basah_{j}',fade(sl*.8+lp(rng.standard_normal(m),160)*np.exp(-q/.05)*3+dr[:m]),peak=.6)
save('lubang',put(.5,[(0,click(900,.006,.5)),(.10,click(2300,.004,.9)),(.103,ring(1650,.02,s=.15)*.5),(.20,click(1100,.005,.4))]),peak=.6)
n=int(SR*8); y=lp(rng.standard_normal(n),520)*(1+.35*curve(n,.5))+.55*bp(rng.standard_normal(n),500,2600)*(1+.5*curve(n,.25))+lp(rng.standard_normal(n),90)*2.4; save('sungai',mono(y,int(SR*7)),peak=.55)
for j in range(2): save(f'besi_{j}',fade(creak(2.6,14+4*j,8+3*j,.8,60+j)*.9+put(2.6,[(.2,ring(86-10*j,.5,s=2.3)*.35),(1.5,ring(131,.4,s=1.)*.25)])[:int(SR*2.6)]),peak=.6)
save('lentera',put(1.2,[(0,creak(.5,30,50,.5,5)*.4),(.3,ring(880,.05,s=.3)*.3),(.52,click(1400,.004,.3))]),peak=.4)
n=int(SR*5); q=np.arange(n)/SR; save('petir',fade(np.tanh((lp(rng.standard_normal(n),130)*4*np.exp(-q/1.4)+lp(rng.standard_normal(n),420)*1.6*np.exp(-((q-.25)/.3)**2))*(1+.6*curve(n,.10)))),peak=.7)
r_=np.random.default_rng(412); n=int(SR*9); y=np.zeros(n)      # before sunrise the rain is over and only crickets are left
for f,g,rate,off in((4310,1.,2.6,.0),(4560,.55,2.1,.31),(4120,.32,3.1,.12),(4870,.22,1.7,.52),(4430,.16,2.35,.77)):
    k=int(round(rate*9)); t=off/rate
    for c in range(k):
        if r_.random()<.12: continue
        for p in range(3 if f!=4870 else 5): i=int((c/k*9+t*.4+p*.026+r_.normal(0,.0015))*SR); m=int(.019*SR); q=(i+np.arange(m))%n; x=np.arange(m)/SR; y[q]+=g*np.sin(np.pi*np.arange(m)/m)**1.4*np.sin(2*np.pi*(f*(1-.02*x/.019))*x)*(.8+.2*p)
bed=mono(bp(r_.standard_normal(n+SR),180,900),n) if False else np.fft.irfft(np.fft.rfft(r_.standard_normal(n))*(lambda f:np.exp(-((np.log(np.maximum(f,1))-np.log(320))/.9)**2))(np.fft.rfftfreq(n,1/SR)),n); save('jangkrik',y*.30/np.abs(y).max()+bed/np.abs(bed).max()*.05,peak=.34)
print('ok')
