// Shared air: one block of numbers that every material in the game reads, so fog, wetness, caustics, cloud shadow and wind
// agree everywhere. Built-in three materials get it through the patched shader chunks below. Import this before any material compiles.
import * as THREE from 'three';

export const ATM_SIZE = 13;
// vec4 slots: 0 sun direction, time | 1 colour of haze toward the sun, its strength | 2 haze colour, density | 3 height falloff, base height, start, limit
// 4 water level, on, caustics, wet band | 5 water centre x z, half size x z | 6 water absorption rgb, cloud shadow | 7 water scatter rgb, sun power
// 8 wind x z, gust, whose view this is (1, 2, or 0 for shadows and mirrors) | 9 sun colour rgb, cloud drift | 10 player 1 xyz, rim light | 11 player 2 xyz, rim light
// 12 rain-wet 0..1 (render.wet), night edge on creatures
export const atm = new Float32Array(ATM_SIZE * 4);

export const ATM_GLSL = /* glsl */`
#ifndef VIEW_ID
#define VIEW_ID 0
#endif
uniform vec4 atm[${ATM_SIZE}];
float atmHash(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float atmNoise(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(atmHash(i),atmHash(i+vec2(1,0)),f.x),mix(atmHash(i+vec2(0,1)),atmHash(i+vec2(1,1)),f.x),f.y); }
vec3 atmHaze(vec3 dir){ float s=max(dot(dir,atm[0].xyz),0.); return atm[2].rgb+atm[1].rgb*(pow(s,3.)*.35+pow(s,14.)*.65)*atm[1].w; }
// x: how much of the surface survives the air
float atmClear(vec3 eye, vec3 p){
  vec3 r=p-eye; float d=length(r), k=atm[3].x, h=max(eye.y-atm[3].y,0.), dy=r.y*k;
  float t=abs(dy)>1e-3?(1.-exp(-clamp(dy,-20.,20.)))/dy:1.; // height fog, integrated exactly along the ray
  float od=atm[2].w*max(d-atm[3].z,0.)*(exp(-h*k)*min(t,12.)*.8+.2);
  return max(exp(-od),1.-atm[3].w);
}
float atmInWater(vec3 p){ vec2 q=abs(p.xz-atm[5].xy)-atm[5].zw; return atm[4].y*step(max(q.x,q.y),0.); }
float atmCaustic(vec2 p){ float t=atm[0].w*.55; mat2 m=mat2(-.7,-.65,.65,-.7); vec2 q=p*1.15; float a=1.;
  for(int i=0;i<3;i++){ q=m*q*1.18+vec2(t*.23,-t*.17); vec2 w=q+vec2(sin(q.y*1.9+t),cos(q.x*1.7-t)); a=min(a,length(fract(w*.5)-.5)); } return pow(1.-a,7.)*2.4; }
float atmCloudShadow(vec3 p){ if(atm[6].w<=0.) return 1.; vec2 q=(p.xz+atm[0].xz/max(atm[0].y,.2)*(30.-p.y))*.021+atm[9].w; float n=atmNoise(q)*.65+atmNoise(q*2.3+7.)*.35; return 1.-atm[6].w*smoothstep(.46,.66,n); }
vec4 atmApply(vec4 col, vec3 p, vec3 eye){
  float w=atmInWater(p), depth=atm[4].x-p.y;
  if(w>0.&&depth>0.){ float path=depth*(1.+min(length(p.xz-eye.xz)/max(eye.y-p.y,.4),2.5)); vec3 T=exp(-atm[6].rgb*path);
    col.rgb*=1.+atmCaustic(p.xz)*atm[4].z*exp(-depth*.7)*smoothstep(0.,.12,depth); col.rgb=mix(atm[7].rgb,col.rgb,T); col.a*=T.g; }
  float c=atmClear(eye,p); vec3 dir=normalize(p-eye); return vec4(mix(atmHaze(dir),col.rgb,c),col.a*c);
}
`;

