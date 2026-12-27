// Shaders for the sky: scattered light, volumetric clouds baked into a panorama, layered hills, moon, stars and the drowned city.
import { ATM_GLSL } from './atmosphere.js';
const PI = '#define PI 3.14159265\n';
// Single scattering through air, haze and ozone. Baked small, only when the light changes.
export const SCATTER = PI + /* glsl */`
varying vec2 uv0; uniform vec3 sunDir; uniform float haze;
const float R0=6371e3, R1=6451e3; const vec3 BR=vec3(5.8e-6,13.5e-6,33.1e-6), BO=vec3(.65e-6,1.88e-6,.085e-6);
float shell(vec3 o, vec3 d, float r){ float b=dot(o,d), c=dot(o,o)-r*r, h=b*b-c; return h<0.?-1.:-b+sqrt(h); }
vec3 dens(vec3 p){ float h=max(length(p)-R0,0.); return vec3(exp(-h/8000.),exp(-h/1200.),max(0.,1.-abs(h-25e3)/15e3)); }
vec3 ext(vec3 od){ return exp(-(BR*od.x+4.4e-6*haze*od.y+BO*od.z)); }
void main(){
  float az=uv0.x*2.*PI, e=uv0.y*2.-1.; e=max(sign(e)*e*e,0.)*PI*.5; vec3 d=vec3(sin(az)*cos(e),sin(e)+.012,cos(az)*cos(e)); d=normalize(d);
  vec3 o=vec3(0.,R0+300.,0.); float len=shell(o,d,R1), ds=len/20., mu=dot(d,sunDir); vec3 od=vec3(0.), r=vec3(0.), m=vec3(0.);
  for(int i=0;i<20;i++){ float a=(float(i)+.5)/20.; float t=len*a*a; float w=2.*a*ds; vec3 p=o+d*t, k=dens(p); vec3 s=k*w; od+=s;
    float l=shell(p,sunDir,R1)/6.; vec3 q=vec3(0.); for(int j=0;j<6;j++) q+=dens(p+sunDir*l*(float(j)+.5))*l;
    vec3 T=ext(od+q); r+=T*s.x; m+=T*s.y; }
  float g=.76, pr=.0597*(1.+mu*mu), pm=.1194*((1.-g*g)*(1.+mu*mu))/((2.+g*g)*pow(1.+g*g-2.*g*mu,1.5));
  gl_FragColor=vec4((r*BR*pr*1.35+m*4e-6*haze*min(pm,1.6))*20.,1.);
}`;

const N3 = /* glsl */`uniform sampler2D noiseTex;
float n3(vec3 x){ vec3 p=floor(x),f=fract(x); f=f*f*(3.-2.*f); vec2 uv=p.xy+vec2(37.,17.)*p.z+f.xy; vec2 g=textureLod(noiseTex,(uv+.5)/256.,0.).yx; return mix(g.x,g.y,f.z); }
`;
// Cloud panorama. r: sunlight caught, g: sky light caught, b: silver edge, a: cover. Coloured later, so it stays valid while the mood changes.
export const CLOUDS = PI + N3 + /* glsl */`
varying vec2 uv0; uniform vec3 sunDir; uniform float cover, drift; uniform vec2 windDir;
const float LO=900., HI=2300.;
float shape(vec3 p, int o){ vec3 q=p*.00125; q.xz+=windDir*drift; float h=(p.y-LO)/(HI-LO);
  float big=n3(q*.42+9.), f=0., a=.5; vec3 s=q*2.; for(int i=0;i<5;i++){ if(i>=o) break; f+=a*n3(s); s=s*2.07+vec3(3.1,1.7+drift*.3,2.3); a*=.5; }
  float base=f*.95+big*1.05-1.17; float prof=smoothstep(0.,.12,h)*(1.-smoothstep(.25,1.,h)*(.55+.45*(1.-big)));
  return clamp((base+cover*.42)*prof*3.4-(1.-prof)*.35,0.,1.); }
void main(){
  float az=uv0.x*2.*PI, e=uv0.y*uv0.y*PI*.5+.012; vec3 d=vec3(sin(az)*cos(e),sin(e),cos(az)*cos(e));
  float t0=LO/d.y, t1=min(HI/d.y,t0+9000.); if(t0>26000.){ gl_FragColor=vec4(0.); return; }
  const int S=44; float dt=(t1-t0)/float(S), t=t0+dt*atmH(uv0), T=1., sun=0., amb=0., rim=0.; float mu=dot(d,sunDir);
  float hg=mix(.09/pow(1.0225-.3*mu*1.,1.5)*1.,.30/pow(1.49-1.4*mu,1.5),.4)*3.;
  for(int i=0;i<S;i++){ vec3 p=d*t; float k=shape(p,5);
    if(k>.01){ float od=0.; float st=70.; for(int j=1;j<=5;j++){ od+=shape(p+sunDir*st,3)*st; st*=1.7; }
      float a=1.-exp(-k*dt*.0052), beer=max(exp(-od*.0055),exp(-od*.0014)*.32), powder=1.-exp(-k*6.); float h=(p.y-LO)/(HI-LO);
      sun+=T*a*beer*mix(1.,powder,.45); amb+=T*a*(.35+.65*h); rim+=T*a*beer*hg; T*=1.-a; if(T<.02) break; }
    t+=dt; }
  float far=exp(-t0*.000075)*smoothstep(26000.,16000.,t0); gl_FragColor=vec4(sun,amb,rim,1.-T)*far;
}`.replace('atmH(uv0)', 'fract(sin(dot(uv0,vec2(127.1,311.7)))*43758.5)');

