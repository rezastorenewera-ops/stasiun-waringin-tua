// Small-step XPBD cloth against an animated triangle body. Original solver written for this project.
#include <vector>
#include <cmath>
#include <algorithm>
#include <cstring>
#include <omp.h>
struct V3{float x,y,z;};
static inline V3 operator+(V3 a,V3 b){return{a.x+b.x,a.y+b.y,a.z+b.z};} static inline V3 operator-(V3 a,V3 b){return{a.x-b.x,a.y-b.y,a.z-b.z};} static inline V3 operator*(V3 a,float s){return{a.x*s,a.y*s,a.z*s};}
static inline float dot(V3 a,V3 b){return a.x*b.x+a.y*b.y+a.z*b.z;} static inline V3 cross(V3 a,V3 b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};} static inline float len(V3 a){return std::sqrt(dot(a,a));}
static V3 closest(V3 p,V3 a,V3 b,V3 c,float*u,float*v){ V3 ab=b-a,ac=c-a,ap=p-a; float d1=dot(ab,ap),d2=dot(ac,ap); if(d1<=0&&d2<=0){*u=0;*v=0;return a;} V3 bp=p-b; float d3=dot(ab,bp),d4=dot(ac,bp); if(d3>=0&&d4<=d3){*u=1;*v=0;return b;}
 float vc=d1*d4-d3*d2; if(vc<=0&&d1>=0&&d3<=0){float t=d1/(d1-d3);*u=t;*v=0;return a+ab*t;} V3 cp=p-c; float d5=dot(ab,cp),d6=dot(ac,cp); if(d6>=0&&d5<=d6){*u=0;*v=1;return c;}
 float vb=d5*d2-d1*d6; if(vb<=0&&d2>=0&&d6<=0){float t=d2/(d2-d6);*u=0;*v=t;return a+ac*t;} float va=d3*d6-d5*d4; if(va<=0&&(d4-d3)>=0&&(d5-d6)>=0){float t=(d4-d3)/((d4-d3)+(d5-d6));*u=1-t;*v=t;return b+(c-b)*t;}
 float dn=1/(va+vb+vc); *u=vb*dn; *v=vc*dn; return a+ab*(*u)+ac*(*v);}
struct Hash{ float h; int n; std::vector<int> start,items; std::vector<int> key; int sz; int H(int x,int y,int z)const{unsigned k=(unsigned)(x*92837111)^(unsigned)(y*689287499)^(unsigned)(z*283923481);return k%sz;}
 void build(const std::vector<V3>&p,float hh){h=hh;n=p.size();sz=2*n+1;start.assign(sz+1,0);items.resize(n);key.resize(n);for(int i=0;i<n;i++){key[i]=H((int)floorf(p[i].x/h),(int)floorf(p[i].y/h),(int)floorf(p[i].z/h));start[key[i]]++;} for(int i=0;i<sz;i++)start[i+1]+=start[i]; for(int i=0;i<n;i++)items[--start[key[i]]]=i; }};
