// Sky dome: scattering gradient, sun or moon, drifting lit clouds, stars, and layers of misty hills. Fog uses the same colours, so land melts into sky.
import * as THREE from 'three';
import { G, HEAD } from './atmosphere.js';
export function createSky() {
  const uniforms = { ...G, sClouds: { value: 0.5 }, sHills: { value: 1 }, sStars: { value: 0 }, sDisc: { value: 1 }, sEnv: { value: 0 }, sGround: { value: new THREE.Color('#3c4a30') } };
  const mat = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, depthTest: true, fog: false, uniforms, vertexShader: 'varying vec3 vD; void main(){ vD = position; vec4 p = projectionMatrix*mat4(mat3(modelViewMatrix))*vec4(position, 1.); gl_Position = p.xyww; }',
    fragmentShader: `varying vec3 vD; uniform float sClouds, sHills, sStars, sDisc, sEnv; uniform vec3 sGround; ${HEAD}
      float N(vec2 p){ return texture2D(drNoise, p).x; } float ha(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1)))*43758.5453); }
      vec3 base(vec3 rd){ float y = max(rd.y, 0.), s = max(dot(rd, drSunDir), 0.); vec3 c = mix(drHorizon, drSkyCol, 1. - exp(-y*4.2)); c = mix(c, drSkyCol*.72, smoothstep(.35, 1., y)); float low = exp(-y*7.);
        c += drSunCol*(pow(s, 6.)*.05*(.4 + low) + pow(s, 48.)*.11 + pow(s, 420.)*.5); return mix(c, drHaze(rd), exp(-y*15.)); }
      void main(){ vec3 rd = normalize(vD); float y = rd.y, s = max(dot(rd, drSunDir), 0.); vec3 c = base(rd);
        if(sStars > 0. && y > 0.){ vec2 q = rd.xz/(1. + y)*95.; vec2 i = floor(q), f = fract(q) - .5; float h = ha(i); vec2 o = (vec2(ha(i + 3.), ha(i + 7.)) - .5)*.7; float st = smoothstep(.11, .0, length(f - o))*step(.86, h); float mw = smoothstep(.35, .8, N(rd.xz*.35 + .2))*smoothstep(.55, .0, abs(dot(rd, normalize(vec3(.6, .25, -.75))))); c += sStars*(vec3(.8, .9, 1.)*st*(.35 + 1.3*fract(h*57.))*(.75 + .25*sin(drTime*2. + h*90.)) + vec3(.10, .15, .22)*mw)*smoothstep(0., .25, y); }
        if(sDisc > 0.){ float d = acos(clamp(dot(rd, drSunDir), -1., 1.)); if(drNight > .5){ float R = .034; float k = smoothstep(R, R - .0025, d); vec3 t = normalize(cross(drSunDir, vec3(0, 1, 0))), b = cross(drSunDir, t); vec2 q = vec2(dot(rd, t), dot(rd, b))/R; float mar = smoothstep(.35, .7, N(q*.13 + .3)); c = mix(c, drSunCol*(2.1 - 1.1*mar)*(1. - .25*dot(q, q)), k); c += drSunCol*exp(-d*13.)*.24; } else c += drSunCol*sDisc*(smoothstep(.021, .016, d)*9.); }
        if(sClouds > 0. && y > .015){ // two sheets: high streaks, and heaped cloud lit on its sunward edge
          vec2 q = rd.xz/(y + .13); vec2 dr = drCloud.zw*2.2; float hi = smoothstep(.5, .82, texture2D(drNoise, q*vec2(.05, .13) + dr*.6).x*.7 + texture2D(drNoise, q*.21 + dr).y*.3); c = mix(c, c*.55 + drSunCol*.16 + drHorizon*.45, hi*.38*sClouds*smoothstep(.02, .3, y));
          vec2 p = q*.06 + dr; vec2 wp = p + (vec2(N(p*.9 + .37), N(p*.9 + .71)) - .5)*.12; vec2 L = normalize(drSunDir.xz - rd.xz*.2)*.02;
          #define CL(QQ) (N(QQ)*.52 + texture2D(drNoise, (QQ)*2.3 + dr*.4).z*.2 + texture2D(drNoise, (QQ)*5.3 + dr*.7).y*.17 + texture2D(drNoise, (QQ)*13. + dr).x*.11)
          float n = CL(wp), n1 = CL(wp + L), n3 = CL(wp + L*2.6), th = .74 - .4*sClouds, den = smoothstep(th, th + .2, n), shad = max(0., n1 - th)*1.6 + max(0., n3 - th)*2.2; float lit = exp(-shad*2.6);
          float rim = pow(s, 8.)*(1. - den)*1.4; vec3 lo = mix(drHorizon*.5 + drSkyCol*.3, drSkyCol*.55 + drHorizon*.22, .5), hiC = mix(drSunCol, vec3(dot(drSunCol, vec3(.333))), .45)*.30 + drHorizon*.42; vec3 cc = mix(lo, hiC, lit) + drSunCol*rim*.13; float cov = 1. - exp(-den*3.2); c = mix(c, mix(cc, drHaze(rd), exp(-y*9.)*.8), cov*smoothstep(.02, .14, y)); }
        if(sHills > 0. && y < .34){ float a = atan(rd.x, rd.z)/6.2831853 + .5; vec3 hz = drHaze(normalize(vec3(rd.x, .02, rd.z))), far = mix(drSkyCol*.55 + drHorizon*.38, hz, .35);
          for(int i = 0; i < 5; i++){ float f = 1. - float(i)/4., o = float(i)*.237 + .11; // five ranges; each nearer one is lower, darker and warmer
            float big = textureLod(drNoise, vec2(a*2., o), 3.5).x, mid = textureLod(drNoise, vec2(a*5., o + .4), 2.).y, fin = textureLod(drNoise, vec2(a*16., o + .7), .5).x; float pk = 1. - abs(mid*2. - 1.); float r = smoothstep(.3, .7, big)*.62 + pk*pk*.3*(.4 + big) + (fin - .5)*mix(.05, .1, f);
            float top = mix(.02, .24, pow(f, 1.3))*(.12 + r) - .012, e = .0012; float m = smoothstep(top + e, top - e, y); if(m <= 0.) continue;
            float slope = textureLod(drNoise, vec2(a*22. + y*9., y*11. + o), 1.).x, up = clamp((top - y)/max(top, .01), 0., 1.); vec3 rock = mix(sGround, sGround*.35 + drSkyCol*.3, .4*f)*(.62 + .6*slope) + drSunCol*.03*smoothstep(.45, .7, slope)*(1. - up);
            vec3 hc = mix(rock*(.4 + .6*drHorizon), far, mix(.42, .9, sqrt(f))); hc = mix(hc, hz, up*up*mix(.75, .55, f) + .25*smoothstep(.5, 1., up)); c = mix(c, hc, m*sHills); } }
        if(y < 0.) c = mix(c, mix(drHaze(normalize(vec3(rd.x, .001, rd.z))), sGround*(drHorizon + drSunCol*.15)*1.2, sEnv), smoothstep(0., -.12, y));
        gl_FragColor = vec4(min(c, vec3(60.)), 1.); }` });
  const envMat = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, fog: false, vertexShader: mat.vertexShader, fragmentShader: mat.fragmentShader }); envMat.uniforms = { ...uniforms, sEnv: { value: 1 }, sDisc: { value: 0 }, sStars: { value: 0 } };
  const dome = new THREE.Mesh(new THREE.SphereGeometry(400, 48, 32), mat); dome.frustumCulled = false; dome.renderOrder = -1000; dome.name = 'sky';
  return { dome, uniforms, envMat };
}
