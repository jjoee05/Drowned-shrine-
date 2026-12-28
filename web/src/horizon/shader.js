// One shader for everything past walking distance: two painted layers on round walls, and a sheet of mist lying on the water in front of them.
import { ATM_GLSL } from '../render/atmosphere.js';
const NEAR0 = '-4.', FAR0 = '-3.', ROW = '.0439453125'; // degrees of height where each painting starts, as in dev/paint.c, and per row

export const VERT = /* glsl */`attribute float kind; varying vec3 vP; varying float vKind; uniform vec4 centre; uniform vec4 sheet;
void main(){ vKind = kind;
  if(kind < .5){ vP = position; gl_Position = projectionMatrix * vec4(mat3(viewMatrix) * position, 1.); gl_Position.z = gl_Position.w; } // the painting hangs behind everything
  else { vP = vec3(position.x + centre.x, centre.y + sheet.x, position.z + centre.z); gl_Position = projectionMatrix * viewMatrix * vec4(vP, 1.); }
}`;

// Shared by the painting itself and by its reflection.
const WALLS = /* glsl */`
#define TAU 6.2831853
uniform sampler2D colourTex, lightTex, marksTex; uniform vec4 centre, sheet, look; uniform vec2 rows; uniform vec3 teal;
// centre: x, water, z, height of the painter's eye.  sheet: height of the mist, where it begins, strength, scale.  look: distance of the near wall, of the far wall, air, teal
// rows: how many rows of the picture belong to the near and to the far layer
float dark(){ return smoothstep(.42, .56, atm[0].y); } // the moon's light stands higher than any sun in moods
vec3 weights(){ float night = dark(), day = clamp((atm[0].y - .139) / .203, 0., 1.); return mix(vec3(day, 1. - day, 0.), vec3(0., 0., 1.), night); }
vec4 wall(vec3 o, vec3 d, float R, vec2 span, vec2 strip, vec3 w, vec3 haze){
  float a = dot(d.xz, d.xz), b = dot(o.xz, d.xz), c = dot(o.xz, o.xz) - R * R, t = (-b + sqrt(max(b * b - a * c, 0.))) / a; vec2 p = o.xz + d.xz * t; float el = degrees(atan((o.y + d.y * t) / R));
  float u = atan(p.x, -p.y) / TAU + .5, v = clamp((span.y - el) / (span.y - span.x), .002, .996); vec2 uv = vec2(u, strip.x + v * strip.y), gx = dFdx(uv), gy = dFdy(uv); gx.x -= floor(gx.x + .5); gy.x -= floor(gy.x + .5);
  vec4 q = textureGrad(colourTex, uv, gx * .8, gy * .8); q.a *= smoothstep(span.y, span.y - .2, el); if(q.a < .004) return vec4(0.);
  vec3 L = textureGrad(lightTex, uv, gx * .8, gy * .8).rgb; vec4 m = textureGrad(marksTex, uv, gx, gy); float lit = dot(L * L, w);
  vec3 sun = atm[9].rgb * atm[7].w, col = q.rgb * q.rgb * (sun * lit * .40 + mix(skyCol, horizonCol, .30) * ambient * (.62 + .55 * dark()));
  float time = atm[0].w;
  float run = n2(vec2(u * 9000., el * 34. + time * 9.)) * .6 + n2(vec2(u * 21000., el * 90. + time * 24.)) * .4; col *= 1. + m.g * (run - .5) * 1.3; // water falls slowly: it is far away
  float glint = n2(vec2(u * 2600., el * 260.) + time * vec2(.5, .3)); col = mix(col, haze * (.62 + .30 * glint) + sun * .02, m.b * .8);
  float T = pow(max(m.a, .004), look.z * clamp(atm[2].w / .00465, .75, 2.2)); col = mix(haze, col, T);
  col += teal * smoothstep(.25, 1., m.r) * look.w * (1. + 1.6 * dark()) * (.8 + .2 * sin(time * 1.3 + u * 900.));
  return vec4(col, q.a);
}
// Both walls in one direction, far behind near. Colour comes multiplied by its cover.
vec4 painting(vec3 d, vec3 haze){
  vec3 w = weights(), o = cameraPosition - vec3(centre.x, centre.y + centre.w, centre.z), cool = mix(haze, skyCol * air * .95, .34 * (1. - dark() * .3)); float all = rows.x + rows.y;
  vec4 f = wall(o, d, look.y, vec2(${FAR0}, ${FAR0} + rows.y * ${ROW}), vec2(rows.x, rows.y) / all, w, cool), n = wall(o, d, look.x, vec2(${NEAR0}, ${NEAR0} + rows.x * ${ROW}), vec2(0., rows.x / all), w, mix(haze, cool, .5));
  return vec4(f.rgb * f.a * (1. - n.a) + n.rgb * n.a, 1. - (1. - f.a) * (1. - n.a));
}
`;

