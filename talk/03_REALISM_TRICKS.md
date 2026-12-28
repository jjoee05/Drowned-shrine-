# WAYS ROUND ROBLOX'S USUAL LOOK
Old PM chat, 28 Dec 16:10 UK. Jamie, 15:59: "Familiarise yourself with ways to get around these normal Roblox things to make ultra realism your target." Read from tutorials and the developer forum (I cannot watch videos, only read). None of it is proven in OUR game until Jamie's photo says so. Add to this page when you find one that works; say where you read it.

## Surfaces (the biggest win)
- **Every modelled thing: `SurfaceAppearance`** with colour, normal, roughness, metalness pictures. Roughness is what makes a surface read as wood, stone or wet.
- **Every plain block, wall, floor and ground: a `MaterialVariant`** in `MaterialService` with the same four pictures. It can REPLACE a built-in Roblox material everywhere at once, so one variant for Wood, one for Cobblestone, one for Plaster removes the stock Roblox textures from the whole game without touching a part. Nobody here has used it yet. Bench or furnace: this is job 6's fastest road.
- Keep baked shading light (our dark vertex colours fight the real lights); let the surface answer the lamps.
- Puddles on the ground itself: a roughness picture that is white with black blobs (the blobs are the water), metalness its negative.

## Reflections
- Roblox's own shine shows only the sky and the lamps, never the things around.
- **Real-time mirror (live for the cart's puddles since 16:02, `client/Puddles.luau`):** a part of `Glass` with `Transparency` above 1 (3 or 4) and a `Highlight` inside it, fill and outline both fully transparent. Any part named `Puddle` gets it. A puddle-shaped mesh looks better than discs.
- Windows: Glass panes with metal frames in Realistic lighting pick up reflections; do not push `Reflectance` far or it turns blue and mirror-like.

## Light
- `LightingStyle = Realistic`, `PrioritizeLightingQuality` on, environment diffuse and specular at 1 (we have these).
- A skybox whose lower half is darker and near the ground colour. We use the default sky: nobody has made one.
- `Atmosphere` density 0.1 to 0.3 gives depth; more washes everything (ours was 0.36 at dawn; now 0.27).
- Bloom subtle, colour correction for mood, a little far blur from `DepthOfField`, `SunRays` for shafts.
- Lights the way they work in life: a small bright light close to the source and a wider dim one round it, so there is falloff. Mix point lights with spot and surface lights. Shadows on for the few lights that matter, not all.
- Shafts and mist you can see: `Beam`s from windows and lamps, or billboard fog cards.
- **Phones get cheaper lighting whatever we do.** Check every scene at low graphics quality too.

## Composition
- Small and dense beats big and empty. Compose each view like a photograph: one subject, light on it, dark round it.

## Movement (job 8)
- Feet that plant: `IKControl` from hip to foot, a ray down to the ground for each foot, smoothing between steps.
- A body that leans into its acceleration; a head that follows the camera within limits; a camera that bobs with speed, gently.
- Footstep sounds fired from markers in the walk, chosen by the ground underfoot.

## Where this came from
devforum.roblox.com threads "Fake Reflection Effect", "How can I recreate the wet floor on here", "Hidden Glass Distortion Effect", "How can I create these reflections", "How to achieve such realism?", "How to achieve this type of lighting?", "R6 IKPF", "Prototype R15 Animation IKControl Footplant", "IPF Immersive Player Framework"; vgkami.com "Make Roblox Look Real"; vi3w.in showcase and lighting guides; robloxshaders.org "Realistic Lighting in Roblox Studio".
