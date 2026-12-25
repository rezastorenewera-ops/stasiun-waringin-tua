"""Pack the CC0 scans for the engine: <n>_col.jpg (as scanned), <n>_nrm.jpg (OpenGL), <n>_rha.jpg (R roughness, G height, B cavity from height)."""
import cv2,json,os,numpy as np; from concurrent.futures import ThreadPoolExecutor
B=os.path.dirname(os.path.abspath(__file__))+'/..'; M=json.load(open(B+'/shared/materials.json')); names=sorted({m['tex'] for m in M.values() if 'tex' in m}); O=B+'/godot/textures/'; means={}
def go(n):
    S=B+f'/source_textures/{n}_'; c=cv2.imread(S+'Diffuse.jpg'); r=cv2.imread(S+'Rough.jpg',0); h=cv2.imread(S+'Displacement.jpg',cv2.IMREAD_ANYDEPTH|cv2.IMREAD_GRAYSCALE).astype(np.float32); h=(h-np.percentile(h,.5))/(np.percentile(h,99.5)-np.percentile(h,.5)); h=np.clip(h,0,1); cav=np.clip(.5+(h-cv2.GaussianBlur(h,(0,0),14,borderType=cv2.BORDER_WRAP if False else cv2.BORDER_REFLECT))*2.2,0,1)
    cv2.imwrite(O+n+'_col.jpg',c,[1,94]); cv2.imwrite(O+n+'_nrm.jpg',cv2.imread(S+'nor_gl.jpg'),[1,95]); cv2.imwrite(O+n+'_rha.jpg',np.stack([cav*255,h*255,r],-1).astype(np.uint8),[1,94]); return n,(((c[::8,::8,::-1]/255.)**2.2).mean((0,1))).tolist()
with ThreadPoolExecutor(4) as ex: means=dict(ex.map(go,names))
json.dump(means,open(B+'/shared/texture_means.json','w'),indent=1); print({k:[round(x,3) for x in v] for k,v in means.items()})
im=[cv2.resize(cv2.imread(O+n+'_col.jpg'),(300,300)) for n in names]; [cv2.putText(i,n[:26],(6,20),0,.55,(0,0,255),2) for i,n in zip(im,names)]; im+=[im[0]*0]*(-len(im)%6); cv2.imwrite('/tmp/w/tex.jpg',np.concatenate([np.concatenate(im[i:i+6],1) for i in range(0,len(im),6)]))