extern "C" int simulate(int nv,const float*base /*nf*nv*3 animated pin targets*/,const float*rest,const float*pinw,int nc,const int*ci,const float*cl,const float*cc /*compliance*/,
  int nb,int nt,const int*tri,const float*body /*nf*nb*3*/,int nf,int first,float*out,float dt,int sub,float thick,float mu,float damp,float drag,const float*wind /*nf*3*/,float selfd,const float*selfmask,const float*floorz){
 std::vector<V3> x(nv),pv(nv),v(nv,V3{0,0,0}),fr(nv); const V3*B=(const V3*)base; const V3*Rst=(const V3*)rest; const V3*Bo=(const V3*)body; memcpy(x.data(),B,nv*12); std::vector<float> w(nv); for(int i=0;i<nv;i++)w[i]=pinw[i]>=.999f?0:1;
 const V3 g{0,0,-9.81f}; float h=dt/sub; int maxc=7; std::vector<int> cand(nv*maxc),ncand(nv); std::vector<V3> bn0(nb),bn1(nb); std::vector<int> pairs; Hash hash,sh; int omax=0;
 // vertex normals of quads are approximated through constraint-independent tri list of the body only
 auto normals=[&](const V3*p,std::vector<V3>&n){std::fill(n.begin(),n.end(),V3{0,0,0});for(int t=0;t<nt;t++){int a=tri[3*t],b=tri[3*t+1],c=tri[3*t+2];V3 m=cross(p[b]-p[a],p[c]-p[a]);n[a]=n[a]+m;n[b]=n[b]+m;n[c]=n[c]+m;}for(auto&q:n){float l=len(q);q=q*(1/(l+1e-20f));}};
 std::vector<V3> cen(nt); normals(Bo,bn1); double pinv=0;
 for(int f=1;f<nf;f++){ const V3*b0=Bo+(size_t)(f-1)*nb,*b1=Bo+(size_t)f*nb,*t0=B+(size_t)(f-1)*nv,*t1=B+(size_t)f*nv; bn0.swap(bn1); normals(b1,bn1);
  for(int t=0;t<nt;t++)cen[t]=(b0[tri[3*t]]+b0[tri[3*t+1]]+b0[tri[3*t+2]])*(1/3.f); hash.build(cen,.035f);
  #pragma omp parallel for schedule(dynamic,256)
  for(int i=0;i<nv;i++){ std::pair<float,int> best[64];int k=0; int cx=floorf(x[i].x/.035f),cy=floorf(x[i].y/.035f),cz=floorf(x[i].z/.035f);
   for(int a=-1;a<=1;a++)for(int b=-1;b<=1;b++)for(int c=-1;c<=1;c++){int H=hash.H(cx+a,cy+b,cz+c);for(int s=hash.start[H];s<hash.start[H+1];s++){int t=hash.items[s];V3 d=cen[t]-x[i];float q=dot(d,d);if(q>.04f*.04f)continue; bool dup=false;for(int m=0;m<k;m++)if(best[m].second==t){dup=true;break;} if(dup)continue; if(k<64)best[k++]={q,t};}}
   int m=std::min(k,maxc); std::partial_sort(best,best+m,best+k); ncand[i]=m; float md=1e9; for(int j=0;j<m;j++){int t=best[j].second;cand[i*maxc+j]=t;float a_,b_;V3 q=closest(x[i],b0[tri[3*t]],b0[tri[3*t+1]],b0[tri[3*t+2]],&a_,&b_);md=std::min(md,len(x[i]-q));}
   if(w[i]==0||md>thick+.014f+len(v[i])*dt*.6f)ncand[i]=0; }      // too far to touch the body this frame
  if(selfd>0){ pairs.clear(); sh.build(x,.014f); for(int i=0;i<nv;i++){ if(selfmask[i]<=0)continue; int cx=floorf(x[i].x/.014f),cy=floorf(x[i].y/.014f),cz=floorf(x[i].z/.014f); for(int a=-1;a<=1;a++)for(int b=-1;b<=1;b++)for(int c=-1;c<=1;c++){int H=sh.H(cx+a,cy+b,cz+c);for(int s=sh.start[H];s<sh.start[H+1];s++){int j=sh.items[s];if(j<=i||selfmask[j]<=0)continue;V3 d=x[j]-x[i];if(dot(d,d)>.014f*.014f)continue;V3 r=Rst[j]-Rst[i];if(dot(r,r)<.022f*.022f)continue;pairs.push_back(i);pairs.push_back(j);}} } }
  V3 wd=((const V3*)wind)[f];
  for(int s=0;s<sub;s++){ float u=(s+1)/(float)sub,um=s/(float)sub;
   for(int i=0;i<nv;i++){pv[i]=x[i]; if(w[i]==0){x[i]=t0[i]*(1-u)+t1[i]*u;continue;} V3 rel=v[i]-wd; float k=std::min(1.f,drag*h); v[i]=v[i]+g*h-rel*k; x[i]=x[i]+v[i]*h; }
   for(int i=0;i<nv;i++) if(w[i]>0&&pinw[i]>0){V3 t=t0[i]*(1-u)+t1[i]*u; float k=pinw[i]*pinw[i]; x[i]=x[i]+(t-x[i])*(k*.5f);}
   float ih2=1/(h*h);
   for(int c=0;c<nc;c++){int i=ci[2*c],j=ci[2*c+1];float wi=w[i],wj=w[j];if(wi+wj==0)continue;V3 d=x[i]-x[j];float l=len(d);if(l<1e-9f)continue;float C=l-cl[c];float a=cc[c]*ih2; if(C<0)a*=6; float lam=-C/(wi+wj+a);V3 p=d*(lam/l);x[i]=x[i]+p*wi;x[j]=x[j]-p*wj;}
   if(selfd>0)for(size_t c=0;c<pairs.size();c+=2){int i=pairs[c],j=pairs[c+1];float wi=w[i],wj=w[j];if(wi+wj==0)continue;V3 d=x[i]-x[j];float l=len(d);if(l>=selfd||l<1e-9f)continue;V3 p=d*((selfd-l)/l/(wi+wj)*.8f);x[i]=x[i]+p*wi;x[j]=x[j]-p*wj; V3 ri=x[i]-pv[i],rj=x[j]-pv[j]; V3 m=(ri+rj)*.5f; x[i]=x[i]+(m-ri)*(.2f*wi); x[j]=x[j]+(m-rj)*(.2f*wj);}
   #pragma omp parallel for schedule(static)
   for(int i=0;i<nv;i++){ if(w[i]==0)continue; float bd=1e9;V3 bp{0,0,0},bm{0,0,0},bv{0,0,0};
     for(int j=0;j<ncand[i];j++){int t=cand[i*maxc+j];int A=tri[3*t],Bb=tri[3*t+1],C=tri[3*t+2];V3 a=b0[A]*(1-u)+b1[A]*u,b=b0[Bb]*(1-u)+b1[Bb]*u,c=b0[C]*(1-u)+b1[C]*u;float uu,vv;V3 q=closest(x[i],a,b,c,&uu,&vv);V3 d=x[i]-q;float l=dot(d,d);if(l<bd){bd=l;bp=q;float ww=1-uu-vv;bm=(bn0[A]*ww+bn0[Bb]*uu+bn0[C]*vv)*(1-u)+(bn1[A]*ww+bn1[Bb]*uu+bn1[C]*vv)*u;bv=((b1[A]-b0[A])*ww+(b1[Bb]-b0[Bb])*uu+(b1[C]-b0[C])*vv)*(1.f/sub);}}
     if(bd<1e8){ bm=bm*(1/(len(bm)+1e-12f)); V3 d=x[i]-bp; float sd=dot(d,bm)>=0?std::sqrt(bd):-std::sqrt(bd); if(sd<thick){ V3 nrm=sd>1e-5f&&sd>.3f*thick?d*(1/sd):bm; float pen=thick-sd; if(pen>.004f&&sd<0)pen=std::min(pen,.004f+.25f*pen); x[i]=x[i]+nrm*pen; V3 r=x[i]-pv[i]-bv; V3 tn=r-nrm*dot(r,nrm); float tl=len(tn); if(tl>1e-9f){float k=std::min(1.f,mu*pen/tl); x[i]=x[i]-tn*k;} } }
     if(floorz&&x[i].z<floorz[0]){x[i].z=floorz[0];} }
   float ih=1/h,dk=std::max(0.f,1-damp*h); for(int i=0;i<nv;i++){v[i]=(x[i]-pv[i])*(ih*dk); float l=len(v[i]); if(l>6)v[i]=v[i]*(6/l);} }
  // light laplacian velocity damping over constraints (internal friction of wet cloth)
  if(f>=first)memcpy(out+(size_t)(f-first)*nv*3,x.data(),nv*12); }
 return 0; }
