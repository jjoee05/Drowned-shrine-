--!nonstrict
-- What every effect is made of. The engine (Engine.luau) knows how to throw things; this file knows how things behave. Owner: core fixes (props).
-- Rules kept here: sparks are hot in the middle, cool as they go, fall and streak along their path · smoke leaves fast, is braked by the air, swells, thins and leans with the wind, and is lit by
-- the room, never by itself · dust stays low · whatever is solid (chips, leaves, coins) really falls, bounces and lies there · every flash of light belongs to something burning.
-- Recipe = fn(cf, p, E, where) → handle?   cf = where it happens, looking the way it goes; p = the caller's params (never nil); E = Engine; where = what was passed (a part may move). Lasting ones return {stop}.
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local UP, rnd = Vector3.yAxis, math.random
local STAR, PUFF, FLAME = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/fire_main.dds"
local R, L, B = {}, {}, {} -- recipes, layers, solid bits
local function out(cf) return cf * ANG(-math.pi / 2, 0, 0) end -- particles leave along UP; this turns UP to where cf looks
local function stand(cf) return CF(cf.Position) end -- upright, whatever the thing itself is doing


-- nothing real starts from a single point. cloud: one burst split over a few spots within r; about: a stream whose source wanders within r
local function cloud(E, layer, cf, n, r, o)
	local k = math.clamp(math.floor(n / 2.5 + 0.5), 1, 8)
	for _ = 1, k do
		local a, d = rnd() * 6.283, math.sqrt(rnd()) * r
		E.burst(layer, cf * CF(math.cos(a) * d, (rnd() - 0.3) * r * 0.6, math.sin(a) * d), n / k, o)
	end
end
local function about(E, where, r, up)
	return function()
		local w = E.where(where)
		if not w then return nil end
		local a, d = rnd() * 6.283, math.sqrt(rnd()) * r
		return CF(w.Position + V3(math.cos(a) * d, up or 0, math.sin(a) * d))
	end
