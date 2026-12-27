// What makes each place itself: where land rises, what covers it, what stands in it. Metres; y 0 is the water; azimuth 0 faces the moon.
static float ERK=.5f,TANMAX=1.1f,FOGA=1.f/42000,FOGB=1.f/2600,FOGH=60,RNEAR0=300,RNEAR1=2000,RFAR0=2000;
static const v3 GOLD={.60f,.33f,.050f},RUST={.40f,.125f,.035f},LEAF={.085f,.165f,.036f},PINE={.030f,.068f,.040f},GRASS={.17f,.235f,.05f},ROCK={.25f,.265f,.235f},ROCKD={.085f,.095f,.092f},SNOW={.80f,.84f,.90f},SAND={.33f,.27f,.17f},WATER={.022f,.05f,.055f},STRAW={.40f,.30f,.12f};
static void setup(void){ if(place==HOME){ FOGH=52; FOGB=1.f/1500; FOGA=1.f/27000; } if(place==STAIR){ eyeY=30; FOGH=45; FOGB=1.f/1500; } if(place==MARSH){ eyeY=5; FOGH=90; FOGB=1.f/3600; FOGA=1.f/26000; } if(place==BOSS){ eyeY=5; RNEAR0=170; FOGB=1.f/2200; } }
// ---- towers of the drowned city: height at a point, and which tower
typedef struct { float h,u,w,id,top; } Tw;
static Tw tower(float x,float z){ Tw t={0,0,0,0,0}; if(layer||place!=HOME) return t; float r=hypotf(x,z); if(r<620||r>1950) return t; float az=azOf(x,z), dens=fmaxf(bump(az,35,30),bump(az,-64,24)*.8f)*(1-smooth(1500,1950,r)); if(dens<=0) return t; float C=128; int ci=floorf(x/C),cj=floorf(z/C);
  for(int b=-1;b<=1;b++) for(int a=-1;a<=1;a++){ int i=ci+a,j=cj+b; if(hash2(i,j,80)>dens*.62f) continue; float X=(i+.2f+.6f*hash2(i,j,81))*C,Z=(j+.2f+.6f*hash2(i,j,82))*C, k=hash2(i,j,83), top=22+150*k*k*k+34*hash2(i,j,84), R=15+15*hash2(i,j,85)+top*.075f; float ya=hash2(i,j,86)*3.1f, dx=(x-X)*cosf(ya)-(z-Z)*sinf(ya),dz=(x-X)*sinf(ya)+(z-Z)*cosf(ya); int round=hash2(i,j,87)<.45f; float d=round?hypotf(dx,dz):fmaxf(fabsf(dx),fabsf(dz)); if(d>R) continue; float q=d/R; float h=top; if(q>.84f) h=top*.52f; if(q>.94f) h=top*.16f; if(q<.5f&&k>.45f) h=top*1.22f; if(q<.24f&&k>.6f) h=top*1.42f;
    h-=smooth(-.2f,1,(dx/R)*(hash2(i,j,88)-.2f)*1.6f+(vnoise(dx*.25f,dz*.25f,89)-.5f)*.9f)*top*.42f; if(h>t.h){ t.h=h; t.u=round?atan2f(dz,dx)*R:(fabsf(dx)>fabsf(dz)?dz:dx); t.id=hash2(i,j,90); t.w=R; t.top=top; } } return t; }
static float cloudAt(float x,float z){ // the sea of cloud under the Sunken Stair
  float r=hypotf(x,z), k=layer?1.f/900:1.f/210; float b=fbm(x*k,z*k,20,6), q=1-fabsf(2*fbm(x*k*.7f+9,z*k*.7f,31,4)-1); float az=azOf(x,z); float hole=layer?bump(az,172,15)*smooth(2100,2900,r)*(1-smooth(5200,7000,r)):0; float up=layer?1:smooth(290,620,r); return ((layer?(b*330+q*120-200):(b*96+q*50-66))-hole*190)*up-55*(1-up); }
