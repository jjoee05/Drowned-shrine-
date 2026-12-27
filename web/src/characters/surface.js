// One material for a whole outfit. It starts as render.material('cloth', { space: 'local' }) and lets each part choose its surface:
// cloth, leather, metal, bone, skin, hair or crystal, all from the same shared textures as the world. One draw call per body.
// Per-vertex data: aSurf = kind, occlusion, glow, wear.   aEmb = position inside an embroidered pattern, and which pattern (0 none, 1 band, 2 emblem).
import * as THREE from 'three';
import { GLOW, MAGIC, PALETTE } from '../core/art.js';
export const KIND = { cloth: 0, leather: 1, metal: 2, bone: 3, skin: 4, hair: 5, crystal: 6, fur: 7 };
export const STYLE = { stormbinder: 0, bonesinger: 1, glasswright: 2, tidecaller: 3 };

const PATTERNS = /* glsl */`
float ln(float d,float w){ float aa=fwidth(d)+.012; return smoothstep(w+aa,w-aa*.3,abs(d)); }
float arc(vec2 p,vec2 c,float r,float w){ return ln(length(p-c)-r,w); }
float seg(vec2 p,vec2 a,vec2 b,float w){ vec2 q=p-a,e=b-a; return ln(length(q-e*clamp(dot(q,e)/dot(e,e),0.,1.)),w); }
// x: thread, y: the part of it that can glow
vec2 band(vec2 q,int st){ float t=0.,g=0.; float edge=max(ln(abs(q.y)-.86,.06),ln(abs(q.y)-.68,.025)); float x=q.x;
  if(st==0){ float z=abs(fract(x*.42)-.5)*2.; float k=q.y*.95-(z*1.0-.5); t=max(ln(k,.10),ln(k-.32,.04)*step(abs(q.y),.6)); g=ln(k,.05); }
  else if(st==1){ float s=sin(x*2.6)*.45; t=max(ln(q.y-s,.085),ln(q.y+s,.085)); vec2 c=vec2((fract(x*2.6/3.1416)-.5)*3.1416/2.6,q.y); g=smoothstep(.17,.09,length(c)); t=max(t,ln(length(c)-.2,.03)); }
  else if(st==2){ float f=fract(x*.8)*2.-1.; float up=q.y*.5+.5; t=max(ln(up-abs(f),.06),ln(up*.6-abs(f)+.05,.03)); g=smoothstep(.0,.08,up*.42-abs(f)-.08)*step(up,.8); }
  else { for(int i=-1;i<=1;i++){ vec2 c=vec2((floor(x*.72)+.5+float(i))/.72,-.72); float r=length(q-c); if(r<1.38) t=max(t,max(ln(r-1.25,.075),max(ln(r-.88,.05),ln(r-.5,.05)))); } g=ln(q.y+.72,.03); }
  return vec2(max(edge,t*step(abs(q.y),.7)),g*step(abs(q.y),.66)); }
vec2 emblem(vec2 p,int st){ vec2 a=vec2(abs(p.x),p.y); float t=0.,g=0.,r=length(p),an=atan(p.x,p.y);
  if(st==0){ float gap=step(.16,abs(fract(an/6.2832*3.+.12)-.5)); t=max(ln(r-.86,.045)*gap,ln(r-.66,.022)*step(.22,abs(fract(an/6.2832*3.-.1)-.5))); float bolt=max(seg(p,vec2(.16,.98),vec2(-.13,.12),.045),max(seg(p,vec2(-.13,.12),vec2(.13,.04),.04),seg(p,vec2(.13,.04),vec2(-.12,-.98),.045))); g=bolt; t=max(t,bolt); for(int i=0;i<8;i++){ float b=float(i)*.7854; t=max(t,seg(p,vec2(sin(b),cos(b))*.42,vec2(sin(b),cos(b))*.55,.028)); } }
  else if(st==1){ t=max(t,seg(a,vec2(.0,-.78),vec2(.13,-.42),.035)); t=max(t,seg(a,vec2(.13,-.42),vec2(.19,-.12),.035)); t=max(t,seg(a,vec2(.19,-.12),vec2(.07,.02),.03)); t=max(t,seg(a,vec2(.19,-.12),vec2(.40,-.02),.03));
    t=max(t,arc(a,vec2(.04,.52),.50,.04)*step(.02,a.x)*step(a.y,.62)); t=max(t,seg(a,vec2(.44,.22),vec2(.80,.30),.03)); t=max(t,seg(a,vec2(.52,.38),vec2(.74,.72),.03)); t=max(t,seg(a,vec2(.30,.10),vec2(.26,.52),.028)); t=max(t,seg(a,vec2(.53,.6),vec2(.44,.94),.03)); g=max(ln(length(a-vec2(.10,-.2))-.02,.03),max(arc(p,vec2(0.,.55),.16,.03),smoothstep(.07,.03,length(p-vec2(0.,.55))))); t=max(t,g); }
  else if(st==2){ float s=6.2832/6., b=mod(an+s*.5,s)-s*.5; vec2 k=vec2(sin(b),cos(b))*r; k.x=abs(k.x); t=max(ln(k.y-.84,.03),seg(k,vec2(0.,.0),vec2(.485,.84),.022)); t=max(t,seg(k,vec2(0.,.84),vec2(.27,.46),.022)); t=max(t,seg(k,vec2(0.,.3),vec2(.27,.46),.025)); g=smoothstep(.0,.03,.17-abs(k.x)*1.7-abs(k.y-.56)*.62); t=max(t,ln(.17-abs(k.x)*1.7-abs(k.y-.56)*.62,.02)); }
  else { float m=max(smoothstep(.62,.59,r)*smoothstep(.50,.53,length(p-vec2(.17,.14))),0.); g=m; t=ln(r-.9,.035); for(int i=0;i<3;i++){ float y=-.30-float(i)*.2; t=max(t,ln(p.y-y-.055*sin(p.x*9.+float(i)*2.),.026)*step(r,.84)*step(.0,.02-m)); } }
  return vec2(t,g); }
`;