end
-- ── layers ───────────────────────────────────────────────────────────────────────────────────────────────────
-- streaks: a bright grain drawn out along its own path. squash > 0 = long and thin
L.spark = { tex = PUFF, life = { 0.25, 0.7 }, size = { { 0, 0.13 }, { 0.5, 0.09 }, { 1, 0.02 } }, trans = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }, speed = { 7, 19 }, spread = 32, acc = -30, drag = 1.6, glow = 1, bright = 5, tint = "hot", col = { "#fff1c9", "#ff7a1e" }, squash = { { 0, 1.6 }, { 1, 0.6 } }, orient = "VelocityParallel", still = true }
L.sparkAll = { tex = PUFF, life = { 0.3, 0.85 }, size = { { 0, 0.15 }, { 0.5, 0.1 }, { 1, 0.02 } }, trans = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }, speed = { 6, 22 }, spread = 180, acc = -26, drag = 2, glow = 1, bright = 5, tint = "hot", col = { "#fff1c9", "#ff7a1e" }, squash = { { 0, 1.6 }, { 1, 0.5 } }, orient = "VelocityParallel", still = true }
-- motes: magic that has weight but no hurry
L.mote = { tex = PUFF, life = { 0.7, 1.7 }, size = { { 0, 0 }, { 0.12, 0.11 }, { 0.7, 0.07 }, { 1, 0 } }, trans = { { 0, 0.2 }, { 0.15, 0 }, { 0.75, 0.25 }, { 1, 1 } }, speed = { 0.8, 3.4 }, spread = 180, acc = 0.9, drag = 1.8, glow = 1, bright = 3.4, tint = "hot", col = { "#fff6dc", "#ffd58a" } }
L.glint = { tex = STAR, life = { 0.25, 0.65 }, size = { { 0, 0 }, { 0.3, 0.42 }, { 1, 0 } }, trans = { { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } }, speed = { 0.3, 2.2 }, spread = 180, drag = 2, glow = 1, bright = 3, tint = "hot", col = "#fff3d2", spin = { -90, 90 } }
L.rise = { tex = PUFF, life = { 0.9, 1.9 }, size = { { 0, 0 }, { 0.15, 0.13 }, { 1, 0.02 } }, trans = { { 0, 0.1 }, { 0.6, 0.15 }, { 1, 1 } }, speed = { 1.4, 4 }, spread = 24, acc = 1.6, drag = 0.9, glow = 1, bright = 3.2, tint = "hot", col = { "#fff6dc", "#ffd58a" } }
L.flash = { tex = PUFF, life = { 0.09, 0.15 }, size = { { 0, 0.5 }, { 0.35, 1.9 }, { 1, 2.4 } }, trans = { { 0, 0.05 }, { 0.4, 0.35 }, { 1, 1 } }, speed = { 0, 0.4 }, glow = 1, bright = 5, tint = "hot", col = "#fff3d2" }
L.haze = { tex = PUFF, life = { 0.5, 0.9 }, size = { { 0, 0.6 }, { 1, 2.6 } }, trans = { { 0, 1 }, { 0.15, 0.72 }, { 1, 1 } }, speed = { 0.5, 2.4 }, spread = 180, drag = 3, glow = 0.8, bright = 1.4, tint = "flat", col = "#ffd58a", spin = { -30, 30 } }
-- smoke, thick to thin
L.smoke = { tex = PUFF, life = { 1.6, 3.4 }, size = { { 0, 0.7 }, { 0.25, 1.9, 0.3 }, { 1, 4.4, 0.8 } }, trans = { { 0, 1 }, { 0.06, 0.55 }, { 0.4, 0.74 }, { 1, 1 } }, speed = { 1, 4.8 }, spread = 42, acc = 1.3, drag = 1.1, lit = 1, tint = "flat", col = { "#6f6962", "#8d8780" }, spin = { -26, 26 }, wind = true }
L.sootPuff = { tex = PUFF, life = { 1.3, 3.1 }, size = { { 0, 0.4 }, { 0.1, 1.6, 0.4 }, { 0.4, 2.7, 0.6 }, { 1, 4.4, 0.9 } }, trans = { { 0, 0.3 }, { 0.1, 0.18 }, { 0.4, 0.5 }, { 0.7, 0.78 }, { 1, 1 } }, speed = { 2.5, 11 }, spread = 180, acc = 1.9, drag = 3, lit = 1, tint = "deep", col = { "#2a2522", "#4c4540" }, spin = { -60, 60 }, wind = true }
L.fleck = { tex = PUFF, life = { 0.9, 2.3 }, size = { { 0, 0.07 }, { 1, 0.05 } }, trans = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }, speed = { 3, 10 }, spread = 180, acc = -7, drag = 2.4, lit = 1, col = "#15110f", wind = true }
L.steam = { tex = PUFF, life = { 0.8, 1.7 }, size = { { 0, 0.4 }, { 1, 2.6 } }, trans = { { 0, 1 }, { 0.1, 0.66 }, { 1, 1 } }, speed = { 2.5, 6 }, spread = 26, acc = 2.4, drag = 2, lit = 0.9, glow = 0.08, tint = "flat", col = "#e6e9ee", spin = { -30, 30 }, wind = true }
-- dust hugs the ground: it is thrown sideways, stops, and hangs
L.dust = { tex = PUFF, life = { 0.8, 1.9 }, size = { { 0, 0.4 }, { 0.2, 1.3, 0.2 }, { 1, 2.7, 0.5 } }, trans = { { 0, 1 }, { 0.05, 0.6 }, { 0.4, 0.8 }, { 1, 1 } }, speed = { 3, 9 }, spread = { 82, 180 }, acc = 0.25, drag = 4.4, lit = 1, tint = "flat", col = { "#9a8468", "#b7a487" }, spin = { -24, 24 }, wind = true }
L.scuff = { tex = PUFF, life = { 0.45, 0.9 }, size = { { 0, 0.15 }, { 1, 0.95 } }, trans = { { 0, 1 }, { 0.08, 0.74 }, { 1, 1 } }, speed = { 0.7, 2 }, spread = { 80, 180 }, acc = 0.3, drag = 3.6, lit = 1, tint = "flat", col = "#a8947a", spin = { -20, 20 } }
L.grit = { tex = PUFF, life = { 0.35, 0.8 }, size = { { 0, 0.08 }, { 1, 0.05 } }, trans = { { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } }, speed = { 6, 14 }, spread = 60, acc = -46, drag = 0.4, lit = 1, tint = "flat", col = "#6d5a44" }
-- fire: a white-gold root, tongues that tear off and climb, a little smoke above, embers that outlive it
L.root = { tex = FLAME, life = { 0.2, 0.42 }, size = { { 0, 0.5 }, { 0.35, 0.72, 0.15 }, { 1, 0.16 } }, trans = { { 0, 0.75 }, { 0.2, 0.35 }, { 1, 1 } }, speed = { 1.6, 3.4 }, spread = 12, acc = 6, drag = 0.5, glow = 1, bright = 2, tint = "hot", col = { "#fff0b8", "#ff9a2e" }, spin = { -50, 50 } }
L.tongue = { tex = FLAME, life = { 0.35, 0.95 }, size = { { 0, 0.5 }, { 0.3, 0.98, 0.25 }, { 0.7, 0.55, 0.2 }, { 1, 0.08 } }, trans = { { 0, 0.85 }, { 0.2, 0.4 }, { 0.6, 0.6 }, { 1, 1 } }, speed = { 2, 5.2 }, spread = 15, acc = 7, drag = 0.6, glow = 0.95, bright = 1.7, tint = "deep", col = { "#ffb347", "#c8330c" }, spin = { -80, 80 }, wind = true }
L.ember = { tex = PUFF, life = { 1.1, 3 }, size = { { 0, 0.09 }, { 0.5, 0.07, 0.03 }, { 1, 0.01 } }, trans = { { 0, 0 }, { 0.35, 0.05 }, { 0.5, 0.35 }, { 0.62, 0.05 }, { 1, 1 } }, speed = { 1.4, 4.4 }, spread = 32, acc = 1.9, drag = 0.7, glow = 1, bright = 4.5, tint = "hot", col = { "#ffd98a", "#e8420f" }, wind = true }
L.breath = { tex = FLAME, life = { 0.45, 0.8 }, size = { { 0, 0.8 }, { 0.3, 3, 0.6 }, { 1, 6.2, 1 } }, trans = { { 0, 0.3 }, { 0.3, 0.2 }, { 0.75, 0.6 }, { 1, 1 } }, speed = { 34, 50 }, spread = 10, acc = 5, drag = 1.3, glow = 1, bright = 3.2, tint = "deep", col = { "#ffd27a", "#d2380c" }, spin = { -160, 160 } }
L.breathCore = { tex = PUFF, life = { 0.25, 0.45 }, size = { { 0, 0.7 }, { 1, 2.6 } }, trans = { { 0, 0.2 }, { 1, 1 } }, speed = { 42, 56 }, spread = 5, drag = 1, glow = 1, bright = 5, tint = "hot", col = { "#fffbe6", "#ffc45a" } }
-- water
L.drop = { tex = PUFF, life = { 0.45, 0.95 }, size = { { 0, 0.16 }, { 1, 0.08 } }, trans = { { 0, 0.25 }, { 0.8, 0.4 }, { 1, 1 } }, speed = { 8, 17 }, spread = 28, acc = -48, drag = 0.2, lit = 0.8, glow = 0.25, tint = "flat", col = "#cfe4ea", squash = { { 0, 0.9 }, { 1, 0.4 } }, orient = "VelocityParallel", still = true }
L.spray = { tex = PUFF, life = { 0.5, 1.1 }, size = { { 0, 0.4 }, { 1, 2.1 } }, trans = { { 0, 1 }, { 0.08, 0.6 }, { 1, 1 } }, speed = { 3, 7 }, spread = 38, acc = -5, drag = 2.2, lit = 0.9, glow = 0.1, tint = "flat", col = "#dbe8ec", spin = { -20, 20 }, wind = true }
-- cold, dark and dead things
L.wisp = { tex = PUFF, life = { 1.2, 2.4 }, size = { { 0, 0.2 }, { 0.3, 1.1, 0.2 }, { 1, 2.3 } }, trans = { { 0, 1 }, { 0.15, 0.78 }, { 0.6, 0.86 }, { 1, 1 } }, speed = { 0.6, 2 }, spread = 40, acc = 1.1, drag = 1, glow = 0.45, lit = 0.1, bright = 1.1, tint = "flat", col = "#a9c6e8", spin = { -40, 40 } }
L.murk = { tex = PUFF, life = { 0.6, 1.5 }, size = { { 0, 0.5 }, { 0.2, 2.3, 0.4 }, { 1, 3.4, 0.6 } }, trans = { { 0, 0.3 }, { 0.2, 0.12 }, { 0.6, 0.5 }, { 1, 1 } }, speed = { 3, 12 }, spread = 180, acc = 0.7, drag = 3.6, lit = 0.3, col = { "#0b0710", "#2a1636" }, spin = { -120, 120 } }
L.murkGlow = { tex = PUFF, life = { 0.5, 1.2 }, size = { { 0, 0.12 }, { 1, 0.02 } }, trans = { { 0, 0 }, { 1, 1 } }, speed = { 5, 15 }, spread = 180, acc = 2, drag = 3.4, glow = 1, bright = 4, tint = "hot", col = { "#d9b0ff", "#6b2fa8" }, squash = { { 0, 1.2 }, { 1, 0.3 } }, orient = "VelocityParallel", still = true }
L.frost = { tex = PUFF, life = { 0.9, 1.8 }, size = { { 0, 0.3 }, { 1, 2.6 } }, trans = { { 0, 1 }, { 0.1, 0.7 }, { 1, 1 } }, speed = { 0.4, 1.6 }, spread = 60, acc = -0.4, drag = 1.6, lit = 0.7, glow = 0.2, tint = "flat", col = "#dce8f4", spin = { -16, 16 }, wind = true }
-- weather in the air (used with E.field: born all through a box)
L.flake = { tex = PUFF, life = { 5, 8 }, size = { { 0, 0 }, { 0.08, 0.11, 0.05 }, { 1, 0.1, 0.05 } }, trans = { { 0, 1 }, { 0.08, 0.1 }, { 0.85, 0.15 }, { 1, 1 } }, speed = { 1.6, 2.6 }, spread = 24, acc = V3(0, -0.5, 0), drag = 0.25, lit = 0.9, glow = 0.05, col = "#f4f7fb", down = true, wind = true }
L.fog = { tex = PUFF, life = { 6, 11 }, size = { { 0, 5 }, { 0.5, 11, 2 }, { 1, 15, 3 } }, trans = { { 0, 1 }, { 0.3, 0.9 }, { 0.7, 0.9 }, { 1, 1 } }, speed = { 0.2, 0.8 }, spread = 180, drag = 0.1, lit = 1, tint = "flat", col = "#c3cdd8", spin = { -6, 6 }, wind = true }

