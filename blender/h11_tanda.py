"""Signs of the train and the river on one sheet -> game/lite/textures/signs2_[ab].png, work/dunia/signs2.json"""
import numpy as np, json, os; from PIL import Image; B=os.path.dirname(os.path.abspath(__file__))+'/..'; TX=B+'/godot/textures/'; G=B+'/game/lite/textures/'
SZ=dict(daftar=(600,864),sign_kali=(420,156),sign_gardu=(420,140),sign_rem=(400,200),sign_saklar=(400,200),sign_lurus=(300,150),sign_belok=(300,150),sign_tiga=(420,105),sign_makan=(420,105),sign_kondektur=(420,105),kamar_1=(96,96),kamar_2=(96,96),kamar_3=(96,96),kamar_4=(96,96)); W_,H_=1032,1032; A=np.zeros((1024,1024,4),np.uint8); Bb=np.zeros((1024,1024,4),np.uint8); Bb[...,:2]=128; R={}
def put(n,x,y): w,h=SZ[n]; c,nr,o=[np.asarray(Image.open(TX+n+k).convert('RGB').resize((w,h),Image.LANCZOS)) for k in('_col.png','_nrm.png','_orm.png')]; A[y:y+h,x:x+w]=np.dstack([c,o[...,1]]); Bb[y:y+h,x:x+w]=np.dstack([nr[...,:2],np.full((h,w),128,np.uint8),o[...,0]]); R[n]=(x/1024,y/1024,w/1024,h/1024)
put('daftar',0,0); x,y=608,0
for n in('sign_kali','sign_gardu','sign_tiga','sign_makan','sign_kondektur'): SZ[n]=(412,round(SZ[n][1]*412/420)); put(n,x,y); y+=SZ[n][1]+8
SZ['sign_rem']=SZ['sign_saklar']=(412,206); put('sign_rem',x,y); y+=214; x,y=0,872; SZ['sign_lurus']=SZ['sign_belok']=(280,140)
for n in('sign_lurus','sign_belok'): put(n,x,y); x+=288
SZ['sign_saklar']=(320,140); put('sign_saklar',608-32,y) if 0 else None; put('sign_saklar',608,868) if y+140<=1024 else None
x=932
for k in range(4): SZ[f'kamar_{k+1}']=(44,44); put(f'kamar_{k+1}',976-(k%2)*46,872+(k//2)*48)
Image.fromarray(A).save(G+'signs2_a.png'); Image.fromarray(Bb).save(G+'signs2_b.png'); json.dump(R,open(B+'/work/dunia/signs2.json','w')); print({k:[round(v*1024) for v in r] for k,r in R.items()})
