// Paints the distance for one place. gcc -O3 -march=native -ffast-math -fopenmp paint.c -lm -o paint ; ./paint home out
// Real terrain: uplift, river erosion (stream power, implicit), slope limits; then columns are marched from the place's centre.
// Two layers, near (300 m to 2 km) and far (2 to 18 km), so nearer hills slide past the peaks as players walk.
// Writes raw files: colour + coverage, light for three suns, clear air + special marks. paint.py packs them.
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include "noise.h"
#define PI 3.14159265f
#define W 8192
#define SX 2
#define SY 2
#define G 2048
typedef struct { float x,y,z; } v3;
static v3 V(float x,float y,float z){ v3 r={x,y,z}; return r; }
static v3 add(v3 a,v3 b){ return V(a.x+b.x,a.y+b.y,a.z+b.z);} static v3 sub(v3 a,v3 b){ return V(a.x-b.x,a.y-b.y,a.z-b.z);} static v3 mul(v3 a,float s){ return V(a.x*s,a.y*s,a.z*s);} static float dot(v3 a,v3 b){ return a.x*b.x+a.y*b.y+a.z*b.z;}
static v3 nrm(v3 a){ return mul(a,1.f/sqrtf(dot(a,a)+1e-12f)); } static v3 lerp(v3 a,v3 b,float t){ return add(mul(a,1-t),mul(b,t)); }
static int place; enum { HOME, MARSH, STAIR, BOSS };
static float eyeY=4;           // metres above the water
static v3 SUN[3];              // day, dusk, night
static int layer;              // 0 near, 1 far
static float *H,*SH[3],*AO,*FL; static float cell; // height, shadow height per sun, open sky, river size
static float rockyK=1;
static float at(float*A,float x,float z){ float u=x/cell+G/2,v=z/cell+G/2; u=clampf(u,0,G-1.01f); v=clampf(v,0,G-1.01f); int i=u,j=v; float a=u-i,b=v-j; float*p=A+j*G+i; return (p[0]*(1-a)+p[1]*a)*(1-b)+(p[G]*(1-a)+p[G+1]*a)*b; }
static float atS(float*A,float x,float z){ // smooth (cubic) so facets never show
  float u=clampf(x/cell+G/2,1,G-3.01f),v=clampf(z/cell+G/2,1,G-3.01f); int i=u,j=v; float a=u-i,b=v-j,wx[4],wy[4]; 
  #define BS(w,t) w[0]=(1-t)*(1-t)*(1-t)/6; w[1]=(3*t*t*t-6*t*t+4)/6; w[2]=(-3*t*t*t+3*t*t+3*t+1)/6; w[3]=t*t*t/6;
  BS(wx,a) BS(wy,b) float s=0; for(int q=0;q<4;q++){ float*p=A+(j+q-1)*G+i-1; s+=wy[q]*(p[0]*wx[0]+p[1]*wx[1]+p[2]*wx[2]+p[3]*wx[3]); } return s; }
static float azOf(float x,float z){ return atan2f(x,-z)*180/PI; } // degrees, 0 toward the moon, 90 east
static float bump(float a,float c,float w){ float d=fabsf(fmodf(a-c+540,360)-180)/w; return d>=1?0:(1-d*d)*(1-d*d); }
static float n3(v3 p,int s){ float f=floorf(p.y),t=p.y-f; t=t*t*(3-2*t); return vnoise(p.x+f*17.3f,p.z+f*9.1f,s)*(1-t)+vnoise(p.x+(f+1)*17.3f,p.z+(f+1)*9.1f,s)*t; }
typedef struct { v3 c; float lit[3]; float T,teal,fall,water,cov; } Px;
#include "places.h"