-- ── solid bits ───────────────────────────────────────────────────────────────────────────────────────────────
B.chip = { size = { 0.22, 0.035, 0.11 }, mat = "Wood", col = { "#d8b27c", "#c39a62", "#e2c493", "#a87d49" }, grav = 46, drag = 0.7, bounce = 0.28, life = { 2.2, 4.2 } }
B.curl = { size = { 0.09, 0.09, 0.4 }, mat = "Wood", col = { "#ecd3a4", "#dcbb84" }, grav = 22, drag = 1.8, flutter = 7, bounce = 0.1, life = { 2.4, 4.4 } }
B.bark = { size = { 0.16, 0.06, 0.21 }, mat = "Wood", col = { "#4d3a28", "#5f4930", "#3d2f22" }, grav = 50, drag = 0.5, bounce = 0.2, life = { 2, 3.8 } }
B.splinter = { size = { 0.05, 0.05, 0.62 }, mat = "Wood", col = { "#8a6238", "#c49a62", "#3a2a1c" }, grav = 44, drag = 0.6, bounce = 0.35, life = { 2.4, 4.4 } }
B.coin = { size = { 0.19, 0.03, 0.19 }, shape = "Disc", mat = "Metal", col = { "#d9a648", "#e8bd62", "#c08c34" }, grav = 52, drag = 0.25, bounce = 0.42, life = { 0.95, 1.5 } }
B.leaf = { size = { 0.3, 0.025, 0.22 }, mat = "Fabric", col = { "#6b7a35", "#8a8a3a", "#a8752c", "#7a5a2a", "#4f6a35" }, grav = 9, drag = 2.1, flutter = 2.6, bounce = 0, life = { 3.4, 6 } }
B.feather = { size = { 0.13, 0.02, 0.5 }, mat = "Fabric", col = { "#efe6d4", "#d9cbb0", "#b9a789", "#8c7a62" }, grav = 6, drag = 2.6, flutter = 1.6, bounce = 0, life = { 4, 6.5 } }
B.paper = { size = { 0.22, 0.015, 0.14 }, mat = "Fabric", col = { "#d9a648", "#7c1526", "#3d6f5a", "#f3e1b8", "#27395c", "#e08a4a" }, grav = 12, drag = 2, flutter = 3, bounce = 0, life = { 3, 5.4 } }
B.waxDrop = { size = { 0.13, 0.13, 0.13 }, shape = "Ball", mat = "SmoothPlastic", col = { "#8c1721", "#a3202c" }, grav = 46, drag = 0.4, bounce = 0, life = { 1.4, 2.4 } }
B.shard = { size = { 0.26, 0.02, 0.15 }, shape = "Wedge", mat = "Glass", col = { "#cfe0ff", "#ffe2b0" }, grav = 40, drag = 0.5, bounce = 0.3, trans = 0.35, life = { 0.9, 1.7 } }
B.clod = { size = { 0.22, 0.17, 0.2 }, mat = "Ground", col = { "#5a4632", "#4a3a2a", "#6b5640" }, grav = 52, drag = 0.3, bounce = 0.18, life = { 1.6, 3 } }

