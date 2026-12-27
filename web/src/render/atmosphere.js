// Shared air: one block of numbers that every material in the game reads, so fog, wetness, caustics, cloud shadow and wind
// agree everywhere. Built-in three materials get it through the patched shader chunks below. Import this before any material compiles.
import * as THREE from 'three';

export const ATM_SIZE = 12;
// vec4 slots: 0 sun direction, time | 1 colour of haze toward the sun, its strength | 2 haze colour, density | 3 height falloff, base height, start, limit
// 4 water level, on, caustics, wet band | 5 water centre x z, half size x z | 6 water absorption rgb, cloud shadow | 7 water scatter rgb, sun power
// 8 wind x z, gust, reflection pass | 9 sun colour rgb, cloud drift | 10 player 1 xyz, rim light | 11 player 2 xyz, rim light
export const atm = new Float32Array(ATM_SIZE * 4);

export const ATM_GLSL = /* glsl */`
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
  C.fog_vertex = '#ifdef USE_FOG\nvFogDepth=-mvPosition.z;\nvFogWorld=cameraPosition+transpose(mat3(viewMatrix))*mvPosition.xyz;\n#endif';
  C.fog_pars_fragment = '#ifdef USE_FOG\nuniform vec3 fogColor; varying float vFogDepth; varying vec3 vFogWorld;\nuniform float fogNear; uniform float fogFar; uniform float fogDensity;\n' + ATM_GLSL + '\n#endif';
  // Opaque surfaces keep their share of glow in alpha; the bloom pass reads it, so sunlit white stone never blooms but a lamp does.
  C.fog_fragment = '#ifdef USE_FOG\n#ifdef OPAQUE\ngl_FragColor=atmApply(gl_FragColor,vFogWorld,cameraPosition);\n#else\ngl_FragColor.rgb=atmApply(gl_FragColor,vFogWorld,cameraPosition).rgb;\n#endif\n#endif';
  C.opaque_fragment = C.opaque_fragment + `
#ifdef OPAQUE
 #ifdef STANDARD
  gl_FragColor.a=clamp(max(max(totalEmissiveRadiance.r,totalEmissiveRadiance.g),totalEmissiveRadiance.b)/(max(max(outgoingLight.r,outgoingLight.g),outgoingLight.b)+1e-4),0.,1.);
 #else
  gl_FragColor.a=0.;
 #endif
#endif`;
  // Sun: soft fade at the edge of the shadow map, and slow cloud shadows over everything.
  C.lights_fragment_begin = C.lights_fragment_begin.replace(
    /directLight\.color \*= \( directLight\.visible && receiveShadow \) \? getShadow\( directionalShadowMap\[ i \][^;]*;/,
    (m) => `{ vec3 sc=vDirectionalShadowCoord[ i ].xyz/vDirectionalShadowCoord[ i ].w; vec2 se=abs(sc.xy-.5)*2.; float sf=smoothstep(.98,.82,max(se.x,se.y)); float sh=1.;
      ${m.replace('directLight.color *=', 'sh =').replace(/;$/, '')}; directLight.color*=mix(1.,sh,sf); }
      #ifdef USE_FOG
      directLight.color*=atmCloudShadow(vFogWorld);
      #endif`);
  // A cool edge of light on the travellers only, so they never sink into a dark place.
  C.lights_fragment_end += `
#if defined(USE_FOG)&&defined(STANDARD)&&!defined(NO_RIM)
  for(int i=0;i<2;i++){ vec4 pl=i==0?atm[10]:atm[11]; if(pl.w<=0.) continue; vec2 q=vFogWorld.xz-pl.xz; float hgt=vFogWorld.y-pl.y; if(dot(q,q)>.75||hgt<.10||hgt>2.7) continue;
    float e=1.-clamp(dot(normal,normalize(vViewPosition)),0.,1.); reflectedLight.directSpecular+=mix(atm[9].rgb,vec3(.40,.63,1.),.5)*pl.w*(pow(e,2.6)*.9+.05)*(.35+.65*clamp((transpose(mat3(viewMatrix))*normal).y*.5+.6,0.,1.))*smoothstep(.10,.5,hgt); }
#endif`;
  // Lamps light matt surfaces only, with a little sheen for metal: a fraction of the work of a full light, four times per pixel.
  C.lights_fragment_begin = C.lights_fragment_begin.replace(/(#if \( NUM_POINT_LIGHTS > 0 \)[\s\S]*?)RE_Direct\( directLight, geometryPosition[^;]*;/, (m, head) => `${head}
#ifdef STANDARD
 { float nl=saturate(dot(geometryNormal,directLight.direction)*.92+.08); reflectedLight.directDiffuse+=directLight.color*nl*(BRDF_Lambert(material.diffuseColor)+material.specularColor*.10); }
#else
 ${m.slice(head.length)}
#endif`);
  C.envmap_physical_pars_fragment = C.envmap_physical_pars_fragment.replace(/textureCubeUV\( envMap, envMapRotation \* worldNormal, 1\.0 \)/, 'vec4( bilinearCubeUV( envMap, envMapRotation * worldNormal, - 2.0 ), 1.0 )'); // the same single level, without testing for a second
  for (const s of Object.values(THREE.ShaderLib)) if (s.uniforms.fogColor) s.uniforms.atm = { value: atm };
  THREE.UniformsLib.fog.atm = { value: atm }; // for ShaderMaterials that merge UniformsLib.fog and set fog: true
}
