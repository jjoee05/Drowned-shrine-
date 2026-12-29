/* Wrinkle mesh: a garment given more cloth than it has room for, held within a little of its own shape. gcc -O3 -march=native -shared -fPIC -o /tmp/wz/wrinkle.so people/wrinkle.c -lm. Owner: people chat. */
#include <math.h>
static void pull(float*x,int a,int b,float rest,float k,const float*w){float d0=x[3*b]-x[3*a],d1=x[3*b+1]-x[3*a+1],d2=x[3*b+2]-x[3*a+2];float l=sqrtf(d0*d0+d1*d1+d2*d2)+1e-9f,wa=w[a],wb=w[b],s=wa+wb;if(s<1e-6f)return;float c=k*(l-rest)/l/s;
 x[3*a]+=c*wa*d0;x[3*a+1]+=c*wa*d1;x[3*a+2]+=c*wa*d2;x[3*b]-=c*wb*d0;x[3*b+1]-=c*wb*d1;x[3*b+2]-=c*wb*d2;}
void solve(int n,float*x,const float*x0,const float*nn,const float*out,const float*in,const float*w,int m,const int*e,const float*r,int mb,const int*eb,const float*rb,float kb,float goal,int it){
 for(int q=0;q<it;q++){
  float kk=q<it/2?1.0f:.7f;
  if(q&1)for(int i=0;i<m;i++)pull(x,e[2*i],e[2*i+1],r[i],kk,w);else for(int i=m-1;i>=0;i--)pull(x,e[2*i],e[2*i+1],r[i],kk,w);
  for(int i=0;i<mb;i++)pull(x,eb[2*i],eb[2*i+1],rb[i],kb,w);
  for(int i=0;i<n;i++){float d[3],dn=0;for(int k=0;k<3;k++){d[k]=x[3*i+k]-x0[3*i+k];dn+=d[k]*nn[3*i+k];}float t2=0,t[3];for(int k=0;k<3;k++){t[k]=d[k]-dn*nn[3*i+k];t2+=t[k]*t[k];}
   float o=out[i],a=in[i];if(dn>o)dn=o;if(dn<-a)dn=-a;float R=.8f*(o+a)*.5f+1e-5f,l=sqrtf(t2);float s=l>R?R/l:1.f;dn*=1-goal;s*=1-goal;for(int k=0;k<3;k++)x[3*i+k]=x0[3*i+k]+dn*nn[3*i+k]+t[k]*s;}
 }}
