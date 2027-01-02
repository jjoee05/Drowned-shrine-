/* people/far.c: takes triangles off a body by folding a corner into its neighbour. No new corners are made, so pictures, weave and bones stay as they were. Built and called by people/far.py. Owner: craft. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef double D; typedef struct{D a[10],w;}Q; typedef struct{D c;int u,v,su,sv;}E;
static E*H;static int hn,hc;
static void push(E e){if(hn==hc){hc=hc?hc*2:1<<16;H=realloc(H,sizeof(E)*hc);}int i=hn++;while(i){int p=(i-1)/2;if(H[p].c<=e.c)break;H[i]=H[p];i=p;}H[i]=e;}
static E pop(void){E r=H[0],e=H[--hn];int i=0;for(;;){int c=2*i+1;if(c>=hn)break;if(c+1<hn&&H[c+1].c<H[c].c)c++;if(H[c].c>=e.c)break;H[i]=H[c];i=c;}if(hn)H[i]=e;return r;}
static void addp(Q*q,D*n,D d,D w){D p[4]={n[0],n[1],n[2],d};int k=0;for(int i=0;i<4;i++)for(int j=i;j<4;j++)q->a[k++]+=w*p[i]*p[j];q->w+=w;}
static D ev(Q*q,const float*v){D p[4]={v[0],v[1],v[2],1},s=0;int k=0;for(int i=0;i<4;i++)for(int j=i;j<4;j++)s+=q->a[k++]*p[i]*p[j]*(i==j?1:2);return fabs(s);}
/* V corners: xyz; pos: which place each corner stands on (same place = same number); lock per place; imp per corner; skin = nb floats a corner; tri; returns new count of triangles, tri rewritten */
int far(int nv,const float*V,const int*pos,int np,const unsigned char*lock,const float*imp,int nb,const float*skin,int nt,int*T,int want,double*worst){
 int*first=malloc(4*np);int*rep=malloc(4*np);for(int i=0;i<np;i++)first[i]=-1,rep[i]=-1;for(int i=0;i<nv;i++)if(rep[pos[i]]<0)rep[pos[i]]=i;
 int*nx=malloc(4*3*nt);for(int t=0;t<nt;t++)for(int k=0;k<3;k++){int p=pos[T[3*t+k]];nx[3*t+k]=first[p];first[p]=3*t+k;}
 Q*q=calloc(np,sizeof(Q));int*st=calloc(np,4);unsigned char*dead=calloc(nt,1),*edge=calloc(np,1);int live=nt;
 for(int t=0;t<nt;t++){const float*a=V+3*T[3*t],*b=V+3*T[3*t+1],*c=V+3*T[3*t+2];D u[3],v[3],n[3];for(int k=0;k<3;k++)u[k]=b[k]-a[k],v[k]=c[k]-a[k];n[0]=u[1]*v[2]-u[2]*v[1];n[1]=u[2]*v[0]-u[0]*v[2];n[2]=u[0]*v[1]-u[1]*v[0];D l=sqrt(n[0]*n[0]+n[1]*n[1]+n[2]*n[2]);if(l<1e-14)continue;for(int k=0;k<3;k++)n[k]/=l;D d=-(n[0]*a[0]+n[1]*a[1]+n[2]*a[2]);for(int k=0;k<3;k++)addp(q+pos[T[3*t+k]],n,d,l*.5);
  for(int k=0;k<3;k++){int p=pos[T[3*t+k]],r=pos[T[3*t+(k+1)%3]],shared=0;for(int x=first[p];x>=0;x=nx[x]){int s=x/3;if(s==t)continue;for(int m=0;m<3;m++)if(pos[T[3*s+m]]==r)shared++;}if(!shared){edge[p]=edge[r]=1;const float*A=V+3*T[3*t+k],*B=V+3*T[3*t+(k+1)%3];D e[3]={B[0]-A[0],B[1]-A[1],B[2]-A[2]},m[3]={e[1]*n[2]-e[2]*n[1],e[2]*n[0]-e[0]*n[2],e[0]*n[1]-e[1]*n[0]};D L=sqrt(m[0]*m[0]+m[1]*m[1]+m[2]*m[2]);if(L>1e-9){for(int z=0;z<3;z++)m[z]/=L;D dd=-(m[0]*A[0]+m[1]*A[1]+m[2]*A[2]);addp(q+p,m,dd,L*L*2);addp(q+r,m,dd,L*L*2);}}}}
#define COST(u,v) ({Q s;for(int z_=0;z_<10;z_++)s.a[z_]=q[u].a[z_]+q[v].a[z_];s.w=q[u].w+q[v].w;const float*A_=V+3*rep[u],*B_=V+3*rep[v];D l_=0;for(int z_=0;z_<3;z_++)l_+=(A_[z_]-B_[z_])*(A_[z_]-B_[z_]);D sk=0;for(int z_=0;z_<nb;z_++)sk+=fabs(skin[rep[u]*nb+z_]-skin[rep[v]*nb+z_]);(ev(&s,B_)/(s.w+1e-12)+l_*(1e-3+.02*sk*sk))*imp[rep[u]];})
#define TRY(u,v) if(!lock[u]&&(!edge[u]||edge[v])){E e={COST(u,v),u,v,st[u],st[v]};push(e);}
 for(int t=0;t<nt;t++)for(int k=0;k<3;k++){int a=pos[T[3*t+k]],b=pos[T[3*t+(k+1)%3]];if(a!=b){TRY(a,b)TRY(b,a)}}
 D w=0;while(live>want&&hn){E e=pop();int u=e.u,v=e.v;if(st[u]!=e.su||st[v]!=e.sv||first[u]<0)continue;
  /* where does each corner that stands on u go? to the one on v that it shares a triangle with */
  int from[16],to[16],n=0,ok=1,shared=0;
  for(int x=first[u];x>=0&&ok;x=nx[x]){int t=x/3,c=T[x];int j=0;while(j<n&&from[j]!=c)j++;if(j==n){if(n==16){ok=0;break;}from[n]=c;to[n++]=-1;}for(int m=0;m<3;m++){int o=T[3*t+m];if(pos[o]==v){shared++;if(to[j]<0)to[j]=o;else if(to[j]!=o)ok=0;}}}
  if(!ok||!shared)continue;for(int j=0;j<n;j++)if(to[j]<0)ok=0;if(!ok)continue;if(edge[u]&&edge[v]&&shared!=1)continue;if(!edge[u]&&shared>2)continue;
  for(int x=first[u];x>=0&&ok;x=nx[x]){int t=x/3,has=0;for(int m=0;m<3;m++)if(pos[T[3*t+m]]==v)has=1;if(has)continue;const float*P[3],*R[3];for(int m=0;m<3;m++){P[m]=V+3*T[3*t+m];R[m]=pos[T[3*t+m]]==u?V+3*rep[v]:P[m];}D N[2][3];for(int s=0;s<2;s++){const float**G=s?R:P;D a[3],b[3];for(int k=0;k<3;k++)a[k]=G[1][k]-G[0][k],b[k]=G[2][k]-G[0][k];N[s][0]=a[1]*b[2]-a[2]*b[1];N[s][1]=a[2]*b[0]-a[0]*b[2];N[s][2]=a[0]*b[1]-a[1]*b[0];}D dt=0,l0=0,l1=0;for(int k=0;k<3;k++)dt+=N[0][k]*N[1][k],l0+=N[0][k]*N[0][k],l1+=N[1][k]*N[1][k];if(dt<=.3*sqrt(l0*l1))ok=0;}
  if(!ok)continue;if(e.c>w)w=e.c;
  for(int x=first[u];x>=0;){int y=nx[x],t=x/3,has=0;for(int m=0;m<3;m++)if(pos[T[3*t+m]]==v)has=1;if(has){if(!dead[t]){dead[t]=1;live--;for(int m=0;m<3;m++){int p=pos[T[3*t+m]];if(p==u)continue;int*l=&first[p];while(*l>=0&&*l!=3*t+m)l=&nx[*l];if(*l>=0)*l=nx[*l];}}}else{int j=0;while(from[j]!=T[x])j++;T[x]=to[j];nx[x]=first[v];first[v]=x;}x=y;}
  first[u]=-1;for(int k=0;k<10;k++)q[v].a[k]+=q[u].a[k];q[v].w+=q[u].w;st[u]++;st[v]++;
  for(int x=first[v];x>=0;x=nx[x])for(int m=0;m<3;m++){int p=pos[T[x/3*3+m]];if(p!=v){TRY(v,p)TRY(p,v)}}}
 int o=0;for(int t=0;t<nt;t++)if(!dead[t]){memmove(T+3*o,T+3*t,12);o++;}*worst=sqrt(w);free(first);free(rep);free(nx);free(q);free(st);free(dead);free(edge);free(H);H=0;hn=hc=0;return o;}