export const DOME_VERT = /* glsl */`varying vec3 vDir; void main(){ vec2 n=position.xy; vec3 v=vec3((n.x+projectionMatrix[2][0])/projectionMatrix[0][0],(n.y+projectionMatrix[2][1])/projectionMatrix[1][1],-1.); vDir=transpose(mat3(viewMatrix))*v; gl_Position=vec4(n,1.,1.); }`;
export const DOME = PI + ATM_GLSL + N3 + /* glsl */`
varying vec3 vDir; uniform sampler2D scatterTex, cloudA, cloudB, hillTex; uniform float cloudMix, phys, stars, moonSize, broken, hills, memory, dip, ambient, air, isEnv, reflected, time, sunPower;
uniform vec3 discDir, skyCol, horizonCol, sunCol, bounceCol, glowTeal, stoneCol, brassCol, mossCol;
float n2(vec2 p){ return textureLod(noiseTex,(p+.5)/256.,0.).b; }
float f2(vec2 p){ return n2(p)*.5+n2(p*2.03+5.)*.27+n2(p*4.1+11.)*.15+n2(p*8.3+17.)*.08; }
vec3 starField(vec3 d){ vec2 uv=vec2(atan(d.x,d.z)*cos(asin(clamp(d.y,-1.,1.))*.9),asin(clamp(d.y,-1.,1.)))*90.; vec3 c=vec3(0.);
  for(int k=0;k<2;k++){ vec2 q=uv*(1.+float(k)*1.3)+float(k)*31., i=floor(q), f=fract(q)-.5; float h=atmHash(i); vec2 o=(vec2(atmHash(i+3.),atmHash(i+7.))-.5)*.7; float tw=.75+.25*sin(time*(1.+h*2.)+h*60.);
    c+=smoothstep(.13,.0,length(f-o))*pow(h,14.)*mix(vec3(1.,.8,.6),vec3(.65,.8,1.),atmHash(i+13.))*tw*2.4; }
  float band=exp(-pow(dot(d,normalize(vec3(.5,.45,-.74)))*3.2,2.)); c+=band*(f2(uv*.11)*f2(uv*.27+40.))*vec3(.12,.17,.26)*.55; return c; }
// A dead machine shaped like a moon: craters outside, rings and seams where it has broken open.
vec4 moonDisc(vec3 d){ vec3 m=discDir, u=normalize(cross(vec3(0,1,0),m)), v=cross(m,u); vec2 p=vec2(dot(d,u),dot(d,v))/moonSize; if(dot(d,m)<0.) return vec4(0.);
  float r=length(p); vec2 q=p; float gap=0., piece=0.;
  if(broken>.5){ float edge=p.x*.8+p.y*.6-.3-(f2(p*9.+3.)-.5)*.5; if(edge>0.){ vec2 cell=floor(p*3.2+f2(p*5.)*.9); float s=atmHash(cell+4.); q=p-(vec2(.8,.6)*(.1+.16*s)+vec2(s-.5,.5-s)*.1); piece=1.; vec2 c2=fract(p*3.2+f2(p*5.)*.9)-.5; gap=smoothstep(.34,.46,max(abs(c2.x),abs(c2.y))); } else gap=smoothstep(-.035,0.,edge); }
  float rq=length(q), a=1.-smoothstep(.985,1.,rq); vec3 n=vec3(q,sqrt(max(1.-rq*rq,0.))); float t=f2(q*7.+20.), cr=0.;
  for(int i=0;i<3;i++){ vec2 g=q*(2.6+float(i)*2.4)+float(i)*7., i2=floor(g); vec2 o=vec2(atmHash(i2),atmHash(i2+9.))-.5; float l=length(fract(g)-.5-o*.5), R=.16+.2*atmHash(i2+5.); cr+=(smoothstep(R,R*.75,l)*-.5+smoothstep(R*.28,0.,abs(l-R))*.5)/(1.+float(i)); }
  vec3 col=mix(vec3(.5,.58,.7),vec3(1.,.98,.93),smoothstep(.25,.75,t))*(1.+cr*.32)*(.5+.5*n.z); a*=1.-gap;
  if(broken>.5){ float inner=(1.-smoothstep(.93,.95,r)), ring=smoothstep(.022,.006,abs(fract(r*5.)-.5)*.2), ang=atan(p.y,p.x), spoke=smoothstep(.05,.02,abs(fract(ang*12./(2.*PI))-.5)*.5)*step(.35,r);
    vec3 core=brassCol*.12*(.5+f2(p*30.))+brassCol*.8*max(ring*.7,spoke*.35)+glowTeal*(ring*step(.6,atmHash(vec2(floor(r*5.),floor(ang*4.))))*1.6+exp(-r*r*18.)*2.); vec4 c=mix(vec4(core,inner),vec4(col*col*1.0,1.),a); return vec4(c.rgb,max(a,inner)); }
  return vec4(col*col*.85,a); }
// What the water remembers: the city that stood here. Drawn only in reflections.
vec4 city(float az, float el, float k){ float s=38.+k*30., x=az/(2.*PI)*s, a=0.; vec3 col=vec3(0.);
  for(int j=-1;j<=1;j++){ float i=floor(x)+float(j), iw=mod(i,s), f=x-i-.5+(atmHash(vec2(iw,k+21.))-.5)*.5; float dens=smoothstep(.30,.60,n2(vec2(iw*.23+k*50.,k*9.))); float h=(.05+.30*pow(atmHash(vec2(iw,k)),1.7))*dens*(1.-.16*k); if(h<.02||el>h*1.3) continue; float t=el/h, w=.17+.26*atmHash(vec2(iw,k+3.));
    float kind=atmHash(vec2(iw,k+8.)); float prof=kind<.5?w*(1.-.28*step(.42,t)-.30*step(.72,t)):w*(.55+.45*cos(min(t,1.)*1.5)); if(kind>.82) prof=max(w*.30,w*1.1*sqrt(max(0.,1.-pow((t-.80)/.17,2.)))*step(abs(t-.80),.17)); // stepped towers, spires, and a few with a round crown
    float body=step(abs(f),prof)*step(t,1.), mast=step(abs(f),.016)*step(t,1.24); if(body+mast<=0.) continue; a=1.;
    vec2 g=vec2(f*22.,el*300.); float lit=step(.70,atmHash(floor(g)+iw*3.1+k*17.))*smoothstep(.12,.3,fract(g.x))*smoothstep(.15,.45,fract(g.y))*body; float seam=smoothstep(.030,.010,abs(f))*body, rim=smoothstep(.05,.0,prof-abs(f))*body;
    float pulse=.55+.45*sin(time*.5+iw*1.7-el*30.); col=glowTeal*(lit*.38+seam*.95*pulse+rim*.10+mast*(1.-body)*.5); }
  return vec4(col,a); }
void main(){
  vec3 d=normalize(vDir); float el=asin(clamp(d.y,-1.,1.)), az=atan(d.x,d.z); float ue=.5+.5*sign(el)*sqrt(abs(el)/(PI*.5)); vec2 pan=vec2(fract(az/(2.*PI)),0.);
  float up=clamp(d.y,0.,1.); vec3 sun=atm[0].xyz; float mu=max(dot(d,sun),0.);
  vec3 grad=mix(horizonCol,skyCol,1.-exp(-up*6.)); grad=mix(grad,skyCol*(skyCol*.8+.25),smoothstep(.35,1.,up)*.8); grad*=air*1.12;
  vec3 sc=textureLod(scatterTex,vec2(pan.x,ue),0.).rgb; float sl=dot(sc,vec3(.3,.6,.1)); vec3 sky=mix(grad,grad*(sc/max(sl,1e-3)*.5+.5)*(.72+sl*.75),phys);
  sky+=sunCol*(pow(mu,8.)*.12+pow(mu,60.)*.35+pow(mu,700.)*.8)*atm[1].w*dip*(1.-isEnv*.6);
  float w=0.; if(stars>.01) { vec3 st=starField(d)*stars*smoothstep(.02,.3,d.y); sky+=st*(1.-isEnv); }
  if(moonSize>0.){ vec4 m=moonDisc(d); sky=mix(sky,m.rgb*dip,m.a*dip); sky+=sunCol*(.10*exp(-acos(clamp(dot(d,discDir),0.,1.))/moonSize*1.15))*dip; }
  else { float disc=smoothstep(.99985,.99993,mu); sky+=sunCol*disc*18.*dip*(1.-isEnv)*step(.3,sunPower)*step(.01,hills); }
  if(el>0.&&hills>.01){ vec2 cu=vec2(pan.x,sqrt(el/(PI*.5))); vec4 c=mix(textureLod(cloudA,cu,0.),textureLod(cloudB,cu,0.),cloudMix);
    if(moonSize>0.) c*=mix(.22,1.,smoothstep(.85,1.9,acos(clamp(dot(d,discDir),-1.,1.))/moonSize)); vec3 cs=mix(sunCol,vec3(1.),.45); vec3 cc=c.r*cs*(.1+.30*sunPower)*dip*(moonSize>0.?.50:1.)+c.g*mix(skyCol,horizonCol,.6)*air*1.25+c.b*sunCol*atm[1].w*.16*dip; sky=sky*(1.-c.a)+cc; }
  vec3 haze=atmHaze(normalize(vec3(d.x,max(d.y,0.),d.z))); float hz=exp(-max(el,0.)*17.)*.8*step(.01,hills)+exp(-max(el,0.)*3.5)*(1.-step(.01,hills)); if(isEnv>.5&&hills<.01) hz=1.; sky=mix(sky,haze,clamp(hz,0.,1.));
  if(memory>0.&&reflected>.5&&hills>.01){ sky+=glowTeal*memory*(exp(-max(el,0.)*7.)*.10+.03*exp(-max(el,0.)*3.))*(.6+.8*f2(vec2(az*5.,3.))); vec2 q=vec2((az+2.75)*cos(el),el-.06); float r=length(q), an=atan(q.y,q.x), keep=smoothstep(.0,.02,abs(fract(an*.62+.13)-.5)-.07); float band=smoothstep(.022,.018,abs(r-.40))*keep, line=smoothstep(.0045,.002,abs(r-.40))*keep+smoothstep(.004,.002,abs(r-.355))*.5*keep; float spoke=smoothstep(.012,.007,abs(fract(an*24./(2.*PI))-.5)*.26*r)*step(abs(r-.378),.022)*keep; sky=mix(sky,mix(haze,skyCol*.10,.45),max(band,spoke*.8)*memory*.9); sky+=glowTeal*line*memory*(.35+.25*sin(time*.4+an*3.)); }
  if(hills>.01&&el<.32){
    for(int i=0;i<4;i++){ float k=float(i); vec4 ht=texture2D(hillTex,vec2(pan.x,(k+.5)/4.)); float h=ht.r*(.34-.066*k)*(1.-.13*k)+.004; float aa=fwidth(el)*1.2+.0004;
      float m=smoothstep(h+aa,h-aa,el); if(memory>0.&&reflected>.5&&i<3){ vec4 ct=city(az+k*1.3,el-h*.45,k); vec3 cc2=mix(haze,skyCol*.10,.34+.20*k)+ct.rgb*(.55+.30*k); sky=mix(sky,cc2,ct.a*memory*step(h*.45,el)); }
      float slope=ht.g*2.-1., lit=clamp(dot(normalize(vec2(-slope*1.6,1.)),normalize(vec2(atm[0].x*cos(az)-atm[0].z*sin(az),max(atm[0].y,.15)))),0.,1.);
      float tex=f2(vec2(az*(90.+k*50.),el*420.)); vec3 land=mix(stoneCol,mossCol,smoothstep(.12,.0,el-h*.55+tex*.05)+.15*k)*(.55+.6*tex); vec3 c=land*(sunCol*lit*lit*sunPower*dip*.3+skyCol*ambient*.8);
      float air=clamp(.80-.17*k+exp(-max(el,0.)*(30.-k*4.))*.62*(.55+.9*f2(vec2(az*7.+time*.006*(k+1.),el*60.+k*9.))),0.,.985); c=mix(c,haze,air); sky=mix(sky,c,m*hills); } }
  if(el<0.) sky=mix(haze,isEnv>.5?bounceCol*(ambient*.5+sunPower*dip*atm[0].y*.35):haze,isEnv>.5?smoothstep(0.,-.12,d.y):1.);
  gl_FragColor=vec4(max(sky,0.),0.);
}`;
