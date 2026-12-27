"""Boots on loose corrugated iron: the sheet gives, knocks on the tiles and rings briefly.  Same tools as g06_sound.py. -> game/audio/step_seng_*.wav"""
import os, numpy as np
src=open(os.path.dirname(os.path.abspath(__file__))+'/g06_sound.py').read(); head=src[:src.index('L=24*SR')].replace('__file__',repr(os.path.abspath(__file__))); exec(head); i=src.index('def boot('); exec(src[i:src.index('\nfor j in range(8)',i)])
for j in range(5):
    r=np.random.default_rng(310+j); n=int(SR*.55); x=np.arange(n)/SR; y=np.zeros(n)
    def knock(t,g,bright):      # one blow: many partials that do not belong together, the high ones gone first
        k=int(t*SR); q=x[:n-k]; f=np.sort(np.r_[r.uniform(140,420,4),r.uniform(420,1500,9),r.uniform(1500,4200,9)]); a=r.uniform(.3,1,len(f))*(300/f)**(.55-.25*bright); d=.20*(260/f)**.62
        y[k:]+=g*sum(b*np.sin(2*np.pi*(c*q+.012*c*.02*np.exp(-q/.03))+p)*np.exp(-q/e) for b,c,e,p in zip(a,f,d,r.uniform(0,6,len(f))))*(1-np.exp(-q/.0012))
    knock(.004,1.,.6); knock(.030+r.uniform(0,.012),.45,.3); knock(.125+r.uniform(-.01,.02),.55,.8)
    for t in np.cumsum(r.uniform(.016,.040,5))+.16: knock(t,.12*np.exp(-(t-.16)/.09),1.)      # settles
    b=boot(.25,140+j); m=min(len(b),n); y=y/np.abs(y).max()*.62; y[:m]+=b[:m]*.55; save(f'step_seng_{j}',y*np.minimum(1,(n-np.arange(n))/(SR*.05)),peak=.55)
