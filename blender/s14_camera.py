"""Stage 14: operator's camera - shoulder height, over the right shoulder, spring-damped follow, slow push-in, breathing handheld. -> work/camera.npz (Blender axes, 60 Hz)"""
import numpy as np, os; from scipy.ndimage import gaussian_filter1d as gf; W=os.path.dirname(os.path.abspath(__file__))+'/../work'; A=np.load(W+'/anim.npz'); T=A['T']; pel=A['pel']; names=[str(n) for n in A['names']]; Q=A['Q']; n=len(T); dt=1/60; rng=np.random.default_rng(21)
S=lambda t,a,b:(lambda u:u*u*u*(10-15*u+6*u*u))(np.clip((t-a)/(b-a),0,1))
head=Q[:,names.index('head')]; anchor=gf(pel,14,axis=0,mode='nearest'); early=1-S(T,-9.0,-1.0); back=3.55-.35*S(T,1.0,5.2)-1.36*S(T,5.9,11.6)+1.05*early-.16*S(T,12.6,21.2)+.10*S(T,21.55,22.2); side=.50+.48*S(T,5.6,10.4)-.75*early; hz=1.50-.02*S(T,0,4)+.035*S(T,6.5,11.5)+.42*early-.03*S(T,13.9,15.4)+.03*S(T,15.9,17.2)
def follow(x,f,z):
    y=x[0].copy(); v=(x[1]-x[0])/dt; w=2*np.pi*f; o=[y.copy()]
    for i in range(1,len(x)):
        for k in range(4): v=v+(w*w*(x[i]-y)-2*z*w*(v-(x[i]-x[i-1])/dt*.55))*dt/4; y=y+v*dt/4
        o.append(y.copy())
    return np.array(o)
tgt=np.stack([anchor[:,0]*.35+side,anchor[:,1]-back,hz],1); pos=follow(tgt,.62,.95)
def drift(f,amp,seed):       # band-limited operator sway
    r=np.random.default_rng(seed); o=np.zeros(n)
    for k in range(7): fr=f*r.uniform(.5,1.7); o+=np.sin(2*np.pi*fr*T+r.uniform(0,6.28))/np.sqrt(7)*np.sqrt(2)
    return o*amp
walk=1-S(T,4.6,6.2); step=.0032*np.cos(2*np.pi*T*1.78)*walk; pos=pos+np.stack([drift(.45,.0065,1)+.004*np.sin(2*np.pi*T*.89)*walk,drift(.35,.005,2),drift(.55,.0045,3)+step],1)
# look: ahead of the character through the doorway, easing onto the figure
look_a=np.stack([.20+0*T,anchor[:,1]+4.0,1.03+0*T],1); look_b=np.stack([.18-.20*S(T,17.2,18.3)+.42*S(T,18.7,20.2)-.16*S(T,20.9,21.8),9.0+0*T,1.36-.10*S(T,14,15.2)+.10*S(T,15.8,16.8)],1); m=S(T,5.6,10.6)[:,None]; look=follow(look_a*(1-m)+look_b*m,.8,1.)
d=look-pos; d/=np.linalg.norm(d,axis=1,keepdims=True); yaw=np.arctan2(-d[:,0],d[:,1])+np.radians(drift(.5,.16,4)+.05*np.sin(2*np.pi*T*.89+.6)*walk); pitch=np.arcsin(d[:,2])+np.radians(drift(.6,.13,5)+.045*np.cos(2*np.pi*T*1.78+.9)*walk); roll=np.radians(drift(.4,.14,6)); kick=np.where(T>21.52,np.exp(-np.maximum(T-21.52,0)/.32)*np.sin(2*np.pi*2.1*(T-21.52)),0); pitch+=np.radians(.42)*kick; yaw+=np.radians(.20)*kick; fov=41.5-3.0*S(T,6.0,11.8)+1.5*early-2.0*S(T,20.8,24.0)
fig=np.array([.98,9.45,1.4]); focus=np.linalg.norm(head-pos,axis=1); fs=S(T,9.7,10.9); foc=1/((1-fs)/focus+fs/np.linalg.norm(fig-pos,axis=1))
hand=np.linalg.norm(Q[:,names.index('wrist.R')]-pos,axis=1); w1=S(T,13.95,14.5)*(1-S(T,15.95,16.5)); w2=S(T,20.95,21.36); near=np.linalg.norm(np.array([.80,5.30,1.45])-pos,axis=1); foc=1/((1-w1)/foc+w1/hand); foc=1/((1-w2)/foc+w2/near)
# seconds 0-12 stay exactly as first finished
O=np.load(W+'/shot12/camera.npz'); a,b,c=[int(np.argmin(abs(T-t))) for t in (-1.,0.,12.)]; k=int(np.argmin(abs(O['T']+1.)))
def join(x,o): x=x.copy(); w=S(T[a:b],-1,0); w=w[:,None] if x.ndim>1 else w; o=o[k:]; tail=o[c-a]-x[c]; x[a:b]=x[a:b]*(1-w)+o[:b-a]*w; x[b:c+1]=o[b-a:c-a+1]; e=1-S(T[c+1:],12,13.8); x[c+1:]+=(tail*e[:,None] if x.ndim>1 else tail*e); return x
new=dict(pos=pos,yaw=yaw,pitch=pitch,roll=roll,fov=fov,focus=foc); print('camera joins (new minus finished): t=0',(pos[b]-O['pos'][k+b-a]).round(4),'t=12',(pos[c]-O['pos'][k+c-a]).round(4)); pos,yaw,pitch,roll,fov,foc=[join(v,O[q]) for q,v in new.items()]
np.savez(W+'/camera.npz',T=T,pos=pos,yaw=yaw,pitch=pitch,roll=roll,fov=fov,focus=foc); 
for t in (-6.5,-4,-2,0,2,4,6,8,10,12,14,16,18,20,22,24): i=np.argmin(abs(T-t)); v=np.linalg.norm(pos[i]-pos[max(i-1,0)])*60; print(f't={t:5.1f} cam',pos[i].round(2),'pitch %.1f yaw %.1f fov %.1f'%(np.degrees(pitch[i]),np.degrees(yaw[i]),fov[i]),'dist to head %.2f focus %.2f speed %.2f'%(focus[i],foc[i],v))
