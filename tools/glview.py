"""Tiny offscreen OpenGL previewer for posed meshes (diagnostic only)."""
import numpy as np, moderngl
from PIL import Image
_c=None
def ctx():
    global _c
    if _c is None: _c=moderngl.create_context(standalone=True,backend='egl')
    return _c
VS='#version 330\nuniform mat4 mvp;in vec3 p;in vec3 n;in vec3 c;out vec3 N;out vec3 P;out vec3 C;void main(){N=n;P=p;C=c;gl_Position=mvp*vec4(p,1);}'
FS='#version 330\nuniform vec3 eye;in vec3 N;in vec3 P;in vec3 C;out vec4 o;void main(){vec3 n=normalize(N);vec3 v=normalize(eye-P);if(dot(n,v)<0)n=-n;float d=max(dot(n,normalize(vec3(-.5,-.6,.9))),0);float e=max(dot(n,normalize(vec3(.8,.3,.2))),0);float s=pow(max(dot(reflect(-v,n),normalize(vec3(-.5,-.6,.9))),0),24);o=vec4(pow(C*(.16+.75*d+.22*e)+.12*s,vec3(.4545)),1);}'
def tris(F):
    F=np.asarray(F)
    if F.shape[1]==3: return F
    return np.concatenate([F[:,[0,1,2]],F[:,[0,2,3]]])
def normals(V,T):
    n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); N=np.zeros_like(V)
    for k in range(3): np.add.at(N,T[:,k],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
def look(eye,tgt,up=(0,0,1)):
    eye=np.array(eye,float); f=np.array(tgt,float)-eye; f/=np.linalg.norm(f); s=np.cross(f,up); s/=np.linalg.norm(s); u=np.cross(s,f)
    M=np.eye(4); M[0,:3]=s; M[1,:3]=u; M[2,:3]=-f; M[:3,3]=-M[:3,:3]@eye; return M
def persp(fov,a,n=.02,f=80):
    t=1/np.tan(np.radians(fov)/2); return np.array([[t/a,0,0,0],[0,t,0,0],[0,0,(f+n)/(n-f),2*f*n/(n-f)],[0,0,-1,0]])
_fb={}
def render(meshes,eye,tgt,fov=35,size=(480,640),bg=(.33,.36,.4)):
    c=ctx(); w,h=size
    if size not in _fb:
        _fb[size]=(c.framebuffer([c.renderbuffer(size,samples=4)],c.depth_renderbuffer(size,samples=4)),c.framebuffer([c.renderbuffer(size)]))
        if 'pr' not in _fb: _fb['pr']=c.program(vertex_shader=VS,fragment_shader=FS)
    pr=_fb['pr']; ms,fb=_fb[size]; ms.use(); c.enable(moderngl.DEPTH_TEST); ms.clear(*bg)
    M=persp(fov,w/h)@look(eye,tgt); pr['mvp'].write(M.T.astype('f4').tobytes()); pr['eye'].value=tuple(map(float,eye))
    for V,F,col in meshes:
        T=tris(F); N=normals(V,T); C=np.broadcast_to(np.asarray(col,float),V.shape)
        vb=c.buffer(np.hstack([V,N,C]).astype('f4').tobytes()); ib=c.buffer(T.astype('i4').tobytes())
        va=c.vertex_array(pr,[(vb,'3f 3f 3f','p','n','c')],ib); va.render(); va.release(); vb.release(); ib.release()
    c.copy_framebuffer(fb,ms); return Image.frombytes('RGB',size,fb.read(components=3)).transpose(Image.FLIP_TOP_BOTTOM)
def sheet(ims,cols,path):
    w,h=ims[0].size; S=Image.new('RGB',(w*cols,h*((len(ims)+cols-1)//cols)))
    for i,m in enumerate(ims): S.paste(m,((i%cols)*w,(i//cols)*h))
    S.save(path,quality=88)
def cyl(p0,p1,r0,r1=None,n=24):
    r1=r0 if r1 is None else r1; a=(p1-p0)/np.linalg.norm(p1-p0); x=np.cross(a,[1,0,0.3]); x/=np.linalg.norm(x); y=np.cross(a,x); t=np.linspace(0,2*np.pi,n,endpoint=False)
    R=np.outer(np.cos(t),x)+np.outer(np.sin(t),y); V=np.vstack([p0+R*r0,p1+R*r1,p0[None],p1[None]]); F=[]
    for i in range(n):
        j=(i+1)%n; F+=[[i,j,n+j],[i,n+j,n+i],[2*n,j,i],[2*n+1,n+i,n+j]]
    return V,np.array(F)