// ---- erosion
static void erode(int n,float dx,float*h,float*u,float K,float m,float tanMax,int its,float dt){
  int N=n*n,*rec=malloc(N*4),*st=malloc(N*4),*don=malloc(N*4),*cnt=calloc(N+1,4); float*A=malloc(N*4),*L=malloc(N*4); static const int ox[8]={1,1,0,-1,-1,-1,0,1},oz[8]={0,1,1,1,0,-1,-1,-1};
  for(int it=0;it<its;it++){
    #pragma omp parallel for
    for(int j=0;j<n;j++) for(int i=0;i<n;i++){ int k=j*n+i; rec[k]=k; L[k]=dx; if(u[k]<=0||i==0||j==0||i==n-1||j==n-1) continue; float best=0; for(int q=0;q<8;q++){ int o=k+oz[q]*n+ox[q]; float l=(q&1)?dx*1.4142f:dx, s=(h[k]-h[o])/l*(.92f+.16f*hash2(i*8+q,j,it)); if(s>best){ best=s; rec[k]=o; L[k]=l; } } }
    memset(cnt,0,(N+1)*4); for(int k=0;k<N;k++) if(rec[k]!=k) cnt[rec[k]+1]++; for(int k=0;k<N;k++) cnt[k+1]+=cnt[k]; { int*pos=malloc(N*4); memcpy(pos,cnt,N*4); for(int k=0;k<N;k++) if(rec[k]!=k) don[pos[rec[k]]++]=k; free(pos); }
    int sp=0; for(int k=0;k<N;k++) if(rec[k]==k) st[sp++]=k; for(int a=0;a<sp;a++){ int k=st[a]; for(int d=cnt[k];d<cnt[k+1];d++) st[sp++]=don[d]; }
    for(int k=0;k<N;k++) A[k]=dx*dx; for(int a=N-1;a>=0;a--){ int k=st[a]; if(rec[k]!=k) A[rec[k]]+=A[k]; }
    for(int a=0;a<N;a++){ int k=st[a]; if(rec[k]==k){ if(u[k]>0) h[k]+=u[k]*dt*.3f; else h[k]=fminf(h[k],0)*.98f+-6*.02f; continue; } float F=K*dt*powf(A[k],m)/L[k], r=h[rec[k]]; h[k]=(h[k]+u[k]*dt+F*r)/(1+F); float cap=r+tanMax*(.8f+.45f*vnoise(k%n*.045f,k/n*.045f,5))*L[k]; if(h[k]>cap) h[k]=cap; }
  }
  for(int k=0;k<N;k++) u[k]=A[k]; free(rec);free(st);free(don);free(cnt);free(A);free(L);
}
static void grow(float*src,int n,float*dst){ int m=n*2; 
  #pragma omp parallel for
  for(int j=0;j<m;j++) for(int i=0;i<m;i++){ float u=clampf(i*.5f,0,n-1.01f),v=clampf(j*.5f,0,n-1.01f); int a=u,b=v; float s=u-a,t=v-b; float*p=src+b*n+a; dst[j*m+i]=(p[0]*(1-s)+p[1]*s)*(1-t)+(p[n]*(1-s)+p[n+1]*s)*t; } }
