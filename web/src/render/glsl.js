// Shared GLSL. TILE noise repeats after a whole number of cells, so anything built from it tiles perfectly.
export const TILE = /* glsl */`
uint uh(uvec3 v){ v = v*1664525u + 1013904223u; v.x += v.y*v.z; v.y += v.z*v.x; v.z += v.x*v.y; v ^= v>>16u; v.x += v.y*v.z; v.y += v.z*v.x; v.z += v.x*v.y; return v.x^v.z; }
ivec2 wrp(ivec2 p, ivec2 n){ return ((p % n) + n) % n; }
float h1(ivec2 p, int s){ return float(uh(uvec3(ivec3(p, s) + 1000)) >> 8) / 16777215.0; }
vec2 h2(ivec2 p, int s){ return vec2(h1(p, s), h1(p, s + 57)); }
vec2 gd(ivec2 p, int s){ float a = h1(p, s)*6.2831853; return vec2(cos(a), sin(a)); }
float gn(vec2 p, ivec2 n, int s){ vec2 i = floor(p), f = p - i, u = f*f*f*(f*(f*6. - 15.) + 10.); ivec2 c = ivec2(i);
  float a = dot(gd(wrp(c, n), s), f), b = dot(gd(wrp(c + ivec2(1, 0), n), s), f - vec2(1, 0)), d = dot(gd(wrp(c + ivec2(0, 1), n), s), f - vec2(0, 1)), e = dot(gd(wrp(c + ivec2(1, 1), n), s), f - vec2(1, 1));
  return mix(mix(a, b, u.x), mix(d, e, u.x), u.y)*1.5; }
// 0..1 fractal noise; n is the number of cells across the tile in x and y
float fb(vec2 uv, ivec2 n, int oct, int s){ float t = 0., a = .5, w = 0.; for(int i = 0; i < oct; i++){ t += a*gn(uv*vec2(n), n, s + i*7); w += a; a *= .5; n *= 2; } return clamp(.5 + .5*t/w*1.25, 0., 1.); }
float rg(vec2 uv, ivec2 n, int oct, int s){ float t = 0., a = .5, w = 0.; for(int i = 0; i < oct; i++){ float v = 1. - abs(gn(uv*vec2(n), n, s + i*7)); t += a*v*v; w += a; a *= .5; n *= 2; } return t/w; }
// nearest, second nearest, cell id, plus offset to the nearest point
vec3 wo(vec2 uv, ivec2 n, float jit, int s, out vec2 off){ vec2 p = uv*vec2(n), i = floor(p), f = p - i; float a = 9., b = 9., id = 0.; off = vec2(0);
  for(int y = -1; y <= 1; y++) for(int x = -1; x <= 1; x++){ ivec2 g = ivec2(x, y), c = wrp(ivec2(i) + g, n); vec2 r = vec2(g) + .5 + (h2(c, s) - .5)*jit - f; float d = dot(r, r); if(d < a){ b = a; a = d; id = h1(c, s + 99); off = r; } else if(d < b) b = d; }
  return vec3(sqrt(a), sqrt(b), id); }
vec3 wo(vec2 uv, ivec2 n, int s){ vec2 o; return wo(uv, n, 1., s, o); }
// layered strokes (grass, fibres): returns height, id
vec2 strokes(vec2 uv, int n, float len, float wid, int layers, int s){ vec2 best = vec2(0); for(int l = 0; l < layers; l++){ ivec2 N = ivec2(n); vec2 q = uv + h2(ivec2(l, 3), s), p = q*float(n), i = floor(p), f = p - i;
  for(int y = -1; y <= 1; y++) for(int x = -1; x <= 1; x++){ ivec2 g = ivec2(x, y), c = wrp(ivec2(i) + g, N); vec2 r = f - vec2(g) - h2(c, s + l*13); float a = h1(c, s + l*13 + 5)*6.283, k = h1(c, s + l*13 + 9); vec2 d = vec2(cos(a), sin(a)); float t = dot(r, d)/len, w = abs(dot(r, vec2(-d.y, d.x)) + (t*t - .3)*.12*(k - .5)); if(t > -1. && t < 1.){ float tw = wid*(1. - t*.8 - .15); float e = 1. - w/max(tw, 1e-3); if(e > 0.){ float h = (.35 + .65*(t*.5 + .5))*(.55 + .45*k)*(.6 + .4*min(1., e*2.)); if(h > best.x) best = vec2(h, k); } } } } return best; }
`;
export const QUAD_VS = /* glsl */`out vec2 vUv; void main(){ vUv = position.xy*.5 + .5; gl_Position = vec4(position.xy, 0., 1.); }`;