export function installChunks() {
  const C = THREE.ShaderChunk;
  C.fog_pars_vertex = '#ifdef USE_FOG\nvarying float vFogDepth;\nvarying vec3 vFogWorld;\n#endif';
  // Three tells only the vertex half that something has a skeleton. The unused fog depth carries it across: below zero for creatures.
  C.fog_vertex = '#ifdef USE_FOG\n\n#ifdef USE_SKINNING\nvFogDepth=-1.;\n#else\nvFogDepth=1.;\n#endif\nvFogWorld=cameraPosition+transpose(mat3(viewMatrix))*mvPosition.xyz;\n#endif';
  C.fog_pars_fragment = '#if defined(USE_FOG)&&!defined(AIR_ONCE)\n#define AIR_ONCE\nuniform vec3 fogColor; varying float vFogDepth; varying vec3 vFogWorld;\nuniform float fogNear; uniform float fogFar; uniform float fogDensity;\n' + ATM_GLSL + '\n#endif';
  // Opaque surfaces keep their share of glow in alpha; the bloom pass reads it, so sunlit white stone never blooms but a lamp does.
  // A creature standing between the lens and that view's hero is thinned to a third, so a shield never hides the fight.
  C.fog_fragment = '#ifdef USE_FOG\n#ifdef STANDARD\nif(vFogDepth<0.&&atm[8].w>.5){ vec3 pl=(int(atm[8].w)+VIEW_ID<2?atm[10].xyz:atm[11].xyz)+vec3(0.,1.1,0.), ax=pl-cameraPosition; float L=length(ax); ax/=L; vec3 r=vFogWorld-cameraPosition; float t=dot(r,ax); if(t<L-1.){ float k=max(.3,smoothstep(.7,1.5,length(r-ax*t))); if(k<fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))))) discard; } }\n#endif\n#ifdef OPAQUE\ngl_FragColor=atmApply(gl_FragColor,vFogWorld,cameraPosition);\n#else\ngl_FragColor.rgb=atmApply(gl_FragColor,vFogWorld,cameraPosition).rgb;\n#endif\n#endif';
  C.opaque_fragment = C.opaque_fragment + `
#ifdef OPAQUE
 #ifdef STANDARD
  gl_FragColor.a=clamp(max(max(totalEmissiveRadiance.r,totalEmissiveRadiance.g),totalEmissiveRadiance.b)/(max(max(outgoingLight.r,outgoingLight.g),outgoingLight.b)+1e-4),0.,1.);
 #else
  gl_FragColor.a=0.;
 #endif
#endif`;
  // Sun: soft fade at the edge of the shadow map, and slow cloud shadows over everything.
  // Past the shadow map: open sky outdoors; under a roof (cloud shadow below zero) mostly dark.
  C.lights_fragment_begin = C.lights_fragment_begin.replace(
    /directLight\.color \*= \( directLight\.visible && receiveShadow \) \? getShadow\( directionalShadowMap\[ i \][^;]*;/,
    (m) => `{ vec3 sc=vDirectionalShadowCoord[ i ].xyz/vDirectionalShadowCoord[ i ].w; vec2 se=abs(sc.xy-.5)*2.; float sf=smoothstep(.98,.82,max(se.x,se.y)); float sh=1.;
      #ifdef USE_FOG
      #define SUN_FAR (1.+min(atm[6].w,0.))
      #else
      #define SUN_FAR 1.
      #endif
      ${m.replace('directLight.color *=', 'sh =').replace(/;$/, '')}; directLight.color*=mix(SUN_FAR,sh,sf); }
      #ifdef USE_FOG
      directLight.color*=atmCloudShadow(vFogWorld);
      #endif`);
  // Soft contact shade under each traveller, at every quality level: without it they seem to float.
  C.lights_fragment_end += `
#if defined(USE_FOG)&&defined(STANDARD)&&!defined(USE_SKINNING)
  { vec3 a=vFogWorld-atm[10].xyz, b=vFogWorld-atm[11].xyz; vec2 k=vec2(dot(a.xz,a.xz),dot(b.xz,b.xz)); vec2 h=vec2(1.)-smoothstep(vec2(.10),vec2(.45),abs(vec2(a.y,b.y))); vec2 g=(exp(-k*9.)*.55+exp(-k*2.2)*.28)*h; float s=(1.-g.x)*(1.-g.y); reflectedLight.indirectDiffuse*=s; reflectedLight.indirectSpecular*=s; reflectedLight.directDiffuse*=mix(1.,s,.45); }
#endif`;
  // A cool edge of light on the travellers only, so they never sink into a dark place.
  C.lights_fragment_end += `
#if defined(USE_FOG)&&defined(STANDARD)&&!defined(NO_RIM)
  for(int i=0;i<2;i++){ vec4 pl=i==0?atm[10]:atm[11]; if(pl.w<=0.) continue; vec2 q=vFogWorld.xz-pl.xz; float hgt=vFogWorld.y-pl.y; if(dot(q,q)>.75||hgt<.10||hgt>2.7) continue;
    float e=1.-clamp(dot(normal,normalize(vViewPosition)),0.,1.); reflectedLight.directSpecular+=mix(atm[9].rgb,vec3(.40,.63,1.),.5)*pl.w*pow(e,4.)*1.15*(.35+.65*clamp((transpose(mat3(viewMatrix))*normal).y*.5+.6,0.,1.))*smoothstep(.10,.5,hgt); }
  // Creatures by night: a moonlit edge that grows with distance, so a dark shape can always be told from dark ground.
  { float dark=vFogDepth<0.?atm[12].y:0.; if(dark>0.){ vec2 a=vFogWorld.xz-atm[10].xz,b=vFogWorld.xz-atm[11].xz; if(min(dot(a,a),dot(b,b))>.75){ vec3 wn=transpose(mat3(viewMatrix))*normal; float e=1.-clamp(dot(normal,normalize(vViewPosition)),0.,1.), way=length(vViewPosition);
    reflectedLight.directSpecular+=mix(atm[9].rgb,vec3(.55,.78,1.),.6)*dark*pow(e,3.5)*(.35+.65*clamp(wn.y*.5+.6,0.,1.))*smoothstep(1.,14.,way); } } }
#endif`;
  // Lamps light matt surfaces only, with a little sheen for metal: a fraction of the work of a full light, four times per pixel.
  C.lights_fragment_begin = C.lights_fragment_begin.replace(/(#if \( NUM_POINT_LIGHTS > 0 \)[\s\S]*?)RE_Direct\( directLight, geometryPosition[^;]*;/, (m, head) => `${head}
#ifdef STANDARD
 { float nl=saturate(dot(geometryNormal,directLight.direction)*.92+.08); reflectedLight.directDiffuse+=directLight.color*nl*(BRDF_Lambert(material.diffuseColor)+material.specularColor*.10); }
#else
 ${m.slice(head.length)}
#endif`);
// Light from the sky, read from one small saved picture per mood: eight strips from mirror-sharp to fully soft, each a map of all directions.
  // It replaces the general cube lookup, which was the largest single part of every standard shader and took the console's compiler longest.
  C.cube_uv_reflection_fragment = ''; C.envmap_physical_pars_fragment = `#include <fog_pars_fragment>
#ifdef USE_ENVMAP
vec3 skyStrip( vec3 d, float k ) { 
#ifdef USE_FOG
 if ( atm[0].x < 0. ) d.x = -d.x;
#endif
 vec2 u = vec2( atan( d.x, d.z ) * .15915494 + .5, ( k + clamp( asin( clamp( d.y, -1., 1. ) ) * .31830989 + .5, .012, .988 ) ) * .125 ); vec3 c = textureLod( envMap, u, 0. ).rgb; return c * c * 8.; }
vec3 getIBLIrradiance( const in vec3 normal ) { vec3 c = skyStrip( inverseTransformDirection( normal, viewMatrix ), 7. ); return PI * mix( vec3( dot( c, vec3( .3, .55, .15 ) ) ), c, .62 ) * envMapIntensity; } // shade leans to the sky's colour but is not painted with it
vec3 getIBLRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness ) { vec3 r = inverseTransformDirection( normalize( mix( reflect( - viewDir, normal ), normal, roughness * roughness ) ), viewMatrix ); float k = clamp( roughness, 0., 1. ) * 6.999, a = floor( k ); return mix( skyStrip( r, a ), skyStrip( r, min( a + 1., 7. ) ), k - a ) * envMapIntensity; }
#endif`;
  // Shadow edge: nine comparisons with smooth curve weights, so the edge is soft without grain. Cut-out leaves and grass keep four: they overlap a lot and hide any grain.
  { const S = C.shadowmap_pars_fragment, a = S.indexOf('float getShadow('), b = S.indexOf('vec2 cubeToUV(', a) ; if (a < 0 || b < 0) throw new Error('shadow shader changed'); C.shadowmap_pars_fragment = S.slice(0, a) + `float getShadow( sampler2D shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord ) {
 vec3 c = shadowCoord.xyz / shadowCoord.w; c.z += shadowBias; if ( c.z > 1. ) return 1.; vec2 t = 1. / shadowMapSize;
#if defined( USE_ALPHATEST ) || defined( USE_INSTANCING )
 float g = fract( 52.9829189 * fract( dot( gl_FragCoord.xy, vec2( .06711056, .00583715 ) ) ) ) * 6.2831853; vec2 p = c.xy * shadowMapSize - .5 + vec2( cos( g ), sin( g ) ) * .75, f = fract( p ), o = ( floor( p ) + .5 ) * t;
 vec4 d = vec4( unpackRGBAToDepth( textureLod( shadowMap, o, 0. ) ), unpackRGBAToDepth( textureLod( shadowMap, o + vec2( t.x, 0. ), 0. ) ), unpackRGBAToDepth( textureLod( shadowMap, o + vec2( 0., t.y ), 0. ) ), unpackRGBAToDepth( textureLod( shadowMap, o + t, 0. ) ) ); vec4 l = step( vec4( c.z ), d );
 f = f * f * ( 3. - 2. * f ); return mix( 1., mix( mix( l.x, l.y, f.x ), mix( l.z, l.w, f.x ), f.y ), shadowIntensity );
#else
 #define SH( X, Y ) step( c.z, unpackRGBAToDepth( textureLod( shadowMap, o + vec2( X, Y ) * t, 0. ) ) )
 vec2 q = floor( c.xy * shadowMapSize ), f = c.xy * shadowMapSize - q - .5, o = ( q + .5 ) * t; vec3 x = vec3( .5 * ( .5 - f.x ) * ( .5 - f.x ), .75 - f.x * f.x, .5 * ( .5 + f.x ) * ( .5 + f.x ) ), y = vec3( .5 * ( .5 - f.y ) * ( .5 - f.y ), .75 - f.y * f.y, .5 * ( .5 + f.y ) * ( .5 + f.y ) );
 return mix( 1., y.x * dot( x, vec3( SH( -1., -1. ), SH( 0., -1. ), SH( 1., -1. ) ) ) + y.y * dot( x, vec3( SH( -1., 0. ), SH( 0., 0. ), SH( 1., 0. ) ) ) + y.z * dot( x, vec3( SH( -1., 1. ), SH( 0., 1. ), SH( 1., 1. ) ) ), shadowIntensity );
#endif
}
` + S.slice(b).replace(/^/, ''); }
  for (const s of Object.values(THREE.ShaderLib)) if (s.uniforms.fogColor) s.uniforms.atm = { value: atm };
  THREE.UniformsLib.fog.atm = { value: atm }; // for ShaderMaterials that merge UniformsLib.fog and set fog: true
}
