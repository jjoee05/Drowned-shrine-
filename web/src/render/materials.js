// material(kind, opts): the shared surfaces. They are cached, so asking twice returns the same object and costs nothing.
//   Any MeshStandardMaterial option works. Extra options:
//   moving: true (or space: 'local')   pattern sticks to the object. Use for anything that moves or is skinned (default is fixed to the world)
//   grain: 'x'|'y'|'z'   direction of wood, bark and other grain (default 'y', up)       scale: larger number, larger pattern
//   moss: 0..1   growth on upward faces (stone, wood, bark, brass, ceramic have a little)       wet: 0..1   soaked look anywhere
//   sway: 0..1   bends with the wind above the object's base and leans away from players (leaf, moss, cloth)
//   glyph: 0..1   thin teal machine seams that wake as players come near (stone, ceramic, brass, bone)
//   color   tints the surface and keeps its detail         unique: true   your own copy, for materials you animate
import * as THREE from 'three';
import { PALETTE } from '../core/art.js';
import { KIND } from './textures.js';

const MOSS = { stone: 0.6, wood: 0.35, bark: 0.45, brass: 0.2, ceramic: 0.4 }, WORLD = new Set(['stone', 'ground', 'moss', 'earth']), FLEX = { leaf: 1 };
const EXTRAS = ['moving', 'grain', 'scale', 'moss', 'wet', 'sway', 'unique', 'space', 'glyph'];

