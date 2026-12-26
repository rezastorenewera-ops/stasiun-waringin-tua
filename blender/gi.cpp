// Irradiance volume baker: multi-bounce diffuse path tracing with next-event estimation, one channel per light group. Written for this project.
#include <vector>
#include <cmath>
#include <algorithm>
#include <cstdint>
#include <cstring>
#include <omp.h>
struct V{float x,y,z;}; static V operator+(V a,V b){return{a.x+b.x,a.y+b.y,a.z+b.z};} static V operator-(V a,V b){return{a.x-b.x,a.y-b.y,a.z-b.z};} static V operator*(V a,float s){return{a.x*s,a.y*s,a.z*s};} static float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} static V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};} static V nrm(V a){return a*(1/std::sqrt(dot(a,a)+1e-30f));}
struct Node{V lo,hi;int l,n;}; static std::vector<Node> N; static std::vector<int> I; static std::vector<V> A,E1,E2,G; static std::vector<float> R; static std::vector<V> C;
static void bb(V&l,V&h,V p){l={std::min(l.x,p.x),std::min(l.y,p.y),std::min(l.z,p.z)};h={std::max(h.x,p.x),std::max(h.y,p.y),std::max(h.z,p.z)};}
static float ar(V l,V h){V d=h-l;return d.x<0?0:d.x*d.y+d.y*d.z+d.z*d.x;}
static void build(int id,int s,int e){ V l{1e9,1e9,1e9},h{-1e9,-1e9,-1e9},cl=l,ch=h; for(int i=s;i<e;i++){int t=I[i];V a=A[t],b=a+E1[t],c=a+E2[t];bb(l,h,a);bb(l,h,b);bb(l,h,c);bb(cl,ch,C[t]);} N[id].lo=l;N[id].hi=h; if(e-s<=4){N[id].l=s;N[id].n=e-s;return;}
 float best=1e30;int bx=-1,bs=0;const int B=16; for(int k=0;k<3;k++){float lo=(&cl.x)[k],w=(&ch.x)[k]-lo;if(w<1e-6)continue;V bl[B],bh[B];int bn[B]={0};for(int i=0;i<B;i++){bl[i]={1e9,1e9,1e9};bh[i]={-1e9,-1e9,-1e9};} for(int i=s;i<e;i++){int t=I[i];int b=std::min(B-1,(int)(((&C[t].x)[k]-lo)/w*B));bn[b]++;V a=A[t];bb(bl[b],bh[b],a);bb(bl[b],bh[b],a+E1[t]);bb(bl[b],bh[b],a+E2[t]);}
  float la[B];V q{1e9,1e9,1e9},r{-1e9,-1e9,-1e9};int c=0;for(int i=0;i<B-1;i++){if(bn[i]){bb(q,r,bl[i]);bb(q,r,bh[i]);}c+=bn[i];la[i]=ar(q,r)*c;} q={1e9,1e9,1e9};r={-1e9,-1e9,-1e9};c=0;for(int i=B-1;i>0;i--){if(bn[i]){bb(q,r,bl[i]);bb(q,r,bh[i]);}c+=bn[i];float f=la[i-1]+ar(q,r)*c;if(f<best){best=f;bx=k;bs=i;}}}
 int m; if(bx<0)m=(s+e)/2; else{float lo=(&cl.x)[bx],w=(&ch.x)[bx]-lo;m=std::partition(I.begin()+s,I.begin()+e,[&](int t){return std::min(B-1,(int)(((&C[t].x)[bx]-lo)/w*B))<bs;})-I.begin();if(m==s||m==e)m=(s+e)/2;}
 int L=N.size();N.push_back({});N.push_back({});N[id].l=L;N[id].n=0;build(L,s,m);build(L+1,m,e);}
static bool trace(V o,V d,float tm,int*hit,float*th,bool any){ int st[64],sp=0;st[sp++]=0;V iv{1/d.x,1/d.y,1/d.z};float best=tm;int bt=-1; while(sp){Node&n=N[st[--sp]];float a=(n.lo.x-o.x)*iv.x,b=(n.hi.x-o.x)*iv.x,t0=std::min(a,b),t1=std::max(a,b);a=(n.lo.y-o.y)*iv.y;b=(n.hi.y-o.y)*iv.y;t0=std::max(t0,std::min(a,b));t1=std::min(t1,std::max(a,b));a=(n.lo.z-o.z)*iv.z;b=(n.hi.z-o.z)*iv.z;t0=std::max(t0,std::min(a,b));t1=std::min(t1,std::max(a,b)); if(t1<std::max(t0,0.f)||t0>best)continue;
  if(n.n){for(int i=n.l;i<n.l+n.n;i++){int t=I[i];V p=cross(d,E2[t]);float D=dot(E1[t],p);if(std::fabs(D)<1e-12f)continue;D=1/D;V s=o-A[t];float u=dot(s,p)*D;if(u<0||u>1)continue;V q=cross(s,E1[t]);float v=dot(d,q)*D;if(v<0||u+v>1)continue;float k=dot(E2[t],q)*D;if(k>1e-4f&&k<best){best=k;bt=t;if(any)return true;}}} else{ V c0=(N[n.l].lo+N[n.l].hi)*.5f,c1=(N[n.l+1].lo+N[n.l+1].hi)*.5f; if(dot(c0-c1,d)<0){st[sp++]=n.l+1;st[sp++]=n.l;}else{st[sp++]=n.l;st[sp++]=n.l+1;}} }
 *hit=bt;*th=best;return bt>=0;}
