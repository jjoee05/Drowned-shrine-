#include <stdint.h>
static uint32_t SEED=1; static void seedSet(uint32_t s){ SEED=s*2654435761u; }
static inline float clampf(float x,float a,float b){ return x<a?a:x>b?b:x; }
static inline float smooth(float a,float b,float x){ float t=clampf((x-a)/(b-a),0,1); return t*t*(3-2*t); }
static inline float hash2(int x,int y,int s){ uint32_t h=(uint32_t)x*374761393u+(uint32_t)y*668265263u+(uint32_t)s*1274126177u+SEED; h=(h^(h>>13))*1274126177u; h^=h>>16; h*=2246822519u; h^=h>>13; return (h>>8)/16777216.f; }
static inline float vnoise(float x,float y,int s){ float fx=floorf(x),fy=floorf(y); int i=fx,j=fy; float u=x-fx,v=y-fy; u=u*u*u*(u*(u*6-15)+10); v=v*v*v*(v*(v*6-15)+10); float a=hash2(i,j,s),b=hash2(i+1,j,s),c=hash2(i,j+1,s),d=hash2(i+1,j+1,s); return (a+(b-a)*u)*(1-v)+(c+(d-c)*u)*v; }
static float fbm(float x,float y,int s,int o){ float r=0,a=.5f,n=0; for(int i=0;i<o;i++){ r+=a*vnoise(x,y,s+i); n+=a; a*=.5f; float t=x; x=(x*.8f-y*.6f)*2.03f; y=(t*.6f+y*.8f)*2.03f; } return r/n; }
static float ridge(float x,float y,int s,int o){ float r=0,a=.5f,n=0; for(int i=0;i<o;i++){ float q=1-fabsf(2*vnoise(x,y,s+i)-1); r+=a*q*q; n+=a; a*=.5f; float t=x; x=(x*.8f-y*.6f)*2.03f; y=(t*.6f+y*.8f)*2.03f; } return r/n; }
