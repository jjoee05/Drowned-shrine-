--!nonstrict
-- CORE on screen: looking down the bore while something alive goes in. Owner: panels. Maths: CoreSim.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./CoreSim")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local CY, R, RINGS, LINKS = 366, 352, 10, 16
return function(area, p, kit)
	local W = p.w
	local CX = W / 2
	local sim = Sim.new({ core = p.core, tier = p.tier, seed = p.seed, assist = p.assist, skill = p.skill })
	local mat, wood = Draw.mat(p.core), Draw.mat(p.wood)
	local col, wcol = Theme.hex(mat.color or "#ffffff"), Theme.hex(wood.color or "#ab8054")
	local V = { sim = sim, name = "Core", say = sim.mood.say, teach = { icon = "circle", text = "Pull against it: keep the core in the middle", touch = "Drag away from the wall. Tap Pinch when it winds up", second = if sim.mood.surge > 0 then "Pinch when it winds up" else nil } }
	-- end grain of the wand, then the bore
	local face = box(area, CX, CY, R * 2 + 120, R * 2 + 120, { grad = { Theme.shade(wcol, 1.2), Theme.shade(wcol, 0.8), Theme.shade(wcol, 0.45) }, gradRot = 60, corner = 0.5, anchor = { 0.5, 0.5 }, z = 1 })
	Theme.stroke(face, 6, Theme.shade(wcol, 0.3), 0.1)
	for i = 1, 4 do box(face, R + 60, R + 60, (R + 60) * 2 - i * 25, (R + 60) * 2 - i * 25, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 2, strokeColor = Theme.shade(wcol, 0.42), strokeTrans = 0.45 }) end
	local rings = {}
	for j = 1, RINGS do
		local f = box(area, CX, CY, R * 2, R * 2, { color = wcol, corner = 0.5, anchor = { 0.5, 0.5 }, z = 1 + j })
		rings[j] = { f = f, s = Theme.stroke(f, 3, C.shadow, 0.5) }
	end
	local aura = box(area, CX, CY, 10, 10, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 5, strokeColor = C.brassLight, z = 14 })
	local auraS = aura:FindFirstChildOfClass("UIStroke")
	local rim = box(area, CX, CY, R * 2, R * 2, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 12, strokeColor = Theme.hex("#e0452c"), strokeTrans = 1, z = 15 })
	local rimS = rim:FindFirstChildOfClass("UIStroke")
	-- the core: a living thread from your fingers to its head
	local links, pts = {}, {}
	local stringy = sim.kind == "none"
	for i = 1, LINKS do
		pts[i] = { CX, CY + i * 24 }
		local w = 7 + i * 1.9
		local f = box(area, 0, 0, 10, w, { grad = { Theme.shade(col, 1.35), col, Theme.shade(col, 0.55) }, corner = 0.5, anchor = { 0.5, 0.5 }, z = 16 })
		links[i] = { f = f, w = w }
	end
	local barbs = {} -- a feather's vanes, a whisker's bristles, a dragon's sparks: silhouettes that tell them apart
	local kindB = ({ feather = { 34, 5, 60 }, whisker = { 26, 3, 80 }, phoenix = { 40, 9, 38 }, serpent = { 22, 14, 90 }, dragon_cinder = { 24, 7, 55 }, dragon_tempest = { 30, 3, 120 } })[sim.kind]
	if kindB then for i = 3, LINKS - 2 do for s = -1, 1, 2 do
		table.insert(barbs, { i = i, s = s, f = box(area, 0, 0, kindB[1] * (0.6 + i * 0.05), kindB[2], { color = Theme.shade(col, if s < 0 then 1.2 else 0.75), corner = 0.5, anchor = { 0.5, 0.5 }, z = 15 }), a = math.rad(kindB[3]) * s, off = kindB[1] * 0.42 })
	end end end
	local glow = {}
	for i = 1, 3 do glow[i] = box(area, CX, CY, 50 + i * 46, 50 + i * 46, { color = col, trans = 0.72 + i * 0.07, corner = 0.5, anchor = { 0.5, 0.5 }, z = 16 }) end
	local head = box(area, CX, CY, 56, 56, { grad = { C.white, Theme.shade(col, 1.25), Theme.shade(col, 0.7) }, gradRot = 60, corner = 0.5, anchor = { 0.5, 0.5 }, z = 18, name = "Head" })
	Theme.stroke(head, 3, Theme.shade(col, 0.35), 0.15)
	local eyes = {}
	if not stringy and sim.kind ~= "feather" then for i = -1, 1, 2 do eyes[#eyes + 1] = box(head, 28 + i * 11, 26, 8, 12, { color = C.shadow, corner = 0.5, anchor = { 0.5, 0.5 }, rot = i * -14 }) end end
	local warn = box(area, CX, CY, 120, 120, { anchor = { 0.5, 0.5 }, z = 20, name = "Warn" })
	Theme.waxSeal(warn, 60, 60, 104, { letter = "!", color = Theme.hex("#c4381c") })
	warn.Visible = false
	local wedge = box(area, CX, CY, 130, 26, { grad = { Theme.hex("#ffb27a"), Theme.hex("#e0452c") }, gradRot = 0, corner = 0.5, anchor = { 0.5, 0.5 }, z = 13 })
	wedge.Visible = false
	-- tongs meter
	local set = Theme.meter(area, W - 330, 560, 270, 44, { color = C.bottle, z = 20 })
	text(area, "Grip", W - 330, 606, 270, 44, { font = F.head, size = 32, color = C.honey, align = "c", z = 20 })
	kit.actionButton("Pinch", W - 300, 420, 210, 108, function() V.pinch = true end)
	local loop = Theme.sound("core", { loop = true })
	local travel, wob, lean = 0, 0, { 0, 0 }
	local r = Theme.rng(8)
	function V.event(e)
		if e.kind == "combo" then
			kit.praise(if e.n >= 5 then "Good as gold" elseif e.n >= 3 then "Easy now" else "Steady", e.n, CX + 330, 70)
			Theme.sound("combo", { pitch = 0.9 + math.min(e.n, 10) * 0.05 })
		elseif e.kind == "wall" then
			Theme.sound("wall")
			kit.shake(10 + 16 * e.hard, 0.3)
			kit.rumble(0.7 * e.hard + 0.2, 0.5, 0.2)
			rimS.Transparency = 0.1
			Theme.tween(rimS, 0.5, { Transparency = 1 })
			kit.motes:burst("splinter", CX + sim.px * R, CY - sim.py * R, math.floor(6 + 10 * e.hard), {})
			if sim.hits % 3 == 1 then kit.shout(({ "It bit the wall", "Mind the sides", "Out it comes again" })[math.floor(sim.hits / 3) % 3 + 1], C.inkRed) end
		elseif e.kind == "near" then
			kit.shout("Close", C.inkGreen)
			Theme.sound("whoosh", { vol = 0.5 })
		elseif e.kind == "wind" then
			Theme.sound("knot", { pitch = 1.4, vol = 0.6 })
			kit.rumble(0.15, 0.7, 0.25)
		elseif e.kind == "surge" then
			Theme.sound("whoosh", { pitch = 0.7 })
			if sim.kind == "dragon_tempest" then kit.flash(Theme.hex("#cfe0ff"), 0.35) end
		elseif e.kind == "caught" then
			Theme.sound("perfect")
			kit.shout("Caught it!", C.inkGreen)
			kit.motes:burst("spark", CX + sim.px * R, CY - sim.py * R, 20, { color = Theme.shade(col, 1.3) })
			kit.rumble(0.4, 0.2, 0.12)
			Theme.pop(head, 1.6)
		elseif e.kind == "pinch" then
			Theme.sound("press", { vol = 0.6, pitch = 0.8 })
			Theme.pop(head, 0.7)
		elseif e.kind == "done" then
			Theme.sound(if sim.failed then "fail" else "spark")
			if not sim.failed then kit.flash(Theme.shade(col, 1.3), 0.5) end
		end
	end
	V.noTouchPress = true -- on glass only the Pinch button pinches
	function V.pointer(px, py, down, mouse)
		if not down and not mouse then return { x = 0, y = 0 } end
		local dx, dy = (px - CX) / (R * 0.75), (CY - py) / (R * 0.75)
		local l = math.sqrt(dx * dx + dy * dy)
		if l > 1.9 then return { x = 0, y = 0 } end -- a finger on a button is not a pull
		if l > 1 then dx, dy = dx / l, dy / l end
		return { x = dx, y = dy }
	end
	function V.axis(x, y) return { x = x, y = y } end
	function V.press() V.pinch = true end
	function V.feed(inp)
		inp.pinch = V.pinch == true
		V.pinch = false
		lean = { inp.x or 0, inp.y or 0 }
	end
	function V.progress() return sim.depth end
	function V.render(dt)
		local t = sim.t
		travel += dt * (sim.speed or 0.4) * 3.4 * (if sim.done then 2.5 else 1)
		local frac, base = travel % 1, math.floor(travel)
		local dark = if sim.kind == "dragon_pale" then 0.55 else 1
		for j = 1, RINGS do -- j = 1 is the nearest
			local z = (j - frac) / RINGS
			local rr = if j == 1 then R * 1.02 else R / (1 + math.max(0, z) * 7)
			local lit = (1 - z) ^ 1.6 * dark
			local q = rings[j]
			local k = 1 - rr / R
			local px, py = CX + sim.px * R * 0.1 * k * -1, CY + sim.py * R * 0.1 * k
			q.f.Position = UDim2.fromOffset(px, py)
			q.f.Size = UDim2.fromOffset(rr * 2, rr * 2)
			q.f.BackgroundColor3 = Theme.shade(wcol, math.clamp(0.16 + lit * (if (j + base) % 2 == 0 then 0.62 else 0.5), 0.05, 1))
			q.s.Transparency = 0.35 + z * 0.5
		end
		local hx, hy = CX + sim.px * R * 0.92, CY - sim.py * R * 0.92
		wob += dt * (7 + (sim.wind or 0) * 30)
		pts[1][1], pts[1][2] = hx, hy
		local ax, ay = CX + lean[1] * 150, CY + R + 130 - lean[2] * 40 -- your hand
		for i = 2, LINKS do
			local u = i / LINKS
			local tx, ty = hx + (ax - hx) * u ^ 1.25, hy + (ay - hy) * u
			local sway = math.sin(wob - i * 0.75) * (26 + 34 * (1 - (sim.q or 0.5))) * math.sin(u * math.pi) * (if sim.held > 0 then 0.25 else 1)
			local a = math.min(1, dt * (20 - i * 0.6))
			pts[i][1] += (tx + sway - pts[i][1]) * a
			pts[i][2] += (ty + math.cos(wob * 0.7 - i) * 6 - pts[i][2]) * a
		end
		for i = 1, LINKS - 1 do
			local a, b = pts[i], pts[i + 1]
			local dx, dy = b[1] - a[1], b[2] - a[2]
			local l = math.sqrt(dx * dx + dy * dy)
			links[i].f.Position = UDim2.fromOffset((a[1] + b[1]) / 2, (a[2] + b[2]) / 2)
			links[i].f.Size = UDim2.fromOffset(l + links[i].w * 0.9, links[i].w)
			links[i].f.Rotation = math.deg(math.atan2(dy, dx))
			links[i].ang = math.atan2(dy, dx)
		end
		links[LINKS].f.Visible = false
		for _, b in barbs do
			local a = links[b.i].ang + b.a
			b.f.Position = UDim2.fromOffset(pts[b.i][1] + math.cos(a) * b.off, pts[b.i][2] + math.sin(a) * b.off)
			b.f.Rotation = math.deg(a)
		end
		local pulse = 1 + 0.12 * math.sin(t * 5) + (if sim.kind == "phoenix" then sim.breath * 0.5 else 0)
		head.Position = UDim2.fromOffset(hx + math.sin(t * 60) * (sim.wind or 0) * 6, hy)
		for i, g in glow do
			g.Position = UDim2.fromOffset(hx, hy)
			g.Size = UDim2.fromOffset((50 + i * 46) * pulse, (50 + i * 46) * pulse)
		end
		for i, e in eyes do e.Position = UDim2.fromOffset(28 + (i * 2 - 3) * 11 + math.clamp(sim.vx * 3, -6, 6), 26 - math.clamp(sim.vy * 3, -6, 6)) end
		local inMid = (sim.rad or 0) < 0.27
		local ar = R * 2 * 0.27 * 0.92 + 56
		aura.Size = UDim2.fromOffset(ar, ar)
		auraS.Color = if inMid then C.brassLight else C.honey
		auraS.Transparency = if inMid then 0.1 + 0.15 * math.sin(t * 8) else 0.6
		local w = sim.wind or 0
		wedge.Visible = w > 0 and sim.sdx ~= nil
		warn.Visible = w > 0
		if w > 0 then
			local a = math.atan2(-sim.sdy, sim.sdx)
			wedge.Position = UDim2.fromOffset(hx + math.cos(a) * (60 + w * 46), hy + math.sin(a) * (60 + w * 46))
			wedge.Size = UDim2.fromOffset(40 + w * 110, 16 + w * 18)
			wedge.Rotation = math.deg(a)
			warn.Position = UDim2.fromOffset(CX + (if sim.sdx > 0 then -1 else 1) * (R + 118), CY - 150)
			warn.Rotation = math.sin(t * 40) * 9 * w
		end
		set(sim.grip, true, if sim.grip < 0.34 then Theme.hex("#a32a20") else C.bottle)
		if r() < dt * 14 then kit.motes:burst("ember", hx, hy, 1, { color = Theme.shade(col, 1.2) }) end
	end
	function V.stop() if loop then loop:stop(0.3) end end
	return V
end
