# render: how to use it
`game.render.material(kind, opts)` kinds: `stone moss wood brass bark cloth bone ground glass`, plus `leaf ceramic earth`. No texture coordinates needed.
- **Shared and cached.** Never change a returned material. Pass `{ unique: true }` for a copy you can animate.
- `space: 'local'` (or `moving: true`) for anything that moves, turns or is skinned. Stone, moss, ground and earth are fixed to the world by default, so neighbouring pieces match up.
- `color` recolours and keeps the detail. `grain: 'x'|'y'|'z'` for beams. `scale` for a larger pattern. `moss: 0..1`, `wet: 0..1`.
- `glyph: 0..1` draws thin teal machine seams that wake as players come near.
- `sway: 0..1` bends plants in the wind and away from players. `leaf` does this by default and lets sunlight through. Put the plant's base at the object's (or instance's) origin.
- `vertexColors: true` works. Everything near water darkens and shines at the waterline by itself.

`glow(color, strength)`: take colours from `PALETTE` or `MAGIC` and strengths from `GLOW`. Only glowing surfaces bloom, never sunlit ones.
`createWater({ size, level, x, z, bed })` returns a mesh to add to your level. `bed(x, z)` is the ground height and defaults to `world.heightAt`. Dispose its geometry and material in `unload()`. `ripple(x, z, strength)` makes a ring; anything wading makes its own.
`setMood(name, seconds = 2)`: `day dusk night cave boss`. A level can set `level.mood`.
This module owns the sun, sky and fog: do not add them. To keep a sky or sun light of your own, set `light.userData.keep = true`. `noReflect(object)` leaves small things out of mirrors. `stats()` reports cost, `quality.level` (0 best to 7) sets quality by hand.
Your own shaders get the same air: merge `THREE.UniformsLib.fog`, set `fog: true` and include the four fog chunks.

## The broken moon and the Drowned Hour
- The moon hangs over the way forward by itself (first spawn toward the exit). Aim it by hand with `level.moon = { x, z, height }`. The water shows it whole, and shows the drowned city: that is the secret, please keep still water in view.
- `setMood('raid')` brings the Drowned Hour: silver mist and a rising sheet of black water that follows the ground, with a dry circle round the Heart. `drain(seconds = 4)` or any other mood sends it away in teal. `tide(0.4, 6)` raises a little for a fight. `tideAmount` is 0 to 1.
- Point lights are free to add: the four that matter most to each player are drawn, and adding one never causes a stutter.

## Two views, one set of draws
Both players' views are drawn together (`pair.js`): each object is handed over once and the graphics card draws it into both pictures. To stay correct, a shader must take the camera only from `viewMatrix`, `projectionMatrix`, `modelViewMatrix`, `normalMatrix` and `cameraPosition`. Do not set per-view uniforms or turn things toward a camera from JavaScript. `onBeforeRender` receives the nearer camera. Add `?single=1` to the address to draw the old way, for comparing.