static void terrain(void){
  ERK=layer?.42f:.22f; TANMAX=layer?1.0f:place==BOSS||place==STAIR?2.6f:1.0f; float size=layer?38000:4200; cell=size/G; int n=256; float*h=malloc(G*G*4L),*t=malloc(G*G*4L),*u=malloc(G*G*4L); 
  for(int k=0;k<n*n;k++) h[k]=1+20*hash2(k%n,k/n,3)*(layer?4:.4f);
  for(int lv=0;;lv++){ float dx=size/n; 
    #pragma omp parallel for
    for(int j=0;j<n;j++) for(int i=0;i<n;i++){ float x=(i-n/2)*dx,z=(j-n/2)*dx; u[j*n+i]=uplift(x,z); }
    if(lv){ 
      #pragma omp parallel for
      for(int j=0;j<n;j++) for(int i=0;i<n;i++) h[j*n+i]+=(vnoise(i*.5f,j*.5f,lv)-.5f)*dx*.16f; }
    erode(n,dx,h,u,ERK,.45f,TANMAX,(int[]){90,26,10,4}[lv],lv?.5f:1.f); fprintf(stderr,"  erosion %d\n",n);
    if(n==G) break; grow(h,n,t); memcpy(h,t,4L*4*n*n); n*=2; }
  H=h; FL=u; free(t); { float mx=0; for(int k=0;k<G*G;k++) mx=fmaxf(mx,H[k]); float k=topOf()/mx; fprintf(stderr,"  highest %.0f, scaled by %.2f\n",mx,k); for(int q=0;q<G*G;q++) if(H[q]>0) H[q]*=k; }
  // shape the finished ground: lakes, towers, cloud
  #pragma omp parallel for
  for(int j=0;j<G;j++) for(int i=0;i<G;i++){ float x=(i-G/2)*cell,z=(j-G/2)*cell; H[j*G+i]=finish(x,z,H[j*G+i]); }
  // open sky: how far a place lies below the mean of its surroundings, at three sizes
  AO=calloc(G*G,4); float*b=malloc(G*G*4L),*c=malloc(G*G*4L); int R[3]={6,20,60}; for(int s=0;s<3;s++){ int r=R[s]; 
    #pragma omp parallel for
    for(int j=0;j<G;j++){ double a=0; for(int i=-r;i<=r;i++) a+=H[j*G+(i<0?0:i)]; for(int i=0;i<G;i++){ b[j*G+i]=a/(2*r+1); int p=i+r+1,q=i-r; a+=H[j*G+(p>=G?G-1:p)]-H[j*G+(q<0?0:q)]; } }
    #pragma omp parallel for
    for(int i=0;i<G;i++){ double a=0; for(int j=-r;j<=r;j++) a+=b[(j<0?0:j)*G+i]; for(int j=0;j<G;j++){ c[j*G+i]=a/(2*r+1); int p=j+r+1,q=j-r; a+=b[(p>=G?G-1:p)*G+i]-b[(q<0?0:q)*G+i]; } }
    for(int k=0;k<G*G;k++) AO[k]+=(H[k]-c[k])/(r*cell)*(s==2?1.3f:1.f); }
  for(int k=0;k<G*G;k++) AO[k]=clampf(.72f+AO[k]*.62f,.12f,1.f); free(b);free(c);
  // shadow height: anything below it is in shade
  for(int s=0;s<3;s++){ float*S=SH[s]=malloc(G*G*4L); v3 d=SUN[s]; float l=sqrtf(d.x*d.x+d.z*d.z), sx=d.x/l,sz=d.z/l, el=d.y/l; int alongZ=fabsf(sz)>fabsf(sx); float st=1/(alongZ?fabsf(sz):fabsf(sx)); sx*=st;sz*=st; float drop=el*st*cell;
    int dir=(alongZ?sz:sx)>0; for(int a=0;a<G;a++){ int m=dir?G-1-a:a; 
      for(int o=0;o<G;o++){ int i=alongZ?o:m,j=alongZ?m:o; float u=i+sx,v=j+sz; float q=-1e9; if(u>=0&&v>=0&&u<G-1&&v<G-1){ int I=u,J=v; float fx=u-I,fz=v-J; 
        #define SS(k) fmaxf(S[k],H[k])
        float p0=SS(J*G+I),p1; if(alongZ){ p1=SS(J*G+I+1); q=p0*(1-fx)+p1*fx; } else { p1=SS((J+1)*G+I); q=p0*(1-fz)+p1*fz; } q-=drop; } S[j*G+i]=q; } } }
}
// ---- surface
static float detail(float x,float z,float steep){ // relief finer than the grid
  float s=layer?1.f/95:1.f/13, a=layer?46:place==BOSS||place==STAIR?9.f:4.2f; float r=0,am=.5f; for(int o=0;o<(layer?6:5);o++){ float n=vnoise(x*s,z*s,40+o); r+=am*(1-fabsf(2*n-1)); s*=2.07f; am*=.5f; float t=x; x=x*.8f-z*.6f; z=t*.6f+z*.8f; } return (r-.52f)*a*(.10f+.9f*steep); }
static float slopeAt(float x,float z){ float e=cell*1.5f; float a=(at(H,x+e,z)-at(H,x-e,z))/(2*e),b=(at(H,x,z+e)-at(H,x,z-e))/(2*e); return sqrtf(a*a+b*b); }
typedef struct { float h; v3 n; float id,rel; int kind; } Tree;
static Tree canopy(float x,float z,float dens,float conifer,float g){ // the tallest crown over this point; every tree has its own size, shape and colour
  Tree t={0,{0,1,0},0,0,0}; float C=layer?(17*g):place==HOME?8.5f:place==MARSH?10.5f:6.6f; int ci=floorf(x/C),cj=floorf(z/C); for(int b=-1;b<=1;b++) for(int a=-1;a<=1;a++){ int i=ci+a,j=cj+b; float r=hash2(i,j,60); if(r>dens) continue; float X=(i+.15f+.7f*hash2(i,j,61))*C,Z=(j+.15f+.7f*hash2(i,j,62))*C, sz=.55f+.75f*hash2(i,j,63); int con=hash2(i,j,64)<conifer; float R=C*(con?.46f:.68f)*sz, d=hypotf(x-X,z-Z); 
    float ang=atan2f(z-Z,x-X), lump=1+.16f*sinf(ang*3+r*60)+.11f*sinf(ang*7+r*20); R*=lump; if(d>=R) continue; float q=d/R, top=(con?2.5f:1.45f)*C*.62f*(.7f+.6f*hash2(i,j,65))*sz+C*.3f; float h=con?top*(1-q*.94f):top*(.42f+.58f*sqrtf(1-q*q)); if(layer) h*=.62f/sqrtf(g);
    h*=.66f+.40f*vnoise(x/C*3.6f+i,z/C*3.6f,67)+.22f*vnoise(x/C*9+i,z/C*9,68); if(h>t.h){ t.h=h; t.id=hash2(i,j,66); t.rel=h/top; t.kind=con; float k=con?.62f:q; t.n=nrm(V((x-X)/(d+.01f)*k,con?.75f:sqrtf(1-q*q)+.12f,(z-Z)/(d+.01f)*k)); } } return t; }