static float uplift(float x,float z){
  float r=hypotf(x,z),az=azOf(x,z);
  if(place==HOME){ if(!layer){ float land=fmaxf(fmaxf(bump(az,95,62),bump(az,185,78)),bump(az,-112,58)*1.05f); float e=fbm(x*.0021f,z*.0021f,11,4); float in=smooth(.36f,.62f,e*.62f+land*.42f+smooth(500,1500,r)*.12f-.10f)*smooth(330,620,r)*(land>.04f); float isl=smooth(.66f,.72f,fbm(x*.006f+40,z*.006f,15,3))*smooth(430,560,r)*(1-smooth(700,900,fabsf(r-1000)))*.35f; float q=fmaxf(in,isl); float roll=fbm(x*.0013f+8,z*.0013f,19,3); q*=.10f+2.6f*smooth(.34f,.74f,roll); return q<.03f?-1:q*3.4f*(.45f+smooth(600,1900,r)); }
    float e=fbm(x*.00016f+3,z*.00016f,12,5), low=1-.62f*bump(az,0,34); float ring=smooth(2700,6800,r)*(1-.35f*smooth(9500,17000,r)); float lake=bump(az,4,26)*smooth(5200,3600,r)+bump(az,-42,14)*smooth(6400,3600,r); float q=ring*smooth(.24f,.62f,e)*low+.10f*smooth(2100,3100,r)-lake; q+=.55f*bump(az,-58,13)*bump(r,8200,3400)+.7f*bump(az,52,14)*bump(r,8600,3300)+.5f*bump(az,128,20)*bump(r,7600,3400)+.55f*bump(az,-140,22)*bump(r,8600,3800); return q<.03f?-1:q*52; }
  if(place==MARSH){ if(!layer) return -1; float e=fbm(x*.0002f,z*.0002f,12,5), q=smooth(6500,12500,r)*smooth(.28f,.66f,e)*(1-.75f*bump(az,-8,52))+.05f*smooth(3600,5200,r)*smooth(.4f,.55f,e); return q<.02f?-1:q*17; }
  if(place==STAIR){ float side=1-bump(az,180,74); if(!layer){ float e=fbm(x*.0034f,z*.0034f,14,4); float q=smooth(.52f,.60f,e+.09f*side-.06f)*smooth(330,520,r)*(.30f+.8f*side)*(1-.55f*bump(az,0,26)); float ci=floorf(x/330),cj=floorf(z/330); for(int b=-1;b<=1;b++) for(int a=-1;a<=1;a++){ int I=ci+a,J=cj+b; if(hash2(I,J,41)>.42f) continue; float d=hypotf(x-(I+.2f+.6f*hash2(I,J,42))*330,z-(J+.2f+.6f*hash2(I,J,43))*330), R=26+46*hash2(I,J,44); q=fmaxf(q,smooth(R*1.5f,R*.7f,d+(e-.5f)*70)*(.35f+.65f*hash2(I,J,45))*smooth(380,520,r)); } return q<.03f?-1:q*7.5f; }
    float e=fbm(x*.00022f+7,z*.00022f,12,5), q=smooth(2300,6000,r)*smooth(.34f,.62f,e)*(.35f+.75f*side)*(1-.5f*bump(az,0,30)); return q<.03f?-1:q*46; }
  // Moon Pool: a crater wall, open a little toward the moon
  if(!layer){ float w=fbm(x*.004f,z*.004f,14,4), R=430+150*(w-.5f)*2; float q=smooth(R-190,R+40,r)*(1-.78f*bump(az,0,27))*(.72f+.55f*fbm(sinf(az*PI/180)*2.1f+5,cosf(az*PI/180)*2.1f,17,3))*(1-.72f*smooth(R+50,R+380,r)); return q<.03f?-1:q*11; }
  float e=fbm(x*.0002f,z*.0002f,12,5),q=smooth(2400,7000,r)*smooth(.26f,.6f,e)*(1-.55f*bump(az,0,30)); return q<.03f?-1:q*46; }