export const FRAG = ATM_GLSL + /* glsl */`varying vec3 vP; varying float vKind; uniform sampler2D noiseTex; uniform vec3 skyCol, horizonCol; uniform float ambient, air, dip;
float n2(vec2 p){ return textureLod(noiseTex, p / 256., 0.).b; }
` + WALLS + /* glsl */`
void main(){
  if(vKind < .5){
    vec3 d = normalize(vP), haze = atmHaze(d); vec4 p = painting(d, haze); vec3 col = p.rgb; float al = p.a;
    float el = d.y / length(d.xz); float veil = exp(-max(el, 0.) * 85.) * (.55 + .45 * n2(vec2(atan(d.x, -d.z) * 46. + atm[0].w * .05, el * 90.))); col = mix(col, haze * al, veil * (sheet.z > 1. ? .3 : .75)); // soft foot of mist where painting and world meet
    float under = step(el, 0.) * (1. - al); col += haze * under; al += under;
    gl_FragColor = vec4(col, al);
  } else {
    vec3 r = vP - cameraPosition; float D = length(r); vec2 q = (vP.xz + atm[8].xy * atm[0].w * .5) * sheet.w; float n = n2(q) * .5 + n2(q * 2.1 + 9.) * .3 + n2(q * 4.3 + 31.) * .2;
    float a = smoothstep(sheet.y, sheet.y * 2.6, D) * smoothstep(692., sheet.z > 1. ? 640. : 420., length(vP.xz - centre.xz)) * clamp(smoothstep(.30, .72, n) * sheet.z + max(sheet.z - 1., 0.), 0., .97) * smoothstep(0., 1.2, abs(cameraPosition.y - vP.y));
    vec3 haze = atmHaze(r / D); vec3 c = mix(haze, horizonCol * ambient * .9 + atm[9].rgb * atm[7].w * .16, .45) * (sheet.z > 1. ? .62 + .62 * n : .86 + .3 * n); gl_FragColor = vec4(c * a, a);
  }
}`;


// The sky that water mirrors, with this painting in place of its old hills and city. Returns null when that shader has changed, and the old mirror stays.
export function mirrorShader(src) {
  const main = src.lastIndexOf('void main(){'), city = src.indexOf('#ifdef MIRROR', main), cityEnd = src.indexOf('#endif', city), hills = src.indexOf('float fw=fwidth(el)', main), end = src.indexOf('if(el<0.)', hills);
  if (main < 0 || city < 0 || cityEnd < city || hills < cityEnd || end < hills) return null;
  return src.slice(0, main) + WALLS + src.slice(main, city) + src.slice(cityEnd + 6, hills)
    + 'if(hills>.01&&el>0.){ vec4 pw=painting(d,haze); float foot=exp(-el*60.)*.45; sky=sky*(1.-pw.a)+mix(pw.rgb,haze*pw.a,foot); }\n  ' + src.slice(end);
}
