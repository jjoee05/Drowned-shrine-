--!nonstrict
-- FLICK on screen: rings of light close on the tip in the core's rhythm; every flick shakes the shelf a little harder. Owner: panels. Maths: FlickSim.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./FlickSim")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local TY, R0, R1 = 300, 62, 330 -- tip height, touching radius, far radius
return function(area, p, kit)
	local W = p.w
	local TX = W / 2
	local sim = Sim.new({ core = p.core, tier = p.tier, assist = p.assist, skill = p.skill })
	local col = Theme.hex(p.core ~= "none" and Draw.mat(p.core).color or "#ffc48a")
	local V = { sim = sim, name = "Flick", say = sim.beat.say, teach = { icon = "press", text = "Flick when the ring touches the tip", touch = "Tap when the ring touches the tip" } }
	-- a shelf of things that will wish you had been gentler
	local shelf = Theme.wood(area, W / 2 - 800, 640, 1600, 34, { tone = "oak", z = 2, nails = false })
	shelf.Name = "Shelf"
	local jars = {}
	local r = Theme.rng(21)
	for i = 1, 9 do
		if i ~= 5 then
			local x, h, w = W / 2 - 900 + i * 180, r(60, 118), r(44, 74)
			local j = box(area, x, 640, w, h, { anchor = { 0.5, 1 }, z = 3 })
			local jc = ({ C.bottle, C.velvet, C.night, C.brass, Theme.hex("#7c5a2e") })[i % 5 + 1]
			box(j, 0, h * 0.24, w, h * 0.76, { grad = { Theme.shade(jc, 1.5), jc, Theme.shade(jc, 0.45) }, gradRot = 0, corner = 12, stroke = 2, strokeColor = C.shadow, strokeTrans = 0.4 })
			box(j, w * 0.3, 0, w * 0.4, h * 0.3, { grad = { C.honey, C.oak }, gradRot = 0, corner = 4 })
			box(j, w * 0.16, h * 0.34, 6, h * 0.4, { color = C.white, trans = 0.6, corner = 0.5, z = 2 })
			table.insert(jars, { f = j, x = x, v = 0, y = 0, a = r(0.6, 1.4) })
		end
	end
	local halos = {}
	for i = 1, 6 do halos[i] = box(area, TX, TY, 100, 100, { color = col, trans = 1, corner = 0.5, anchor = { 0.5, 0.5 }, z = 2 }) end
	local mark = box(area, TX, TY, R0 * 2, R0 * 2, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 9, strokeColor = C.brass, z = 6 })
	box(mark, 0, 0, R0 * 2, R0 * 2, { corner = 0.5, stroke = 2, strokeColor = C.white, strokeTrans = 0.3 })
	local pivot = box(area, TX, TY + 420, 1, 1, { z = 7, name = "Swing" })
	local arm = box(pivot, 0, 0, 1, 1, { rot = 0 })
	Draw.wand(arm, 0, -210, 420, { wood = p.wood, core = p.core, handle = p.handle, rune = p.rune, pattern = p.pattern, id = p.id }, { rot = -90, thick = 46 })
	local pool = {}
	for i = 1, 5 do
		local f = box(area, TX, TY, 10, 10, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 10, strokeColor = col, z = 5 })
		pool[i] = { f = f, s = f:FindFirstChildOfClass("UIStroke") }
	end
	local set = Theme.meter(area, 54, 520, 300, 44, { color = col, z = 20 })
	text(area, "Resonance", 54, 470, 300, 46, { font = F.head, size = 36, color = C.honey, align = "c", z = 20 })
	kit.actionButton("Flick", W - 300, 420, 210, 108, function() V.press() end, true)
	local side, ang, angV, pow = 1, 0, 0, 0
	function V.press() V.pressed = true end
	function V.feed(inp)
		inp.press = V.pressed == true
		V.pressed = false
	end
	V.stepWith = function(dt, inp) return sim:step(dt, inp.press) end
	function V.event(e)
		if e.kind == "hit" then
			side = -side
			angV = side * (if e.big then 900 else 420 + 240 * sim.power)
			local words = { perfect = "Perfect", good = "Good", ok = if e.off < 0 then "A little early" else "A little late" }
			kit.praise(if e.big and e.grade == "perfect" then "Magnificent" else words[e.grade], if e.n >= 2 then e.n else nil, TX + 150, 40, if e.grade == "ok" then C.honey else nil)
			Theme.sound("whoosh", { pitch = 0.9 + sim.power * 0.4 })
			Theme.sound(if e.grade == "perfect" then "perfect" else "combo", { pitch = 0.8 + e.i * 0.06 })
			kit.motes:burst("spark", TX, TY, if e.grade == "perfect" then 22 else 10, { color = Theme.shade(col, 1.3), speed = 0.7 + sim.power * 0.7 })
			kit.rumble(0.2 + sim.power * 0.5, if e.grade == "perfect" then 0.6 else 0.3, 0.1)
			mark.Size = UDim2.fromOffset(R0 * 2.7, R0 * 2.7)
			Theme.tween(mark, 0.3, { Size = UDim2.fromOffset(R0 * 2, R0 * 2) }, Enum.EasingStyle.Back)
			for _, j in jars do j.v = -(120 + 420 * sim.power) * j.a end
			if sim.power > 0.6 then kit.shake(6 + sim.power * 8, 0.2) end
			if e.big then
				kit.flash(Theme.shade(col, 1.4), 0.75)
				kit.shake(24, 0.5)
			end
		elseif e.kind == "miss" then
			kit.praise(if e.big then "Oh no" else "Missed", nil, TX + 150, 40, C.honey)
			Theme.sound("bad", { vol = 0.6 })
			angV = side * 120
		elseif e.kind == "stray" then
			Theme.sound("whoosh", { vol = 0.5, pitch = 0.7 })
			kit.praise("Too soon", nil, TX + 150, 40, C.honey)
			angV = side * 150
		elseif e.kind == "last" then
			kit.shout("And let go…", C.ink)
			kit.dim(0.35)
		end
	end
	function V.pointer(_, _, _) return {} end
	function V.axis(x, y) return {} end
	function V.progress() return math.min(1, (sim.i - 1) / #sim.beats) end
	function V.render(dt)
		pow += (sim.power - pow) * math.min(1, dt * 6)
		local n = 0
		for _, q in sim:rings() do
			n += 1
			local e = pool[n]
			if e then
				local rr = R0 + math.max(q.k, -0.25) * (R1 - R0) * (if q.big then 1.25 else 1)
				e.f.Visible = true
				e.f.Size = UDim2.fromOffset(rr * 2, rr * 2)
				e.s.Color = if q.fake then Theme.hex("#7fa4ff") elseif q.big then C.brassLight else Theme.shade(col, 1.25)
				e.s.Thickness = if q.big then 16 else 9
				e.s.Transparency = 1 - math.clamp(q.alpha, 0, 1) * (if q.k < 0 then 0.35 else 0.95)
			end
		end
		for i = n + 1, #pool do pool[i].f.Visible = false end
		-- the wand swings and rings on
		angV += (-ang * 190 - angV * 7) * dt
		ang += angV * dt
		arm.Rotation = ang + math.sin(sim.t * 50) * pow * 1.4
		for i, h in halos do
			local s = 70 + i * 74 * (0.35 + pow) + math.sin(sim.t * 6 - i) * 14
			h.Size = UDim2.fromOffset(s, s)
			h.BackgroundTransparency = 1 - math.max(0, pow * 0.2 - i * 0.018)
		end
		for _, j in jars do
			j.v += 2100 * dt
			j.y += j.v * dt
			if j.y > 0 then
				if j.v > 160 then Theme.sound("glass", { vol = 0.14, pitch = j.a }) end
				j.y, j.v = 0, 0
			end
			j.f.Position = UDim2.fromOffset(j.x + math.sin(sim.t * 47 + j.x) * pow * 3, 640 + j.y)
			j.f.Rotation = j.y * 0.12 * (if j.a > 1 then 1 else -1)
		end
		set(pow, true)
	end
	function V.stop() end
	return V
end
