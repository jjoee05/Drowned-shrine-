// Smooth edges over time. Both views are drawn in one go, which rules out multisampling, so thin things (branches, grass, spear, antlers)
// broke into dots. Each frame the picture is shifted by part of a pixel and blended with what came before: after a few frames every
// pixel has many samples. History follows the ground as the camera moves and is held to the colours around each pixel, so nothing smears.
import * as THREE from 'three';
import { pass, target } from './gpu.js';

const TAA = /* glsl */`varying vec2 uv0; uniform sampler2D tex, old, depthTex; uniform vec4 proj; uniform vec2 nf, px; uniform mat4 camMat, now, was; uniform float keep; uniform vec4 folk[2]; uniform vec2 off;
vec3 to(vec3 c){ return vec3(dot(c,vec3(.25,.5,.25)),dot(c,vec3(.5,0.,-.5)),dot(c,vec3(-.25,.5,-.25))); }
vec3 back(vec3 c){ return vec3(c.x+c.y-c.z,c.x+c.z,c.x-c.y-c.z); }
float dz(vec2 o){ return tex0(depthTex,uv0+o*px).r; }
vec2 at(mat4 m,vec3 p){ vec4 c=m*vec4(p,1.); return c.xy/c.w*.5+.5; }
vec3 sharpOld(vec2 uv){ vec2 s=uv/px, c=floor(s-.5)+.5, f=s-c, w0=f*(-.5+f*(1.-.5*f)), w1=1.+f*f*(-2.5+1.5*f), w2=f*(.5+f*(2.-1.5*f)), w3=f*f*(-.5+.5*f), m=w1+w2, a=(c-1.)*px, b=(c+w2/m)*px, d=(c+2.)*px;
  vec4 r=vec4(tex0(old,vec2(b.x,a.y)).rgb,1.)*(m.x*w0.y)+vec4(tex0(old,vec2(a.x,b.y)).rgb,1.)*(w0.x*m.y)+vec4(tex0(old,b).rgb,1.)*(m.x*m.y)+vec4(tex0(old,vec2(d.x,b.y)).rgb,1.)*(w3.x*m.y)+vec4(tex0(old,vec2(b.x,d.y)).rgb,1.)*(m.x*w3.y); return max(r.rgb/r.a,0.); }
// This frame alone: held steady against the shift, with its edges smoothed. For whatever has no history to lean on.
vec3 alone(vec2 uv){ vec4 m=tex0(tex,uv); float a=tex0(tex,uv+vec2(-1,-1)*px).a,b=tex0(tex,uv+vec2(1,-1)*px).a,c=tex0(tex,uv+vec2(-1,1)*px).a,d=tex0(tex,uv+vec2(1,1)*px).a, lo=min(m.a,min(min(a,b),min(c,d))),hi=max(m.a,max(max(a,b),max(c,d))); if(hi-lo<max(.03,hi*.10)) return m.rgb;
  vec2 g=vec2(-((a+b)-(c+d)),(a+c)-(b+d)); g=clamp(g/(min(abs(g.x),abs(g.y))+max((a+b+c+d)*.03125,.0078)),-8.,8.)*px; vec3 A=.5*(tex0(tex,uv-g/6.).rgb+tex0(tex,uv+g/6.).rgb), B=A*.5+.25*(tex0(tex,uv-g*.5).rgb+tex0(tex,uv+g*.5).rgb); float l=dot(B,vec3(.299,.587,.114)); return l<lo||l>hi?A:B; }
void main(){
  vec3 c=tex0(tex,uv0).rgb; if(keep<=0.){ gl_FragColor=vec4(c,dot(c,vec3(.299,.587,.114))); return; }
  vec3 k=to(c), a=to(tex0(tex,uv0+vec2(-1,-1)*px).rgb), b=to(tex0(tex,uv0+vec2(0,-1)*px).rgb), d=to(tex0(tex,uv0+vec2(1,-1)*px).rgb), e=to(tex0(tex,uv0+vec2(-1,0)*px).rgb), f=to(tex0(tex,uv0+vec2(1,0)*px).rgb), g=to(tex0(tex,uv0+vec2(-1,1)*px).rgb), h=to(tex0(tex,uv0+vec2(0,1)*px).rgb), i=to(tex0(tex,uv0+vec2(1,1)*px).rgb);
  vec3 mean=(k+a+b+d+e+f+g+h+i)/9., dev=sqrt(max((k*k+a*a+b*b+d*d+e*e+f*f+g*g+h*h+i*i)/9.-mean*mean,0.));
  float z=min(dz(vec2(0.)),min(min(dz(vec2(-1,-1)),dz(vec2(1,-1))),min(dz(vec2(-1,1)),dz(vec2(1,1))))); float vz=nf.x*nf.y/(nf.y-z*(nf.y-nf.x));
  vec3 w=(camMat*vec4(((uv0*2.-1.)+proj.zw)*proj.xy*vz,-vz,1.)).xyz; vec2 move=at(was,w)-at(now,w), u=uv0+move; float speed=length(move/px);
  vec3 o=to(sharpOld(u)); float moving=smoothstep(.25,.7,speed), hero=0.; for(int j=0;j<2;j++){ vec3 l=w-folk[j].xyz; if(dot(l.xz,l.xz)<1.4&&l.y>.10&&l.y<2.9) hero=max(hero,max(folk[j].w,j==0?moving:0.)); } // travellers move on their own, so the world's history is wrong for them
  vec3 q=dev*1.35+.004, r=(o-mean)/q; float far=max(abs(r.x),max(abs(r.y),abs(r.z))); if(far>1.) o=mean+(o-mean)/far;
  float amount=max(1.-keep,mix(.07,.16,clamp(speed*.08,0.,1.))); float lost=max(hero,smoothstep(1.3,3.,far)*(.5+.5*moving)); if(any(lessThan(u,vec2(0.)))||any(greaterThan(u,vec2(1.)))) lost=1.; if(lost>0.){ k=mix(k,to(alone(uv0-off*px)),lost); amount=mix(amount,1.,lost); }
  vec3 n=clamp(back(mix(o,k,amount)),0.,1.); gl_FragColor=vec4(n,dot(n,vec3(.299,.587,.114))); }`;
