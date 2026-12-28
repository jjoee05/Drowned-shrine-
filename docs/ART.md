# Art guide: one world, made by eight hands

Read this before making anything visible. A player must never be able to tell that different Claudes made different parts. If your work and this guide disagree, change your work. If the guide is wrong, ask the PM.

**The picture in our heads:** late afternoon after rain. A traveller stands on a grassy ledge. Warm light catches one side of everything, and the other side falls into cool blue shade. Mist sits between layers of hills. Moss has taken the stone, and under the moss a thin teal line glows.

## The target feeling

The brothers love the mood of Enshrouded: lush survival fantasy, golden light through mist, grand ruins on hilltops, cosy lights at home and a frightening world below. **Reach that richness, but never copy it.** No red or blue shroud, no flame altar, no blocky building look, none of its names, creatures or designs.

**What we take (feelings, open to anyone)**
- Lush and dense close up, vast and layered far away. From any high point you can see somewhere you will go later.
- Low golden sun with visible shafts, deep shade and rich greens. Contrast, not haze.
- Ruins with history: huge, broken, overgrown, once splendid.
- Home feels warm and safe because the wild does not.

**What makes it ours**
1. **The broken moon.** A vast shattered machine moon, brass and pale ceramic, hangs in the sky everywhere, pieces drifting, its core faintly teal. Always visible outdoors, placed over the way forward. This is our icon.
2. **Water is the world.** Flooded valleys as mirrors: sky, moon and ruins reflected. Every place shows still water somewhere.
3. **The Drowned Hour.** Our danger is not coloured fog but the tide: at raids and in fights, a thin sheet of black water and silver mist creeps over the ground, with ember light beneath it. When you win, it drains away and the colours return.
4. **Healed light.** Where players succeed, teal light spreads through the seams of old stone and flowers open around it. The world visibly gets better.
5. **Two of everything.** Statues, gates and trees come in pairs, because this story belongs to two people.

## Use the shared kit

`web/src/core/art.js` holds `PALETTE, MAGIC, GLOW, MOODS, ease, damp, rng, noise, fbm`. Import from it. **No hex colours of your own**, except small shifts of up to 8% lightness or hue around a palette colour. `game.render.material(kind)` supplies surfaces.

## Fixed numbers everyone follows

| Thing | Rule |
|---|---|
| Scale | 1 unit is 1 m. Player 1.8 m, door 2.6 m, shrine gate 5 to 7 m, trees 7 to 16 m, Vael 6 m at the shoulder |
| Texture density | 512 pixels per metre close up, 256 for terrain. Never a stretched or blurry surface beside a sharp one |
| Edges | No perfectly sharp edge. Bevel 1 to 3 cm on props, 3 to 8 cm on architecture |
| Roughness | Stone 0.75 to 0.95, wet stone 0.25 to 0.45, wood 0.6 to 0.85, cloth 0.85 to 1.0, worn brass 0.3 to 0.55, skin 0.5 to 0.65 |
| Metalness | 0 or 1, never between, except where rust or dirt covers metal |
| Base colour | sRGB between 40 and 235. No pure black or white surfaces |
| Saturation | World surfaces under 55%. Only magic, danger and safe signals go above |
| Glow | Only `GLOW` values. Under 5% of the screen glows outside an ultimate |
| Light | Warm key, cool fill, always. One sun, from `MOODS` |
| Smallest detail | Nothing thinner than 1.5 cm on characters or 3 cm on the world: it shimmers on a television |

## Shape language

- **Old world (nature, shrines):** curves, tapering, slight lean, broken outlines. Nothing perfectly straight or evenly spaced.
- **Machine world:** precise arcs, concentric rings, thin parallel seams, hexagonal joints. Always partly buried or grown over.
- **Enemies:** forward-leaning, spiked outlines, ember light inside dark cracks.
- **Friendly things:** upright, rounded, teal light.
- Three sizes in everything: a big readable form, medium parts, small detail in a few places. Leave calm areas so detail matters.

## Motion

Nothing moves at constant speed: use `ease` and `damp`. Heavy things start slowly and overshoot. Everything alive has a small idle movement, and everything in wind shares one wind (`game.world.wind`, a slow direction with gusts; until it exists use `sin(time * 0.7)`).

## Effects

Every effect has four parts: a wind-up, a bright instant of under 0.08 s, a body in the class colours, and a trace that lingers 0.5 to 2 s (smoke, scorch, ripples, drifting motes). Hot white core, coloured edge, dark falloff. Use soft particles: no hard squares, no visible texture borders. Effects light the ground near them.

## Composition

Every place has a foreground, a subject and a distance. From each spawn, checkpoint and gate, the player's camera should show something worth a screenshot. Use light, not arrows, to show the way.

## Instant rejections

Untextured or single-colour surfaces. Visible tiling. Floating or half-sunk objects. Z-fighting. Intersecting cloth. Popping. Seams at the split-screen line. Grey fog that hides poor work. Bloom so strong that shapes are lost. Shadows that crawl. Capsules, cones or plain boxes left in view.

## How we all judge the same thing

Run `node tools/beauty.mjs`. It photographs the same places from the same cameras for everyone, saves `shots/beauty/*.png`, and prints draw calls and triangles against the budget. Before each pull request, score your part from 1 to 10 on each of these, honestly, and put the scores in the pull request:

1. **Outline:** is it recognisable as a black shape?
2. **Light:** does it sit in warm light and cool shade like its surroundings?
3. **Surface:** could you guess the material by eye?
4. **Belonging:** does it look made by the same hand as what is next to it?
5. **Detail:** does it reward a closer look without becoming noise?
6. **Motion:** does it have weight and life?

**Anything under 8 is not finished.** Attach before and after screenshots to the pull request or describe exactly what changed.