struct Rng{uint64_t s;float f(){s^=s<<13;s^=s>>7;s^=s<<17;return ((s*2685821657736338717ull)>>40)*(1.f/16777216.f);}};
// lights: rows of [group, ax,ay,az, bx,by,bz, cosOuter, cosInner, weight]  (segment a-b emitting downwards inside the cone; cosOuter<=-1 = isotropic)
extern "C" int bake(int nt,const float*tri,const float*alb,int nl,const float*L,int np,const float*P,int rays,int depth,float*out/*np*4*4*/,float*back/*np*/,float*dist){
 A.resize(nt);E1.resize(nt);E2.resize(nt);G.resize(nt);C.resize(nt);I.resize(nt);R.assign(alb,alb+nt);N.clear();N.reserve(2*nt+4);for(int t=0;t<nt;t++){const V*q=(const V*)(tri+9*t);A[t]=q[0];E1[t]=q[1]-q[0];E2[t]=q[2]-q[0];G[t]=nrm(cross(E1[t],E2[t]));C[t]=(q[0]+q[1]+q[2])*(1/3.f);I[t]=t;}N.push_back({});build(0,0,nt);
 #pragma omp parallel for schedule(dynamic,64)
 for(int i=0;i<np;i++){Rng g{(uint64_t)i*7919+1234567ull};for(int k=0;k<5;k++)g.f();V p0=((const V*)P)[i];float acc[16]={0};int bk=0;float dd=0;int nh=0; float o1=g.f(),o2=g.f();
  for(int r=0;r<rays;r++){float z=1-2*std::fmod((r+o1)/rays,1.f),ph=6.2831853f*std::fmod(r*.61803399f+o2,1.f),s=std::sqrt(std::max(0.f,1-z*z));V d0{s*std::cos(ph),s*std::sin(ph),z},d=d0,o=p0;float T=1,rad[4]={0,0,0,0};
   for(int b=0;b<depth;b++){int h;float t;if(!trace(o,d,200,&h,&t,false)){ if(d.z>-.05f)rad[3]+=T*(.35f+.65f*std::max(0.f,d.z)); break;} V n=G[h];if(dot(n,d)>0){n=n*-1;if(b==0)bk++;} if(b==0){dd+=t;nh++;} V x=o+d*t+n*.004f;T*=R[h];
     for(int l=0;l<nl;l++){const float*q=L+10*l;float u=g.f();V lp{q[1]+(q[4]-q[1])*u,q[2]+(q[5]-q[2])*u,q[3]+(q[6]-q[3])*u};V w=lp-x;float d2=dot(w,w),dl=std::sqrt(d2);w=w*(1/dl);float c=dot(n,w);if(c<=0)continue;float co=w.z,e=1,ca=q[7],cb=q[8];if(ca>2){co=-w.y;ca-=4;cb-=4;}if(q[7]>-1){e=(co-ca)/(cb-ca);e=std::min(1.f,std::max(0.f,e));e=e*e*(3-2*e);if(e<=0)continue;} int hh;float tt;if(trace(x,w,dl-.06f,&hh,&tt,true))continue;rad[(int)q[0]]+=T*q[9]*e*c/std::max(d2,.02f);}
     float u1=g.f(),u2=6.2831853f*g.f(),rr=std::sqrt(u1);V a=std::fabs(n.x)>.9f?V{0,1,0}:V{1,0,0};V tx=nrm(cross(a,n)),ty=cross(n,tx);d=nrm(tx*(rr*std::cos(u2))+ty*(rr*std::sin(u2))+n*std::sqrt(1-u1));o=x;}
   for(int c=0;c<4;c++){acc[c*4]+=rad[c];acc[c*4+1]+=rad[c]*d0.x;acc[c*4+2]+=rad[c]*d0.y;acc[c*4+3]+=rad[c]*d0.z;}}
  for(int k=0;k<16;k++)out[i*16+k]=acc[k]/rays;back[i]=bk/(float)rays;dist[i]=nh?dd/nh:99;}
 return N.size();}
extern "C" void cast(int n,const float*O,const float*D,float tm,float*T,int*hit){
 #pragma omp parallel for schedule(dynamic,256)
 for(int i=0;i<n;i++){int h;float t;T[i]=trace(((const V*)O)[i],nrm(((const V*)D)[i]),tm,&h,&t,false)?t:-1;hit[i]=T[i]<0?-1:h;}}
extern "C" void setup(int nt,const float*tri){A.resize(nt);E1.resize(nt);E2.resize(nt);G.resize(nt);C.resize(nt);I.resize(nt);N.clear();N.reserve(2*nt+4);for(int t=0;t<nt;t++){const V*q=(const V*)(tri+9*t);A[t]=q[0];E1[t]=q[1]-q[0];E2[t]=q[2]-q[0];G[t]=nrm(cross(E1[t],E2[t]));C[t]=(q[0]+q[1]+q[2])*(1/3.f);I[t]=t;}N.push_back({});build(0,0,nt);}