const VPARS = /* glsl */`
varying vec3 vTP, vTN; varying float vVar; uniform float sway; uniform vec4 atm[13];
`;
const VMAIN = /* glsl */`
{ mat4 im=modelMatrix;
#ifdef USE_INSTANCING
  im=modelMatrix*instanceMatrix;
#endif
  vec3 sc=vec3(length(im[0].xyz),length(im[1].xyz),length(im[2].xyz)); vVar=fract(sin(dot(im[3].xz,vec2(12.9898,78.233)))*43758.5453);
#ifdef TRI_LOCAL
  vTP=position*sc+vVar*7.3; vTN=normal/sc;
#else
  vTP=(im*vec4(position,1.)).xyz; vTN=mat3(im)*(normal/(sc*sc));
#endif
#ifdef USE_SWAY
  vec3 wp=(im*vec4(position,1.)).xyz, root=im[3].xyz; float hgt=max(wp.y-root.y,0.), f=sway*hgt*hgt*.35/(1.+hgt*.35); vec2 wd=atm[8].xy; float ph=dot(root.xz,vec2(.21,.17));
  float g=.35+.65*(.5+.5*sin(atm[0].w*.9-ph*1.7))*(1.+atm[8].z); vec2 b=wd*f*g*.55+vec2(sin(atm[0].w*2.6+ph*9.+wp.x),cos(atm[0].w*2.2+ph*7.+wp.z))*f*.09;
  for(int i=0;i<2;i++){ vec3 pl=i==0?atm[10].xyz:atm[11].xyz; vec2 d=root.xz-pl.xz; float l=length(d); b+=d/max(l,.05)*smoothstep(1.3,.2,l)*min(hgt,1.)*.75*step(abs(pl.y-root.y),2.); }
  transformed+=(inverse(mat3(im))*vec3(b.x,-dot(b,b)*.35,b.y)); 
#endif
}`;
const FPARS = /* glsl */`
varying vec3 vTP, vTN; varying float vVar; uniform sampler2D texA, texB, mossA; uniform float tile, glyphAmt, metalK, mossAmt, wetAmt, meanLum; uniform vec3 tint; vec3 tGrad; float tRough, tAO, tMetal, tH, tMoss=0.;
#ifdef GROUND
uniform sampler2D rockA, rockB;
#endif
#ifndef USE_FOG
float atmNoiseX(vec2 p){ return .5; }
#define atmNoise atmNoiseX
#endif
// Two shifted copies blended by a slow noise, so a tile never repeats visibly.
void smp(sampler2D A, sampler2D B, vec2 uv, float k, out vec4 a, out vec4 b){ vec2 dx=dFdx(uv), dy=dFdy(uv); float l=k*7., i=floor(l), f=fract(l); vec2 o1=sin(vec2(3.,7.)*i), o2=sin(vec2(3.,7.)*(i+1.));
  vec4 a1=textureGrad(A,uv+o1,dx,dy), a2=textureGrad(A,uv+o2,dx,dy); float w=smoothstep(.25,.75,f+(a2.a-a1.a)*.35); a=mix(a1,a2,w); b=mix(textureGrad(B,uv+o1,dx,dy),textureGrad(B,uv+o2,dx,dy),w); }
void tri(sampler2D A, sampler2D B, vec3 p, vec3 n, float tl, out vec4 a, out vec4 b, out vec3 g){ vec3 w=pow(abs(n),vec3(7.)); w/=w.x+w.y+w.z; w=max(w-.03,0.); w/=w.x+w.y+w.z; a=vec4(0.); b=vec4(0.); g=vec3(0.); vec4 s,t; float k=atmNoise(p.xz*.23+p.y*.19)*.7+atmNoise(p.zx*.71+p.y*.5)*.3; vec2 q;
  if(w.x>0.){ smp(A,B,p.zy/tl,k,s,t); a+=s*w.x; b+=t*w.x; q=(t.xy*2.-1.)/max(sqrt(max(1.-dot(t.xy*2.-1.,t.xy*2.-1.),.05)),.3); g+=vec3(0.,q.y,q.x)*w.x; }
  if(w.y>0.){ smp(A,B,p.xz/tl,k,s,t); a+=s*w.y; b+=t*w.y; q=(t.xy*2.-1.)/max(sqrt(max(1.-dot(t.xy*2.-1.,t.xy*2.-1.),.05)),.3); g+=vec3(q.x,0.,q.y)*w.y; }
  if(w.z>0.){ smp(A,B,p.xy/tl,k,s,t); a+=s*w.z; b+=t*w.z; q=(t.xy*2.-1.)/max(sqrt(max(1.-dot(t.xy*2.-1.,t.xy*2.-1.),.05)),.3); g+=vec3(q.x,q.y,0.)*w.z; } }
`;
// Anything between a player and their own camera is thinned with a fine dot pattern, so nobody is ever hidden.
const FFADE = /* glsl */`
#if defined(USE_FOG)&&!defined(GROUND)&&!defined(TRANSPARENT_GLASS)
if(atm[8].w>.5){ vec3 pl=(int(atm[8].w)+VIEW_ID<2?atm[10].xyz:atm[11].xyz)+vec3(0.,1.1,0.), ax=pl-cameraPosition; float L=length(ax); ax/=L; vec3 r=vFogWorld-cameraPosition; float t=dot(r,ax); if(t<L-.9&&vFogWorld.y>pl.y-.85){ float d=length(r-ax*t); float k=smoothstep(.45,1.05,d+max(0.,t-(L-1.6))*.6); if(k<fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))))) discard; } }
#endif
`;
const FMAIN = /* glsl */`
{ vec3 p=vTP, n=normalize(vTN); vec4 a,b;
#if GRAIN==1
  p=p.yxz; n=n.yxz;
#elif GRAIN==2
  p=p.xzy; n=n.xzy;
#endif
  tri(texA,texB,p,n,tile,a,b,tGrad);
#if GRAIN==1
  p=p.yxz; n=n.yxz; tGrad=tGrad.yxz;
#elif GRAIN==2
  p=p.xzy; n=n.xzy; tGrad=tGrad.xzy;
#endif
  vec3 alb=a.rgb*a.rgb; tH=a.a; tRough=b.b; tAO=b.a; float macro=atmNoise(vTP.xz*.11+vTP.y*.13)*.6+atmNoise(vTP.xz*.37+vTP.y*.21)*.4;
#ifdef GROUND
  { float slope=smoothstep(.84,.66,n.y+(tH-.5)*.22+(macro-.5)*.12); if(slope>0.){ vec4 ra,rb; vec3 rg; tri(rockA,rockB,p,n,3.1,ra,rb,rg); alb=mix(alb,ra.rgb*ra.rgb,slope); tGrad=mix(tGrad,rg,slope); tRough=mix(tRough,rb.b,slope); tAO=mix(tAO,rb.a,slope); }
    float dry=smoothstep(.52,.75,macro); alb*=mix(vec3(1.),vec3(1.24,1.04,.66),dry*.65*(1.-slope)); alb*=.8+.4*atmNoise(vTP.xz*.045+3.); }
#endif
  vec3 wn=normalize(vec3(0.)+(TRIW*n)); float up=wn.y;
  vec2 mdx=dFdx(vTP.xz*.7+vTP.y*.2), mdy=dFdy(vTP.xz*.7+vTP.y*.2);
  if(mossAmt>0.){ vec2 mu=vTP.xz*.7+vTP.y*.2; vec4 m=textureGrad(mossA,mu,mdx,mdy); float g=smoothstep(.52,.80,up*.62+macro*.52+(m.a-.5)*.34+(1.-tH)*.18-.34+mossAmt*.32); g*=smoothstep(.02,.25,mossAmt); tMoss=g; vec3 mc=m.rgb*m.rgb; alb=mix(alb,mc,g); tGrad*=1.-g*.55; tRough=mix(tRough,.95,g); tAO=mix(tAO,min(tAO,.55+.45*m.a),g); tMetal=1.-g; } else tMetal=1.;
#ifdef TINTED
  alb=clamp(dot(alb,vec3(.3,.59,.11))/meanLum,.25,1.9)*tint;
#endif
  alb*=.90+.2*macro;
#ifdef TRI_LOCAL
  alb*=.9+.2*vVar;
#endif
  tMetal*=metalK*(1.-smoothstep(.52,.72,tRough)); float wet=wetAmt;
#ifdef USE_FOG
  float wy=vFogWorld.y-atm[4].x; wet=max(wet,atmInWater(vFogWorld)*smoothstep(atm[4].w*(.7+.8*macro),0.,wy)); wet=max(wet,atm[12].x*(.45+.55*smoothstep(.35,.7,macro)));
#endif
  alb*=mix(1.,.52,wet*(1.-tMetal)); tRough=mix(tRough,max(.24,tRough*.36),wet*.85); tGrad*=1.-wet*.35;
  diffuseColor.rgb*=alb; }`;
