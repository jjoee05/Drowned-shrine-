// Shaders for the sky: scattered light, volumetric clouds baked into a panorama, layered hills, moon, stars and the drowned city.
import { ATM_GLSL } from './atmosphere.js';
export const MOON_SPAN = 1.62; // the moon's picture reaches this many moon radii from the centre, to leave room for the pieces
const PI = '#define PI 3.14159265\n';
const N3 = /* glsl */`uniform sampler2D noiseTex;
float n3(vec3 x){ vec3 p=floor(x),f=fract(x); f=f*f*(3.-2.*f); vec2 uv=p.xy+vec2(37.,17.)*p.z+f.xy; vec2 g=textureLod(noiseTex,(uv+.5)/256.,0.).yx; return mix(g.x,g.y,f.z); }
`;
export const DOME_VERT = /* glsl */`varying vec3 vDir; void main(){ vec2 n=position.xy; vec3 v=vec3((n.x+projectionMatrix[2][0])/projectionMatrix[0][0],(n.y+projectionMatrix[2][1])/projectionMatrix[1][1],-1.); vDir=transpose(mat3(viewMatrix))*v; gl_Position=vec4(n,1.,1.); }`;
export const DOME = PI + '#define tex0(s, u) textureLod(s, u, 0.)\n' + ATM_GLSL + N3 + /* glsl */`
varying vec3 vDir; uniform sampler2D moonTex, moonWhole, moonBits, airA, airB, cloudA, cloudB, hillTex; uniform float cloudMix, drift, phys, stars, moonSize, moonLit, moonAir, hills, memory, dip, ambient, air, isEnv, reflected, time, sunPower;
uniform vec3 discDir, skyCol, horizonCol, sunCol, bounceCol, glowTeal, stoneCol, brassCol, mossCol;
float n2(vec2 p){ return textureLod(noiseTex,(p+.5)/256.,0.).b; }
float f2(vec2 p){ return n2(p)*.5+n2(p*2.03+5.)*.27+n2(p*4.1+11.)*.15+n2(p*8.3+17.)*.08; }
vec3 starField(vec3 d){ vec2 uv=vec2(atan(d.x,d.z)*cos(asin(clamp(d.y,-1.,1.))*.9),asin(clamp(d.y,-1.,1.)))*90.; vec3 c=vec3(0.);
  for(int k=0;k<2;k++){ vec2 q=uv*(1.+float(k)*1.3)+float(k)*31., i=floor(q), f=fract(q)-.5; float h=atmHash(i); vec2 o=(vec2(atmHash(i+3.),atmHash(i+7.))-.5)*.7; float tw=.75+.25*sin(time*(1.+h*2.)+h*60.);
    c+=smoothstep(.13,.0,length(f-o))*pow(h,14.)*mix(vec3(1.,.8,.6),vec3(.65,.8,1.),atmHash(i+13.))*tw*2.4; }
  float band=exp(-pow(dot(d,normalize(vec3(.5,.45,-.74)))*3.2,2.)); c+=band*(f2(uv*.11)*f2(uv*.27+40.))*vec3(.12,.17,.26)*.55; return c; }
// The broken moon, from moon.js. Reflections get the moon as it was before it fell.
vec4 moonDisc(vec3 d){ vec3 m=discDir, u=normalize(cross(vec3(0,1,0),m)), v=cross(m,u); if(dot(d,m)<.5) return vec4(0.); vec2 p=vec2(-dot(d,u),dot(d,v))/moonSize/${MOON_SPAN}; if(max(abs(p.x),abs(p.y))>.995) return vec4(0.); vec2 q=p*.5+.5; vec4 c;
#ifdef MIRROR
  c=tex0(moonWhole,q);
#else
  c=tex0(moonTex,q); // the pieces drift, outer ones further
    vec2 o=vec2(sin(time*.05+q.y*5.),cos(time*.041+q.x*6.))*.007*smoothstep(.55,1.,length(p)); vec4 b=tex0(moonBits,q+o); c=mix(c,b,b.a);
#endif
  c.rgb*=c.rgb*3.; return c; }
#ifdef MIRROR
// What the water remembers: the city that stood here. Drawn only in reflections.
vec4 city(float az, float el, float k){ float s=38.+k*30., x=az/(2.*PI)*s, a=0.; vec3 col=vec3(0.);
  for(int j=-1;j<=1;j++){ float i=floor(x)+float(j), iw=mod(i,s), f=x-i-.5+(atmHash(vec2(iw,k+21.))-.5)*.5; float dens=smoothstep(.30,.60,n2(vec2(iw*.23+k*50.,k*9.))); float h=(.05+.30*pow(atmHash(vec2(iw,k)),1.7))*dens*(1.-.16*k); if(h<.02||el>h*1.3) continue; float t=el/h, w=.17+.26*atmHash(vec2(iw,k+3.));
    float kind=atmHash(vec2(iw,k+8.)); float prof=kind<.5?w*(1.-.28*step(.42,t)-.30*step(.72,t)):w*(.55+.45*cos(min(t,1.)*1.5)); if(kind>.82) prof=max(w*.30,w*1.1*sqrt(max(0.,1.-pow((t-.80)/.17,2.)))*step(abs(t-.80),.17)); // stepped towers, spires, and a few with a round crown
    float body=step(abs(f),prof)*step(t,1.), mast=step(abs(f),.016)*step(t,1.24); if(body+mast<=0.) continue; a=1.;
    vec2 g=vec2(f*22.,el*300.); float lit=step(.70,atmHash(floor(g)+iw*3.1+k*17.))*smoothstep(.12,.3,fract(g.x))*smoothstep(.15,.45,fract(g.y))*body; float seam=smoothstep(.030,.010,abs(f))*body, rim=smoothstep(.05,.0,prof-abs(f))*body;
    float pulse=.55+.45*sin(time*.5+iw*1.7-el*30.); col=glowTeal*(lit*.38+seam*.95*pulse+rim*.10+mast*(1.-body)*.5); }
  return vec4(col,a); }
#endif
void main(){
  vec3 d=normalize(vDir); float el=asin(clamp(d.y,-1.,1.)), az=atan(d.x,d.z); float ue=.5+.5*sign(el)*sqrt(abs(el)/(PI*.5)); vec2 pan=vec2(fract(az/(2.*PI)),0.); float side=atm[0].x<0.?-1.:1., pic=fract(pan.x*side); // saved skies have the sun on one side; a mirrored level reads them mirrored
  float up=clamp(d.y,0.,1.); vec3 sun=atm[0].xyz; float mu=max(dot(d,sun),0.);
  vec3 grad=mix(horizonCol,skyCol,1.-exp(-up*6.)); grad=mix(grad,skyCol*(skyCol*.8+.25),smoothstep(.35,1.,up)*.8); grad*=air*1.12;
  vec3 sc=mix(textureLod(airA,vec2(pic,ue),0.).rgb,textureLod(airB,vec2(pic,ue),0.).rgb,cloudMix); sc*=sc*4.; float sl=dot(sc,vec3(.3,.6,.1)); vec3 sky=mix(grad,grad*(sc/max(sl,1e-3)*.5+.5)*(.72+sl*.75),phys);
  sky+=sunCol*(pow(mu,8.)*.12+pow(mu,60.)*.35+pow(mu,700.)*.8)*atm[1].w*dip*(1.-isEnv*.6);
  float w=0.; if(stars>.01) { vec3 st=starField(d)*stars*smoothstep(.02,.3,d.y); sky+=st*(1.-isEnv); }
  float ma=acos(clamp(dot(d,discDir),-1.,1.))/max(moonSize,.001);
  if(moonSize>0.){ vec4 m=moonDisc(d); vec3 lit=m.rgb*mix(sunCol,vec3(1.),.7)*moonLit*dip; vec3 far=mix(lit,sky*m.a,moonAir)+lit*moonAir*.35; sky=sky*(1.-m.a)+far; sky+=mix(sunCol,glowTeal,.25)*(1.-phys*1.2)*(.13*exp(-max(ma-.6,0.)*1.1))*dip*step(.01,stars); }
  if(phys>.01){ float disc=smoothstep(.99985,.99993,mu); sky+=sunCol*disc*18.*dip*(1.-isEnv); }
  if(el>0.&&hills>.01){ vec2 cu=vec2(pic+drift,sqrt(el/(PI*.5))); vec4 c=mix(textureLod(cloudA,cu,0.),textureLod(cloudB,cu,0.),cloudMix); c.b*=c.b*8.;
    if(moonSize>0.) c*=mix(.16,1.,smoothstep(1.,2.3,ma)); vec3 cs=mix(sunCol,vec3(1.),.45); vec3 cc=c.r*cs*(.1+.30*sunPower)*dip*(stars>.5?.50:1.)+c.g*mix(skyCol,horizonCol,.6)*air*1.25+c.b*sunCol*atm[1].w*.16*dip; sky=sky*(1.-c.a)+cc; }
  vec3 haze=atmHaze(normalize(vec3(d.x,max(d.y,0.),d.z))); float hz=exp(-max(el,0.)*17.)*.8*step(.01,hills)+exp(-max(el,0.)*3.5)*(1.-step(.01,hills)); if(isEnv>.5&&hills<.01) hz=1.; sky=mix(sky,haze,clamp(hz,0.,1.));
#ifdef MIRROR
  if(memory>0.&&hills>.01){ sky+=glowTeal*memory*(exp(-max(el,0.)*7.)*.10+.03*exp(-max(el,0.)*3.))*(.6+.8*f2(vec2(az*5.,3.))); vec2 q=vec2((az+2.75)*cos(el),el-.06); float r=length(q), an=atan(q.y,q.x), keep=smoothstep(.0,.02,abs(fract(an*.62+.13)-.5)-.07); float band=smoothstep(.022,.018,abs(r-.40))*keep, line=smoothstep(.0045,.002,abs(r-.40))*keep+smoothstep(.004,.002,abs(r-.355))*.5*keep; float spoke=smoothstep(.012,.007,abs(fract(an*24./(2.*PI))-.5)*.26*r)*step(abs(r-.378),.022)*keep; sky=mix(sky,mix(haze,skyCol*.10,.45),max(band,spoke*.8)*memory*.9); sky+=glowTeal*line*memory*(.35+.25*sin(time*.4+an*3.)); }
#endif
  float fw=fwidth(el)*1.2+.0004;
  if(hills>.01&&el<.32){
    for(int i=0;i<4;i++){ float k=float(i); vec4 ht=tex0(hillTex,vec2(pan.x,(k+.5)/4.)); float h=ht.r*(.34-.066*k)*(1.-.13*k)+.004; float aa=fw;
      float m=smoothstep(h+aa,h-aa,el);
#ifdef MIRROR
     if(memory>0.&&i<3){ vec4 ct=city(az+k*1.3,el-h*.45,k); vec3 cc2=mix(haze,skyCol*.10,.34+.20*k)+ct.rgb*(.55+.30*k); sky=mix(sky,cc2,ct.a*memory*step(h*.45,el)); }
#endif
      float dip2=(h-el)*(mod(k,2.)<.5?.55:-.5)+(f2(vec2(az*26.+k*5.,el*46.))-.5)*.022; float slope=tex0(hillTex,vec2(pan.x+dip2,(k+.5)/4.)).g*2.-1., lit=clamp(dot(normalize(vec2(-slope*1.6,1.)),normalize(vec2(atm[0].x*cos(az)-atm[0].z*sin(az),max(atm[0].y,.15)))),0.,1.);
      float tex=f2(vec2(az*(90.+k*50.),el*420.)); vec3 land=mix(stoneCol,mossCol,smoothstep(.12,.0,el-h*.55+tex*.05)+.15*k)*(.55+.6*tex); vec3 c=land*(sunCol*lit*lit*sunPower*dip*.3+skyCol*ambient*.8);
      float air=clamp(.80-.17*k+exp(-max(el,0.)*(30.-k*4.))*.62*(.55+.9*f2(vec2(az*7.+time*.006*(k+1.),el*60.+k*9.))),0.,.985); c=mix(c,haze,air); sky=mix(sky,c,m*hills); } }
  if(el<0.) sky=mix(haze,isEnv>.5?bounceCol*(ambient*.5+sunPower*dip*atm[0].y*.35):haze,isEnv>.5?smoothstep(0.,-.12,d.y):1.);
  if(atm[12].x>.002){ float l=dot(sky,vec3(.25,.6,.15)), n=f2(vec2(atan(d.x,d.z)*2.6+time*.012,el*7.))*.6+f2(vec2(atan(d.x,d.z)*7.-time*.02,el*17.+3.))*.4; vec3 grey=vec3(.86,.97,1.08)*(.20+.45*min(l,1.6))*(.62+.62*n)*mix(.45,1.,clamp(sunPower*.4,0.,1.)); sky=mix(sky,grey,atm[12].x*.88); } // rain: one heavy sheet of cloud
  gl_FragColor=vec4(max(sky,0.),0.);
}`;
