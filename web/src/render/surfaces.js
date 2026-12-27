// Recipes for every surface. Each writes: c = colour as a multiple of the palette colour (average about 1), h = height 0..1, r = roughness, m = metal.
// tile = metres covered by one repeat, amp = metres between the lowest and highest point.
export const SURFACES = {
  stone: { tile: 2, amp: 0.05, glsl: `
    vec2 w = vec2(fb(uv, ivec2(4), 4, 1), fb(uv, ivec2(4), 4, 31)) - .5; float base = fb(uv + w*.12, ivec2(3), 6, 5), fine = fb(uv, ivec2(24), 4, 9), strata = fb(uv + w*.1, ivec2(2, 11), 4, 14);
    vec3 a = wo(uv + w*.09, ivec2(4), 3); float crack = (1. - smoothstep(.0, .045, a.y - a.x))*smoothstep(.42, .62, fb(uv, ivec2(3), 3, 44));
    vec3 b = wo(uv + w*.05, ivec2(9), 21); float chip = smoothstep(.25, .0, b.x)*step(.72, b.z); float pit = smoothstep(.34, .05, wo(uv, ivec2(46), 6).x)*fb(uv, ivec2(6), 3, 71);
    float facet = a.z*.16; h = clamp(base*.52 + facet + strata*.2 + fine*.13 - crack*.42 - chip*.1 - pit*.07, 0., 1.);
    float lich = smoothstep(.58, .66, fb(uv + w*.05, ivec2(5), 5, 88))*smoothstep(.3, .6, fine), lich2 = smoothstep(.64, .7, fb(uv, ivec2(7), 5, 120));
    c = mix(vec3(.70, .74, .78), vec3(1.2, 1.17, 1.08), smoothstep(.2, .75, h)); c *= .9 + .2*fine; c *= mix(vec3(1), vec3(.84, .93, .8), smoothstep(.45, .7, fb(uv, ivec2(2), 4, 61))*.7);
    c = mix(c, vec3(1.42, 1.38, 1.12)*(.85 + .3*fine), lich*.55); c = mix(c, vec3(1.35, 1.08, .62)*(.8 + .3*fine), lich2*.45); c *= 1. - crack*.5; c *= 1. - .22*smoothstep(.55, .3, h);
    r = .86 + .1*(fine - .5) - .07*smoothstep(.5, .8, h) + lich*.05; m = 0.;` },
  moss: { tile: 1.5, amp: 0.045, glsl: `
    vec2 w = vec2(fb(uv, ivec2(6), 4, 1), fb(uv, ivec2(6), 4, 31)) - .5; vec3 a = wo(uv + w*.06, ivec2(9), 3), b = wo(uv + w*.05, ivec2(23), 13), d = wo(uv + w*.02, ivec2(74), 23);
    float dome = sqrt(clamp(1. - a.x*a.x*1.5, 0., 1.)), clump = sqrt(clamp(1. - b.x*b.x*1.4, 0., 1.)), tuft = 1. - smoothstep(0., .75, d.x); vec2 st = strokes(uv, 60, 1.1, .16, 2, 5);
    h = clamp(dome*.42 + clump*.26 + tuft*.2 + st.x*.16, 0., 1.); float age = fb(uv, ivec2(3), 4, 66);
    c = mix(vec3(.42, .52, .42), vec3(1.25, 1.2, .82), smoothstep(.25, .95, h)); c *= mix(vec3(.82, .92, .9), vec3(1.22, 1.08, .8), age); c *= .84 + .32*b.z; c = mix(c, vec3(1.7, 1.45, .7), step(.93, d.z)*tuft*.6);
    r = .95 - .1*tuft; m = 0.;` },
  grass: { tile: 2.5, amp: 0.05, glsl: `
    vec2 w = vec2(fb(uv, ivec2(5), 3, 1), fb(uv, ivec2(5), 3, 31)) - .5; vec2 s1 = strokes(uv + w*.02, 34, 1.25, .13, 5, 11), s2 = strokes(uv, 58, 1.2, .14, 3, 47); vec2 s = s1.x > s2.x*.75 ? s1 : vec2(s2.x*.75, s2.y);
    float clump = fb(uv, ivec2(6), 4, 8); h = clamp(s.x*.72 + clump*.32, 0., 1.); c = mix(vec3(.4, .46, .38), vec3(1.3, 1.26, 1.05), smoothstep(.1, .85, s.x)); c *= mix(vec3(.82, .95, .9), vec3(1.2, 1.06, .75), s.y); c *= .82 + .36*clump;
    c = mix(c, vec3(1.75, 1.3, .8), step(.9, s.y)*.5); r = .9 - .12*s.x; m = 0.;` },
  earth: { tile: 2.5, amp: 0.05, glsl: `
    vec2 w = vec2(fb(uv, ivec2(5), 4, 1), fb(uv, ivec2(5), 4, 31)) - .5; float base = fb(uv + w*.08, ivec2(4), 6, 5), crumb = fb(uv, ivec2(40), 3, 9); vec2 o; vec3 p = wo(uv + w*.03, ivec2(15), .9, 3, o), q = wo(uv + w*.02, ivec2(38), .9, 13, o);
    float pb = smoothstep(.4, .62, fb(uv, ivec2(4), 3, 201)); float peb = p.z > .74 ? pb*sqrt(clamp(1. - p.x*p.x*7., 0., 1.)) : 0., gr = q.z > .72 ? sqrt(clamp(1. - q.x*q.x*6., 0., 1.)) : 0.; vec2 lf = strokes(uv, 14, .9, .2, 1, 77); float litter = step(.62, lf.y)*step(.3, lf.x);
    h = clamp(base*.5 + crumb*.2 + max(peb*.26, gr*.12) + litter*.05, 0., 1.); c = mix(vec3(.68, .66, .66), vec3(1.2, 1.17, 1.1), base) * (.86 + .28*crumb);
    c = mix(c, mix(vec3(1.25, 1.35, 1.5), vec3(1.6, 1.45, 1.2), fract(p.z*17.))*(.7 + .3*peb), step(.1, peb)*.85); c = mix(c, vec3(1.35, 1.4, 1.45)*(.6 + .5*fract(q.z*13.)), step(.1, gr)*.6); c = mix(c, vec3(1.55, 1.15, .7)*(.6 + .6*lf.x), litter*.55);
    r = .94 - .12*step(.1, peb); m = 0.;` },
  wood: { tile: 1.6, amp: 0.016, glsl: `
    float pl = floor(uv.x*6.), px = fract(uv.x*6.), id = h1(ivec2(int(pl), 0), 3); vec2 q = vec2(uv.x, uv.y + id); float wob = (fb(q, ivec2(4, 3), 3, 5) - .5); vec2 o; vec3 k = wo(vec2(uv.x, uv.y), ivec2(6, 3), .55, 8, o); float kd = length(o*vec2(1., 1.9)), knot = step(.68, k.z)*smoothstep(.42, .0, kd);
    float ring = sin((uv.x*6.*5. + wob*5. + id*9. + knot*7.)*6.283)*.5 + .5, grain = fb(q + vec2(wob*.03, 0), ivec2(96, 5), 3, 17), split = smoothstep(.73, .8, fb(q, ivec2(36, 2), 3, 29)); float gap = smoothstep(.0, .035, px)*smoothstep(1., .965, px), bev = smoothstep(.0, .12, px)*smoothstep(1., .88, px);
    h = clamp((.42 + .16*ring + .26*grain - split*.4 + bev*.14 - knot*.12)*mix(.05, 1., gap), 0., 1.);
    c = mix(vec3(.62, .58, .55), vec3(1.28, 1.2, 1.1), grain*.65 + ring*.35); c *= .8 + .4*id; c = mix(c, vec3(1.12, 1.2, 1.3), .35*fb(uv, ivec2(3), 4, 91)); c *= 1. - knot*.55; c *= mix(.28, 1., gap)*(1. - split*.45);
    r = .78 - .1*ring + .08*split; m = 0.;` },
  bark: { tile: 1.6, amp: 0.075, glsl: `
    vec2 w = vec2(fb(uv, ivec2(6, 3), 4, 1), fb(uv, ivec2(5), 4, 31)) - .5; vec2 q = uv + vec2(w.x*.13, w.y*.05); vec3 a = wo(q, ivec2(8, 3), 3), b = wo(q, ivec2(17, 7), 19); float plate = smoothstep(.02, .3, a.y - a.x), sub = smoothstep(.0, .25, b.y - b.x), fib = fb(q, ivec2(48, 6), 4, 9), n = fb(uv, ivec2(9), 4, 55);
    h = clamp(plate*(.5 + .22*a.z) + sub*.13*plate + fib*.17, 0., 1.); c = mix(vec3(.42, .38, .36), vec3(1.32, 1.24, 1.16), smoothstep(.1, .85, h)); c *= .84 + .32*fib; c *= .85 + .3*a.z;
    float mo = smoothstep(.55, .7, n)*smoothstep(.35, .7, h); c = mix(c, vec3(1.1, 1.75, .85), mo*.5); float li = smoothstep(.68, .74, fb(uv, ivec2(6), 5, 140)); c = mix(c, vec3(2., 2.2, 2.1), li*.4*plate); r = .92 - .1*plate; m = 0.;` },
  brass: { tile: 1, amp: 0.006, glsl: `
    float dent = fb(uv, ivec2(5), 4, 5), brush = fb(uv, ivec2(4, 160), 2, 9), n = fb(uv, ivec2(7), 6, 21), n2 = fb(uv, ivec2(18), 5, 33); vec3 sc = wo(uv + (dent - .5)*.1, ivec2(3, 5), 12); float scr = (1. - smoothstep(.0, .012, sc.y - sc.x))*step(.5, fb(uv, ivec2(9), 2, 77));
    float pat = smoothstep(.56, .68, n*.75 + n2*.32), grime = smoothstep(.45, .7, 1. - dent)*smoothstep(.35, .65, n2); h = clamp(.5 + (dent - .5)*.7 + (brush - .5)*.05 - scr*.15 + pat*.1 - grime*.06, 0., 1.);
    c = mix(vec3(.86, .8, .72), vec3(1.16, 1.14, 1.1), dent)*(.94 + .12*brush); c = mix(c, vec3(.42, .36, .34), grime*.7); c = mix(c, mix(vec3(.38, .82, 1.75), vec3(.3, .58, 1.1), n2)*.9, pat*.85); c = mix(c, vec3(1.35, 1.3, 1.25), scr*.6);
    r = mix(.36 + .16*n2 + .06*brush, .86, max(pat, grime*.6)); m = 1. - pat*.95 - grime*.25;` },
  cloth: { tile: 0.8, amp: 0.006, glsl: `
    ivec2 N = ivec2(56); vec2 p = uv*vec2(N), f = fract(p); ivec2 c0 = ivec2(floor(p)); bool over = ((c0.x + c0.y) & 1) == 0; float tw = over ? sqrt(max(0., 1. - pow(f.x*2. - 1., 2.)))*(.7 + .3*sin(f.y*3.14)) : sqrt(max(0., 1. - pow(f.y*2. - 1., 2.)))*(.7 + .3*sin(f.x*3.14));
    float slub = h1(over ? ivec2(c0.x, 1) : ivec2(2, c0.y), 4), wear = fb(uv, ivec2(5), 5, 12), fold = fb(uv, ivec2(3), 3, 40), fz = fb(uv, ivec2(90), 2, 3); h = clamp(tw*.45 + fold*.35 + fz*.2, 0., 1.);
    c = mix(vec3(.62, .64, .7), vec3(1.16, 1.15, 1.12), tw)*(.86 + .28*slub); c = mix(c, vec3(1.35, 1.32, 1.22), smoothstep(.55, .8, wear)*.45); c *= .9 + .2*fold; r = .95 - .06*wear; m = 0.;` },
  bone: { tile: 0.8, amp: 0.008, glsl: `
    vec2 w = vec2(fb(uv, ivec2(4), 4, 1), fb(uv, ivec2(4), 4, 31)) - .5; float st = fb(uv + w*.05, ivec2(34, 4), 4, 6), n = fb(uv, ivec2(4), 5, 10); vec3 a = wo(uv + w*.16, ivec2(3, 2), 5); float cr = (1. - smoothstep(0., .018, a.y - a.x))*smoothstep(.4, .6, n); float pore = smoothstep(.3, .08, wo(uv, ivec2(50, 26), 8).x)*smoothstep(.5, .7, fb(uv, ivec2(5), 3, 80));
    h = clamp(.5 + (n - .5)*.5 + (st - .5)*.3 - cr*.35 - pore*.25, 0., 1.); c = mix(vec3(.82, .74, .6), vec3(1.08, 1.08, 1.08), smoothstep(.25, .6, n)); c *= .9 + .2*st; c *= 1. - cr*.6 - pore*.35; r = .62 + .16*(1. - n) + .1*cr; m = 0.;` },
  ceramic: { tile: 1.2, amp: 0.008, glsl: `
    float n = fb(uv, ivec2(4), 5, 3), f = fb(uv, ivec2(30), 4, 9); vec3 a = wo(uv + (n - .5)*.1, ivec2(6), 5); float cr = 1. - smoothstep(0., .02, a.y - a.x); cr *= smoothstep(.45, .6, n); float dust = smoothstep(.5, .75, fb(uv, ivec2(6), 5, 60)); h = clamp(.55 + (n - .5)*.5 - cr*.4 + (f - .5)*.08, 0., 1.);
    c = mix(vec3(.85, .92, .98), vec3(1.2, 1.15, 1.1), n)*(.92 + .16*f); c = mix(c, vec3(2.6, 2.5, 2.2), dust*.4); c *= 1. - cr*.45; r = mix(.34 + .12*f, .82, dust); m = 0.;` },
  glass: { tile: 1.2, amp: 0.006, glsl: `
    float n = fb(uv, ivec2(4), 5, 3); vec3 a = wo(uv + (n - .5)*.12, ivec2(4), 5); float cr = 1. - smoothstep(0., .03, a.y - a.x), bub = smoothstep(.16, .05, wo(uv, ivec2(18), 9).x); h = clamp(.5 + (n - .5)*.6 + a.z*.25 - cr*.1 + bub*.2, 0., 1.); c = mix(vec3(.85, .96, 1.05), vec3(1.12, 1.05, 1.), a.z) + cr*.35 + bub*.3; r = .06 + .1*n + cr*.2; m = 0.;` },
};