static float topOf(void){ if(layer) return place==MARSH?1250:place==STAIR?2900:place==HOME?3300:2700; return (float[]){205,6,215,158}[place]; }
static float finish(float x,float z,float h){ static float k; (void)k;
  if(place==MARSH&&!layer){ float r=hypotf(x,z), n=fbm(x*.0065f,z*.0065f,21,4), c=fabsf(fbm(x*.0042f+5,z*.0042f,25,4)-.5f)*2; float land=smooth(.10f,.20f,c)*smooth(.33f,.42f,n)*smooth(250,340,r); return land*(1.2f+4.5f*n)-.6f*(1-land); }
  if(place==MARSH) return h<2? (fbm(x*.0012f,z*.0012f,25,4)-.46f)*60 : h;
  if(place==STAIR) return h;
  return h; }
static int isFlat(float x,float z,float h){ if(place==STAIR) return h<=cloudAt(x,z); return h<=.4f; }
static float detailK(float x,float z,float h){ if(place==MARSH&&!layer) return .05f; return smooth(0,layer?120:14,h); }
static float base(float x,float z,float h){ if(place==STAIR) return fmaxf(h,cloudAt(x,z)); if(h<=.4f) h=0; Tw t=tower(x,z); return fmaxf(h,t.h); }
static float startAt(float x,float z){ float R=hypotf(x,z),a=layer?RFAR0:RNEAR0; return smooth(a*1.02f,a*(layer?1.4f:1.25f),R); }
static float forest(float x,float z,float h,float st){ if(startAt(x,z)<.6f) return 0; if(tower(x,z).h>.5f) return 0; float n=fbm(x*(layer?.0011f:.008f),z*(layer?.0011f:.008f),50,4);
  if(place==MARSH&&!layer) return h>.8f?smooth(.46f,.60f,n)*.75f:0; if(place==STAIR&&h<cloudAt(x,z)+3) return 0; if(h<1.5f) return 0;
  float line=place==HOME?1050:place==STAIR?1000:place==BOSS?620:500; line+=(n-.5f)*700; float d=smooth(.36f,.52f,n+.06f)*(1-smooth(.85f,1.25f,st))*(1-smooth(line*.72f,line,layer?h:0)); if(place==BOSS) d*=.42f; return d*.93f; }
static float coniferAt(float x,float z,float h){ if(place==MARSH) return .06f; if(place==BOSS) return 1.1f; float n=fbm(x*.0016f+3,z*.0016f,55,3); return clampf(smooth(.42f,.58f,n+(layer?h*.00030f:h*.0006f))*(place==STAIR?1.2f:.95f),.06f,.96f); }
static v3 leaf(v3 p,float id,int con,float g){ float st=fbm(p.x*(layer?.0016f:.011f),p.z*(layer?.0016f:.011f),58,3), k=id*.55f+st*.75f-.15f; (void)g; v3 c; if(con){ c=lerp(PINE,V(.055f,.095f,.035f),id); if(place==BOSS) c=mul(c,.8f); return c; }
  if(place==MARSH) return mul(lerp(V(.13f,.19f,.055f),k>.66f?GOLD:LEAF,clampf(k,0,1)*.75f),.75f+.5f*id);
  if(place==STAIR) k-=.14f; c=k<.36f?lerp(LEAF,V(.20f,.23f,.045f),k/.36f):k<.62f?lerp(V(.20f,.23f,.045f),GOLD,(k-.36f)/.26f):lerp(GOLD,RUST,clampf((k-.62f)/.22f,0,1)); return mul(c,.72f+.5f*id); }
