// Table inserts. Build a relief and albedo for each paper surface, then move
// a perspective camera over the stacked sheets and pull focus between them.
// g++ -O3 -std=c++17 meja.cpp -o meja. Input files in textures/, output RGB24.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>
using namespace std;
using byte_t = unsigned char;
constexpr int W=810, H=1440;
struct RGB {
    float r,g,b;
    RGB operator*(float f) const {return {r*f,g*f,b*f};}
    RGB operator+(RGB c) const {return {r+c.r,g+c.g,b+c.b};}
};
float sat(float x){return clamp(x,0.f,1.f);}
float smooth(float x){x=sat(x);return x*x*(3-2*x);}
float hash2(int x,int y){
    unsigned a=unsigned(x)*0x8da6b343u ^ unsigned(y)*0xd8163841u;
    a^=a>>16; a*=0x7feb352du; a^=a>>15; a*=0x846ca68bu; a^=a>>16;
    return float(a&65535)/65535.f-.5f;
}
float noise(float x,float y){
    int i=floorf(x),j=floorf(y); float a=smooth(x-i),b=smooth(y-j);
    return (hash2(i,j)*(1-a)+hash2(i+1,j)*a)*(1-b)+(hash2(i,j+1)*(1-a)+hash2(i+1,j+1)*a)*b;
}
struct Level {
    int w,h; vector<RGB> px;
    Level(int x,int y):w(x),h(y),px(x*y){}
    RGB& at(int x,int y){return px[clamp(y,0,h-1)*w+clamp(x,0,w-1)];}
    RGB sample(float x,float y) {
        int i=int(x), j=int(y);
        float u=x-i,v=y-j;
        return (at(i,j)*(1-u)+at(i+1,j)*u)*(1-v)+(at(i,j+1)*(1-u)+at(i+1,j+1)*u)*v;
    }
};
struct Material {
    vector<Level> mip;
    Material(const char* file,int w,int h,int kind){
        FILE* f=fopen(file,"rb"); if(!f){perror(file);exit(2);}
        vector<byte_t> tex(w*h*3);
        if(fread(tex.data(),1,tex.size(),f)!=tex.size())exit(2);
        fclose(f);
        mip.emplace_back(w,h);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            float grain=hash2(x,y);
            float fib=noise(x*.46f,y*.16f), rough=noise(x*.05f,y*.06f);
            float blot=noise(x*.007f,y*.008f)+.4f*rough;
            int u=clamp(x+int(2*grain+2*fib+rough*3),0,w-1);
            int v=clamp(y+int(fib*5+rough*2),0,h-1);
            auto p=&tex[(v*w+u)*3];
            RGB c={float(p[0]),float(p[1]),float(p[2])};
            if(kind){
                float edge=min({x,y,w-x,h-y});
                float stain=sat((blot-.23f)*4)*.24f+.32f*sat(1-edge/50+rough*.7f);
                float ink=(1-sat((c.r-38)/120));
                c=c+RGB{142,124,96}*(ink*sat(fib*.48f+grain*.59f+rough*.31f+.05f));
                c=c*(1+.22f*grain+.15f*fib+.088f*rough+.13f*blot);
                c={c.r*(1-stain*.66f),c.g*(1-stain),c.b*(1-1.37f*stain)};
                float fold=x-w*.51f+noise(0,y*.007f)*5;
                if(kind==1) fold=x-69+rough;
                c=c*(1-.32f*sat(1-fabsf(fold)/11)+.22f*sat(1-fabsf(fold-7)/6));
                if(kind==1) c=c*(.52f+.48f*smooth(x/160.f));
            }
            mip[0].at(x,y)=c;
        }
        for(int k=1;k<=6;k++){
            w/=2;h/=2;mip.emplace_back(w,h);
            auto &a=mip[k-1];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++)
                mip[k].at(x,y)=(a.at(2*x,2*y)+a.at(2*x+1,2*y)+a.at(2*x,2*y+1)+a.at(2*x+1,2*y+1))*.25f;
        }
    }
    RGB sample(float x,float y,float radius){
        float lod=clamp(log2f(1+radius),0.f,5.99f); int k=(int)lod;
        float u=x/(1<<k),v=y/(1<<k),f=lod-k;
        return mip[k].sample(u,v)*(1-f)+mip[k+1].sample(u*.5f,v*.5f)*f;
    }
};
float edge(float x,float y,float w,float h){
    float a=fabsf(x)-w,b=fabsf(y)-h;
    return max(max(a,b),(a+b+17)*.7071f);
}
float sq(float x){return x*x;}
int main(int argc,char** argv){
    if(argc<3)return 1;
    bool note=atoi(argv[1]); int n=atoi(argv[2]);
    Material wood("textures/kayu.rgb",1024,1024,0),book("textures/yasin.rgb",1440,2100,1);
    Material ticket(note?"textures/pesan.rgb":"textures/karcis.rgb",1520,890,2);
    vector<byte_t> pixels(W*H*3);
    for(int frame=0;frame<n;frame++){
        float t=float(frame)/max(1,n-1);
        if(argc>3 && frame!=atoi(argv[3]))continue;
        float focus=note?(-75+150*smooth(t)):(665-617*smooth((t-.07f)*1.85f));
        float cy=note?(95-103*t):(579-418*smooth(t+.028f));
        float cx=note?(21-47*t):(87-115*t);
        float width=note?(1100-137*t):(1210+229*t);
        float tilt=note?.44f-.07f*t:.77f-.18f*t;
        float roll=note?.095f+t*.014f:-.107f+.042f*t;
        float ct=cosf(tilt),st=sinf(tilt),cr=cosf(roll),sr=sinf(roll);
        for(int j=0;j<H;j++)for(int i=0;i<W;i++){
            float X=(i-W*.5f)/W,Y=(j-H*.5f)/W;
            // Perspective ray in the tilted camera basis. Distances in 1/12 mm.
            float dx=width*X,dy=width*Y,dz=ct+st*Y*.42f;
            float v=dy/dz,u=dx*(ct/dz);
            float x=cx+cr*u+sr*v,y=cy+cr*v-sr*u;
            float z=note?0:38;
            float floorX=x+z*.08f, floorY=y+z*st/dz;
            float circle=abs(y-focus)*(note?.017f:.021f);
            if(note) circle*=.27f+1.8f*(1-smooth(t*5));
            float wx=floorX*.65f+900,wy=floorY*.61f+730;
            RGB c=wood.sample(abs(fmodf(wx,2048.f)-1024),abs(fmodf(wy,2048.f)-1024),(circle+3)*.62f)*.71f;
            if(!note){
                float q=edge(x,y,720,1050);
                float shadow=sat(1-(q-25)/125);
                c=c*(1-.88f*shadow);
                float a=smooth(.5f-q/(circle*2+1));
                if(a>0) c=c*(1-a)+book.sample(720+x,1050+y,circle)*a;
            }
            float px=x-(note?0:76),py=y-(note?0:752);
            float ax=px*.97803f+py*.20846f,ay=py*.97803f-px*.20846f;
            if(note){ax=px;ay=py;}
            float wear=noise(ax*.18f,ay*.18f)*2+noise(ax*.053f,ay*.053f)*3;
            float q=edge(ax,ay,440,257.65f)+wear;
            // Punched conductor's hole mirrored on the back.
            float hole=sqrtf(sq(ax+(note?-383.f:383.f))+sq(ay-123))-21+wear;
            q=max(q,-hole);
            float bleed=max(.95f,circle*1.65f);
            float contact=1-smooth((q-2)/(14+bleed));
            float shadow=1-smooth((q-2)/(51+bleed));
            c=c*(1-contact*.54f-shadow*.28f);
            float paper=smooth(.5f-q/bleed);
            if(paper>0){
                float curl=.006f*sq(max(0.f,ax-347));
                RGB card=ticket.sample((ax+440)*1.72727f,(ay+257.65f-curl*.38f)*1.72727f,circle*1.65f);
                card=card*(1+.006f*curl+.2f*sat(1+q/4));
                c=c*(1-paper)+card*paper;
            }
            float vign=1-.49f*(X*X+Y*Y);
            float sweep=note?(-640+2100*smooth(t*1.54f)):(979-614*smooth(t*1.32f));
            float blind=.24f+.76f*smooth((sweep-(y-.39f*x)+270)/347);
            float beam=1/(1+.85f*sq((x+87)/605)+.9f*sq((y-(note?-30:620-462*smooth(t*1.5f)))/764));
            float warm=blind*beam*(note?1.04f:1.24f);
            float cold=.14f+.12f*smooth((x+320)/860);
            float dust=hash2(i,j+frame*49)*4;
            int a=(j*W+i)*3;
            auto out=[&](float val){return (byte_t)clamp((val-10)*vign+dust+5,1.f,248.f);};
            pixels[a]=out(c.r*(warm+.5f*cold));
            pixels[a+1]=out(c.g*(.89f*warm+.83f*cold));
            pixels[a+2]=out(c.b*(.71f*warm+1.28f*cold));
        }
        fwrite(pixels.data(),1,pixels.size(),stdout);
    }
}
