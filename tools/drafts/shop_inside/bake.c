// gcc -O3 -march=native -ffast-math -fopenmp bake.c -lm -o bake ; ./bake <dir> [samples]
// Per-vertex light for each of the six steps: lamps with soft shadows, two bounces, occlusion. Writes l1.u8..l6.u8 (rgb, value = (L/6)^(1/2.2))
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <float.h>
typedef struct{float x,y,z;}V;static inline V S(V a,V b){return(V){a.x-b.x,a.y-b.y,a.z-b.z};}static inline V X(V a,V b){return(V){a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}static inline float Dt(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
typedef struct{float lo[3];int a;float hi[3];int n;}N;typedef struct{V a,e1,e2;int id;unsigned char f,t,neon,p;}T;
static float*v;static unsigned*ix;static int nv,nt;static T*tr;static N*nd;static int nn;static float(*ce)[3];
static void*rd(const char*d,const char*f,long*n){char p[600];sprintf(p,"%s/%s",d,f);FILE*h=fopen(p,"rb");fseek(h,0,2);*n=ftell(h);rewind(h);void*b=malloc(*n);if(fread(b,1,*n,h)!=(size_t)*n)exit(1);fclose(h);return b;}
static int ax;static int cmp(const void*a,const void*b){float p=((T*)a)->a.x,q=0;(void)p;(void)q;return 0;}
static void build(int me,int s,int e){N*n=&nd[me];for(int k=0;k<3;k++){n->lo[k]=1e9;n->hi[k]=-1e9;}float cl[3]={1e9,1e9,1e9},ch[3]={-1e9,-1e9,-1e9};
 for(int i=s;i<e;i++){T*t=tr+i;float P[3][3]={{t->a.x,t->a.y,t->a.z},{t->a.x+t->e1.x,t->a.y+t->e1.y,t->a.z+t->e1.z},{t->a.x+t->e2.x,t->a.y+t->e2.y,t->a.z+t->e2.z}};for(int k=0;k<3;k++){float c=0;for(int j=0;j<3;j++){if(P[j][k]<n->lo[k])n->lo[k]=P[j][k];if(P[j][k]>n->hi[k])n->hi[k]=P[j][k];c+=P[j][k]/3;}if(c<cl[k])cl[k]=c;if(c>ch[k])ch[k]=c;}}
 if(e-s<=4){n->a=s;n->n=e-s;return;}
 int bk=-1,bb=0;float bc=1e30;enum{B=12};
 for(int k=0;k<3;k++){float w=ch[k]-cl[k];if(w<1e-5)continue;int cn[B]={0};float lo[B][3],hi[B][3];for(int b=0;b<B;b++)for(int q=0;q<3;q++){lo[b][q]=1e9;hi[b][q]=-1e9;}
  for(int i=s;i<e;i++){T*t=tr+i;float A[3]={t->a.x,t->a.y,t->a.z},E[3]={t->e1.x,t->e1.y,t->e1.z},F[3]={t->e2.x,t->e2.y,t->e2.z};int b=(A[k]+(E[k]+F[k])/3-cl[k])/w*B;if(b>=B)b=B-1;if(b<0)b=0;cn[b]++;for(int q=0;q<3;q++){float a0=fminf(A[q],fminf(A[q]+E[q],A[q]+F[q])),a1=fmaxf(A[q],fmaxf(A[q]+E[q],A[q]+F[q]));if(a0<lo[b][q])lo[b][q]=a0;if(a1>hi[b][q])hi[b][q]=a1;}}
  for(int c=1;c<B;c++){float l[2][3],h[2][3];int m[2]={0,0};for(int z=0;z<2;z++)for(int q=0;q<3;q++){l[z][q]=1e9;h[z][q]=-1e9;}for(int b=0;b<B;b++){int z=b>=c;m[z]+=cn[b];for(int q=0;q<3;q++){if(lo[b][q]<l[z][q])l[z][q]=lo[b][q];if(hi[b][q]>h[z][q])h[z][q]=hi[b][q];}}if(!m[0]||!m[1])continue;float co=0;for(int z=0;z<2;z++){float a=h[z][0]-l[z][0],b=h[z][1]-l[z][1],d=h[z][2]-l[z][2];co+=m[z]*(a*b+b*d+a*d);}if(co<bc){bc=co;bk=k;bb=c;}}}
 int m;if(bk<0)m=(s+e)/2;else{m=s;float w=ch[bk]-cl[bk];for(int i=s;i<e;i++){T*t=tr+i;float A[3]={t->a.x,t->a.y,t->a.z},E[3]={t->e1.x,t->e1.y,t->e1.z},F[3]={t->e2.x,t->e2.y,t->e2.z};int b=(A[bk]+(E[bk]+F[bk])/3-cl[bk])/w*B;if(b>=B)b=B-1;if(b<0)b=0;if(b<bb){T q=tr[m];tr[m]=tr[i];tr[i]=q;m++;}}if(m==s||m==e)m=(s+e)/2;}
 int l=nn;nn+=2;nd[me].a=l;nd[me].n=0;build(l,s,m);build(l+1,m,e);}
// closest (any=0) or any hit. returns tri index or -1
static int ray(V o,V d,float tm,int st,int any,float*th){float ix_[3]={1/(fabsf(d.x)<1e-9f?1e-9f:d.x),1/(fabsf(d.y)<1e-9f?1e-9f:d.y),1/(fabsf(d.z)<1e-9f?1e-9f:d.z)};float O[3]={o.x,o.y,o.z};int sk[64],sp=0,hit=-1;sk[sp++]=0;
 while(sp){N*n=&nd[sk[--sp]];float a=0,b=tm;for(int k=0;k<3;k++){float p=(n->lo[k]-O[k])*ix_[k],q=(n->hi[k]-O[k])*ix_[k];float mn=p<q?p:q,mx=p<q?q:p;if(mn>a)a=mn;if(mx<b)b=mx;}if(a>b)continue;
  if(n->n){for(int i=n->a;i<n->a+n->n;i++){T*t=tr+i;if(st<t->f||st>t->t)continue;V p=X(d,t->e2);float det=Dt(t->e1,p);if(fabsf(det)<1e-9f)continue;float iv=1/det;V s=S(o,t->a);float u=Dt(s,p)*iv;if(u<0||u>1)continue;V q=X(s,t->e1);float w=Dt(d,q)*iv;if(w<0||u+w>1)continue;float tt=Dt(t->e2,q)*iv;if(tt>1e-4f&&tt<tm){tm=tt;hit=i;if(any)return i;}}}
  else{N*l=&nd[n->a];float c0=0,c1=0;for(int k=0;k<3;k++){c0+=(l->lo[k]+l->hi[k])*(&d.x)[k];c1+=(l[1].lo[k]+l[1].hi[k])*(&d.x)[k];}if(c0<c1){sk[sp++]=n->a+1;sk[sp++]=n->a;}else{sk[sp++]=n->a;sk[sp++]=n->a+1;}}}
 if(th)*th=tm;return hit;}
typedef struct{V p,c,n;float pw,r;int f,t;}L;
int main(int c,char**g){(void)cmp;(void)ax;(void)ce;long z;v=rd(g[1],"v.f32",&z);nv=z/64;ix=rd(g[1],"i.u32",&z);nt=z/12;int NS=c>2?atoi(g[2]):48;
 tr=malloc(sizeof(T)*nt);for(int i=0;i<nt;i++){float*a=v+16*ix[i*3],*b=v+16*ix[i*3+1],*d=v+16*ix[i*3+2];T*t=tr+i;t->a=(V){a[0],a[1],a[2]};t->e1=(V){b[0]-a[0],b[1]-a[1],b[2]-a[2]};t->e2=(V){d[0]-a[0],d[1]-a[1],d[2]-a[2]};t->id=i;t->f=a[12];t->t=a[13];t->neon=a[11]==10;}
 nd=malloc(sizeof(N)*(nt*2+4));nn=1;build(0,0,nt);
 L l[400];int nl=0;char p[600];sprintf(p,"%s/lights.txt",g[1]);FILE*h=fopen(p,"r");while(fscanf(h,"%f %f %f %f %f %f %f %f %f %f %f %d %d",&l[nl].p.x,&l[nl].p.y,&l[nl].p.z,&l[nl].c.x,&l[nl].c.y,&l[nl].c.z,&l[nl].pw,&l[nl].n.x,&l[nl].n.y,&l[nl].n.z,&l[nl].r,&l[nl].f,&l[nl].t)==13)nl++;fclose(h);
 V*dir=malloc(sizeof(V)*NS);for(int i=0;i<NS;i++){float u=(i+.5f)/NS,ph=i*2.399963f,r=sqrtf(u);dir[i]=(V){r*cosf(ph),r*sinf(ph),sqrtf(1-u)};}
 float(*al)[3]=malloc(12L*nv);for(int i=0;i<nv;i++)for(int k=0;k<3;k++){float a=powf(v[i*16+8+k]/255,2.2f)*.8f;al[i][k]=a;}
 float(*dr)[3]=malloc(12L*nv),(*b1)[3]=malloc(12L*nv);int*hid=malloc(4L*nv*NS);unsigned char*o=malloc(3L*nv);
 for(int st=1;st<=6;st++){
  #pragma omp parallel for schedule(dynamic,2048)
  for(int i=0;i<nv;i++){float*q=v+i*16;dr[i][0]=dr[i][1]=dr[i][2]=0;if(st<q[12]||st>q[13])continue;V n={q[3],q[4],q[5]},P={q[0]+n.x*.07f,q[1]+n.y*.07f,q[2]+n.z*.07f};
   for(int j=0;j<nl;j++){if(st<l[j].f||st>l[j].t)continue;float vis=0;V w=S(l[j].p,P);float d2=Dt(w,w);if(l[j].pw/(d2+1.5f)<.012f)continue;int K=3;for(int k=0;k<K;k++){V t=l[j].p;float r=l[j].r;static const float J[3][3]={{.6f,.5f,-.6f},{-.8f,.1f,.4f},{.2f,-.7f,.5f}};t.x+=J[k][0]*r;t.y+=J[k][1]*r;t.z+=J[k][2]*r;V e=S(t,P);float d=sqrtf(Dt(e,e));e.x/=d;e.y/=d;e.z/=d;float nd2=Dt(e,n);if(nd2<=0)continue;float f=nd2;float ln=Dt(l[j].n,l[j].n);if(ln>0){float a=-Dt(e,l[j].n)/sqrtf(ln);if(a<=0)continue;f*=a;}if(d>.9f&&ray(P,e,d-.85f,st,1,0)>=0)continue;vis+=f;}
    float a=vis/K*l[j].pw/(d2+1.5f);dr[i][0]+=a*l[j].c.x;dr[i][1]+=a*l[j].c.y;dr[i][2]+=a*l[j].c.z;}
   V t=fabsf(n.y)<.9f?(V){0,1,0}:(V){1,0,0};V bx=X(t,n);float bl=1/sqrtf(Dt(bx,bx));bx.x*=bl;bx.y*=bl;bx.z*=bl;V by=X(n,bx);for(int k=0;k<NS;k++){V s=dir[k],e={bx.x*s.x+by.x*s.y+n.x*s.z,bx.y*s.x+by.y*s.y+n.y*s.z,bx.z*s.x+by.z*s.y+n.z*s.z};hid[(long)i*NS+k]=ray(P,e,90,st,0,0);}}
  float mean=0;for(int ps=0;ps<3;ps++){
   #pragma omp parallel for schedule(static)
   for(int i=0;i<nv;i++){float*q=v+i*16;if(st<q[12]||st>q[13])continue;float s[3]={0,0,0};for(int k=0;k<NS;k++){int t=hid[(long)i*NS+k];if(t<0){s[0]+=.05f;s[1]+=.07f;s[2]+=.13f;continue;}unsigned*w=ix+3*tr[t].id;if(tr[t].neon){for(int j=0;j<3;j++)s[j]+=al[w[0]][j]*.7f;continue;}for(int m=0;m<3;m++)for(int j=0;j<3;j++)s[j]+=al[w[m]][j]*(dr[w[m]][j]+(ps?b1[w[m]][j]:0))/3;}
    for(int j=0;j<3;j++){float a=s[j]/NS;if(ps==2){float L_=dr[i][j]+a*1.35f+(j==2?.022f:j==1?.016f:.016f);L_=powf(fminf(L_/6,1),1/2.2f);o[i*3+j]=(unsigned char)(L_*255+.5f);}else ((float(*)[3])b1)[i][j]=a;}}}
  (void)mean;for(int i=0;i<nv;i++){float*q=v+i*16;if(st<q[12]||st>q[13])o[i*3]=o[i*3+1]=o[i*3+2]=0;}
  sprintf(p,"%s/l%d.u8",g[1],st);h=fopen(p,"wb");fwrite(o,1,3L*nv,h);fclose(h);printf("step %d done\n",st);fflush(stdout);}
}
