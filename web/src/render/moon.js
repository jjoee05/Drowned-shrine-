// The broken moon: a real 3D object, ray-marched into a picture a thin strip at a time so its pieces can drift for almost nothing.
// Two pictures are kept. The sky shows the shattered moon. The water shows the moon as it was, whole.
import * as THREE from 'three';
import { PALETTE } from '../core/art.js';
import { pass, target } from './gpu.js';
export const MOON_SPAN = 1.62; // the picture reaches this many moon radii from the centre, to leave room for the pieces
const FRAG = /* glsl */`
varying vec2 uv0; uniform float whole, time; uniform vec3 ceramic, brass, teal, dark; uniform sampler2D noiseTex; const float PI=3.14159265;
float n3(vec3 x){ vec3 p=floor(x),f=fract(x); f=f*f*(3.-2.*f); vec2 uv=p.xy+vec2(37.,17.)*p.z+f.xy; vec2 g=textureLod(noiseTex,(uv+.5)/256.,0.).yx; return mix(g.x,g.y,f.z); }
float fb(vec3 p){ return n3(p)*.5+n3(p*2.03)*.25+n3(p*4.1)*.13+n3(p*8.2)*.07; }
mat3 rot(vec3 a,float t){ a=normalize(a); float s=sin(t),c=cos(t),k=1.-c; return mat3(k*a.x*a.x+c,k*a.x*a.y-a.z*s,k*a.x*a.z+a.y*s,k*a.x*a.y+a.z*s,k*a.y*a.y+c,k*a.y*a.z-a.x*s,k*a.x*a.z-a.y*s,k*a.y*a.z+a.x*s,k*a.z*a.z+c); }
float shell(vec3 p){ float l=length(p); vec3 q=normalize(p+1e-5); float lat=asin(clamp(q.y,-1.,1.)), lon=atan(q.x,q.z); float row=floor(lat*7./PI+.5), cols=max(4.,floor(16.*cos(row*PI/7.))); float gl=abs(fract(lat*7./PI)-.5), gn=abs(fract(lon*cols/(2.*PI)+row*.37)-.5)*cos(lat)*(16./cols);
  float groove=smoothstep(.035,.0,.5-gl)+smoothstep(.035,.0,(.5-abs(fract(lon*cols/(2.*PI)+row*.37)-.5))*cos(lat)*1.3); float bowl=0.; vec3 c=q*2.3; for(int i=0;i<2;i++){ vec3 k=floor(c+.5); float h=n3(k*3.7+9.), r=.20+.2*h; float d=length(c-k)/r; bowl+=(smoothstep(1.,.55,d)*-.030+smoothstep(.22,.0,abs(d-1.))*.013)*step(.42,h)/(1.+float(i)); c=q*5.1+4.; }
  float R=1.+bowl-groove*.013+(fb(q*9.)-.45)*.012; return max(l-R,.885-l); }
float torus(vec3 p,float r,float w,float h){ vec2 q=vec2(length(p.xz)-r,p.y); vec2 d=abs(q)-vec2(w,h); return length(max(d,0.))+min(max(d.x,d.y),0.)-.006; }
float shard(vec3 p,vec3 c,vec3 off,float r,float s){ float t=time*.05+s*9.; p-=off+vec3(sin(t),cos(t*.8),sin(t*.6))*.018; p=rot(vec3(s,1.,s*.7),.35*sin(t*.5+s*5.)+s)*(p-c)+c; float b=length(p-c)-r-(fb(p*4.+s*20.)-.45)*.30*r*4.; return max(shell(p),b); }
vec2 u2(vec2 a,vec2 b){ return a.x<b.x?a:b; }
vec2 map(vec3 p){ vec3 cn=normalize(vec3(.74,.40,.54)); float s=shell(p);
  if(whole<.5){ float cut=dot(p,cn)-.36-(fb(p*2.6+4.)-.45)*.62; s=max(s,cut); }
  vec2 r=vec2(s,0.); if(whole>.5) return r;
  mat3 a=rot(vec3(1.,.2,.4),.9+time*.012), b=rot(vec3(.3,1.,.6),1.7-time*.017); vec3 q=a*p, w=b*p; float rg=torus(q,.76,.030,.045); rg=min(rg,torus(w,.60,.022,.035)); rg=min(rg,torus((q).yxz,.43,.018,.05)); float sp=max(length(vec2(abs(q.x)-.0,q.y))-.018,abs(q.z)-.76); sp=min(sp,max(length(q.xy)-.018,abs(q.z)-.76)); sp=min(sp,max(length(q.zy)-.018,abs(q.x)-.76)); r=u2(r,vec2(min(rg,sp),1.)); r=u2(r,vec2(length(p)-.19-.012*sin(q.x*40.)*sin(q.y*40.),2.));
  float d=1e3; d=min(d,shard(p,vec3(.70,.55,.45),vec3(.20,.17,.05),.20,.13)); d=min(d,shard(p,vec3(.86,.10,.48),vec3(.24,.02,.06),.17,.37)); d=min(d,shard(p,vec3(.42,.80,.42),vec3(.13,.28,.0),.15,.61)); d=min(d,shard(p,vec3(.80,-.28,.50),vec3(.30,-.14,.0),.12,.83)); d=min(d,shard(p,vec3(.60,.35,.72),vec3(.16,.10,.12),.13,.29)); d=min(d,shard(p,vec3(.92,.35,.15),vec3(.38,.20,.0),.09,.47)); d=min(d,shard(p,vec3(.55,.70,.45),vec3(.42,.42,.0),.075,.71)); d=min(d,shard(p,vec3(.95,.0,.3),vec3(.42,.06,.0),.055,.93)); return u2(r,vec2(d,0.)); }
void main(){ vec2 e=(uv0*2.-1.)*${MOON_SPAN}; vec3 o=vec3(e,2.2), d=vec3(0.,0.,-1.); float t=0., glow=0., near=9.; vec2 h; bool hit=false;
  for(int i=0;i<90;i++){ vec3 p=o+d*t; h=map(p); if(whole<.5) glow+=exp(-max(length(p)-.19,0.)*6.5)*.008; near=min(near,h.x); if(h.x<.0016){ hit=true; break; } t+=h.x*.72; if(t>3.6) break; }
  if(!hit){ float a=smoothstep(.010,.0,near)*.5; gl_FragColor=vec4(teal*glow*.9*(1.-whole)+mix(dark,ceramic,.4)*a,a); return; }
  vec3 p=o+d*t; vec2 q=vec2(.003,-.003); vec3 n=normalize(q.xyy*map(p+q.xyy).x+q.yyx*map(p+q.yyx).x+q.yxy*map(p+q.yxy).x+q.xxx*map(p+q.xxx).x);
  vec3 L=normalize(vec3(-.55,.42,.72)); float sh=1., st=.03; for(int i=0;i<22;i++){ float k=map(p+n*.01+L*st).x; sh=min(sh,k*9./st+.15); st+=clamp(k,.02,.12); if(sh<.02||st>1.8) break; } sh=clamp(sh,0.,1.); float ao=clamp(map(p+n*.09).x/.09,0.,1.)*.6+.4;
  float l=length(p); vec3 c; float dif=max(dot(n,L),0.)*sh; float inside=smoothstep(.95,.90,l);
  if(h.y<.5){ float t1=fb(p*3.+3.), t2=fb(p*11.); vec3 al=mix(ceramic*.62,ceramic,smoothstep(.25,.65,t1))*(.78+.4*t2); al=mix(al,dark*1.5,inside*.85); float lat=asin(clamp(p.y/l,-1.,1.)); float rib=smoothstep(.030,.018,abs(abs(lat)-.45))*(1.-inside); al=mix(al,brass*1.1,rib*.85); float edge=smoothstep(.985,.955,l)*(1.-inside); al=mix(al,brass*.75,edge*.7); c=al*(dif*1.25+ao*.13); c+=teal*inside*(.05+.36*exp(-l*2.2))*ao; float seam=smoothstep(.010,.003,abs(abs(lat)-.45)); c+=teal*seam*(1.-inside)*(whole>.5?.55:.16); }
  else if(h.y<1.5){ c=brass*(dif*1.5+.10+pow(max(dot(reflect(d,n),L),0.),18.)*1.6)*ao+teal*.55*exp(-max(l-.19,0.)*3.2); }
  else { c=teal*(.95+.45*n.z)+.22; }
  c+=teal*glow*.9*(1.-whole); gl_FragColor=vec4(c,1.); }`;
export function createMoon(renderer, noiseTex, soft) {
  const N = soft ? 512 : 768, S = 48, make = () => target(N, N), rt = [make(), make()], intact = make(); let shown = 0, slice = 0, ready = false;
  const p = pass(FRAG, { whole: { value: 0 }, time: { value: 0 }, noiseTex: { value: noiseTex }, ceramic: { value: PALETTE.bone.clone().lerp(PALETTE.stone, 0.25) }, brass: { value: PALETTE.brass }, teal: { value: PALETTE.safe }, dark: { value: PALETTE.ceramic } });
  return {
    get texture() { return rt[shown].texture; }, whole: intact.texture,
    update(time) {
      if (!ready) { ready = true; p.u.whole.value = 1; p.draw(renderer, intact); p.u.whole.value = 0; p.u.time.value = time; p.draw(renderer, rt[shown]); return; }
      if (soft) return; const t = rt[1 - shown]; if (slice === 0) p.u.time.value = time; t.scissorTest = true; t.scissor.set(0, Math.floor(slice * N / S), N, Math.ceil(N / S)); p.draw(renderer, t); t.scissorTest = false; if (++slice === S) { slice = 0; shown = 1 - shown; }
    },
  };
}
