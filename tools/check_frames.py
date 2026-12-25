"""every frame file must decode completely and none may be missing. args: DIR [FIRST LAST]"""
import sys,os,re,glob; from multiprocessing import Pool; import cv2
def ok(p):
    d=open(p,'rb').read(); i=cv2.imread(p) if d[-12:]==b'\0\0\0\0IEND\xaeB`\x82' else None; return p,(None if i is None else i.shape[:2]),len(d)
if __name__=='__main__':
    P=sorted(glob.glob(sys.argv[1]+'/f*.png')); 
    with Pool(2) as q: R=q.map(ok,P,8)
    bad=[(os.path.basename(p),n) for p,s,n in R if s!=(1080,1920)]; print(sys.argv[1],'files',len(P),'damaged',len(bad),bad[:12])
    if len(sys.argv)>3: h={int(re.findall(r'(\d+)\.png',p)[0]) for p in P}; m=[f for f in range(int(sys.argv[2]),int(sys.argv[3])+1) if f not in h]; print('missing',len(m),m[:12])
