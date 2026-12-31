// Fewer triangles, the same person. Half-edge collapse by quadric error: a corner is pulled on to a neighbour that already exists, so bone weights, painted colours and light stay true. Owner: characters.
#include <stdlib.h>
#include <math.h>
#include <string.h>
typedef struct{double a[10];}Q;typedef struct{double c;int u,v,s;}H;
static void addp(Q*q,double x,double y,double z,double d,double w){double p[4]={x,y,z,d};int k=0;for(int i=0;i<4;i++)for(int j=i;j<4;j++)q->a[k++]+=w*p[i]*p[j];}
static double ev(const Q*q,const double*p){double v[4]={p[0],p[1],p[2],1},s=0;int k=0;for(int i=0;i<4;i++)for(int j=i;j<4;j++)s+=q->a[k++]*v[i]*v[j]*(i==j?1:2);return s;}
static H*hp;static int hn,hc;
static void push(H h){if(hn==hc){hc=hc?hc*2:65536;hp=realloc(hp,hc*sizeof(H));}int i=hn++;while(i&&hp[(i-1)/2].c>h.c){hp[i]=hp[(i-1)/2];i=(i-1)/2;}hp[i]=h;}
static H pop(void){H r=hp[0],h=hp[--hn];int i=0;for(;;){int c=2*i+1;if(c>=hn)break;if(c+1<hn&&hp[c+1].c<hp[c].c)c++;if(hp[c].c>=h.c)break;hp[i]=hp[c];i=c;}if(hn)hp[i]=h;return r;}
typedef struct{int*t;int n,c;}L;static void app(L*l,int x){if(l->n==l->c){l->c=l->c?l->c*2:8;l->t=realloc(l->t,l->c*sizeof(int));}l->t[l->n++]=x;}
static void nrm(const double*a,const double*b,const double*c,double*n){double u[3],v[3];for(int i=0;i<3;i++){u[i]=b[i]-a[i];v[i]=c[i]-a[i];}n[0]=u[1]*v[2]-u[2]*v[1];n[1]=u[2]*v[0]-u[0]*v[2];n[2]=u[0]*v[1]-u[1]*v[0];}
// P: place of each welded corner (np), A: na numbers of each corner of the mesh (nv) that should not change much, W: corner -> welded, T: triangles over corners (nt), lock: welded corners that stay. Returns triangles left, T rewritten
int lean(const double*P,int np,const double*A,int na,const int*W,int nv,int*T,int nt,const unsigned char*lock,int want,double worst){
 Q*q=calloc(np,sizeof(Q));int*st=calloc(np,sizeof(int)),*dead=calloc(nt,sizeof(int));char*gone=calloc(np,1);L*f=calloc(np,sizeof(L));int*rep=malloc(np*sizeof(int));for(int i=0;i<nv;i++)rep[W[i]]=i;
 int live=0;hn=0;
 for(int t=0;t<nt;t++){int a=W[T[3*t]],b=W[T[3*t+1]],c=W[T[3*t+2]];if(a==b||b==c||a==c){dead[t]=1;continue;}live++;double n[3];nrm(P+3*a,P+3*b,P+3*c,n);double l=sqrt(n[0]*n[0]+n[1]*n[1]+n[2]*n[2]);if(l>1e-14){double w=l*.5;for(int i=0;i<3;i++)n[i]/=l;double d=-(n[0]*P[3*a]+n[1]*P[3*a+1]+n[2]*P[3*a+2]);addp(q+a,n[0],n[1],n[2],d,w);addp(q+b,n[0],n[1],n[2],d,w);addp(q+c,n[0],n[1],n[2],d,w);}app(f+a,t);app(f+b,t);app(f+c,t);}
 // edges of cloth keep their line
 for(int u=0;u<np;u++)for(int i=0;i<f[u].n;i++){int t=f[u].t[i];for(int e=0;e<3;e++){int a=W[T[3*t+e]],b=W[T[3*t+(e+1)%3]];if(a!=u)continue;int k=0;for(int j=0;j<f[a].n;j++){int s=f[a].t[j];for(int g=0;g<3;g++)if(W[T[3*s+g]]==b)k++;}if(k==1){double n[3],m[3],c[3];nrm(P+3*W[T[3*t]],P+3*W[T[3*t+1]],P+3*W[T[3*t+2]],n);for(int g=0;g<3;g++)m[g]=P[3*b+g]-P[3*a+g];c[0]=m[1]*n[2]-m[2]*n[1];c[1]=m[2]*n[0]-m[0]*n[2];c[2]=m[0]*n[1]-m[1]*n[0];double l=sqrt(c[0]*c[0]+c[1]*c[1]+c[2]*c[2]),w=m[0]*m[0]+m[1]*m[1]+m[2]*m[2];if(l>1e-14){for(int g=0;g<3;g++)c[g]/=l;double d=-(c[0]*P[3*a]+c[1]*P[3*a+1]+c[2]*P[3*a+2]);addp(q+a,c[0],c[1],c[2],d,w*6);addp(q+b,c[0],c[1],c[2],d,w*6);}}}}
#define COST(u,v) ({Q s=q[u];for(int k_=0;k_<10;k_++)s.a[k_]+=q[v].a[k_];double e_=fabs(ev(&s,P+3*(v)));double l_=0;for(int g_=0;g_<3;g_++){double d_=P[3*(u)+g_]-P[3*(v)+g_];l_+=d_*d_;}double c_=0;for(int g_=0;g_<na;g_++){double d_=A[(size_t)rep[u]*na+g_]-A[(size_t)rep[v]*na+g_];c_+=d_*d_;}e_+l_*l_*.02+l_*l_*c_;})
#define TRY(u,v) if(!lock[u]){H h={COST(u,v),u,v,st[u]+st[v]};push(h);}
 for(int t=0;t<nt;t++)if(!dead[t])for(int e=0;e<3;e++){int a=W[T[3*t+e]],b=W[T[3*t+(e+1)%3]];TRY(a,b)TRY(b,a)}
 int*mark=calloc(np,sizeof(int)),mk=0;
 while(live>want&&hn){H h=pop();int u=h.u,v=h.v;if(h.c>worst)break;if(gone[u]||gone[v]||h.s!=st[u]+st[v])continue;
  mk++;int common=0,shared=0;for(int i=0;i<f[v].n;i++){int t=f[v].t[i];if(dead[t])continue;for(int e=0;e<3;e++)mark[W[T[3*t+e]]]=mk;}
  int seen[64],ns=0,ok=1;for(int i=0;i<f[u].n&&ok;i++){int t=f[u].t[i];if(dead[t])continue;int hasv=0;for(int e=0;e<3;e++)if(W[T[3*t+e]]==v)hasv=1;shared+=hasv;for(int e=0;e<3;e++){int x=W[T[3*t+e]];if(x==u||x==v||mark[x]!=mk)continue;int z=0;for(int k=0;k<ns;k++)if(seen[k]==x)z=1;if(!z&&ns<64)seen[ns++]=x;}
   if(!hasv){int c[3];double n0[3],n1[3];for(int e=0;e<3;e++)c[e]=W[T[3*t+e]];nrm(P+3*c[0],P+3*c[1],P+3*c[2],n0);for(int e=0;e<3;e++)if(c[e]==u)c[e]=v;nrm(P+3*c[0],P+3*c[1],P+3*c[2],n1);double d=n0[0]*n1[0]+n0[1]*n1[1]+n0[2]*n1[2],l0=n0[0]*n0[0]+n0[1]*n0[1]+n0[2]*n0[2],l1=n1[0]*n1[0]+n1[1]*n1[1]+n1[2]*n1[2];if(d<.35*sqrt(l0*l1)||l1<1e-20)ok=0;}}
  common=ns;if(!ok||common!=shared||!shared)continue;
  // each corner of u goes over to the corner of v that it was joined to, or the most alike
  for(int i=0;i<f[u].n;i++){int t=f[u].t[i];if(dead[t])continue;int hv=0,ku=-1;for(int e=0;e<3;e++){if(W[T[3*t+e]]==v)hv=1;if(W[T[3*t+e]]==u)ku=e;}if(hv){dead[t]=1;live--;continue;}
   int cu=T[3*t+ku],best=-1;double bd=1e30;for(int j=0;j<f[v].n;j++){int s=f[v].t[j];for(int e=0;e<3;e++)if(W[T[3*s+e]]==v){int cv=T[3*s+e];double d=0;for(int g=0;g<na;g++){double x=A[(size_t)cu*na+g]-A[(size_t)cv*na+g];d+=x*x;}if(d<bd){bd=d;best=cv;}}}
   T[3*t+ku]=best;app(f+v,t);}
  for(int k=0;k<10;k++)q[v].a[k]+=q[u].a[k];gone[u]=1;st[v]++;int m=0;for(int i=0;i<f[v].n;i++)if(!dead[f[v].t[i]])f[v].t[m++]=f[v].t[i];f[v].n=m;
  for(int i=0;i<m;i++)for(int e=0;e<3;e++){int x=W[T[3*f[v].t[i]+e]];if(x!=v&&!gone[x]){TRY(v,x)TRY(x,v)}}}
 int m=0;for(int t=0;t<nt;t++)if(!dead[t]){T[3*m]=T[3*t];T[3*m+1]=T[3*t+1];T[3*m+2]=T[3*t+2];m++;}
 for(int i=0;i<np;i++)free(f[i].t);free(f);free(q);free(st);free(dead);free(gone);free(rep);free(mark);return m;}
