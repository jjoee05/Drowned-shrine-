// Weather that passes over: still air, a rising wind, drizzle, rain, and the light coming back. Two draw calls while it rains, none when dry.
// Each level lists its own order in levels.js. Others can read world.weather { kind, rain, wind } or listen for world:weather.
import { damp, PALETTE as P } from '../core/art.js';
import { U, SOFT } from './shared.js';
import { layer } from './life.js';
const KINDS = { still: { rain: 0, wind: 0.0, wet: 0 }, breeze: { rain: 0, wind: 0.55, wet: 0 }, drizzle: { rain: 0.3, wind: 0.35, wet: 0.55 }, rain: { rain: 1, wind: 0.8, wet: 1 }, after: { rain: 0, wind: 0.15, wet: 0.7 } };
export function weather(ctx) {
  const { L, game, api } = ctx, plan = L.weather, now = (api.weather = { kind: 'still', rain: 0, wind: 0, wet: 0, set(kind) { hold = true; go(kind); } }); U.uRain.value = 0; U.uWind.value.w = 0; if (game.render) game.render.wet = 0;
  let at = 0, left = 0, hold = false, to = KINDS.still; if (!plan) return;
  const go = (kind) => { now.kind = kind; to = KINDS[kind]; game.events.emit('world:weather', { kind, rain: to.rain, wind: to.wind }); };
  // Streaks: thin, long, slanted by the wind, only as many as the rain is strong. They fade in close to the lens so nothing slaps the screen.
  const fall = layer(ctx, 1500, 61, `float k = 0.86 + off.w * 0.3; vec3 lean = vec3(uWind.x, 0.0, uWind.y) * (0.1 + 0.26 * uWind.w); vec3 box = vec3(26.0, 15.0, 26.0); vec3 q = off.xyz + (lean - vec3(0.0, 1.0, 0.0)) * uTime * 15.0 * k / box; vec3 w = wrap(q, box); float g = ground(w.xz), d = distance(w, cameraPosition); vA = step(fract(off.w * 7.31), uRain) * step(g, w.y) * smoothstep(1.2, 4.0, d) * smoothstep(13.0, 8.0, d); vec3 dir = normalize(lean * -1.0 + vec3(0.0, 1.0, 0.0)); w += right() * position.x * (0.006 + d * 0.0012) + dir * position.y * 0.46;`,
    'if (vA < 0.02) discard; float a = (1.0 - vU.x * vU.x) * smoothstep(1.0, -0.2, vU.y) * smoothstep(-1.0, -0.8, vU.y); vec3 v = normalize(vW - cameraPosition); float s = pow(max(dot(v, uSunDir), 0.0), 3.0); vec3 c = mix(uSkyCol, uC, 0.35) * 0.95 + uSunCol * s * 0.7; gl_FragColor = vec4(haze(c, vW, cameraPosition), a * vA * 0.5);', { uC: { value: P.foam } }, SOFT, 8);
  // Where drops land: a small crown and a ring, on ground, stone and water alike.
  const land = layer(ctx, 420, 67, `float life = uTime * (1.7 + off.w) + off.y * 9.0, n = floor(life), t = fract(life); vec3 w = wrap(vec3(fract(off.x + n * 0.618), off.y, fract(off.z + n * 0.414)), vec3(19.0, 1.0, 19.0)); w.y = ground(w.xz) + 0.03; float d = distance(w, cameraPosition); vA = step(fract(off.w * 5.17), uRain) * (1.0 - t) * smoothstep(10.0, 6.5, d); vR = t; float s = 0.03 + t * 0.13; w += vec3(position.x, 0.0, position.y) * s;`,
    'if (vA < 0.02) discard; float r = length(vU); float a = smoothstep(0.55, 0.8, r) * smoothstep(1.0, 0.85, r) + smoothstep(0.3, 0.0, r) * (1.0 - vR) * 0.8; gl_FragColor = vec4(haze(uSkyCol * 0.8 + uSunCol * 0.15 + uC * 0.05, vW, cameraPosition), a * vA * 0.55);', { uC: { value: P.foam } }, SOFT, 4);
  fall.visible = land.visible = false;
  ctx.live.push({ dispose() { if (game.render) game.render.wet = 0; U.uRain.value = 0; U.uWind.value.w = 0; }, update(dt) {
    if (!hold && (left -= dt) <= 0) { const [kind, sec] = plan[at++ % plan.length]; left = sec; go(kind); }
    now.rain = damp(now.rain, to.rain, to.rain > now.rain ? 0.28 : 0.45, dt); now.wind = damp(now.wind, to.wind, 0.4, dt); now.wet = damp(now.wet, to.wet, to.wet > now.wet ? 0.22 : 0.05, dt);
    U.uRain.value = now.rain; U.uWind.value.w = now.wind; api.wind.gust = Math.min(1.5, api.wind.gust * (1 + now.wind * 0.9)); U.uWind.value.z = api.wind.gust; fall.visible = land.visible = now.rain > 0.02; if (game.render) game.render.wet = now.wet;
  } });
}
