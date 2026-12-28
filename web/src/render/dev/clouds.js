// Development only: scattered light and volumetric clouds, saved as pictures by bake.mjs.
import * as THREE from 'three';
import { pass, target } from '../gpu.js';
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
const float LO=1000., HI=1720.;
float shape(vec3 p, int o){ vec3 q=p*vec3(.00105,.0024,.00105); q.xz+=windDir*drift; float h=(p.y-LO)/(HI-LO);
  float big=n3(q*.42+9.), f=0., a=.5; vec3 s=q*2.; for(int i=0;i<5;i++){ if(i>=o) break; f+=a*n3(s); s=s*2.07+vec3(3.1,1.7+drift*.3,2.3); a*=.5; }
  float base=f*.95+big*1.05-1.17; float prof=smoothstep(0.,.10,h)*(1.-smoothstep(.30,1.,h)*(.70+.30*(1.-big)));
  return clamp((base+cover*.42)*prof*3.4-(1.-prof)*.35,0.,1.); }
void main(){
  float az=uv0.x*2.*PI, e=uv0.y*uv0.y*PI*.5+.012; vec3 d=vec3(sin(az)*cos(e),sin(e),cos(az)*cos(e));
  float t0=LO/d.y, t1=min(HI/d.y,t0+9000.); if(t0>26000.){ gl_FragColor=vec4(0.); return; }
  const int S=44; float dt=(t1-t0)/float(S), t=t0+dt*atmH(uv0), T=1., sun=0., amb=0., rim=0.; float mu=dot(d,sunDir);
  float hg=mix(.09/pow(1.0225-.3*mu*1.,1.5)*1.,.30/pow(1.49-1.4*mu,1.5),.4)*3.;
  for(int i=0;i<S;i++){ vec3 p=d*t; float k=shape(p,5);
    if(k>.01){ float od=0.; float st=45.; for(int j=1;j<=5;j++){ od+=shape(p+sunDir*st,3)*st; st*=1.7; }
      float a=1.-exp(-k*dt*.0095), beer=max(exp(-od*.0055),exp(-od*.0014)*.32), powder=1.-exp(-k*6.); float h=(p.y-LO)/(HI-LO);
      sun+=T*a*beer*mix(1.,powder,.45); amb+=T*a*(.35+.65*h); rim+=T*a*beer*hg; T*=1.-a; if(T<.02) break; }
    t+=dt; }
  float far=exp(-t0*.000075)*smoothstep(26000.,16000.,t0); gl_FragColor=vec4(sun,amb,rim,1.-T)*far;
}`.replace('atmH(uv0)', 'fract(sin(dot(uv0,vec2(127.1,311.7)))*43758.5)');


export function cloudLayer(renderer, noiseTex, dir, cover, w, h) { // rim is stored as sqrt(x / 8)
  const p = pass(CLOUDS, { sunDir: { value: dir }, cover: { value: cover }, drift: { value: 0 }, windDir: { value: new THREE.Vector2(0.8, 0.6) }, noiseTex: { value: noiseTex } }), t = target(w, h, { type: THREE.FloatType }), f = new Float32Array(w * h * 4), d = new Uint8Array(w * h * 4); p.draw(renderer, t); renderer.readRenderTargetPixels(t, 0, 0, w, h, f);
  for (let i = 0; i < f.length; i++) d[i] = Math.max(0, Math.min(255, (i % 4 === 2 ? Math.sqrt(Math.max(0, f[i]) / 8) : f[i]) * 255)); return d;
}
export function scatterLayer(renderer, dir, haze, w, h) { // sqrt of colour
  const p = pass(SCATTER, { sunDir: { value: dir }, haze: { value: haze } }), t = target(w, h, { type: THREE.FloatType }), f = new Float32Array(w * h * 4), d = new Uint8Array(w * h * 4); p.draw(renderer, t); renderer.readRenderTargetPixels(t, 0, 0, w, h, f); for (let i = 0; i < f.length; i++) d[i] = i % 4 === 3 ? 255 : Math.min(255, Math.sqrt(Math.max(0, f[i]) / 4) * 255); return d;
}