-- ── spells ───────────────────────────────────────────────────────────────────────────────────────────────────
local AMBER = Color3.fromHex("#ffd58a")
function R.cast(cf, p, E) -- the wand lets go: a pop at the tip, sparks thrown forward, a ring left behind in the air
	local c, k = E.color(p.color) or AMBER, 1 + (p.power or 0) * 1.1
	if p.small then k = 0.45 + 0.4 * (p.m or 0.5) end
	E.burst(L.flash, cf, 1, { color = c, scale = 0.45 * k })
	E.burst(L.spark, out(cf), 9 * k, { color = c, scale = 0.7 * math.sqrt(k) })
	E.burst(L.mote, cf, 10 * k, { color = c, scale = 0.9 })
	E.burst(L.haze, out(cf), 2, { color = c, scale = 0.4 * k })
	E.light(cf, { color = c, bright = 3.4 * k, range = 13 + 5 * k, dur = 0.24 })
	if (p.power or 0) > 0.3 then
		E.ring(cf * CF(0, 0, -0.5) * ANG(math.pi / 2, 0, 0), { r0 = 0.15, r1 = 1.4 * k, dur = 0.34, width = 0.16, color = c })
		E.burst(L.haze, cf, 3, { color = c, scale = 0.6 * k })
	end
end
function R.castHit(cf, p, E) -- cf looks away from what was hit
	local c, k = E.color(p.color) or AMBER, 0.8 + (p.power or 0) * 1.4
	E.burst(L.flash, cf, 1, { color = c, scale = 0.9 * k })
	E.burst(L.spark, out(cf), 16 * k, { color = c, scale = k })
	cloud(E, L.haze, cf, 5 * k, 0.4 * k, { color = c, scale = 0.7 * k })
	E.burst(L.mote, cf, 9 * k, { color = c })
	E.burst(L.scuff, out(cf), 3 * k, { scale = k })
	E.ring(cf * CF(0, 0, -0.1) * ANG(math.pi / 2, 0, 0), { r0 = 0.1, r1 = 1.5 * k, dur = 0.24, width = 0.09, color = c })
	E.light(cf * CF(0, 0, -0.5), { color = c, bright = 5 * k, range = 15, dur = 0.28 })
end
function R.ward(cf, p, E) -- a blow stopped by force: the pane shows where it was struck
	local c = E.color(p.color) or Color3.fromHex("#9fc4ff")
	E.dome(cf, { color = c, size = V3(3.6, 4.2, 0.7), time = 0.16 })
	E.ring(cf * ANG(math.pi / 2, 0, 0), { r0 = 0.3, r1 = 2.5, dur = 0.34, width = 0.06, color = c })
	E.burst(L.sparkAll, cf, 12, { color = c, scale = 0.75 })
	E.light(cf, { color = c, bright = 4, range = 14, dur = 0.26 })
end
function R.wardBreak(cf, p, E)
	local c = E.color(p.color) or Color3.fromHex("#9fc4ff")
	E.burst(L.flash, cf, 1, { color = c, scale = 1.5 })
	E.bits("shard", B.shard, cf.Position, { n = 24, dir = cf.LookVector * 0.35 + UP * 0.5, spread = 1.1, speed = { 6, 15 } })
	E.burst(L.sparkAll, cf, 22, { color = c })
	E.burst(L.frost, cf, 4, { scale = 0.8 })
	E.ring(cf * ANG(math.pi / 2, 0, 0), { r0 = 0.5, r1 = 4.4, dur = 0.4, width = 0.12, color = c })
	E.light(cf, { color = c, bright = 6, range = 20, dur = 0.45 })
end
function R.ringPulse(cf, p, E)
	local c, k = E.color(p.color) or AMBER, p.size or 1
	E.ring(cf, { r0 = 0.2, r1 = 3.4 * k, dur = 0.42, width = 0.12, color = c })
	E.after(0.07, function() E.ring(cf, { r0 = 0.2, r1 = 2.5 * k, dur = 0.42, width = 0.05, color = c, trans = 0.4 }) end)
	E.burst(L.glint, cf, 5, { color = c, scale = 1.2 * k })
	E.light(cf, { color = c, bright = 4, range = 14, dur = 0.32 })
end
function R.sparkle(cf, p, E)
	local c, k = E.color(p.color) or AMBER, p.size or 1
	local function some(n) E.burst(L.glint, cf, 4 * n, { color = c, scale = 0.8 * k }) E.burst(L.mote, cf, 9 * n, { color = c, scale = k }) end
	some(1)
	for i = 1, math.min(8, math.floor((p.time or 0.4) / 0.2)) do E.after(i * 0.2, function() some(0.5) end) end
	E.light(cf, { color = c, bright = 1.7, range = 10, dur = 0.5, rise = 0.06 })