static v3 rock(v3 p,v3 n){ float s=layer?1:9; float w=fbm(p.x*.004f*s,p.z*.004f*s,60,4); float b=vnoise(p.y*(layer?.022f:.16f)+w*9,w*5,61)*.6f+vnoise(p.y*(layer?.075f:.55f)+w*20,3,62)*.4f; float str=vnoise((p.x-p.z)*(layer?.02f:.18f),p.y*(layer?.003f:.03f),63); (void)n; v3 c=lerp(ROCKD,place==STAIR?V(.30f,.28f,.22f):ROCK,.25f+.55f*b+.35f*(str-.5f)); if(!layer){ float f=fbm(p.x*.32f+p.y*.21f,p.z*.32f-p.y*.27f,64,4), k=fabsf(vnoise((p.x+p.z)*.16f,p.y*.05f,68)-.5f); c=mul(c,.45f+1.05f*f); c=mul(c,1-.45f*smooth(.06f,.0f,k)); c=lerp(c,V(.10f,.13f,.045f),.6f*smooth(.55f,.68f,fbm(p.x*.06f,p.z*.06f+p.y*.05f,69,3))); } return lerp(c,V(.24f,.19f,.13f),.45f*smooth(.45f,.75f,w)); }
static v3 skin(v3 p,v3 n,float st,float g,float r,Px*o){
  float x=p.x,z=p.z; if(place==STAIR){ float cl=cloudAt(x,z); if(g<=cl+.5f){ o->cov=2; float k=smooth(-20,60,cl); return mul(lerp(V(.34f,.40f,.48f),V(.60f,.61f,.62f),k),.55f+.75f*fbm(x*(layer?.004f:.021f),z*(layer?.004f:.021f),29,4)); } }
  Tw t=tower(x,z); if(t.h>.5f&&g>=t.h-1.f){ float y=p.y; float wy=y/7.5f-floorf(y/7.5f), wu=t.u/5.2f-floorf(t.u/5.2f); int fy=floorf(y/7.5f),fu=floorf(t.u/5.2f); float hh=hash2(fu+(int)(t.id*999),fy,91); v3 c=lerp(V(.37f,.385f,.36f),V(.27f,.295f,.285f),t.id); c=mul(c,.72f+.5f*vnoise(t.u*.35f,y*.12f,92)); if(n.y<.6f){ float grp=vnoise(fu*.31f+t.id*50,fy*.27f,94), hole=fbm(t.u*.05f+t.id*30,y*.035f,95,4); float ax=(wu-.5f)*2.9f; if(grp>.40f&&wy>.16f&&wy<.84f-.34f*ax*ax&&fabsf(ax)<.62f&&hh>.15f) { c=mul(c,.34f); if(hh>.975f) o->teal=.9f; } c=mul(c,1-.72f*smooth(.62f,.68f,hole)); if(fabsf(ax)>1.18f) c=mul(c,1.16f); if((fy%7)==0&&wy<.45f) c=lerp(c,V(.25f,.21f,.13f),.35f); c=lerp(c,V(.05f,.085f,.05f),smooth(9,0,y)*.8f+.35f*smooth(.55f,.8f,vnoise(t.u*.2f,y*.05f,93))); } else c=lerp(c,GRASS,.75f); return c; }
  if(g<=.4f){ o->water=1; return WATER; }
  float nz=fbm(x*(layer?.002f:.02f),z*(layer?.002f:.02f),65,4);
  if(place==MARSH&&!layer){ v3 c=lerp(STRAW,GRASS,smooth(.35f,.65f,nz)); return mul(c,.55f+.7f*vnoise(x*.7f,z*.7f,66)); }
  v3 grass=lerp(GRASS,STRAW,smooth(.40f,.66f,nz)); if(layer) grass=lerp(grass,V(.17f,.16f,.09f),smooth(500,1100,g)); if(place==BOSS) grass=mul(lerp(grass,ROCKD,.4f),.7f);
  v3 c=lerp(grass,rock(p,n),smooth(.86f,.70f,n.y+(nz-.5f)*.16f)); if(!layer&&g<2.2f) c=lerp(SAND,c,smooth(.8f,2.2f,g)); 
  if(layer){ float line=(place==MARSH?620:place==STAIR?1050:980)+(nz-.5f)*700; float s=smooth(line-90,line+160,g)*smooth(.44f,.62f,n.y+(nz-.5f)*.25f+smooth(line,line+900,g)*.12f); c=lerp(c,SNOW,s); }
  (void)st;(void)r; return c; }