// To the television: gives back the crispness that blending costs, stronger where contrast is low, and never beyond the colours around it.
const SHOW = /* glsl */`varying vec2 uv0; uniform sampler2D tex; uniform vec2 px; uniform float time;
void main(){ vec3 c=tex0(tex,uv0).rgb,a=tex0(tex,uv0+vec2(px.x,0.)).rgb,b=tex0(tex,uv0-vec2(px.x,0.)).rgb,d=tex0(tex,uv0+vec2(0.,px.y)).rgb,e=tex0(tex,uv0-vec2(0.,px.y)).rgb;
  vec3 lo=min(c,min(min(a,b),min(d,e))),hi=max(c,max(max(a,b),max(d,e))),s=sqrt(clamp(min(lo,1.-hi)/max(hi,.001),0.,1.))*-.17; c=clamp((c+(a+b+d+e)*s)/(1.+4.*s),lo,hi);
  float n=fract(52.9829189*fract(dot(gl_FragCoord.xy+fract(time)*61.,vec2(.06711056,.00583715)))); gl_FragColor=vec4(c+(n-.5)/255.,1.); }`;

const halton = (i, b) => { let f = 1, r = 0; while (i > 0) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
const STEPS = 8, OFF = Array.from({ length: STEPS }, (_, i) => [halton(i + 1, 2) - 0.5, halton(i + 1, 3) - 0.5]);
export function createTaa(renderer) {
  const v = (x) => ({ value: x }), V2 = () => v(new THREE.Vector2()), blank = new THREE.Texture(), M = () => v(new THREE.Matrix4());
  const blend = pass(TAA, { tex: v(blank), old: v(blank), depthTex: v(blank), proj: v(new THREE.Vector4()), nf: V2(), px: V2(), camMat: M(), now: M(), was: M(), keep: v(0), folk: v([new THREE.Vector4(), new THREE.Vector4()]), off: V2() }), show = pass(SHOW, { tex: v(blank), px: V2(), time: v(0) }); show.screen = true;
  const views = [0, 1].map(() => ({ a: null, b: null, n: 0, was: new THREE.Matrix4(), folk: [new THREE.Vector3(), new THREE.Vector3()], eye: new THREE.Vector3(), way: new THREE.Vector3(), seen: -9 })), eye = new THREE.Vector3(), way = new THREE.Vector3(); let turn = 0, shift = OFF[0], frame = 0;
  return {
    on: /[?&]smooth=1/.test(location.search), show, next() { // off until it has been measured on the console
      frame++; turn = (turn + 1) % STEPS; shift = OFF[turn]; },
    // Shifts a camera by part of a pixel just before the scene is drawn. `now` keeps the steady view, and settle() gives it back.
    shift(cam, i, w, h) { const s = views[i]; (s.now ||= new THREE.Matrix4()).multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse); if (!this.on) return; const e = cam.projectionMatrix.elements; e[8] += shift[0] * 2 / w; e[9] += shift[1] * 2 / h; cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert(); },
    settle(cam) { if (this.on) cam.updateProjectionMatrix(); },
    // Blends one finished view into its history and returns it. A jump of the camera starts afresh.
    draw(i, cam, tex, depth, folk) {
      const s = views[i], w = tex.image.width, h = tex.image.height; if (!s.a || s.a.width !== w || s.a.height !== h) { s.a?.dispose(); s.b?.dispose(); s.a = target(w, h); s.b = target(w, h); s.n = 0; }
      const m = cam.matrixWorld.elements; eye.set(m[12], m[13], m[14]); way.set(-m[8], -m[9], -m[10]); if (s.seen !== frame - 1 || eye.distanceToSquared(s.eye) > 4 || way.dot(s.way) < 0.86) s.n = 0;
      const u = blend.u; u.tex.value = tex; u.old.value = s.a.texture; u.depthTex.value = depth.depthTex.value; u.proj.value.copy(depth.proj.value); u.nf.value.copy(depth.nf.value); u.px.value.set(1 / w, 1 / h); u.camMat.value.copy(cam.matrixWorld); u.now.value.copy(s.now); u.was.value.copy(s.was); u.keep.value = s.n / (s.n + 1); if (folk) for (let k = 0; k < 2; k++) { const f = folk[k], o = s.folk[k], d = f.distanceToSquared(o); u.folk.value[k].set(f.x, f.y, f.z, d > 1e-5 ? 1 : 0); o.copy(f); } u.off.value.set(shift[0], shift[1]);
      blend.draw(renderer, s.b); const t = s.a; s.a = s.b; s.b = t; s.n++; s.was.copy(s.now); s.eye.copy(eye); s.way.copy(way); s.seen = frame; return { texture: s.a.texture, fresh: s.n < 3 };
    },
    reset() { views[0].n = views[1].n = 0; },
  };
}
