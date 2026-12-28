# Craft rules (binding). Distilled from what Roblox devs say separates a real game from "AI slop".
**The client disliked our last game. This one must be ten times better. Every file you ship is judged on whether a stranger would say "wait, this is ROBLOX?"**
1. Never stop at "it works". Loop: build → LOOK (render, contact sheet) → write down the 5 worst things → fix → look again. Minimum 3 loops; log each loop in one line in your report.
2. No cheap substitutes justified in a comment. If something is a compromise, say so in your report as a debt.
3. Nothing unused: every asset, effect and function you make must be reachable from shipping code, or don't make it.
4. Specific beats generic: name the thing, its owner, its flaw. No "Welcome, traveller!" No placeholder text. No rainbow colours: use the palette.
5. Juice every action in four layers: anticipation, hit (sound + particles + light + camera), reaction (character/prop responds), settle. Ease everything; never linear, never instant.
6. Contrast of rhythm: quiet → build → burst → rest. Not everything moves at once.
7. Silhouette first: a creature or shop must be recognisable as a black shape. Then big–medium–small detail (70/25/5). Break symmetry.
8. Lighting: LightingStyle Realistic + PrioritizeLightingQuality. Warm key, cool fill, dark corners that still read. Bloom threshold ≥ 1.2, subtle. Both Environment scales near 1 so metal looks like metal.
9. UI: hand-made parchment/wood/brass, not rounded dark rectangles. Scale-based sizes with UIAspectRatio/UITextSizeConstraint; ≥ 44 px touch targets; safe insets; TV-readable (min text ≈ 2.6% of screen height); `Activated` not MouseButton1Click;
   on opening a panel set GuiService.SelectedObject to the first button and trap selection, clear on close; B closes; button glyphs match the last input device. One theme module for colours, fonts, strokes, sounds, tweens.
10. Luau: `task.*`; services via GetService; set Parent last; cancel tweens before restarting; clean up connections; no `InvokeClient`; server validates EVERY remote argument (type, range, distance, cooldown, phase) and owns money, items, damage.
11. DataStore: pcall + retry, session-safe, versioned table, autosave, BindToClose.
12. Teach by doing: the first five minutes need no wall of text. One objective line, one highlighted thing.
13. Performance: Series S 60 fps, and playable on an iPad. Reuse meshes, CastShadow off on small things, ≤ ~150 live particles per effect, pool what repeats, no per-frame Instance.new.
14. 1–4 players: check every feature for 1, 2 and 4 players, for a player leaving halfway, and for one joining late.
