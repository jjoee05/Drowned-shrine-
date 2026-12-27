# render: how to use it
`game.render.material(kind, opts)` kinds: `stone moss wood brass bark cloth bone ground glass`, plus `earth ceramic`. No texture coordinates needed; surfaces are laid on by position at the texture density in ART.md.
- **Shared and cached.** Do not change a returned material. Pass `{ unique: true }` for a copy you can animate.
- `color` recolours it. `roughness` shifts it. `vertexColors: true` works.
- `space: 'local'` for anything that moves or turns. `world` (default for stone, moss, bark, ground, earth) makes neighbouring pieces match up.
- `grain: 'x'|'y'|'z'` for beams, `moss: 0..1`, `wet: 0..1`, `glyph: 0..1` (teal seams that wake near players), `tile` to scale.
- `ground` blends grass, gold grass, earth and rock by slope and height above `game.world.waterLevel`. With `splat: true` add a vec4 attribute `splat` (extra earth, rock, moss, gold).

`setMood(name, seconds = 2)`: `day dusk night cave boss`. A level may set `level.mood`. This module owns sun, sky and fog: do not add them. Lights you want to keep: `light.userData.keep = true`.
Your own shaders get sun, wind, haze and noise for free: any material with `fog: true` has `drTime drWind drSunDir drSunCol drNoise` and more (atmosphere.js) in its fragment shader.
Test stage: `web/src/render/studio.html?cam=wide|close|water|kinds|sun|ground&mood=night&split`.