end
function R.glowrune(cf, p, E)
	local c = E.color(p.color) or Color3.fromHex("#ffb45e")
	local face = cf * ANG(math.pi / 2, 0, 0)
	E.ring(face, { r0 = 1.7, r1 = 0.35, dur = 0.7, width = 0.1, color = c, ease = "in" })
	E.after(0.62, function()
		E.burst(L.glint, cf, 6, { color = c, scale = 1.3 })
		E.burst(L.rise, stand(cf), 14, { color = c })
		E.ring(face, { r0 = 0.3, r1 = 2.4, dur = 0.55, width = 0.14, color = c })
		E.light(cf, { color = c, bright = 3.4, range = 13, dur = 0.8 })
	end)
end
function R.heal(cf, p, E)
	local c, k = Color3.fromHex("#ffdf9a"), 0.7 + 0.6 * (p.amount or 0.5)
	local foot = stand(cf)
	E.ring(foot * CF(0, 0.15, 0), { r0 = 2.1, r1 = 0.5, dur = 0.9, width = 0.05, color = c, rise = 3.4, trans = 0.5 })
	cloud(E, L.rise, foot, 22 * k, 1.3, { color = c })
	E.after(0.18, function() cloud(E, L.rise, foot, 12 * k, 1, { color = c }) end)
	cloud(E, L.rise, foot, 9 * k, 1.2, { color = Color3.fromHex("#b9e39a"), scale = 0.8 })
	E.light(foot * CF(0, 1.5, 0), { color = c, bright = 2.4 * k, range = 13, dur = 1, rise = 0.15 })
end
function R.revive(cf, p, E) -- somebody stands up again: light gathers in the floor, climbs, and breaks over their head
	local c, foot = AMBER, stand(cf) * CF(0, -2.8, 0)
	for i = 0, 2 do E.after(i * 0.16, function() E.ring(foot * CF(0, 0.2, 0), { r0 = 2.8, r1 = 1.1, dur = 0.75, width = 0.06, color = c, rise = 5.4, trans = 0.35 }) end) end
	E.beam(foot.Position, foot.Position + V3(0, 9, 0), { color = c, w0 = 3, w1 = 1.1, dur = 0.95, bright = 1.4, trans0 = 0.45, trans1 = 1 })
	for i = 0, 3 do E.after(i * 0.12, function() cloud(E, L.rise, foot, 13, 1.5 - i * 0.25, { color = c, scale = 1.15 }) end) end
	E.after(0.5, function() E.burst(L.glint, foot * CF(0, 5.6, 0), 10, { color = c, scale = 1.5 }) E.burst(L.mote, foot * CF(0, 5, 0), 18, { color = c }) end)
	E.light(foot * CF(0, 3, 0), { color = c, bright = 5, range = 20, dur = 1, rise = 0.3 })
end
function R.levelup(cf, p, E)
	local c = E.color(p.color) or AMBER
	E.burst(L.flash, cf, 1, { color = c, scale = 1.1 })
	for i = 0, 1 do E.after(i * 0.13, function() E.ring(stand(cf), { r0 = 0.3, r1 = 3.6 - i, dur = 0.6, width = 0.09, color = c, rise = 0.8, trans = 0.25 }) end) end
	cloud(E, L.rise, stand(cf), 28, 0.7, { color = c, scale = 1.1 })
	E.burst(L.glint, cf, 12, { color = c, scale = 1.6 })
	for i = 1, 5 do -- five seeds climb a spiral and burst
		local a = i / 5 * 2 * math.pi
		E.comet({ color = c, size = 0.13, dur = 0.75 + i * 0.05, life = 0.3, path = function(k)
			local b = a + k * 4.2
			return cf.Position + V3(math.cos(b) * (0.4 + k * 1.5), k * 4.6 - k * k * 1.2, math.sin(b) * (0.4 + k * 1.5))
		end, done = function(at) E.burst(L.glint, CF(at), 3, { color = c }) E.burst(L.mote, CF(at), 5, { color = c }) end })
	end
	E.light(cf, { color = c, bright = 5, range = 20, dur = 1.1 })
end
function R.magicTrail(cf, p, E, where)
	if typeof(where) ~= "Instance" then return R.sparkle(cf, p, E) end
	local c = E.color(p.color) or AMBER
	local ribbon, dust = E.trail(where, { color = c, width = p.width or 0.35, life = p.life or 0.4 }), E.stream(L.mote, where, 14, { color = c, scale = 0.7 })
	if p.time then task.delay(p.time, function() ribbon.stop() dust.stop() end) end
	return { stop = function() ribbon.stop() dust.stop() end, color = function(n) ribbon.color(E.color(n)) dust.color(E.color(n)) end }
end

-- ── the workshop ─────────────────────────────────────────────────────────────────────────────────────────────
function R.woodchips(cf, p, E) -- cf looks the way the chips fly
	local k = if p.small then 0.55 else 1
	E.bits("chip", B.chip, cf.Position, { n = 12 * k, dir = cf.LookVector + UP * 0.7, spread = 0.75, speed = { 7, 15 }, scale = 0.6 + 0.5 * k })
	E.bits("curl", B.curl, cf.Position, { n = 4 * k, dir = cf.LookVector + UP * 0.5, spread = 0.8, speed = { 4, 9 } })
	E.burst(L.scuff, out(cf), 3 * k, { color = Color3.fromHex("#d9bf94"), scale = 0.9 })
end
function R.chop(cf, p, E) -- the blade goes in: bark first, then pale wood, then the dust that was behind it
	local k = p.power or 1
	E.bits("bark", B.bark, cf.Position, { n = 7 * k, dir = cf.LookVector + UP * 0.45, spread = 0.8, speed = { 8, 18 } })
	E.bits("chip", B.chip, cf.Position, { n = 11 * k, dir = cf.LookVector + UP * 0.6, spread = 0.6, speed = { 9, 19 }, scale = 1.15 })
	E.burst(L.grit, out(cf), 10 * k, { color = Color3.fromHex("#c9a673") })
	cloud(E, L.scuff, out(cf), 9 * k, 0.35, { color = Color3.fromHex("#cdb48c"), scale = 1.5 })
