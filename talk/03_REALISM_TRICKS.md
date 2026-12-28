# DEEPER PASS, 16:20 UK (Jamie, 16:06: "You need to look deeper, finding the best possible techniques for realism across everything. Take your time, I'm not playing another terrible game.")
Read from Roblox's own creator docs (the artists' onboarding page and texture specifications) and current guides. These are the engine's real rules; build to them.

## What the engine will and will not do (official)
| Area | The rule | What it means for us |
|---|---|---|
| Mesh | 20,000 triangles a mesh; over that it is cut down for us. `RenderFidelity` drops detail with distance | Our 8,000 budget can rise for hero pieces. We already force Precise |
| Surface maps | Colour (alpha optional), normal, roughness, metalness. Normal maps are **OpenGL, Y up, MikkTSpace tangents** | A DirectX normal map lights bumps upside down: flip green. Our generated normals must be OpenGL. Our glb has no tangents: check normals actually show |
| Texture size | Up to 4096; guidance 256 for a 5 stud object, 512 for 10, 1024 for 20. Stock parts show 1024 across 8 studs | Match that density or we look softer than plain Roblox |
| Tiling | Walls, floors, ground: `MaterialVariant` (repeats every `StudsPerTile`, has an organic pattern mode to hide repeats). A modelled prop: `SurfaceAppearance` on its own UVs | **A picture stretched along a plank is our smeared boards and stump.** Tiling surfaces must tile; props need real UVs |
| One material per triangle | Split a mesh by material | Glass, metal, wood of one prop are separate pieces (we do) |
| Light | Realistic = dynamic shadows and ambient occlusion, nothing baked. Low-end phones mostly fall back to Soft. Shadows go off below graphics level 4 | Every scene must still read with no shadows: bake soft contact shade into the colour picture at every base |
| Thin detail | "Small or thin details may not cast reliable self-shadows; bake critical self-shadowing and ambient occlusion into the color map" | Gaps between planks, under mouldings, round nails: painted dark in the colour map |
| Reflections | **Indoors: real reflections from probes the engine places by itself. Outdoors: sky and lamps only** | Inside the shop, polished wood, brass and glass will mirror the room for free if roughness is low. Outdoors, puddles need the glass trick |
| People | Any rig we like, at most 4 bones a vertex. **No cloth simulation. No blend shapes**: faces move by bones (FACS style) | Cloaks and skirts swing by bones and springs (we have skirt bones). Faces need jaw, lids, brows, lip corners as bones: home's wizard has them |
| Effects | Point, spot, surface lights; particle flipbooks 2x2 to 8x8; beams, trails; highlights | Fire, smoke and steam as flipbooks, not single puffs |
| Sound | Reverb and equaliser exist; positional audio | A shop interior needs a room reverb; the street a different one |

## The bar Jamie named is not a Roblox game
"Shift At Midnight" is a Steam and Xbox game by a solo developer with a character studio behind its people. It is not held to Roblox's limits. We can get close on light, surfaces and people; we cannot get cloth simulation or shadows on a weak phone. Say so plainly when it matters; never promise what the engine cannot draw.

## The five levers, in order of how much they change the picture
1. **Real surfaces with normal and roughness on everything, correctly tiled.** Nothing else matters as much.
2. **Light that is motivated** (job 9 list).
3. **People**: semi-real proportions, skin and cloth pictures, bone-driven faces, bone-and-spring cloth.
4. **Movement and camera** with weight.
5. **Sound that belongs to the place.**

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
