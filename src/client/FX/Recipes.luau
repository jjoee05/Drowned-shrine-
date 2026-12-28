--!nonstrict
-- What every effect looks like. FX/Engine.luau does the work; this file is only taste. Owner: look.
-- R.name = function(E, cf, p, live)   cf = where, its LookVector = which way it goes; p = the caller's params (never nil); live(handle) keeps a handle for FX.play to give back.
-- Sizes are life size. p.size scales the whole thing, p.color tints it, p.small halves the amount, p.time holds the ones that can last.
-- Weight first: heavy bits fall fast and settle, dust hangs, light dies before smoke does. Nothing glows without a reason.
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SPARK, SMOKE, FIRE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/fire_main.dds"
local function out(cf) return cf * A(math.rad(-90), 0, 0) end -- +Y of the result = LookVector of cf
local function up(cf, y) return CF(cf.Position + V3(0, y or 0, 0)) end

-- ── layers ──────────────────────────────────────────────────────────────────────────────────────────────────────────
local L = {
	spark = { tex = SPARK, life = { 0.25, 0.6 }, size = { { 0, 0.22 }, { 1, 0 } }, speed = { 6, 16 }, spread = 40, acc = -26, drag = 2, tint = "hot", col = { "#fff3d0", "#ffb45e" }, glow = 1, bright = 3, squash = { { 0, 1.4 }, { 1, 0.2 } }, orient = "VelocityParallel" },
	glint = { tex = SPARK, life = { 0.5, 1.1 }, size = { { 0, 0 }, { 0.25, 0.3, 0.1 }, { 1, 0 } }, speed = { 0.4, 2 }, spread = 180, acc = 0.8, drag = 1.5, spin = { -90, 90 }, tint = "hot", col = { "#fff6da", "#ffd27a" }, glow = 1, bright = 2.4 },
	mote = { tex = SPARK, life = { 1.2, 2.4 }, size = { { 0, 0 }, { 0.2, 0.12, 0.05 }, { 1, 0 } }, speed = { 0.2, 1.1 }, spread = 180, acc = 0.6, drag = 1, tint = "flat", col = "#ffd9a0", glow = 1, bright = 1.6 },
	flash = { tex = SPARK, life = { 0.1, 0.16 }, size = { { 0, 1.4 }, { 1, 2.6 } }, trans = { { 0, 0.1 }, { 1, 1 } }, speed = { 0, 0 }, tint = "hot", col = "#fff0cc", glow = 1, bright = 3, z = 0.5 },
	dust = { tex = SMOKE, life = { 0.8, 1.7 }, size = { { 0, 0.5 }, { 0.3, 1.5, 0.3 }, { 1, 2.6, 0.5 } }, trans = { { 0, 1 }, { 0.08, 0.72 }, { 0.5, 0.86 }, { 1, 1 } }, speed = { 1, 5 }, spread = { 80, 80 }, acc = 0.4, drag = 3.4, spin = { -25, 25 }, tint = "flat", col = "#a8977f", lit = 1 },
	skirt = { tex = SMOKE, life = { 0.9, 1.9 }, size = { { 0, 0.8 }, { 1, 3.6, 0.6 } }, trans = { { 0, 1 }, { 0.06, 0.68 }, { 0.5, 0.86 }, { 1, 1 } }, speed = { 7, 15 }, spread = { 88, 88 }, acc = V3(0, -1, 0), drag = 4.5, spin = { -20, 20 }, tint = "flat", col = "#9c8b72", lit = 1 },
	puff = { tex = SMOKE, life = { 1.1, 2.2 }, size = { { 0, 0.5 }, { 0.4, 1.8, 0.3 }, { 1, 3, 0.6 } }, trans = { { 0, 1 }, { 0.07, 0.45 }, { 0.5, 0.75 }, { 1, 1 } }, speed = { 1.5, 5 }, spread = 60, acc = 1.6, drag = 2.2, spin = { -30, 30 }, tint = "deep", col = { "#8d857c", "#5a544e" }, lit = 0.9 },
	soot = { tex = SMOKE, life = { 0.9, 2 }, size = { { 0, 0.3 }, { 0.3, 1.2, 0.3 }, { 1, 2, 0.5 } }, trans = { { 0, 1 }, { 0.05, 0.15 }, { 0.5, 0.55 }, { 1, 1 } }, speed = { 2, 7 }, spread = 70, acc = 0.9, drag = 3, spin = { -40, 40 }, tint = "flat", col = "#1d1a18", lit = 1 },
	flame = { tex = FIRE, life = { 0.35, 0.75 }, size = { { 0, 0.7 }, { 0.3, 1, 0.2 }, { 1, 0.15 } }, trans = { { 0, 0.7 }, { 0.15, 0.2 }, { 0.7, 0.5 }, { 1, 1 } }, speed = { 2, 5 }, spread = 14, acc = 5, drag = 1, spin = { -60, 60 }, tint = "hot", col = { "#ffd98a", "#ff6a1e" }, glow = 0.9, bright = 2.2 },
	jet = { tex = FIRE, life = { 0.45, 0.8 }, size = { { 0, 0.8 }, { 0.5, 3.6, 0.6 }, { 1, 5, 1 } }, trans = { { 0, 0.6 }, { 0.1, 0.15 }, { 0.6, 0.55 }, { 1, 1 } }, speed = { 38, 52 }, spread = 7, acc = 6, drag = 0.8, spin = { -90, 90 }, tint = "hot", col = { "#fff0b8", "#ff5a14" }, glow = 0.95, bright = 2.6 },
	frost = { tex = SMOKE, life = { 0.5, 0.9 }, size = { { 0, 0.8 }, { 1, 5, 1 } }, trans = { { 0, 1 }, { 0.1, 0.45 }, { 1, 1 } }, speed = { 38, 52 }, spread = 7, drag = 0.8, tint = "flat", col = { "#dfe8ff", "#8fa8ff" }, glow = 0.7, bright = 1.6 },
	ember = { tex = SPARK, life = { 1, 2.4 }, size = { { 0, 0.1 }, { 0.5, 0.13, 0.05 }, { 1, 0 } }, speed = { 1, 4 }, spread = 35, acc = V3(0.6, 2.2, 0.2), drag = 0.8, spin = { -120, 120 }, tint = "hot", col = { "#ffe0a0", "#ff5a14" }, glow = 1, bright = 3 },
	drop = { tex = SPARK, life = { 0.4, 0.9 }, size = { { 0, 0.22 }, { 1, 0.1 } }, trans = { { 0, 0.25 }, { 0.8, 0.4 }, { 1, 1 } }, speed = { 8, 17 }, spread = 32, acc = -42, tint = "flat", col = "#cfe2ec", glow = 0.15, lit = 0.8, squash = { { 0, 1.6 }, { 1, 0.4 } }, orient = "VelocityParallel" },
	mist = { tex = SMOKE, life = { 3, 5.5 }, size = { { 0, 3 }, { 1, 8, 2 } }, trans = { { 0, 1 }, { 0.3, 0.86 }, { 0.7, 0.88 }, { 1, 1 } }, speed = { 0.4, 1.4 }, spread = { 88, 88 }, drag = 0.4, spin = { -8, 8 }, tint = "flat", col = "#b9c6d2", lit = 1 },
	snow = { tex = SPARK, life = { 3, 5 }, size = { { 0, 0.09, 0.03 }, { 1, 0.07 } }, trans = { { 0, 1 }, { 0.1, 0.1 }, { 0.9, 0.2 }, { 1, 1 } }, speed = { 1, 3 }, spread = 180, acc = V3(0.8, -2.4, 0.3), drag = 1, col = "#f4f8ff", lit = 0.7, glow = 0.2 },
	wisp = { tex = SMOKE, life = { 0.8, 1.6 }, size = { { 0, 0.6 }, { 0.5, 1.6, 0.3 }, { 1, 0.2 } }, trans = { { 0, 1 }, { 0.15, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }, speed = { 1, 4 }, spread = 180, acc = 1, drag = 2, spin = { -80, 80 }, tint = "deep", col = { "#7a4b9c", "#1a1220" }, lit = 0.3 },
}
-- ── solid bits ──────────────────────────────────────────────────────────────────────────────────────────────────────
local K = {
	chip = { size = { 0.3, 0.05, 0.12 }, mat = "Wood", col = { "#e0bd86", "#cda268", "#b98a52", "#8a6238" }, grav = 46, bounce = 0.28, life = { 1.6, 3 }, spin = 14 },
	curl = { size = { 0.26, 0.03, 0.09 }, mat = "Wood", col = { "#ecd0a0", "#dcb884" }, grav = 26, drag = 1.6, bounce = 0.1, flutter = 6, life = { 1.6, 2.8 }, spin = 10 },
	bark = { size = { 0.34, 0.09, 0.2 }, mat = "Wood", col = { "#4f3a28", "#5d4630" }, grav = 48, bounce = 0.2, life = { 1.6, 3 }, spin = 12 },
	coin = { size = { 0.24, 0.035, 0.24 }, shape = "Disc", mat = "Metal", col = { "#d9a648", "#e4b95c", "#c08f38" }, grav = 44, bounce = 0.42, life = { 0.9, 1.25 }, spin = 20 },
	leaf = { size = { 0.3, 0.02, 0.2 }, mat = "Fabric", col = { "#a8632a", "#c08a34", "#8c4a22", "#6f6a30" }, grav = 9, drag = 1.5, flutter = 3.2, bounce = 0, life = { 2.6, 4.5 }, spin = 6 },
	feather = { size = { 0.42, 0.02, 0.1 }, mat = "Fabric", col = { "#efe6d6", "#c9b9a0", "#8a7560" }, grav = 6, drag = 2, flutter = 1.7, bounce = 0, life = { 3, 5 }, spin = 4 },
	paper = { size = { 0.13, 0.015, 0.09 }, mat = "Fabric", col = { "#b8424e", "#d9a648", "#3d6f5a", "#f3e1b8", "#4a63a8" }, grav = 8, drag = 1.8, flutter = 2.6, bounce = 0, life = { 2.4, 4 }, spin = 12 },
	shard = { size = { 0.16, 0.03, 0.24 }, shape = "Wedge", mat = "Glass", col = { "#cfe2ff", "#a9c0f0" }, trans = 0.25, grav = 40, bounce = 0.3, life = { 0.9, 1.6 }, spin = 16 },
	clod = { size = { 0.2, 0.16, 0.18 }, mat = "Ground", col = { "#5a4632", "#6b543c", "#463626" }, grav = 50, bounce = 0.22, life = { 1.2, 2.2 }, spin = 10 },
}

local R = {}
local function n(p, k) return k * (if p.small then 0.45 else 1) * (p.amount and math.clamp(p.amount, 0.1, 3) or 1) end
local function sz(p) return math.clamp(p.size or 1, 0.2, 6) * (if p.small then 0.7 else 1) end
local HONEY, SICK, FROST = Color3.fromHex("#ffc48a"), Color3.fromHex("#7a4b9c"), Color3.fromHex("#8fa8ff")

function R.cast(E, cf, p)
	local c, w = E.color(p.color, HONEY), 0.6 + 0.8 * (p.power or p.m or 0.4)
	E.burst(L.flash, cf, 1, { color = c, scale = 0.55 * w * sz(p) })
	E.burst(L.spark, out(cf), n(p, 12 * w), { color = c, scale = w })
	E.burst(L.mote, cf, n(p, 6), { color = c })
	E.light(cf, { color = c, bright = 3 * w, range = 10 + 6 * w, dur = 0.22 })
end
function R.castHit(E, cf, p)
	local c, w = E.color(p.color, HONEY), 0.7 + 0.9 * (p.power or 0.4)
	E.burst(L.flash, cf, 1, { color = c, scale = w })
	E.burst(L.spark, out(cf), n(p, 22 * w), { color = c, scale = 1.1 * w })
	E.burst(L.puff, out(cf), n(p, 4 * w), { scale = 0.6 * w })
	E.ring(out(cf), { r0 = 0.2, r1 = 1.8 * w, dur = 0.28, width = 0.16, color = c })
	E.light(cf, { color = c, bright = 5 * w, range = 16, dur = 0.3 })
end
function R.ward(E, cf, p, live)
	local c = E.color(p.color, FROST)
	live(E.dome(p.follow or cf, { color = c, time = p.time or 0.7, size = V3(4.4, 5, 1.6) * sz(p) }))
	E.burst(L.glint, cf, n(p, 8), { color = c })
	E.light(cf, { color = c, bright = 2, range = 12, dur = 0.35, rise = 0.06 })
end
function R.wardBreak(E, cf, p)
	local c = E.color(p.color, FROST)
	E.bits("shard", K.shard, cf.Position, { n = n(p, 16), dir = -cf.LookVector, spread = 1.1, speed = { 6, 15 } })
	E.burst(L.glint, cf, n(p, 14), { color = c, scale = 1.3 })
	E.ring(out(cf), { r0 = 1.6, r1 = 3.8, dur = 0.35, width = 0.2, color = c })
	E.light(cf, { color = c, bright = 5, range = 18, dur = 0.35 })
end
function R.chop(E, cf, p)
	local w = 0.5 + (p.power or 0.6)
	E.bits("chip", K.chip, cf.Position, { n = n(p, 9 * w), dir = cf.LookVector + V3(0, 0.45, 0), spread = 0.55, speed = { 8, 17 * w }, scale = sz(p) })
	E.bits("bark", K.bark, cf.Position, { n = n(p, 4 * w), dir = cf.LookVector, spread = 0.7, speed = { 5, 11 }, scale = sz(p) })
	E.burst(L.dust, out(cf), n(p, 5 * w), { color = Color3.fromHex("#cdb48c"), scale = 0.55 * w })
end
function R.woodchips(E, cf, p)
	E.bits("chip", K.chip, cf.Position, { n = n(p, 8), dir = cf.LookVector + V3(0, 0.6, 0), spread = 0.7, speed = { 5, 12 }, scale = sz(p) * 0.8 })
	E.bits("curl", K.curl, cf.Position, { n = n(p, 5), dir = cf.LookVector + V3(0, 0.8, 0), spread = 0.6, speed = { 3, 8 }, scale = sz(p) })
end
function R.sparkle(E, cf, p, live)
	local c = p.color and E.color(p.color)
	E.burst(L.glint, cf, n(p, 14), { color = c, scale = sz(p) })
	if p.time then
		local h = E.stream(L.glint, p.follow or cf, 9, { color = c, scale = sz(p) })
		live(h)
		E.after(math.min(p.time, 30), h.stop)
	end
end
function R.explodeWand(E, cf, p)
	local c = E.color(p.color, Color3.fromHex("#ff9e42"))
	E.burst(L.flash, cf, 2, { color = c, scale = 2.2 * sz(p) })
	E.burst(L.spark, up(cf), n(p, 40), { color = c, scale = 1.6 })
	E.bits("chip", K.chip, cf.Position, { n = 14, dir = V3(0, 1, 0), spread = 1.1, speed = { 9, 20 }, color = "#3a2a1e" })
	E.light(cf, { color = c, bright = 9, range = 26, dur = 0.5 })
	E.ring(up(cf), { r0 = 0.3, r1 = 5, dur = 0.4, width = 0.35, color = c })
	E.after(0.07, function() E.burst(L.soot, up(cf), n(p, 14), { scale = 1.3 * sz(p) }) end)
	E.after(0.2, function() E.burst(L.ember, up(cf), n(p, 12)) end)
end
function R.soot(E, cf, p)
	E.burst(L.soot, up(cf), n(p, 12), { scale = 0.8 * sz(p) })
	E.burst(L.ember, up(cf), n(p, 3))
end
function R.smoke(E, cf, p, live)
	local c = p.color and E.color(p.color)
	E.burst(L.puff, up(cf), n(p, 9), { color = c, scale = sz(p) })
	if p.time then
		local h = E.stream(L.puff, p.follow or cf, 5, { color = c, scale = sz(p) })
		live(h)
		E.after(math.min(p.time, 60), h.stop)
	end
end
function R.coin(E, cf, p)
	E.bits("coin", K.coin, cf.Position, { n = p.n or 6, dir = V3(0, 1, 0), spread = 0.5, speed = { 6, 11 }, stagger = 0.25, to = typeof(p.to) == "Vector3" and p.to or nil })
	E.burst(L.glint, cf, 5, { color = Color3.fromHex("#ffd27a"), scale = 0.6 })
end
function R.levelup(E, cf, p)
	local c = E.color(p.color, HONEY)
	for i = 0, 2 do E.after(i * 0.13, function() E.ring(up(cf, -0.4), { r0 = 0.4, r1 = 2.4 + i, dur = 0.7, width = 0.18, rise = 2 + i, color = c:Lerp(HONEY, 0.5) }) end) end
	E.burst(L.glint, cf, n(p, 26), { color = c, scale = 1.3 })
	E.burst(L.mote, cf, n(p, 18), { color = HONEY, scale = 1.4 })
	E.light(cf, { color = c, bright = 5, range = 20, dur = 1, rise = 0.18 })
end
function R.wax(E, cf, p)
	local c = E.color(p.color, Color3.fromHex("#b3202e"))
	E.bits("clod", K.clod, cf.Position, { n = 5, dir = V3(0, 1, 0), spread = 0.8, speed = { 2, 4 }, color = c, scale = 0.3 })
	E.burst(L.puff, up(cf), n(p, 3), { scale = 0.3 })
	E.burst(L.mote, cf, n(p, 6), { color = HONEY, scale = 0.8 })
end
function R.confetti(E, cf, p)
	E.bits("paper", K.paper, cf.Position, { n = n(p, 34), dir = V3(0, 1, 0), spread = 0.7, speed = { 9, 18 }, scale = sz(p) })
	E.burst(L.puff, up(cf), n(p, 3), { scale = 0.6 })
end
function R.splash(E, cf, p)
	E.burst(L.drop, up(cf), n(p, 26), { color = p.color and E.color(p.color), scale = sz(p) })
	E.burst(L.mist, up(cf), n(p, 2), { scale = 0.25 * sz(p) })
	E.ring(up(cf, 0.05), { r0 = 0.2, r1 = 2.4 * sz(p), dur = 0.8, width = 0.1, color = Color3.fromHex("#cfe2ec"), glow = 0.1, bright = 1, trans = 0.45 })
end
function R.fire(E, cf, p, live)
	local c, k = p.color and E.color(p.color), sz(p)
	local spot = p.follow or up(cf)
	if p.sour then c = Color3.fromHex("#7fb4ff") end -- the truth candle burns blue for a lie
	local a, b = E.stream(L.flame, spot, 22, { color = c, scale = 0.7 * k }), E.stream(L.ember, spot, 5, { color = c, scale = k })
	local l = E.light(up(cf, 0.5), { color = c or Color3.fromHex("#ff9d52"), bright = 2.6, range = 12 + 5 * k, hold = true, dur = 0.4, follow = p.follow })
	local h = { stop = function()
		a.stop()
		b.stop()
		if l then l.stop() end
	end }
	live(h)
	E.after(math.min(p.time or 1.6, 120), h.stop)
end
local function breath(layer, colour)
	return function(E, cf, p, live)
		local c = p.color and E.color(p.color) or Color3.fromHex(colour)
		local spot = p.follow or cf
		local turn = A(math.rad(-90), 0, 0)
		local a = E.stream(layer, spot, 60, { color = p.color and c, scale = sz(p), turn = turn })
		local l = E.light(cf, { color = c, bright = 6, range = 34, hold = true, dur = 0.5, follow = p.follow })
		local h = { stop = function()
			a.stop()
			if l then l.stop() end
		end }
		live(h)
		E.after(math.min(p.time or 1.5, 12), h.stop)
	end
end
R.breathFire = breath(L.jet, "#ff7a2a")
R.breathStorm = breath(L.frost, "#9fb4ff")
function R.lightning(E, cf, p)
	local c = E.color(p.color, Color3.fromHex("#c4d2ff"))
	local to = cf.Position
	local from = if typeof(p.from) == "Vector3" then p.from else to + V3(math.random(-20, 20), 110, math.random(-20, 20))
	E.bolt(from, to, { color = c, width = 0.8 * sz(p), forks = 3 })
	E.light(up(cf, 3), { color = c, bright = 14, range = 60, dur = 0.5 })
	E.burst(L.spark, up(cf), n(p, 24), { color = c, scale = 1.6 })
	E.burst(L.skirt, up(cf), n(p, 6), { scale = 0.8 })
end
function R.dust(E, cf, p)
	local k = sz(p)
	E.burst(L.dust, up(cf, 0.1), n(p, 7 + 3 * k), { color = p.color and E.color(p.color), scale = k })
	if k >= 2 then -- something heavy landed: the ground jumps
		E.burst(L.skirt, up(cf, 0.2), n(p, 12), { scale = k * 0.6 })
		E.bits("clod", K.clod, cf.Position + V3(0, 0.3, 0), { n = 10, dir = V3(0, 1, 0), spread = 0.8, speed = { 9, 20 }, scale = k * 0.6 })
	end
end
function R.footstepDust(E, cf, p) E.burst(L.dust, up(cf, 0.05), n(p, 3), { color = p.color and E.color(p.color), scale = 0.32 }) end
function R.snow(E, cf, p, live)
	E.burst(L.snow, up(cf), n(p, 24), { scale = sz(p) })
	if p.time then
		local h = E.stream(L.snow, p.follow or cf, 24, { scale = sz(p) })
		live(h)
		E.after(math.min(p.time, 120), h.stop)
	end
end
function R.leafburst(E, cf, p)
	local d = if typeof(p.dir) == "Vector3" then p.dir + V3(0, 0.7, 0) else V3(0, 1, 0)
	E.bits("leaf", K.leaf, cf.Position, { n = n(p, 12 + 8 * sz(p)), dir = d, spread = 1, speed = { 5, 8 + 5 * sz(p) }, color = p.color, stagger = 0.15 })
	E.burst(L.dust, up(cf), n(p, 4), { scale = 0.7 * sz(p) })
end
function R.feathers(E, cf, p) E.bits("feather", K.feather, cf.Position, { n = n(p, 14), dir = V3(0, 1, 0), spread = 0.9, speed = { 4, 10 }, color = p.color, scale = sz(p), stagger = 0.1 }) end
function R.glowrune(E, cf, p)
	local c = E.color(p.color, HONEY)
	E.ring(out(cf), { r0 = 1, r1 = 0.35, dur = 0.7, width = 0.09, color = c })
	E.burst(L.mote, cf, n(p, 9), { color = c })
	E.light(cf, { color = c, bright = 2.4, range = 9, dur = 0.8, rise = 0.15 })
end
function R.heal(E, cf, p)
	local c = E.color(p.color, Color3.fromHex("#bfe0a0"))
	E.burst(L.glint, up(cf, 0.5), n(p, 16), { color = c })
	E.ring(up(cf, -1), { r0 = 1.8, r1 = 0.9, dur = 0.9, width = 0.14, rise = 3.4, color = c })
	E.light(up(cf, 1), { color = c, bright = 2.4, range = 12, dur = 0.8, rise = 0.2 })
end
function R.revive(E, cf, p)
	R.heal(E, cf, p)
	E.after(0.25, function() R.levelup(E, cf, { color = p.color or "#ffe2a8" }) end)
end
function R.ghost(E, cf, p) E.burst(L.wisp, cf, n(p, 9), { color = E.color(p.color, Color3.fromHex("#b9d2dc")), scale = sz(p) }) end
function R.curse(E, cf, p)
	E.burst(L.wisp, cf, n(p, 18), { color = SICK, scale = 1.2 * sz(p) })
	E.ring(up(cf), { r0 = 3.4 * sz(p), r1 = 0.2, dur = 0.6, width = 0.2, color = SICK, ease = "in", glow = 0.4 })
	E.light(cf, { color = SICK, bright = 3, range = 14, dur = 0.6, rise = 0.3 })
end
function R.shadowBurst(E, cf, p)
	E.burst(L.wisp, cf, n(p, 22), { color = E.color(p.color, Color3.fromHex("#4a3a58")), scale = 1.5 * sz(p) })
	E.burst(L.soot, up(cf), n(p, 8), { scale = 0.9 * sz(p) })
	E.light(cf, { color = SICK, bright = 2.4, range = 12, dur = 0.35 })
end
function R.mist(E, cf, p, live)
	E.burst(L.mist, up(cf), n(p, 6), { color = p.color and E.color(p.color), scale = sz(p) })
	if p.time then
		local h = E.stream(L.mist, p.follow or cf, 2, { color = p.color and E.color(p.color), scale = sz(p) })
		live(h)
		E.after(math.min(p.time, 300), h.stop)
	end
end
function R.embers(E, cf, p, live)
	E.burst(L.ember, up(cf), n(p, 14), { color = p.color and E.color(p.color), scale = sz(p) })
	if p.time then
		local h = E.stream(L.ember, p.follow or cf, 8, { color = p.color and E.color(p.color), scale = sz(p) })
		live(h)
		E.after(math.min(p.time, 300), h.stop)
	end
end
function R.ringPulse(E, cf, p)
	local c = E.color(p.color, HONEY)
	E.ring(up(cf, 0.1), { r0 = 0.3, r1 = 6 * sz(p), dur = 0.6, width = 0.3, color = c })
	E.light(up(cf, 1), { color = c, bright = 2, range = 14, dur = 0.4 })
end
function R.bell(E, cf, p) -- sound you can see: two thin rings, the second fainter
	local c = E.color(p.color, Color3.fromHex("#e4b95c"))
	E.ring(up(cf, 0.2), { r0 = 0.2, r1 = 2.2 * sz(p), dur = 0.5, width = 0.07, color = c, trans = 0.35 })
	E.after(0.14, function() E.ring(up(cf, 0.2), { r0 = 0.2, r1 = 3 * sz(p), dur = 0.6, width = 0.05, color = c, trans = 0.6 }) end)
	E.burst(L.glint, up(cf, 0.2), 3, { color = c, scale = 0.6 })
end
function R.magicTrail(E, _, p, live) -- where = the Instance to follow
	local at = p.follow
	if typeof(at) ~= "Instance" then return end
	local h = E.trail(at, { color = E.color(p.color, HONEY), width = p.width, life = p.life })
	live(h)
	if p.time then E.after(p.time, h.stop) end
end
return { list = R, layers = L, kinds = K }