end
function R.explodeWand(cf, p, E) -- it had one job
	local c, at = E.color(p.color) or Color3.fromHex("#ff9a4a"), stand(cf)
	E.burst(L.flash, cf, 2, { scale = 2.4 })
	E.burst(L.flash, cf, 1, { color = c, scale = 3.4 })
	E.burst(L.sparkAll, cf, 44, { color = c, scale = 1.35 })
	E.burst(L.sparkAll, cf, 16, { scale = 0.9 })
	cloud(E, L.tongue, at, 14, 0.7, { scale = 1.6 })
	E.bits("splinter", B.splinter, cf.Position, { n = 14, dir = UP, spread = 1.3, speed = { 9, 23 } })
	E.ring(at, { r0 = 0.4, r1 = 7.5, dur = 0.26, width = 0.13, color = c, trans = 0.45 })
	local floor = E.floor(cf.Position, 9)
	if floor then for i = 1, 4 do E.burst(L.dust, CF(cf.Position.X + (i % 2 - 0.5) * 2, floor + 0.3, cf.Position.Z + (i // 3 - 0.5) * 2), 3, { scale = 1.1 }) end end -- the bang lifts the dust off the boards
	E.after(0.05, function() cloud(E, L.sootPuff, at, 26, 0.9, { scale = 1.15 }) end)
	E.after(0.22, function() cloud(E, L.fleck, at * CF(0, 1, 0), 34, 1.1) cloud(E, L.smoke, at * CF(0, 1, 0), 18, 1.5, { scale = 1.1, color = Color3.fromHex("#5d5751") }) end)
	E.light(cf, { color = c:Lerp(Color3.new(1, 0.85, 0.6), 0.5), bright = 11, range = 34, dur = 0.65 })
	local n = 0
	local function fizz() -- and it goes on spitting for a bit
		n += 1
		E.burst(L.spark, at * CF((rnd() - 0.5) * 1.4, 0, (rnd() - 0.5) * 1.4), 4, { color = c, scale = 0.6 })
		if n < 6 then E.after(0.12 + rnd() * 0.3, fizz) end
	end
	E.after(0.5, fizz)
	E.stir(cf.Position, 1)
end
function R.soot(cf, p, E)
	local k = p.small and 0.5 or p.size or 1
	k = math.clamp(k, 0.4, 2)
	local c = E.color(p.color)
	cloud(E, L.sootPuff, cf, 11 * k, 0.3 * k, { scale = 0.35 + 0.4 * k })
	E.burst(L.fleck, cf, 14 * k)
	if c then E.burst(L.sparkAll, cf, 7 * k, { color = c, scale = 0.7 }) end
	E.light(cf, { color = c or AMBER, bright = 2.6 * k, range = 12, dur = 0.22 })
	E.after(0.3, function() E.burst(L.smoke, stand(cf), 3 * k, { scale = 0.45 }) end)
end
function R.wax(cf, p, E) -- the seal comes down
	E.bits("waxDrop", B.waxDrop, cf.Position + UP * 0.1, { n = 8, dir = UP * 0.7, spread = 1.1, speed = { 2, 5 }, color = E.color(p.color) })
	E.burst(L.steam, stand(cf), 2, { scale = 0.25 })
	E.ring(stand(cf) * CF(0, 0.06, 0), { r0 = 0.1, r1 = 0.8, dur = 0.3, width = 0.07, color = Color3.fromHex("#ffb27a"), trans = 0.3 })
	E.light(cf, { color = Color3.fromHex("#ff9a5a"), bright = 1.3, range = 7, dur = 0.4 })
end
function R.coin(cf, p, E) -- a short fountain that ends up in a purse
	local to = p.to
	E.bits("coin", B.coin, cf.Position, { n = p.n or 8, dir = UP * 1.4, spread = 0.8, speed = { 6, 11 }, to = typeof(to) == "Vector3" and to or nil, stagger = 0.35 })
	E.burst(L.glint, cf, 6, { color = Color3.fromHex("#ffdf8a"), scale = 0.8 })
	E.light(cf, { color = Color3.fromHex("#ffd27a"), bright = 1.4, range = 9, dur = 0.5 })
end
function R.confetti(cf, p, E)
	E.bits("paper", B.paper, cf.Position, { n = p.n or 40, dir = UP * 1.8 + cf.LookVector * 0.4, spread = 0.9, speed = { 10, 21 }, stagger = 0.12 })
	E.burst(L.glint, cf, 6, { scale = 1.2 })
	E.burst(L.scuff, stand(cf), 4, { color = Color3.fromHex("#e8dcc4") })
end
function R.bell(cf, p, E) -- the air itself rings
	for i = 0, 2 do E.after(i * 0.17, function() E.ring(stand(cf), { r0 = 0.4, r1 = 3.2 + i, dur = 0.8, width = 0.09, color = Color3.fromHex("#ffe2a0"), trans = 0.45 + i * 0.12 }) end) end
	E.burst(L.mote, cf, 8, { scale = 0.7 })
end

-- ── fire and smoke ───────────────────────────────────────────────────────────────────────────────────────────
local function lasting(p, default, parts) -- stops everything after p.time (nil = default; false = until told)
	local h = { stop = function() for _, x in parts do if x then x.stop() end end end }
	local t = if p.time == nil then default else p.time
	if t then task.delay(t, h.stop) end
	return h
end
R.lasting = lasting
function R.fire(cf, p, E, where)
	if p.tool == "candle" then -- the truth candle: one small steady flame held up beside a face
		local c = p.sour and Color3.fromHex("#7fb4ff") or Color3.fromHex("#ffc06a")
		return lasting(p, 2.4, { E.stream(L.root, stand(cf), 16, { color = c, scale = 0.3 }), E.stream(L.steam, stand(cf) * CF(0, 0.6, 0), 1.2, { scale = 0.18 }), E.light(cf, { color = c, bright = 1.7, range = 12, hold = true }) })
	end
	local k = p.size or 1
	local at = if typeof(where) == "Instance" then where else stand(cf)
	return lasting(p, 3, {
		E.stream(L.root, about(E, at, 0.34 * k), 34 * k, { scale = k, color = E.color(p.color) }), E.stream(L.tongue, about(E, at, 0.42 * k, 0.15 * k), 30 * k, { scale = k, color = E.color(p.color) }), E.stream(L.ember, about(E, at, 0.4 * k, 0.4), 6 * k),
		E.stream(L.smoke, function() local w = E.where(at) return w and CF(w.Position + UP * 1.9 * k) end, 2.6 * k, { scale = 0.65 * k }),
		E.light(cf * CF(0, 0.8 * k, 0), { color = E.color(p.color) or Color3.fromHex("#ff9a4a"), bright = 2.8 * math.sqrt(k), range = 15 + 7 * k, hold = true, follow = typeof(where) == "Instance" and where or nil }),
	})
end
function R.smoke(cf, p, E, where)
	local k, c = p.size or 1, E.color(p.color)
	if not p.time then
		cloud(E, L.smoke, stand(cf), 9 * k, 0.6 * k, { color = c, scale = k })
		return nil
	end
	return lasting(p, 2, { E.stream(L.smoke, if typeof(where) == "Instance" then where else stand(cf), 7 * k, { color = c, scale = k }) })
end
function R.embers(cf, p, E, where)
	if p.time == nil then return E.burst(L.ember, stand(cf), 16 * (p.size or 1), { color = E.color(p.color) }) end
	return lasting(p, 3, { E.stream(L.ember, if typeof(where) == "Instance" then where else stand(cf), 9 * (p.size or 1), { color = E.color(p.color) }) })
end
function R.breathFire(cf, p, E, where) -- along cf's look; a moving head is followed
	local turn = ANG(-math.pi / 2, 0, 0)
	local at = if typeof(where) == "Instance" or type(where) == "function" then where else cf
	local k = p.size or 1
	local function ahead(d) return function() local w = E.where(at) return w and w * CF(0, 0, -d * k) end end
	return lasting(p, 1.6, {
		E.stream(L.breathCore, at, 34, { turn = turn, scale = k }), E.stream(L.breath, at, 48, { turn = turn, scale = k }), E.stream(L.sparkAll, ahead(10), 26, { scale = 1.4 }), E.stream(L.ember, ahead(16), 16, { scale = 1.5 }),
		E.stream(L.smoke, ahead(20), 8, { scale = 1.7 * k, color = Color3.fromHex("#3a332e") }), E.light(cf, { color = Color3.fromHex("#ff8a34"), bright = 8, range = 46, hold = true, follow = ahead(9) }),
	})
end
function R.breathStorm(cf, p, E, where)
	local at = if typeof(where) == "Instance" or type(where) == "function" then where else cf
	local c, on, len = Color3.fromHex("#a9c8ff"), true, p.len or 36
	local h = lasting(p, 1.6, { E.stream(L.frost, at, 26, { turn = ANG(-math.pi / 2, 0, 0), scale = 2 }), E.light(cf, { color = c, bright = 6, range = 44, hold = true, follow = function() local w = E.where(at) return w and w * CF(0, 0, -9) end }), { stop = function() on = false end } })
	local function crack()
		local w = on and E.where(at)
		if not w then return end
		local tip = (w * CF((rnd() - 0.5) * 14, (rnd() - 0.5) * 9, -len * (0.7 + rnd() * 0.3))).Position
		E.bolt(w.Position, tip, { color = c, width = 0.5, dur = 0.2, forks = 2 })
		E.burst(L.sparkAll, CF(tip), 6, { color = c })
		E.after(0.05 + rnd() * 0.09, crack)
	end
	crack()
	return h
end
function R.lightning(cf, p, E) -- strikes cf from the clouds (or from p.from)
	local at = cf.Position
	local c = E.color(p.color) or Color3.fromHex("#c9dcff")
	local from = typeof(p.from) == "Vector3" and p.from or at + V3((rnd() - 0.5) * 40, 130, (rnd() - 0.5) * 40)
	E.bolt(from, at, { color = c, width = 1.3 * (p.size or 1), dur = 0.55, forks = 3 })
	E.burst(L.flash, cf, 2, { color = c, scale = 3 })
	E.burst(L.sparkAll, stand(cf), 30, { color = c, scale = 1.5 })
	E.burst(L.dust, stand(cf), 8, { scale = 1.2 })
	E.bits("clod", B.clod, at + UP * 0.3, { n = 8, dir = UP * 1.3, spread = 0.9, speed = { 9, 21 } })
	E.light(CF(at + UP * 6), { color = c, bright = 14, range = 60, dur = 0.5 })
	E.after(0.3, function() E.burst(L.smoke, stand(cf), 6, { scale = 0.7 }) end)
	E.sky(c, at)
	E.stir(at, 2)
end

-- ── the ground, the woods and the water ──────────────────────────────────────────────────────────────────────
function R.dust(cf, p, E)
	local k = math.clamp(p.size or (0.8 * (p.amount or 1)), 0.3, 4)
	local at = CF(cf.Position + UP * 0.25)
	cloud(E, L.dust, at, 12 * math.sqrt(k), 0.5 * k, { color = E.color(p.color), scale = 0.55 + 0.6 * k })
	E.burst(L.grit, at, 6 * k)
	if k > 1.6 then E.bits("clod", B.clod, at.Position, { n = 4 * k, dir = UP * 1.2, spread = 1, speed = { 8, 15 }, scale = 0.7 + 0.2 * k }) end
	if k > 2.4 then E.after(0.12, function() cloud(E, L.smoke, at, 16, 1.6 * k, { color = Color3.fromHex("#b3a084"), scale = 0.5 + k * 0.3 }) end) end
end
function R.footstepDust(cf, p, E) E.burst(L.scuff, CF(cf.Position + UP * 0.08), 2 + 2 * (p.amount or 0.5), { color = E.color(p.color), scale = 0.6 }) end
function R.leafburst(cf, p, E)
	local k = p.size or 1
	local dir = typeof(p.dir) == "Vector3" and p.dir.Magnitude > 0.01 and p.dir.Unit or nil
	E.bits("leaf", B.leaf, cf.Position, { n = 13 * k, dir = dir and dir * 1.5 + UP * 0.4 or UP * 0.9, spread = 0.9 + 0.12 * k, speed = if dir then { 14, 27 } else { 6, 13 + 2 * k }, color = E.color(p.color), stagger = dir and 0.8 or 0.1 })
	E.burst(L.scuff, stand(cf), 5 * k, { color = Color3.fromHex("#8b8257"), scale = 1.2 + 0.3 * k })
end
function R.feathers(cf, p, E)
	E.bits("feather", B.feather, cf.Position, { n = 12 * (p.size or 1), dir = UP, spread = 1, speed = { 5, 12 }, color = E.color(p.color) })
	E.burst(L.scuff, stand(cf), 5, { color = Color3.fromHex("#efe8da") })
end
function R.splash(cf, p, E)
	local k = p.size or 1
	local at = stand(cf)
	cloud(E, L.drop, at, 34 * k, 0.4 * k, { scale = 0.8 + 0.3 * k }) -- the crown
	E.after(0.09, function() E.burst(L.drop, at, 7 * k, { scale = 1.2 * k }) end) -- and the drop that jumps back up out of the middle
	E.burst(L.spray, at, 6 * k, { scale = k })
	for i = 0, 2 do E.after(i * 0.22, function() E.ring(at * CF(0, 0.06, 0), { r0 = 0.3, r1 = (2.6 + i * 1.5) * k, dur = 1.2, width = 0.045, color = Color3.fromHex("#cfe4ea"), trans = 0.62 + i * 0.1, glow = 0.3, bright = 1 }) end) end
end
function R.snow(cf, p, E, where)
	if p.time == nil then -- a lump comes down off a branch
		E.burst(L.frost, stand(cf), 7 * (p.size or 1), { scale = 0.8 })
		return E.burst(L.scuff, stand(cf), 7 * (p.size or 1), { color = Color3.fromHex("#f4f7fb"), scale = 1.2 })
	end
	return lasting(p, 6, { E.field(L.flake, where, 60 * (p.size or 1), { size = p.box or V3(70, 2, 70), lift = 20 }) })
end
function R.mist(cf, p, E, where)
	if p.time == nil then return E.burst(L.frost, stand(cf), 6 * (p.size or 1), { color = E.color(p.color), scale = 1.4 }) end
	return lasting(p, 6, { E.field(L.fog, where, 3.2 * (p.size or 1), { size = p.box or V3(60, 3, 60), color = E.color(p.color), scale = 0.8 }) })
end

-- ── the Hushed and the dead ──────────────────────────────────────────────────────────────────────────────────
function R.shadowBurst(cf, p, E) -- a hole in the light that closes
	local c, at = Color3.fromHex("#9a5fd0"), stand(cf)
	E.ring(at, { r0 = 3.6, r1 = 0.2, dur = 0.24, width = 0.1, color = c, ease = "in" })
	cloud(E, L.murk, at, 9, 0.8, { scale = 0.6 })
	E.after(0.2, function()
		cloud(E, L.murk, at, 24, 1.3, { scale = 1.1 })
		E.burst(L.murkGlow, at, 22)
		E.ring(at, { r0 = 0.3, r1 = 4.6, dur = 0.42, width = 0.08, color = c, trans = 0.4 })
		E.light(at, { color = c, bright = 3.4, range = 17, dur = 0.5 })
	end)
	E.after(0.55, function() E.burst(L.fleck, at, 12) end)
end
function R.curse(cf, p, E) -- it settles on the place: rings go down into the floor, and the cold comes up
	local c, at = Color3.fromHex("#8a4fc0"), stand(cf)
	for i = 0, 2 do E.after(i * 0.26, function() E.ring(at * CF(0, 4.4 - i * 0.4, 0), { r0 = 0.6, r1 = 3.4 + i, dur = 0.9, width = 0.07, color = c, rise = -4.2, trans = 0.2 }) end) end
	E.burst(L.murk, at * CF(0, 3.6, 0), 12)
	E.after(0.5, function() E.burst(L.murkGlow, at * CF(0, 0.4, 0), 16) cloud(E, L.wisp, at, 18, 2.6, { color = Color3.fromHex("#8f6ab8"), scale = 1.2 }) end)
	E.light(at * CF(0, 3, 0), { color = c, bright = 3, range = 20, dur = 1.5, rise = 0.3 })
end
function R.ghost(cf, p, E, where)
	local c = E.color(p.color) or Color3.fromHex("#b9d4f2")
	if p.time == nil then
		cloud(E, L.wisp, stand(cf), 16 * (p.size or 1), 1.1, { color = c })
		E.light(cf, { color = c, bright = 1.5, range = 14, dur = 1.6, rise = 0.5 })
		return nil
	end
	return lasting(p, 3, { E.stream(L.wisp, about(E, where, 0.8), 12 * (p.size or 1), { color = c }), E.light(cf, { color = c, bright = 1.2, range = 14, hold = true, follow = typeof(where) == "Instance" and where or nil }) })
end
return { list = R, layers = L, bits = B }
