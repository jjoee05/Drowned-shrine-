// game.render.material(kind, opts). Surfaces are laid on by position, so any mesh works without texture coordinates and nothing stretches.
// Options on top of three's own: space 'world' | 'local' (use local for anything that moves; it is the default for cloth, bone, brass, wood, glass, ceramic),
// grain 'x' | 'y' | 'z' (direction of wood and bark), moss 0..1, wet 0..1, glyph 0..1, tile (texture scale), splat: true (vec4 attribute: earth, rock, moss, gold), unique: true (own copy you may change).
import * as THREE from 'three';
import { PALETTE } from '../core/art.js';
const P = PALETTE, KIND = {
  stone: { color: P.stone, rough: 0.86, moss: 0.5, glyph: 1, space: 'world', soak: 1 }, moss: { color: P.moss, rough: 0.93, space: 'world', soak: 0.6, fuzz: 0.7 }, ground: { color: P.grass, tex: 'grass', rough: 0.88, space: 'world', soak: 1, ground: true, fuzz: 0.25 },
  earth: { color: P.earth, rough: 0.92, space: 'world', soak: 1 }, wood: { color: P.bark, tint: 1.5, rough: 0.75, moss: 0.16, soak: 0.8 }, bark: { color: P.bark, tint: 1.25, rough: 0.9, moss: 0.3, soak: 0.8, space: 'world' },
  brass: { color: P.brass, rough: 0.45, metal: 1, soak: 0.3 }, cloth: { color: P.cloth, rough: 0.92, fuzz: 0.9, soak: 0.7 }, bone: { color: P.bone, rough: 0.68, soak: 0.4 }, ceramic: { color: P.ceramic, rough: 0.42, glyph: 1, soak: 0.3 }, glass: { color: P.foam, rough: 0.1, glass: true },
};
const VS_DECL = `varying vec3 vDrP, vDrN, vDrWP, vDrWN;
#ifdef DR_SPLAT
attribute vec4 splat; varying vec4 vDrS;
#endif
`;
const VS_MAIN = `{ mat4 dM = modelMatrix; float dI = 0.;
#ifdef USE_INSTANCING
 dM = modelMatrix*instanceMatrix; dI = float(gl_InstanceID);
#endif
 vDrWP = (dM*vec4(transformed, 1.)).xyz; vDrWN = normalize(mat3(dM)*objectNormal);
#ifdef DR_LOCAL
 vDrP = position*vec3(length(dM[0].xyz), length(dM[1].xyz), length(dM[2].xyz)) + vec3(.37, .73, .19)*dI; vDrN = normal;
#else
 vDrP = vDrWP; vDrN = vDrWN;
#endif
#ifdef DR_SPLAT
 vDrS = splat;
#endif
}`;
const FS_DECL = `varying vec3 vDrP, vDrN, vDrWP, vDrWN;
#ifdef DR_SPLAT
varying vec4 vDrS;
#endif
uniform sampler2D dA, dB, dMA, dMB, dEA, dEB, dSA, dSB;
struct DS { vec3 c; float h; vec3 g; float r; float a; };
void drPlane(sampler2D A, sampler2D B, vec2 uv, vec2 dx, vec2 dy, out vec4 a, out vec4 b){
  if(drDetail < .5){ a = textureGrad(A, uv, dx, dy); b = textureGrad(B, uv, dx, dy); return; }
  float k = textureLod(drNoise, uv*.083, 0.).x*9., i = floor(k), f = k - i; vec2 o1 = sin(vec2(3., 7.)*i), o2 = sin(vec2(3., 7.)*(i + 1.));
  vec4 a1 = textureGrad(A, uv + o1, dx, dy), a2 = textureGrad(A, uv + o2, dx, dy); f = smoothstep(.25, .75, f + (a2.a - a1.a)*.35); 
  a = mix(a1, a2, f); b = f < .02 ? textureGrad(B, uv + o1, dx, dy) : f > .98 ? textureGrad(B, uv + o2, dx, dy) : mix(textureGrad(B, uv + o1, dx, dy), textureGrad(B, uv + o2, dx, dy), f); }
DS drTri(sampler2D A, sampler2D B, vec3 p, vec3 n, float s, vec3 dx, vec3 dy){
  vec3 w = pow(abs(n), vec3(6.)); w /= w.x + w.y + w.z; w = max(w - .06, 0.); w /= w.x + w.y + w.z; p *= s; dx *= s; dy *= s; DS o = DS(vec3(0), 0., vec3(0), 0., 0.); vec4 a, b; vec2 q;
  if(w.x > 0.){ drPlane(A, B, p.zy + .31, dx.zy, dy.zy, a, b); q = b.xy*2. - 1.; o.c += w.x*a.rgb*a.rgb; o.h += w.x*a.a; o.g.zy -= w.x*q/sqrt(max(1. - dot(q, q), .05)); o.r += w.x*b.z; o.a += w.x*b.a; }
  if(w.y > 0.){ drPlane(A, B, p.xz, dx.xz, dy.xz, a, b); q = b.xy*2. - 1.; o.c += w.y*a.rgb*a.rgb; o.h += w.y*a.a; o.g.xz -= w.y*q/sqrt(max(1. - dot(q, q), .05)); o.r += w.y*b.z; o.a += w.y*b.a; }
  if(w.z > 0.){ drPlane(A, B, p.xy + .67, dx.xy, dy.xy, a, b); q = b.xy*2. - 1.; o.c += w.z*a.rgb*a.rgb; o.h += w.z*a.a; o.g.xy -= w.z*q/sqrt(max(1. - dot(q, q), .05)); o.r += w.z*b.z; o.a += w.z*b.a; }
  o.c *= 2.5; return o; }
DS drMix(DS a, DS b, vec3 ca, vec3 cb, float t){ return DS(mix(a.c*ca, b.c*cb, t), mix(a.h, b.h, t), mix(a.g, b.g, t), mix(a.r, b.r, t), mix(a.a, b.a, t)); }
vec3 drBump(vec3 vp, vec3 n, vec3 g, float face){ vec3 sx = dFdx(vp), sy = dFdy(vp), r1 = cross(sy, n), r2 = cross(n, sx); float d = dot(sx, r1)*face; vec3 q = sign(d)*(dot(g, dFdx(vDrP))*r1 + dot(g, dFdy(vDrP))*r2); return normalize(abs(d)*n - q); }
float drWake(vec3 wp, vec4 pl){ float d = distance(wp, pl.xyz), R = 3.2 + pl.w*6.; float body = exp(-d*d/(R*R*.5)); float wave = exp(-pow((d - mod(drTime*3.2, 15.))*1.1, 2.))*pl.w*smoothstep(15., 4., d); return (body*(.55 + .45*pl.w) + wave)*step(.001, abs(pl.x) + abs(pl.z)); }
`;
const FS_SURFACE = `
vec3 dDx = dFdx(vDrP), dDy = dFdy(vDrP), dN = normalize(vDrN), dWN = normalize(vDrWN); 
#ifdef DR_GRAIN_X
 #define SW yxz
#elif defined(DR_GRAIN_Z)
 #define SW xzy
#else
 #define SW xyz
#endif
float dMac = textureLod(drNoise, vDrWP.xz*.031 + vDrWP.y*.017, 0.).x, dMid = textureLod(drNoise, vDrWP.xz*.13 + vDrWP.y*.09, 0.).y; float dMossT = 0., dRock = 0.;
DS S;
#ifdef DR_GROUND
{ float slope = 1. - dWN.y; vec4 sp = vec4(0);
 #ifdef DR_SPLAT
  sp = vDrS;
 #endif
  float wEarth = clamp(sp.x + smoothstep(.75, .12, vDrWP.y - drWaterY + dMid*.5) + smoothstep(.1, .24, slope + dMid*.06)*.8 + smoothstep(.60, .74, dMac*.55 + dMid*.5)*.75, 0., 1.), wRock = clamp(sp.y + smoothstep(.24, .4, slope + (dMid - .5)*.12), 0., 1.), gold = clamp(sp.w + smoothstep(.46, .66, dMac), 0., 1.);
  S = DS(vec3(1), .5, vec3(0), .9, 1.); vec3 up = vec3(0, 1, 0);
  if(wEarth*wRock < .98 && wRock < .995){ if(wEarth < .995) S = drTri(dA, dB, vDrP, up, dScale, dDx, dDy); vec3 gc = mix(diffuseColor.rgb, dGold*(diffuseColor.rgb/dBaseCol), gold*(.35 + .5*S.h)); gc = mix(gc, dMossC, sp.z*.8);
    if(wEarth > .005){ DS e = drTri(dEA, dEB, vDrP, up, dScaleE, dDx, dDy); float t = wEarth > .995 ? 1. : smoothstep(.35, .65, wEarth*1.3 - .15 + (e.h - S.h)*.55); S = drMix(S, e, gc, dEarth, t); } else S.c *= gc; } else S.c = dEarth;
  if(wRock > .005){ DS k = drTri(dSA, dSB, vDrP, dWN, dScaleS, dDx, dDy); float t = wRock > .995 ? 1. : smoothstep(.35, .65, wRock*1.3 - .15 + (k.h - S.h)*.6); dRock = t; S = drMix(S, k, vec3(1), dStone, t); }
  diffuseColor.rgb = S.c; }
#else
 S = drTri(dA, dB, vDrP.SW, dN.SW, dScale, dDx.SW, dDy.SW); S.g = S.g.SW; diffuseColor.rgb *= S.c;
#endif
#ifdef DR_METAL
 float dMetal = S.a; S.a = .45 + .55*smoothstep(.2, .6, S.h);
#endif
diffuseColor.rgb *= .8 + .42*dMac;
#ifdef DR_MOSS
{ float t = dMossAmt*1.25 + dWN.y*.62 - .62 + (dMid - .5)*.75 + (dMac - .5)*.5 - (S.h - .45)*.55 + (1. - S.a)*.25; t = smoothstep(.3, .52, t); 
 #ifdef DR_GROUND
  t *= dRock;
 #endif
 if(t > .003){ DS m = drTri(dMA, dMB, vDrP, dN, dScaleM, dDx, dDy); t = smoothstep(.12, .55, t + (m.h - .5)*.4*(1. - abs(t*2. - 1.))); diffuseColor.rgb = mix(diffuseColor.rgb*(1. - .25*t), dMossC*m.c*(.8 + .5*dMac), t); S.g = mix(S.g, m.g, t); S.r = mix(S.r, m.r, t); S.a = mix(S.a, m.a, t); S.h = mix(S.h, m.h, t); dMossT = t; } }
#endif
// After rain: surfaces darken and shine near the water line, and shallow puddles sit in the low parts of the ground.
float dWet = clamp(dWetAmt + dSoak*smoothstep(drWaterY + .55 + dMid*.5, drWaterY + .08, vDrWP.y), 0., 1.);
#ifdef DR_GROUND
 float dPud = smoothstep(.985, 1., dWN.y)*smoothstep(.56, .7, dMid*.7 + (1. - dMac)*.42)*smoothstep(.55, .3, S.h)*(1. - dRock); dWet = max(dWet, dPud); S.g *= 1. - dPud*.95;
#endif
diffuseColor.rgb *= mix(1., .5, dWet*(1. - .5*dMossT)); float dWetR = .42;
#ifdef DR_GROUND
 dWetR = mix(.5, .07, dPud);
#endif
#ifdef DR_FUZZ
 { float f = pow(1. - abs(dot(normalize(vViewPosition), normalize(vNormal))), 3.); diffuseColor.rgb *= 1. + dFuzz*f*(1. - dWet); }
#endif
`;
const f = (n) => { const s = String(+(+n).toFixed(5)); return /[.e]/.test(s) ? s : s + '.'; }, v3 = (c) => `vec3(${f(c.r)}, ${f(c.g)}, ${f(c.b)})`;
export function createMaterials(tex) {
  const cache = new Map();
  function material(kind, opts = {}) {
    const key = kind + JSON.stringify(opts, (k, v) => (v?.isColor ? '#' + v.getHexString() : v?.isTexture ? v.uuid : v)); if (!opts.unique && cache.has(key)) return cache.get(key);
    const K = KIND[kind]; if (!K) { console.warn('render: unknown material', kind, 'using stone'); return material('stone', opts); }
    const { unique, space = K.space || 'local', grain = 'y', moss = K.moss || 0, wet = 0, glyph = K.glyph || 0, tile = 1, splat = false, fuzz = K.fuzz || 0, ...rest } = opts;
    const base = K.color.clone().multiplyScalar(K.tint || 1), t = tex.get(K.tex || kind), use = (n) => tex.get(n);
    const m = new THREE.MeshStandardMaterial({ color: base, roughness: K.rough, metalness: K.metal || 0, ...(K.glass ? { transparent: true, opacity: 0.34, side: THREE.DoubleSide, depthWrite: false } : {}), ...rest });
    const mossy = moss > 0 && kind !== 'moss' && !K.glass, D = [space === 'local' && '#define DR_LOCAL', grain === 'x' && '#define DR_GRAIN_X', grain === 'z' && '#define DR_GRAIN_Z', K.ground && '#define DR_GROUND', (mossy || K.ground) && '#define DR_MOSS', K.metal && '#define DR_METAL', fuzz && '#define DR_FUZZ', splat && '#define DR_SPLAT', glyph && '#define DR_GLYPH', K.glass && '#define DR_GLASS'].filter(Boolean).join('\n') + '\n';
    const consts = `#define dScale ${f(1 / t.tile / tile)}\n#define dMossAmt ${f(K.ground ? 0.55 : moss)}\n#define dWetAmt ${f(wet)}\n#define dSoak ${f(K.soak || 0)}\n#define dFuzz ${f(fuzz)}\n#define dRoughBase ${f(K.rough)}\n#define dGlyphAmt ${f(glyph)}\n#define dMossC ${v3(P.moss)}\n#define dGold ${v3(P.gold)}\n#define dBaseCol ${v3(base)}\n#define dEarth ${v3(P.earth)}\n#define dStone ${v3(P.stone)}\n#define dScaleM ${f(1 / 1.5)}\n#define dScaleE ${f(1 / 2.5)}\n#define dScaleS ${f(1 / 2)}\n`;
    m.onBeforeCompile = (sh) => {
      const set = (a, b, n) => { const x = use(n); sh.uniforms[a] = { value: x.a }; sh.uniforms[b] = { value: x.b }; }; set('dA', 'dB', K.tex || kind); if (mossy || K.ground) set('dMA', 'dMB', 'moss'); if (K.ground) { set('dEA', 'dEB', 'earth'); set('dSA', 'dSB', 'stone'); }
      sh.vertexShader = D + VS_DECL + sh.vertexShader.replace('#include <project_vertex>', '#include <project_vertex>\n' + VS_MAIN);
      let fs = sh.fragmentShader; const after = (tag, code) => { fs = fs.replace(`#include <${tag}>`, `#include <${tag}>\n${code}`); };
      after('fog_pars_fragment', FS_DECL); after('color_fragment', FS_SURFACE);
      after('roughnessmap_fragment', 'roughnessFactor = clamp(S.r + roughness - dRoughBase, .04, 1.); roughnessFactor = mix(roughnessFactor, dWetR, dWet*(1. - .75*dMossT));');
      after('metalnessmap_fragment', '#ifdef DR_METAL\n metalnessFactor *= dMetal*(1. - dMossT);\n#endif');
      after('normal_fragment_maps', 'normal = drBump(-vViewPosition, normal, S.g, faceDirection);');
      after('emissivemap_fragment', `#ifdef DR_GLYPH
 { vec3 w = abs(dN); vec2 q = w.y > max(w.x, w.z) ? vDrP.xz : w.x > w.z ? vDrP.zy : vDrP.xy; float l = texture2D(drGlyphs, q*.21).x; l = smoothstep(.35, .95, l)*smoothstep(.52, .66, dMac*.8 + dMid*.35)*(1. - .8*dMossT); float v = max(drWake(vDrWP, drP0), drWake(vDrWP, drP1)); diffuseColor.rgb *= 1. - .45*smoothstep(.1, .6, l)*dGlyphAmt; totalEmissiveRadiance += drSeam*l*min(v, 1.2)*dGlyphAmt*(.85 + .15*sin(drTime*1.7 + vDrWP.x)); }
#endif`);
      after('aomap_fragment', 'reflectedLight.indirectDiffuse *= S.a; reflectedLight.directDiffuse *= mix(1., S.a, .55); reflectedLight.indirectSpecular *= mix(S.a, 1., .35)*mix(1., smoothstep(-.4, .3, dWN.y + .6), .3);');
      if (K.glass) fs = fs.replace('#include <opaque_fragment>', 'float dFr = pow(1. - abs(dot(normal, normalize(vViewPosition))), 3.); diffuseColor.a = clamp(diffuseColor.a*(.55 + .5*S.c.g*.6) + dFr*.75 + dot(totalSpecular, vec3(.4)), 0., 1.);\n#include <opaque_fragment>');
      sh.fragmentShader = D + consts + fs;
    };
    const id = 'dr-' + key; m.customProgramCacheKey = () => id; m.name = kind; if (!unique) cache.set(key, m); return m;
  }
  return { material, kinds: Object.keys(KIND) };
}
