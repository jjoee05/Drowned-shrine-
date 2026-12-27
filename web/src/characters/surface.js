// One material for a whole outfit. It starts as render.material('cloth', { space: 'local' }) and lets each part choose its surface:
// cloth, leather, metal, bone, skin, hair or crystal, all from the same shared textures as the world. One draw call per body.
// Per-vertex data: aSurf = kind, occlusion, glow, wear.   aEmb = position inside an embroidered pattern, and which pattern (0 none, 1 band, 2 emblem).
import * as THREE from 'three';
import { shade } from './tint.js';
import { patterns } from './patterns.js';
import { MAGIC, PALETTE } from '../core/art.js';
export const KIND = { cloth: 0, leather: 1, metal: 2, bone: 3, skin: 4, hair: 5, crystal: 6, fur: 7 };

export function createSurface(game, classId, tier = 1) {
  const R = game.render, m = R.material('cloth', { space: 'local', vertexColors: true, color: 0xffffff, unique: true, envMapIntensity: 1 }), tex = (k) => R.material(k, { space: 'local' }).userData.uniforms, brass = tex('brass'), bone = tex('bone'), magic = MAGIC[classId], sewn = patterns(classId);
  const u = { chBrassA: brass.texA, chBrassB: brass.texB, chBoneA: bone.texA, chBoneB: bone.texB, chThread: { value: [shade(PALETTE.bone, { l: -0.12, s: -0.08 }), shade(PALETTE.bone, { l: -0.02 }), shade(PALETTE.brass, { l: 0.1 }), shade(PALETTE.gold, { l: 0.08 })][tier - 1] }, chBase: { value: [0.3, 0.5, 0.85, 1.3][tier - 1] }, chGlow: { value: new THREE.Color(magic.edge) }, chCore: { value: new THREE.Color(magic.core) }, chBand: { value: sewn.band }, chEmblem: { value: sewn.emblem }, chPeriod: { value: 1 / sewn.period }, chPulse: { value: 0 }, chFlash: { value: 0 }, chTime: { value: 0 }, chSky: { value: new THREE.Color(PALETTE.moon) } };
  const base = m.onBeforeCompile, key = m.customProgramCacheKey();
  m.onBeforeCompile = (s, r) => {
    base(s, r); Object.assign(s.uniforms, u);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec4 aSurf; attribute vec3 aEmb; varying vec4 vSurf; varying vec3 vEmb;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvSurf=aSurf; vEmb=aEmb;');
    let f = s.fragmentShader;
    f = f.replace('#include <common>', `#include <common>\nvarying vec4 vSurf; varying vec3 vEmb; uniform sampler2D chBrassA, chBrassB, chBoneA, chBoneB; uniform vec3 chThread, chGlow, chCore, chSky; uniform float chBase, chPulse, chFlash, chTime; float kLum=.028, kMetal=0., chWear=0.; uniform sampler2D chBand, chEmblem; uniform float chPeriod; int sk=0; vec2 chPat=vec2(0.); vec3 chIr=vec3(0.);`);
    f = f.replace('tri(texA,texB,p,n,tile,a,b,tGrad);', `sk=int(vSurf.x+.5);
      if(sk==1||sk==2){ tri(chBrassA,chBrassB,p,n,sk==1?.36:.75,a,b,tGrad); if(sk==1){ a.rgb=vec3(.72+.34*a.a); kLum=.78; tGrad*=.55; b.b=.52+.3*b.b; } else { kLum=.30; kMetal=1.; tGrad*=.5; } }
      else if(sk==3||sk==4){ tri(chBoneA,chBoneB,p,n,sk==3?.62:1.6,a,b,tGrad); kLum=.52; if(sk==4){ a.rgb=mix(vec3(.72),a.rgb,.18); kLum=.5; tGrad*=.12; b.b=.56; b.a=1.; } }
      else if(sk==5||sk==7){ float hs=atmNoise(vec2(vEmb.x*(sk==5?230.:150.),vEmb.y*3.))*.65+atmNoise(vec2(vEmb.x*70.,vEmb.y*1.5+9.))*.5; a=vec4(vec3(sqrt(.30+.85*hs)),hs); b=vec4(.5,.5,sk==5?.46+.25*hs:.92,.6+.5*hs); kLum=.86; tGrad=vec3(0.); }
      else if(sk==6){ a=vec4(vec3(.7),.5); b=vec4(.5,.5,.07,1.); kLum=.49; tGrad=vec3(0.); }
      else { tri(texA,texB,p,n,tile*.40,a,b,tGrad); tGrad*=.42; float cr=atmNoise(vTP.xy*vec2(9.,5.)+vTP.z*7.), cs=atmNoise(vTP.zy*vec2(23.,9.)+vTP.x*17.); a.rgb*=.90+.16*cr+.06*cs; }`);
    f = f.replace('/meanLum', '/kLum').replace('tMetal*=metalK*', 'tMetal*=kMetal*')
      .replace('#include <color_fragment>', `
      { vec3 vc=vColor; float n1=atmNoise(vTP.xy*34.+vTP.z*21.), n2=atmNoise(vTP.zy*110.); chWear=smoothstep(.55,.95,vSurf.w+(n1*.6+n2*.4-.5)*.7);
        if(vEmb.z>.5&&sk!=5&&sk!=7){ chPat=vEmb.z>1.5?texture2D(chEmblem,vEmb.xy/2.1+.5).rg:texture2D(chBand,vec2(vEmb.x*chPeriod,vEmb.y/2.2+.5)).rg*step(abs(vEmb.y),1.05); chPat.x*=.62+.5*n2; vec3 th=chThread*(.75+.4*n2); vc=mix(vc,th/max(diffuseColor.rgb,vec3(.35)),clamp(chPat.x,0.,1.)*.9); tRough=mix(tRough,.5,chPat.x*.6); }
        if(sk==2) vc=mix(vc,vc*1.5+.05,chWear*.7); else if(sk<2) vc=mix(vc,vc*1.6+vec3(.03,.026,.02),chWear*.6); else if(sk==3) vc=mix(vc,vc*1.2,chWear);
        diffuseColor.rgb*=vc; tAO*=vSurf.y; }`)
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
      { vec3 cv=normalize(vViewPosition), cn=normalize(vNormal); float fr=1.-clamp(dot(cn,cv),0.,1.), beat=.82+.18*sin(chTime*1.7+vTP.y*5.); 
        float lit=vSurf.z*(sk==6?.35:1.)+chPat.y*(chBase+chPulse*1.4)*vSurf.y; vec3 gc=mix(chGlow,chCore,clamp((1.-fr)*(1.-fr)*(vSurf.z>.5?.35:.12)+chPulse*.2,0.,1.)); totalEmissiveRadiance+=gc*gc*1.1*lit*beat*(1.+chPulse*1.1);
        if(sk==6){ float gl=dot(cn,vec3(.5,.7,.3))*5.+vTP.y*6.+chTime*.35; float st=pow(.5+.5*sin(gl),18.)+.5*pow(.5+.5*sin(gl*1.7+1.3),30.); chIr=.5+.5*cos(6.2832*(fr*1.15+vec3(0.,.33,.67)+vTP.y*1.3)); totalEmissiveRadiance+=mix(chGlow,vec3(1.),.4)*(st*.32+fr*fr*.30)*vSurf.y*(1.+chPulse); diffuseColor.rgb*=mix(vec3(1.),chIr*1.5,.35); }
        totalEmissiveRadiance+=vec3(1.)*chFlash*(.15+1.6*fr*fr); }`)
      .replace('#include <opaque_fragment>', `{ float fr=pow(1.-clamp(dot(normalize(normal),normalize(vViewPosition)),0.,1.),3.); float up=normal.y*.5+.5; vec3 sky=chSky*(sk==0||sk==7||sk==5?.10:.07)*max(.15,dot(reflectedLight.indirectDiffuse,vec3(1.))+dot(reflectedLight.directDiffuse,vec3(.35))+.22); outgoingLight+=sky*fr*vSurf.y*(.55+.6*up);
        if(sk==4) outgoingLight+=diffuseColor.rgb*vec3(.55,.14,.08)*max(0.,.35-dot(reflectedLight.directDiffuse,vec3(.33)))*.35; }
      #include <opaque_fragment>`);
    s.fragmentShader = f;
  };
  m.customProgramCacheKey = () => key + 'outfit'; m.outfit = u; m.name = 'outfit:' + classId;
  return m;
}