export function createSurface(game, classId) {
  const R = game.render, m = R.material('cloth', { space: 'local', vertexColors: true, color: 0xffffff, unique: true, envMapIntensity: 1 }), tex = (k) => R.material(k, { space: 'local' }).userData.uniforms, brass = tex('brass'), bone = tex('bone'), magic = MAGIC[classId];
  const u = { chBrassA: brass.texA, chBrassB: brass.texB, chBoneA: bone.texA, chBoneB: bone.texB, chThread: { value: new THREE.Color(PALETTE.bone) }, chGlow: { value: new THREE.Color(magic.edge) }, chCore: { value: new THREE.Color(magic.core) }, chPulse: { value: 0 }, chFlash: { value: 0 }, chTime: { value: 0 }, chSky: { value: new THREE.Color(PALETTE.moon) } };
  const base = m.onBeforeCompile, key = m.customProgramCacheKey(), style = STYLE[classId];
  m.onBeforeCompile = (s, r) => {
    base(s, r); Object.assign(s.uniforms, u);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec4 aSurf; attribute vec3 aEmb; varying vec4 vSurf; varying vec3 vEmb;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvSurf=aSurf; vEmb=aEmb;');
    let f = s.fragmentShader;
    f = f.replace('#include <common>', `#include <common>\nvarying vec4 vSurf; varying vec3 vEmb; uniform sampler2D chBrassA, chBrassB, chBoneA, chBoneB; uniform vec3 chThread, chGlow, chCore, chSky; uniform float chPulse, chFlash, chTime; float kLum=.028, kMetal=0., chWear=0.; int sk=0; vec2 chPat=vec2(0.); vec3 chIr=vec3(0.); ${PATTERNS}`);
    f = f.replace('tri(texA,texB,p,n,tile,a,b,tGrad);', `sk=int(vSurf.x+.5);
      if(sk==1){ tri(chBrassA,chBrassB,p,n,.36,a,b,tGrad); a.rgb=vec3(.72+.34*a.a); kLum=.78; tGrad*=.55; b.b=.52+.3*b.b; }
      else if(sk==2){ tri(chBrassA,chBrassB,p,n,.75,a,b,tGrad); kLum=.30; kMetal=1.; tGrad*=.5; }
      else if(sk==3){ tri(chBoneA,chBoneB,p,n,.62,a,b,tGrad); kLum=.52; }
      else if(sk==4){ tri(chBoneA,chBoneB,p,n,1.6,a,b,tGrad); a.rgb=mix(vec3(.72),a.rgb,.18); kLum=.5; tGrad*=.12; b.b=.56; b.a=1.; }
      else if(sk==5||sk==7){ float hs=atmNoise(vec2(vEmb.x*(sk==5?230.:150.),vEmb.y*3.))*.65+atmNoise(vec2(vEmb.x*70.,vEmb.y*1.5+9.))*.5; a=vec4(vec3(sqrt(.30+.85*hs)),hs); b=vec4(.5,.5,sk==5?.46+.25*hs:.92,.6+.5*hs); kLum=.86; tGrad=vec3(0.); }
      else if(sk==6){ a=vec4(vec3(.7),.5); b=vec4(.5,.5,.07,1.); kLum=.49; tGrad=vec3(0.); }
      else { tri(texA,texB,p,n,tile*.62,a,b,tGrad); tGrad*=.8; }`);
    f = f.replace('/meanLum', '/kLum').replace('tMetal*=metalK*', 'tMetal*=kMetal*')
      .replace('#include <color_fragment>', `
      { vec3 vc=vColor; float n1=atmNoise(vTP.xy*34.+vTP.z*21.), n2=atmNoise(vTP.zy*110.); chWear=smoothstep(.55,.95,vSurf.w+(n1*.6+n2*.4-.5)*.7);
        if(vEmb.z>.5&&sk!=5&&sk!=7){ chPat=vEmb.z>1.5?emblem(vEmb.xy,${style}):band(vEmb.xy,${style}); chPat.x*=.62+.5*n2; vec3 th=chThread*(.75+.4*n2); vc=mix(vc,th/max(diffuseColor.rgb,vec3(.35)),clamp(chPat.x,0.,1.)*.9); tRough=mix(tRough,.5,chPat.x*.6); }
        if(sk==2) vc=mix(vc,vc*1.5+.05,chWear*.7); else if(sk<2) vc=mix(vc,vc*1.55+vec3(.035,.03,.024),chWear*.65); else if(sk==3) vc=mix(vc,vc*1.2,chWear);
        diffuseColor.rgb*=vc; tAO*=vSurf.y; }`)
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
      { vec3 cv=normalize(vViewPosition), cn=normalize(vNormal); float fr=1.-clamp(dot(cn,cv),0.,1.), beat=.82+.18*sin(chTime*1.7+vTP.y*5.); 
        float lit=vSurf.z*(sk==6?.35:1.)+chPat.y*(.42+chPulse*1.4)*vSurf.y; vec3 gc=mix(chGlow,chCore,clamp((1.-fr)*(1.-fr)*(vSurf.z>.5?.35:.12)+chPulse*.2,0.,1.)); totalEmissiveRadiance+=gc*gc*1.1*lit*beat*(1.+chPulse*1.1);
        if(sk==6){ float gl=dot(cn,vec3(.5,.7,.3))*5.+vTP.y*6.+chTime*.35; float st=pow(.5+.5*sin(gl),18.)+.5*pow(.5+.5*sin(gl*1.7+1.3),30.); chIr=.5+.5*cos(6.2832*(fr*1.15+vec3(0.,.33,.67)+vTP.y*1.3)); totalEmissiveRadiance+=mix(chGlow,vec3(1.),.4)*(st*.32+fr*fr*.30)*vSurf.y*(1.+chPulse); diffuseColor.rgb*=mix(vec3(1.),chIr*1.5,.35); }
        totalEmissiveRadiance+=vec3(1.)*chFlash*(.15+1.6*fr*fr); }`)
      .replace('#include <opaque_fragment>', `{ float fr=pow(1.-clamp(dot(normalize(normal),normalize(vViewPosition)),0.,1.),3.); float up=normal.y*.5+.5; vec3 sky=chSky*(sk==0||sk==7||sk==5?.16:.10)*max(.15,dot(reflectedLight.indirectDiffuse,vec3(1.))+dot(reflectedLight.directDiffuse,vec3(.35))+.22); outgoingLight+=sky*fr*vSurf.y*(.55+.6*up);
        if(sk==4) outgoingLight+=diffuseColor.rgb*vec3(.55,.14,.08)*max(0.,.35-dot(reflectedLight.directDiffuse,vec3(.33)))*.35; }
      #include <opaque_fragment>`);
    s.fragmentShader = f;
  };
  m.customProgramCacheKey = () => key + 'outfit' + style; m.outfit = u; u.glowPower = { value: GLOW.seam }; m.name = 'outfit:' + classId;
  return m;
}
