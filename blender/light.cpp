// Light baker of the game: direct + bounced light per lamp group at surface points. Built on the film's tracer.
#include "gi.cpp"
static inline float cone(const float*q,V w){ if(q[7]<=-1)return 1; float co=w.z,a=q[7],b=q[8]; if(a>2){co=-w.y;a-=4;b-=4;}      // cosines + 4: a headlight, shining along +y
 float e=(co-a)/(b-a); e=std::min(1.f,std::max(0.f,e)); return e*e*(3-2*e); }
static void direct(V x,V n,bool iso,int nl,const float*L,int ns,Rng&g,float*o,float w0){
 for(int l=0;l<nl;l++){const float*q=L+10*l; V a{q[1],q[2],q[3]},b{q[4],q[5],q[6]}; int m=dot(b-a,b-a)>1e-6f?ns:1; float s=0;
  for(int k=0;k<m;k++){float u=(k+g.f())/m; V w=a+(b-a)*u-x; float d2=dot(w,w),dl=std::sqrt(d2); w=w*(1/dl); float c=iso?.5f:dot(n,w); if(c<=0)continue; float e=cone(q,w); if(e<=0)continue; int h;float t; if(trace(x,w,dl-.06f,&h,&t,true))continue; s+=e*c/std::max(d2,.02f);}
  o[(int)q[0]]+=w0*q[9]*s/m;}}
// points with normals (0,0,0 = leaf, lit from both sides).  D,B: np*4 direct and bounced; bad: share of rays that start inside something
extern "C" void surf(int np,const float*P,const float*Nn,int nl,const float*L,int rays,int depth,float*D,float*Bn,float*bad){
 #pragma omp parallel for schedule(dynamic,128)
 for(int i=0;i<np;i++){Rng g{(uint64_t)i*7919+987654321ull};for(int k=0;k<5;k++)g.f(); V p=((const V*)P)[i],n=((const V*)Nn)[i]; bool iso=dot(n,n)<.01f; float dd[4]={0},bb_[4]={0}; direct(p,n,iso,nl,L,12,g,dd,1); int bk=0; if(iso)n={0,0,1};
  V a=std::fabs(n.x)>.9f?V{0,1,0}:V{1,0,0}; V tx=nrm(cross(a,n)),ty=cross(n,tx); float o1=g.f(),o2=g.f();
  for(int r=0;r<rays;r++){float u1=std::fmod((r+o1)/rays,1.f),u2=6.2831853f*std::fmod(r*.61803399f+o2,1.f),rr=std::sqrt(u1),cz=std::sqrt(1-u1); if(iso){cz=1-2*u1;rr=std::sqrt(std::max(0.f,1-cz*cz));} V d=nrm(tx*(rr*std::cos(u2))+ty*(rr*std::sin(u2))+n*cz),o=p; float T=1;
   for(int b=0;b<depth;b++){int h;float t; if(!trace(o,d,200,&h,&t,false)){if(d.z>-.05f)bb_[3]+=T*(.35f+.65f*std::max(0.f,d.z));break;} V m=G[h]; if(dot(m,d)>0){m=m*-1; if(b==0&&t<.10f)bk++;} V x=o+d*t+m*.004f; T*=R[h]; direct(x,m,false,nl,L,1,g,bb_,T);
     float v1=g.f(),v2=6.2831853f*g.f(),q=std::sqrt(v1); V c=std::fabs(m.x)>.9f?V{0,1,0}:V{1,0,0}; V sx=nrm(cross(c,m)),sy=cross(m,sx); d=nrm(sx*(q*std::cos(v2))+sy*(q*std::sin(v2))+m*std::sqrt(1-v1)); o=x;}}
  for(int c=0;c<4;c++){D[i*4+c]=dd[c];Bn[i*4+c]=bb_[c]/rays;} bad[i]=bk/(float)rays;}}
// direct light at points in the air as one direction + strength per group (added to the bounced volume)
extern "C" void air(int np,const float*P,int nl,const float*L,float*o/*np*4*4*/){
 #pragma omp parallel for schedule(dynamic,256)
 for(int i=0;i<np;i++){Rng g{(uint64_t)i*7919+5ull};for(int k=0;k<5;k++)g.f(); V x=((const V*)P)[i]; for(int k=0;k<16;k++)o[i*16+k]=0;
  for(int l=0;l<nl;l++){const float*q=L+10*l; V a{q[1],q[2],q[3]},b{q[4],q[5],q[6]}; const int m=16; float R0=.10f;      // jitter inside the cell so shadow edges stay soft
   for(int k=0;k<m;k++){V y=x+V{(g.f()-.5f)*2*R0,(g.f()-.5f)*2*R0,(g.f()-.5f)*2*R0}; V w=a+(b-a)*((k+.5f)/m)-y; float d2=dot(w,w),dl=std::sqrt(d2); w=w*(1/dl); float e=cone(q,w); if(e<=0)continue; int h;float t; if(trace(y,w,dl-.06f,&h,&t,true))continue; e*=q[9]/std::max(d2,.05f)/m; float*c=o+i*16+4*(int)q[0]; c[0]+=.25f*e; c[1]+=.29f*e*w.x; c[2]+=.29f*e*w.y; c[3]+=.29f*e*w.z;}}}}