// Machine seams: arcs and short parallel runs on a coarse grid, hidden under moss, brighter close to a player.
const FGLYPH = /* glsl */`
#if defined(GLYPHS)&&defined(USE_FOG)
{ vec3 n=abs(normalize(vTN)); vec2 q=n.y>max(n.x,n.z)?vTP.xz:(n.x>n.z?vTP.zy:vTP.xy); q*=.8; vec2 i=floor(q), f=fract(q)-.5; float h=atmHash(i+11.), aa=fwidth(q.x)+fwidth(q.y)+.004, e;
  if(h<.30){ vec2 c=vec2(h<.15?-.5:.5,-.5); e=abs(length(f-c)-.5); e=min(e,abs(length(f-c)-.42)); } else if(h<.55){ e=max(abs(f.x),0.); e=min(e,max(abs(f.x-.08),abs(f.y)-.28)); } else if(h<.72){ e=abs(length(f)-.27); e=min(e,max(abs(f.x),.27-abs(f.y))); } else e=1.;
  float l=smoothstep(.013+aa,.013,e)*smoothstep(.5,.1,aa); vec2 dp=vec2(distance(vFogWorld,atm[10].xyz),distance(vFogWorld,atm[11].xyz)); float d=min(dp.x,dp.y); float wake=.22+smoothstep(7.,1.5,d)*(.85+.25*sin(atm[0].w*2.+(q.x+q.y)*2.5)); float show=step(1.-glyphAmt*.75,atmHash(floor(q/2.)+3.))*(1.-smoothstep(.2,.7,tMoss));
  totalEmissiveRadiance+=vec3(.159,.807,.687)*1.6*l*wake*show; diffuseColor.rgb*=1.-l*show*.6; }
#endif`;
const FNORM = /* glsl */`
{
#ifdef TRI_LOCAL
  vec3 vp=-vViewPosition, X=dFdx(vTP), Y=dFdy(vTP), VX=dFdx(vp), VY=dFdy(vp); vec3 tn=normalize(vTN), g=tGrad-tn*dot(tGrad,tn); float xx=dot(X,X),yy=dot(Y,Y),xy=dot(X,Y), det=xx*yy-xy*xy;
  if(det>1e-20){ float gx=dot(g,X),gy=dot(g,Y); vec3 vg=((gx*yy-gy*xy)*VX+(gy*xx-gx*xy)*VY)/det; normal=normalize(normal+clamp(vg,-3.,3.)*NSTR); }
#else
  vec3 tn=normalize(vTN), g=tGrad-tn*dot(tGrad,tn); normal=normalize(normal+mat3(viewMatrix)*g*NSTR);
#endif
}`;
const FLIGHT_END = /* glsl */`
#if defined(LEAFY)&&defined(USE_FOG)
  { vec3 L=normalize(mat3(viewMatrix)*atm[0].xyz); float back=pow(clamp(dot(-normalize(vViewPosition),L)*.5+.5,0.,1.),4.)*.9+.12; float wrapL=clamp(-dot(normal,L)*.6+.5,0.,1.); reflectedLight.directDiffuse+=diffuseColor.rgb*vec3(1.05,1.12,.45)*atm[9].rgb*atm[7].w*back*wrapL*.30; }
#endif
#ifdef GLASSY
  { float fr=pow(1.-abs(dot(normal,normalize(vViewPosition))),3.); diffuseColor.a=clamp(mix(diffuseColor.a,.95,fr),0.,1.); vec3 ir=.5+.5*cos(6.283*(fr*1.3+vec3(0.,.33,.67)+tH*.4)); reflectedLight.indirectSpecular*=mix(vec3(1.),ir*1.6,.35); }
#endif
  reflectedLight.indirectDiffuse*=tAO; reflectedLight.indirectSpecular*=mix(tAO,1.,.25); reflectedLight.directDiffuse*=mix(1.,tAO,.35);`;

