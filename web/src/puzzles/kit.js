// What every puzzle needs: its own coordinates, things to stand on and bump into, hints, sound events and the solve moment.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { PALETTE, GLOW, ease, damp, rng } from '../core/art.js';
const visits = new Map();
export function createKit(game, spec, root) {
  const n = (visits.get(spec.id) || 0) + 1; visits.set(spec.id, n);
  const seed = spec.seed ?? (game.test ? [...String(spec.id)].reduce((a, c) => (a * 31 + c.charCodeAt(0)) >>> 0, 7) + n - 1 : (Math.random() * 1e9) >>> 0);
  const yaw = spec.yaw || 0, cy = Math.cos(yaw), sy = Math.sin(yaw), base = root.position.y, owned = [], V = new THREE.Vector3();
  const kit = {
    game, spec, root, seed, rnd: rng(seed), base, floors: [], solids: [], time: 0, idle: 0, hints: [], act: [null, null], pl: [new THREE.Vector3(), new THREE.Vector3()],
    toWorld: (x, z, y = 0, out = new THREE.Vector3()) => out.set(spec.x + x * cy + z * sy, base + y, spec.z - x * sy + z * cy),
    toLocal: (p, out) => { const dx = p.x - spec.x, dz = p.z - spec.z; return out.set(dx * cy - dz * sy, p.y - base, dx * sy + dz * cy); },
    // Highest thing to stand on at a local spot, as a height above the puzzle's ground, or null.
    floorAt(x, z) { let best = null; for (const f of kit.floors) { const h = f(x, z); if (h != null && (best == null || h > best)) best = h; } return best; },
    own(o) { owned.push(o); return o; },
    // Stone people stand on is worn bare: moss stays thin, or a ledge reads as lawn from the close camera.
    mat(kind, opts = {}) { return game.render.material(kind, kind === 'stone' ? { ...opts, moss: Math.min(opts.moss ?? 0.06, 0.06) } : opts); },
    glow(color = PALETTE.safe, strength = GLOW.seam) { return kit.own(game.render.glow(color, strength)); },
    mesh(geo, mat, x = 0, y = 0, z = 0, { cast = true, parent = root, mirror = false } = {}) { const m = new THREE.Mesh(kit.own(geo), mat); m.userData.mirror = mirror; m.position.set(x, y, z); m.castShadow = cast; m.receiveShadow = true; parent.add(m); return m; },
    fx(name, ...a) { return game.combat?.fx?.[name]?.(...a); },
    // Sound lives with the PM. pitch is in scale steps, 0 upwards.
    sound(name, x = 0, z = 0, pitch = 0) { game.events.emit('puzzles:sound', { name, pitch, pos: kit.toWorld(x, z, 1), id: spec.id }); },
    // Something good truly happened. Pressing things does not count: a lost pair presses everything, and they are the ones who need the hint.
    advance() { kit.idle = 0; },
    pressed(i) { const p = game.input.players[i]; return p.interact.pressed || p.attack.pressed; },
    rumble(i, k = 0.3, ms = 90) { game.input.rumble(i, k, ms); },
    get hint() { if (kit.idle < 180 || !kit.hints.length) return ''; return kit.hints[Math.min(kit.hints.length - 1, Math.floor((kit.idle - 180) / 60))]; },
    tick(dt) {
      kit.time += dt; let near = false; kit.act[0] = kit.act[1] = null;
      game.players.forEach((p, i) => { const l = kit.toLocal(p.pos, kit.pl[i]); if (Math.hypot(l.x, l.z) < 15) near = true;
        for (const s of kit.solids) { if (s.off || l.y > s.top - 0.55) continue; let mx = 0, mz = 0; if (s.r) { const dx = l.x - s.x, dz = l.z - s.z, d = Math.hypot(dx, dz) || 1e-3, m = s.r + p.radius; if (d < m) { mx = dx / d * (m - d); mz = dz / d * (m - d); } } else { const dx = l.x - s.x, dz = l.z - s.z, ox = s.hx + p.radius - Math.abs(dx), oz = s.hz + p.radius - Math.abs(dz); if (ox > 0 && oz > 0) { if (ox < oz) mx = Math.sign(dx || 1) * ox; else mz = Math.sign(dz || 1) * oz; } }
          if (mx || mz) { l.x += mx; l.z += mz; kit.toWorld(l.x, l.z, 0, V); p.pos.x = V.x; p.pos.z = V.z; } } });
      if (near) kit.idle += dt; shine.update(dt);
    },
    celebrate(x = 0, z = 0, scale = 1) { shine.go(x, z, scale); kit.sound('solved', x, z); game.players.forEach((_, i) => { game.cameras.shake(i, 0.35); kit.rumble(i, 0.5, 400); }); },
    dispose() { owned.forEach((o) => { o.dispose?.(); }); owned.length = 0; kit.floors.length = kit.solids.length = 0; },
  };
  // The solve moment: rings of glyph light race outwards, a soft column stands up, motes rise and drift.
  const shine = (() => {
    const uni = { t: { value: 9 }, c: { value: PALETTE.safe.clone() }, s: { value: 1 } };
    const mk = (frag) => kit.own(new THREE.ShaderMaterial({ ...LIGHT, uniforms: uni, vertexShader: 'varying vec2 q; varying vec3 p; void main(){ q = uv; p = position; gl_Position = projectionMatrix*modelViewMatrix*vec4(position, 1.); }', fragmentShader: 'uniform float t, s; uniform vec3 c; varying vec2 q; varying vec3 p;\n' + LIGHT_GLSL + frag }));
    const disc = new THREE.Mesh(kit.own(new THREE.CircleGeometry(13.5, 72).rotateX(-Math.PI / 2)), mk(`void main(){ float r = length(p.xz), a = atan(p.z, p.x); float f = 0.; for(int i = 0; i < 4; i++){ float R = (1. - exp(-max(t - float(i)*.22, 0.)*1.5))*13.4; float seg = step(.28, fract(a*(3. + float(i)*2.)/6.2832 + float(i)*.31 + t*.05*(mod(float(i), 2.)*2. - 1.))); f += smoothstep(.11, .0, abs(r - R))*(.35 + .65*seg)*smoothstep(0., .15, t - float(i)*.22); f += exp(-abs(r - R)*1.6)*.1; } gl_FragColor = lightOut(c*f*3.*smoothstep(4.2, 1.4, t)*smoothstep(13.5, 11., r)); }`));
    const col = lightColumn(kit, 0.8, 1.25, 18, root);
    disc.position.y = 0.2; disc.visible = false; col.set(0, 0); disc.renderOrder = col.m.renderOrder = 5; root.add(disc); let left = 0;
    return { go(x, z, s) { uni.t.value = 0; uni.s.value = s; col.m.position.set(x, 0, z); disc.visible = true; left = 4.5; const w = kit.toWorld(x, z, 0.4); kit.fx('burst', 'spirit', w, { count: 2.5, scale: 1.3 }); kit.fx('light', w, { color: 'safe', radius: 11, life: 2.4 }); },
      update(dt) { if (left <= 0) return; left -= dt; const t = (uni.t.value += dt); col.set(left > 0 ? Math.min(1, t / 0.35) * Math.max(0, Math.min(1, (3.8 - t) / 2.4)) * (game.world.level?.mood === 'cave' ? 0.7 : 1.7) : 0, t); if (left <= 0) disc.visible = false; } };
  })();
  return kit;
}
// Settings for light that only ever adds. The renderer reads alpha as 'how much this glows', so shaders must finish with gl_FragColor = lightOut(colour).
export const LIGHT = { transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, blendEquation: THREE.AddEquation };
export const LIGHT_GLSL = 'vec4 lightOut(vec3 c){ return vec4(c, clamp(max(c.r, max(c.g, c.b))*.45, 0., .8)); }\n';
// One size for all, so every set in the game shares a single shader.
const GLOWS = 48;
// Several glowing parts in one draw call. list = geometries; set(i, strength) lights each one by itself.
export function glowSet(kit, list, color = PALETTE.safe, opts = {}) {
  const level = { value: new Float32Array(GLOWS) }, geos = list.map((q, i) => { const n = q.index ? q.toNonIndexed() : q; for (const k of Object.keys(n.attributes)) if (!['position', 'normal', 'uv'].includes(k)) n.deleteAttribute(k); n.setAttribute('part', new THREE.BufferAttribute(new Float32Array(n.attributes.position.count).fill(i), 1)); return n; });
  const mat = kit.glow(color, 1); mat.onBeforeCompile = (sh) => { sh.uniforms.level = level; sh.vertexShader = 'attribute float part; varying float vPart;\n' + sh.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\n vPart = part;'); sh.fragmentShader = `uniform float level[${GLOWS}]; varying float vPart;\n` + sh.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n { float lv = level[int(vPart + .5)]; if (lv < .015) discard; totalEmissiveRadiance *= lv; }'); }; mat.customProgramCacheKey = () => 'puzzle-glow';
  const merged = mergeGeometries(geos); merged.userData.noLod = true; const m = kit.mesh(merged, mat, 0, 0, 0, { cast: false, ...opts }); // thin glowing lines break up when simplified
  return { m, get: (i) => level.value[i], set: (i, v) => { level.value[i] = v; } };
}
// opts.clear = metres: anything closer than that to a lens is not drawn, for pieces that float about where cameras fly.
// A solid thing and its glowing marks in one draw call. plain and glow are lists of shapes. Returns { m, set(strength), color }.
export function litMesh(kit, kind, plain, glow, opts = {}, matOpts = {}) {
  const tag = (q, v) => { const n = q.index ? q.toNonIndexed() : q; for (const k of Object.keys(n.attributes)) if (!['position', 'normal', 'uv'].includes(k)) n.deleteAttribute(k); n.setAttribute('glowing', new THREE.BufferAttribute(new Float32Array(n.attributes.position.count).fill(v), 1)); return n; };
  const uni = { value: new THREE.Vector3() }, clear = { value: opts.clear || 0 }, color = PALETTE.safe.clone(), mat = kit.own(kit.mat(kind, { unique: true, ...matOpts })), base = mat.onBeforeCompile, key = mat.customProgramCacheKey();
  mat.onBeforeCompile = function (sh, r) { base.call(this, sh, r); sh.uniforms.uLit = uni; sh.uniforms.uClear = clear; sh.vertexShader = 'attribute float glowing; varying float vLit, vAway;\n' + sh.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\n vLit = glowing;').replace('#include <project_vertex>', '#include <project_vertex>\n vAway = length(mvPosition.xyz);'); sh.fragmentShader = 'uniform vec3 uLit; uniform float uClear; varying float vLit, vAway;\n' + sh.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n if (vAway < uClear) discard;\n if (vLit > .5) { totalEmissiveRadiance = uLit; diffuseColor.rgb *= .05; }'); }; mat.customProgramCacheKey = () => key + '-lit';
  const merged = mergeGeometries([...plain.map((q) => tag(q, 0)), ...glow.map((q) => tag(q, 1))]); merged.userData.noLod = true; const m = kit.mesh(merged, mat, 0, 0, 0, opts); return { m, color, clear, level: 0, set(v) { this.level = v; uni.value.set(color.r, color.g, color.b).multiplyScalar(v); } };
}
// A standing column of light with soft sides. Uniforms: a = strength, c = colour.
export function lightColumn(kit, r0, r1, h, parent, x = 0, y = 0, z = 0) {
  const mat = new THREE.ShaderMaterial({ ...LIGHT, uniforms: { a: { value: 0 }, c: { value: PALETTE.safe.clone() }, t: { value: 0 } }, vertexShader: 'varying vec2 q; varying float e, w; void main(){ q = uv; vec4 m = modelViewMatrix*vec4(position, 1.); w = length(m.xyz); vec3 n = normalize(normalMatrix*normal); e = abs(dot(normalize(vec3(n.x, 0., n.z)), normalize(vec3(m.x, 0., m.z)))); gl_Position = projectionMatrix*m; }', fragmentShader: LIGHT_GLSL + 'uniform float a, t; uniform vec3 c; varying vec2 q; varying float e, w; void main(){ float s = .72 + .16*sin(q.x*43.98 + t*.7) + .12*sin(q.x*81.68 - t); gl_FragColor = lightOut(c*a*s*e*e*pow(1. - q.y, 2.)*mix(.05, 1., smoothstep(2.6, 9., w))); /* thin for a lens inside or beside it: whoever solves it must see it */ }' });
  const m = kit.mesh(new THREE.CylinderGeometry(r0, r1, h, 36, 1, true).translate(0, h / 2, 0), kit.own(mat), x, y, z, { cast: false, parent }); m.receiveShadow = false; return { m, set(a, time) { mat.uniforms.a.value = a; mat.uniforms.t.value = time; m.visible = a > 0.004; } };
}
// What a button does for a player right now. Each frame a puzzle sets kit.act[i] to one of these; the interface shows it.
export const say = (b, t, s = '') => ({ b, t, s });
// Something you can press Interact beside: a small bobbing teal sign that brightens when someone is close enough.
export function createSign(kit, x, y, z) {
  const mat = kit.glow(PALETTE.safe, GLOW.hint), m = kit.mesh(new THREE.OctahedronGeometry(0.13).scale(0.7, 1.25, 0.7), mat, x, y, z, { cast: false }); let on = 0;
  return { mesh: m, update(dt, show, close) { on = damp(on, show ? 1 : 0, 8, dt); m.visible = on > 0.02; m.scale.setScalar(on * (close ? 1.35 : 1)); m.position.y = y + Math.sin(kit.time * 2.2) * 0.07; m.rotation.y = kit.time * 1.1; mat.emissiveIntensity = close ? GLOW.magic : GLOW.hint; } };
}
export { PALETTE, GLOW, ease, damp, THREE };
