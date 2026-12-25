"""Fetch CC0 surface scans from Poly Haven. usage: fetch_ph.py OUTDIR RES MAPS name...   MAPS e.g. Diffuse,nor_gl,Rough,Displacement,AO"""
import sys, json, os, urllib.request, concurrent.futures as cf
out,res,maps=sys.argv[1],sys.argv[2],sys.argv[3].split(',')
UA={'User-Agent':'texture-fetch/1.0'}
def get(u):
    for k in range(4):
        try: return urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
        except Exception as e: err=e
    raise err
def one(n):
    try:
        f=json.loads(get('https://api.polyhaven.com/files/'+n))
        for m in maps:
            key=next((k for k in f if k.lower()==m.lower()),None)
            if not key: print('no',m,n,list(f)); continue
            r=f[key].get(res) or f[key]['1k']; url=(r.get('jpg') or r.get('png'))['url']
            p=f'{out}/{n}_{m}.jpg'
            if not os.path.exists(p): open(p,'wb').write(get(url))
        return n
    except Exception as e: return f'FAIL {n} {e}'
os.makedirs(out,exist_ok=True)
with cf.ThreadPoolExecutor(6) as ex:
    for r in ex.map(one,sys.argv[4:]): 
        if r.startswith('FAIL'): print(r)