export function createMaterials(getTex) {
  const cache = new Map(), LUM = { stone: 0.2, moss: 0.08, wood: 0.07, brass: 0.26, bark: 0.04, cloth: 0.028, bone: 0.5, ground: 0.08, glass: 0.35, leaf: 0.12, ceramic: 0.028, earth: 0.07 };
  function make(kind, opts) {
    const K = KIND[kind] || KIND.stone, name = KIND[kind] ? kind : 'stone', t = getTex(name), moss = opts.moss ?? MOSS[name] ?? 0, local = opts.moving ?? (opts.space ? opts.space === 'local' : !WORLD.has(name)), sway = opts.sway ?? FLEX[name] ?? 0;
    const std = {}; for (const k in opts) if (!EXTRAS.includes(k) && k !== 'color') std[k] = opts[k];
    const glass = name === 'glass', m = new THREE.MeshStandardMaterial({ roughness: 1, metalness: 1, ...(glass ? { transparent: true, forceSinglePass: true, opacity: 0.32, depthWrite: false, side: THREE.DoubleSide, envMapIntensity: 1.7 } : {}), ...(name === 'leaf' ? { side: THREE.DoubleSide } : {}), ...std });
    m.name = 'surface:' + name; const rough = opts.roughness !== undefined, metal = opts.metalness !== undefined, d = {};
    if (local) d.TRI_LOCAL = ''; if (sway > 0) d.USE_SWAY = ''; if (!local || name === 'leaf') d.NO_RIM = ''; if (name === 'ground') d.GROUND = ''; if (name === 'leaf') d.LEAFY = ''; if (glass) d.GLASSY = ''; if (opts.color !== undefined) d.TINTED = '';
    d.GRAIN = opts.grain === 'x' ? 1 : opts.grain === 'z' ? 2 : 0; d.NSTR = '1.0'; if (opts.glyph) d.GLYPHS = ''; Object.assign((m.defines ||= {}), d);
    const u = { texA: t.a, texB: t.b, mossA: getTex('moss').a, tile: { value: t.metres * (opts.scale || 1) }, metalK: { value: metal ? opts.metalness : K.metal || 0 }, mossAmt: { value: moss }, glyphAmt: { value: opts.glyph || 0 }, wetAmt: { value: opts.wet || 0 }, meanLum: { value: LUM[name] }, tint: { value: new THREE.Color(opts.color ?? 0xffffff) }, sway: { value: sway } };
    if (name === 'ground') { const r = getTex('stone'); u.rockA = r.a; u.rockB = r.b; }
    Object.defineProperty(m.userData, 'uniforms', { value: u, enumerable: false }); // job 3 reads the pictures from here
    m.onBeforeCompile = (s) => {
      Object.assign(s.uniforms, u);
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\n' + VPARS).replace('#include <begin_vertex>', '#include <begin_vertex>\n' + VMAIN);
      s.fragmentShader = s.fragmentShader.replace('#include <clipping_planes_pars_fragment>', '#include <clipping_planes_pars_fragment>\n' + FPARS)
        .replace('#include <map_fragment>', '#include <map_fragment>\n' + (local && opts.unique ? '' : FFADE) + FMAIN.replace('TRIW*n', local ? 'transpose(mat3(viewMatrix))*normalize(vNormal)' : 'n'))
        .replace('#include <roughnessmap_fragment>', rough ? 'float roughnessFactor=clamp(roughness*(.7+.45*tRough),.04,1.);' : 'float roughnessFactor=clamp(tRough,.04,1.);')
        .replace('#include <metalnessmap_fragment>', 'float metalnessFactor=tMetal;')
        .replace('#include <normal_fragment_maps>', '#include <normal_fragment_maps>\n' + FNORM)
        .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n' + FGLYPH)
        .replace('#include <aomap_fragment>', '#include <aomap_fragment>\n' + FLIGHT_END);
    };
    m.customProgramCacheKey = () => 'surface' + JSON.stringify([d, rough, name === 'ground']);
    return m;
  }
  function material(kind, opts = {}) {
    if (opts.unique) return make(kind, opts);
    const key = kind + JSON.stringify(opts, (k, v) => (v?.isColor ? v.getHex() : v?.isTexture ? v.uuid : v)); let m = cache.get(key);
    if (!m) { m = make(kind, opts); m.dispose = () => {}; m.userData.shared = true; cache.set(key, m); } // shared: another module's cleanup must not break it
    return m;
  }
  // A light source: white-hot where it faces you, coloured at the edge.
  function glow(color = PALETTE.safe, strength = 1.6) {
    const m = new THREE.MeshStandardMaterial({ color: 0x000000, emissive: color, emissiveIntensity: strength, roughness: 0.4, metalness: 0 });
    m.onBeforeCompile = (s) => { s.fragmentShader = s.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n{ float f=clamp(dot(normalize(vNormal),normalize(vViewPosition)),0.,1.); totalEmissiveRadiance=mix(totalEmissiveRadiance*.62,totalEmissiveRadiance+vec3(max(max(totalEmissiveRadiance.r,totalEmissiveRadiance.g),totalEmissiveRadiance.b))*.32,f*f*f); }'); };
    m.customProgramCacheKey = () => 'glow'; return m;
  }
  return { material, glow, materials: () => cache.values() };
}