static float ground(float x,float z,float*steep){ float s=slopeAt(x,z); *steep=smooth(.25f,.95f,s); float h=atS(H,x,z); if(place!=STAIR) h*=startAt(x,z); if(!isFlat(x,z,h)) h+=detail(x,z,*steep)*detailK(x,z,h); return base(x,z,h); }
static float surf(float x,float z,float r,Tree*tr,float*g){ float st; float h=ground(x,z,&st); *g=h; tr->h=0; float d=forest(x,z,h,st); if(d>0.02f){ float gg=layer?(r<4600?1:r<9000?1.25f:1.7f):1; *tr=canopy(x,z,d,coniferAt(x,z,h),gg); h+=tr->h; } return h; }
static float airTo(float r,float y){ // how clear the air is: thin everywhere, thick in the valleys
  float y0=eyeY,dy=y-y0, S=FOGH, a=expf(-y0/S), q=fabsf(dy)<.5f?a:S*(expf(-y0/S)-expf(-fmaxf(y,-20)/S))/dy; float od=r*FOGA+r*FOGB*q; return expf(-od); }
static void shade(float x,float y,float z,float r,Px*o){
  float e=layer?r*.0011f:fmaxf(.7f,r*.0011f), g,g2,st; Tree t,t2; surf(x,z,r,&t,&g); v3 p=V(x,y,z); float gx=(ground(x+e,z,&st)-ground(x-e,z,&st))/(2*e), gz=(ground(x,z+e,&st)-ground(x,z-e,&st))/(2*e); v3 n=nrm(V(-gx,1,-gz)); (void)g2;(void)t2;
  o->teal=o->fall=o->water=0; o->cov=1; float ao=at(AO,x,z); v3 c=skin(p,n,st,g,r,o);
  if(t.h>.5f&&!o->water){ v3 tn=t.n; float below=clampf((y-g)/fmaxf(t.h,1),0,1); float ns=layer?.14f:.75f; n=nrm(add(add(mul(tn,1.f),mul(n,.35f)),V((n3(mul(p,ns),71)-.5f)*1.5f,(n3(mul(p,ns),72)-.5f)*.8f,(n3(mul(p,ns),73)-.5f)*1.5f))); c=leaf(p,t.id,t.kind,g); float dark=.22f+.78f*smooth(.0f,.95f,below*t.rel+.12f); c=mul(c,dark*(.75f+.5f*n3(mul(p,layer?.12f:.9f),70))); ao=ao*.5f+.5f; ao*=.55f+.45f*below; }
  c=mul(c,.42f+.58f*ao); o->c=c; for(int s=0;s<3;s++){ float sh=at(SH[s],x,z), v=smooth(-1,1,(y-sh)/(cell*(s==1?1.3f:2.2f))+.35f); o->lit[s]=v*clampf(dot(n,SUN[s])*(o->water?1:1.06f)+.03f,0,1); if(o->cov==2) o->lit[s]=(.25f+.75f*v)*(.10f+.80f*clampf(dot(n,SUN[s])*.8f+.35f,0,1)); } o->cov=1; o->T=airTo(r,y);
}
#include "things.h"
int main(int n,char**a){ (void)n; const char*names[]={"home","marsh","stair","boss"}; for(int i=0;i<4;i++) if(!strcmp(a[1],names[i])) place=i; int fast=n>3?atoi(a[3]):1;
  for(int s=0;s<3;s++){ float hh=(float[]){20,8,place==BOSS?38:46}[s]*PI/180,t[]={112,35,160}; SUN[s]=V(sinf(t[s]*PI/180)*cosf(hh)*(place==STAIR?-1:1),sinf(hh),cosf(t[s]*PI/180)*cosf(hh)); } setup();
  for(layer=0;layer<2;layer++){ int HH=layer?1024:512; float e0=layer?-3:-4, pd=360.f/W; seedSet(100+place*17+layer*5); terrain(); fprintf(stderr,"layer %d ground ready\n",layer);
    unsigned char*A=calloc(W*HH,4),*B=calloc(W*HH,3),*C=calloc(W*HH,4); int Rn=HH*SY; float r0=layer?RFAR0:RNEAR0,r1=layer?18500:RNEAR1;
    #pragma omp parallel for schedule(dynamic,16)
    for(int i=0;i<W;i+=fast){ Px*col=malloc(sizeof(Px)*Rn); float*dep=malloc(4*Rn); double*ac=calloc(HH*12,8);
      for(int sx=0;sx<SX;sx++){ float az=((i+(sx+.5f)/SX)/W-.5f)*2*PI,dx=sinf(az),dz=-cosf(az); for(int k=0;k<Rn;k++) dep[k]=1e9; int top=0; float py=0,pr=0; 
        for(float r=r0;r<r1&&top<Rn;){ float x=dx*r,z=dz*r,g; Tree t; float y=surf(x,z,r,&t,&g); float el=atanf((y-eyeY)/r)*180/PI; int row=(int)ceilf((el-e0)/pd*SY-.5f); if(row>Rn) row=Rn; if(row>top){ for(int k=top;k<row;k++){ float ek=(e0+(k+.5f)/SY*pd)*PI/180, te=tanf(ek), f=1; if(pr>0){ float a0=py-eyeY-te*pr,a1=y-eyeY-te*r; f=clampf(a0/(a0-a1+1e-9f),0,1); } float rr=pr>0?pr+(r-pr)*f:r; float yy=eyeY+te*rr; if(pr==0) yy=y; { int up=pr>0&&(t.h>.5f||tower(x,z).h>.5f)&&y-py>1.2f*(r-pr); float rs=up?r:rr; shade(dx*rs,yy,dz*rs,rs,col+k); } dep[k]=rr; if(pr==0&&place!=STAIR){ col[k].water=1; col[k].c=WATER; } } top=row; }
          py=y; pr=r; r+=layer?r*.0009f:fmaxf(.55f,r*.0008f); }
        things(az*180/PI,dx,dz,e0,pd/SY,Rn,col,dep);
        for(int k=0;k<Rn;k++){ if(dep[k]>=1e9) continue; double*q=ac+(k/SY)*12; Px*p=col+k; float w=p->cov; q[0]+=p->c.x*w;q[1]+=p->c.y*w;q[2]+=p->c.z*w;q[3]+=w; for(int s=0;s<3;s++) q[4+s]+=p->lit[s]*w; q[7]+=p->T*w;q[8]+=p->teal*w;q[9]+=p->fall*w;q[10]+=p->water*w; } }
      for(int k=0;k<HH;k++){ double*q=ac+k*12; int src=k; while(src>0&&ac[src*12+3]<.05) src--; double*s=ac+src*12,w=s[3]+1e-9; for(int f=0;f<fast&&i+f<W;f++){ long o=(long)(HH-1-k)*W+i+f; 
        #define B8(v) (unsigned char)clampf((v)*255.f+.5f,0,255)
        for(int c=0;c<3;c++){ A[o*4+c]=B8(sqrtf(s[c]/w)); B[o*3+c]=B8(sqrtf(s[4+c]/w)); C[o*4+c]=B8(s[8+c]/w); } A[o*4+3]=B8(q[3]/(SX*SY)); C[o*4+3]=B8(s[7]/w); } }
      free(col);free(dep);free(ac); }
    char f[300]; const char*l=layer?"far":"near"; sprintf(f,"%s-%s.a",a[2],l); FILE*o=fopen(f,"wb"); fwrite(A,W*HH,4,o); fclose(o); sprintf(f,"%s-%s.b",a[2],l); o=fopen(f,"wb"); fwrite(B,W*HH,3,o); fclose(o); sprintf(f,"%s-%s.c",a[2],l); o=fopen(f,"wb"); fwrite(C,W*HH,4,o); fclose(o); free(A);free(B);free(C);free(H);free(AO);free(FL);for(int s=0;s<3;s++)free(SH[s]); }
  return 0; }
