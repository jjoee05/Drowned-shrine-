--!nonstrict
-- CARVE on screen: the blank spins past a chisel, your line becomes the wand's real outline. Owner: panels. Maths: CarveSim.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./CarveSim")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local SX, CY, R, CELL, LONG = 520, 372, 236, 24, 5200 -- chisel x, axis y, stock radius, slice width, wand length in px
return function(area, p, kit)
	local W = p.w
	local sim = Sim.new({ wood = p.wood, tier = p.tier, seed = p.seed, assist = p.assist, skill = p.skill })
	local mat = Draw.mat(p.wood)
	local col = Theme.hex(mat.color or "#ab8054")
	local bark = Theme.shade(col, 0.62)
	local V = { sim = sim, name = "Carve", say = sim.trick.say, teach = { icon = "updown", text = "Keep the chisel on the chalk line", touch = "Slide a finger up and down: keep the chisel on the chalk line" } }
	local bed = box(area, 0, CY - 300, W, 600, { grad = { Theme.hex("#1c1009"), Theme.hex("#2b190e"), Theme.hex("#120a05") }, z = 1, name = "Bed", clip = true })
	for i = 0, 1 do -- lathe rails
		Theme.brass(bed, -10, 30 + i * 516, W + 20, 22, { dull = true, screws = false, corner = 3, z = 1 })
	end
	local track = box(bed, 0, 0, W, 600, { z = 3, name = "Track" })
	local cy = 300
	local M = math.ceil(W / CELL) + 3
	local slots = {}
	local gCut, gRaw, gPaper = { Theme.shade(col, 1.4), Theme.shade(col, 1.02), Theme.shade(col, 0.42) }, { Theme.shade(bark, 1.25), bark, Theme.shade(bark, 0.38) }, { C.paperLight, Theme.hex("#e8dcc0"), Theme.hex("#8d7f64") }
	for i = 1, M do
		local f = box(track, 0, cy, CELL + 1, R * 2, { grad = gRaw, anchor = { 0, 0.5 }, z = 2, name = "Slice" })
		local up = box(track, 0, 0, CELL * 0.66, 5, { color = C.white, corner = 0.5, anchor = { 0.5, 0.5 }, z = 6 })
		local dn = box(track, 0, 0, CELL * 0.66, 3, { color = C.white, trans = 0.65, corner = 0.5, anchor = { 0.5, 0.5 }, z = 6 })
		slots[i] = { f = f, g = f:FindFirstChildOfClass("UIGradient"), up = up, dn = dn, i = -1, look = nil }
	end
	local cuts = {} -- [cell] = radius left behind
	local function dress(s, kind)
		if s.look == kind then return end
		s.look = kind
		s.g.Color = Theme.seq(if kind == "cut" then gCut elseif kind == "paper" then gPaper else gRaw)
	end
	-- grain lines that roll over the uncut stock: this is what makes it turn
	local grain = box(bed, SX, cy - R, W - SX, R * 2, { z = 4, clip = true })
	local streaks = {}
	local r = Theme.rng(p.seed or 4)
	for i = 1, 13 do streaks[i] = { f = box(grain, r(-100, 200), 0, r(500, 1500), 2, { color = Theme.shade(bark, if i % 3 == 0 then 1.7 else 0.35), corner = 0.5 }), a = i / 13 * math.pi * 2 + r(-0.2, 0.2), x = r(0, 1400) } end
	local knots = {}
	for i, k in sim.knots do
		local f = box(track, 0, cy, 92, 74, { anchor = { 0.5, 0.5 }, z = 5 })
		for j = 3, 1, -1 do box(f, 46, 37, 30 * j, 24 * j, { color = if j == 2 then Theme.shade(bark, 0.75) else Theme.shade(bark, 0.3), corner = 0.5, anchor = { 0.5, 0.5 }, rot = 12 }) end
		knots[i] = f
	end
	-- the chisel
	local ch = box(area, SX, CY, 10, 10, { z = 9, rot = 0, name = "Chisel" })
	box(ch, 6, -330, 40, 336, { color = C.shadow, trans = 0.6, corner = 6 })
	local steel = box(ch, 0, -128, 26, 128, { grad = { Theme.hex("#f3f6f8"), Theme.hex("#aab4bb"), Theme.hex("#5b666e") }, gradRot = 0, anchor = { 0.5, 0 }, z = 2, corner = 2 })
	box(steel, 0, 98, 26, 30, { color = Theme.hex("#fbfdff"), trans = 0.1 })
	Theme.brass(ch, -21, -156, 42, 32, { screws = false, corner = 4, z = 3 })
	local grip = Theme.wood(ch, -26, -336, 52, 184, { tone = "red", vertical = true, corner = 18, z = 2 })
	grip.Name = "Grip"
	ch.Rotation = 7
	local halo = box(area, SX, CY, 46, 46, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 5, strokeColor = C.brassLight, z = 8 })
	local haloS = halo:FindFirstChildOfClass("UIStroke")
	-- strain gauge
	local tube = Theme.brass(area, 46, 92, 62, 540, { screws = false, corner = 31, dull = true, z = 10 })
	local glass = box(tube, 13, 13, 36, 514, { color = Theme.hex("#150b06"), corner = 18, z = 2, clip = true })
	local merc = box(glass, 0, 514, 36, 10, { grad = { C.lantern, Theme.hex("#c4381c") }, anchor = { 0, 1 }, corner = 18 })
	text(area, "Strain", 0, 640, 156, 40, { font = F.head, size = 32, color = C.honey, align = "c", z = 10 })
	for i = 1, 3 do box(tube, 40, 60 + i * 120, 16, 3, { color = Theme.hex("#3a2107"), z = 4 }) end
	local hot = box(bed, 0, 0, W, 600, { color = Theme.hex("#c4381c"), trans = 1, z = 7 })
	V.lathe = Theme.sound("lathe", { loop = true })
	local scraps, creaks = 0, 0
	function V.crack(x)
		local px, y = x * LONG, 0
		for _ = 1, 9 do
			local nx, ny = px + r(-26, 26), y + r(16, 34)
			line(track, px, cy - 60 + y * 0.5, nx, cy - 60 + ny * 0.5, r(3, 7), Theme.hex("#120804"), { round = true, z = 7 })
			px, y = nx, ny
		end
	end
	function V.event(e)
		if e.kind == "combo" then
			kit.praise(if e.n >= 6 then "Like butter" elseif e.n >= 3 then "Clean cut" else "Clean", e.n, SX + 60, 60)
			Theme.sound("combo", { pitch = 1 + math.min(e.n, 10) * 0.05 })
		elseif e.kind == "knot" then
			kit.shake(16, 0.35)
			kit.motes:burst("splinter", SX, CY - sim.edge * R, 16, {})
			Theme.sound("knot")
			kit.rumble(0.8, 0.6, 0.25)
			kit.shout("Knot!", C.inkRed)
		elseif e.kind == "shaved" then
			Theme.sound("perfect")
			kit.shout("Over it, by a whisker", C.inkGreen)
		elseif e.kind == "crack" then
			V.crack(sim.x)
			Theme.sound("crack")
			kit.shake(26, 0.5)
			kit.rumble(1, 0.8, 0.35)
			kit.motes:burst("splinter", SX, CY, 26, {})
			kit.shout(if e.n == 1 then "It cracked" elseif e.n == 2 then "One more and it's kindling" else "Kindling.", C.inkRed)
		elseif e.kind == "warn" then
			Theme.sound("knot", { vol = 0.4, pitch = 0.7 })
			kit.rumble(0.3, 0.5, 0.2)
		elseif e.kind == "saved" then kit.shout("Saved it", C.inkGreen)
		elseif e.kind == "bolt" then
			Theme.sound("bolt")
			kit.flash(Theme.hex("#cfe0ff"), 0.45)
			kit.shake(18, 0.3)
			kit.motes:burst("spark", SX, CY - sim.edge * R, 14, { color = Theme.hex("#cfe0ff") })
		elseif e.kind == "lost" and e.n >= 3 then Theme.sound("back", { vol = 0.5 }) end
	end
	function V.pointer(px, py) return { target = math.clamp((CY - py) / R, 0, 1) } end
	function V.axis(x, y) return { y = y } end
	function V.progress() return sim.x end
	function V.render(dt)
		local x = sim.x
		local off = SX - x * LONG
		track.Position = UDim2.fromOffset(off, 0)
		local here = math.floor(x * LONG / CELL)
		if cuts[here] == nil and here >= 0 then
			for i = math.max(0, here - 3), here do cuts[i] = cuts[i] or sim.edge end
		end
		local first = math.floor(-off / CELL) - 1
		local t = sim.t
		for n = 0, M - 1 do
			local i = first + n
			local s = slots[i % M + 1]
			local u = (i + 0.5) * CELL / LONG
			local out = u < 0 or u > 1
			if s.i ~= i then
				s.i = i
				s.f.Position = UDim2.fromOffset(i * CELL, cy)
				s.f.Visible, s.up.Visible, s.dn.Visible = not out, not out, not out
				s.done = nil
			end
			if not out then
				if i <= here then
					if not s.done then
						s.done = true
						local c = cuts[i] or 1
						s.f.Size = UDim2.fromOffset(CELL + 1, math.max(8, c * R * 2))
						dress(s, if c > 0.97 then "raw" else "cut")
						s.dn.Visible = false
						s.up.BackgroundTransparency = 0.7
					end
				else
					if s.done ~= false then
						s.done = false
						s.f.Size = UDim2.fromOffset(CELL + 1, R * 2)
						dress(s, if sim:isPaper(u) then "paper" else "raw")
					end
					local y = sim:line(u) * R
					local a = sim:lineAlpha(u)
					s.up.Position = UDim2.fromOffset((i + 0.5) * CELL, cy - y)
					s.dn.Position = UDim2.fromOffset((i + 0.5) * CELL, cy + y)
					s.up.BackgroundTransparency = 1 - a * 0.95
					s.dn.BackgroundTransparency = 1 - a * 0.3
				end
			end
		end
		for i, k in sim.knots do knots[i].Position = UDim2.fromOffset(k.x * LONG, cy + math.sin(t * 9 + k.ph) * 60) end
		for _, s in streaks do
			local a = s.a + t * 9
			local s1 = math.sin(a)
			s.f.Position = UDim2.fromOffset((s.x - x * LONG) % 2200 - 700, R + math.cos(a) * R * 0.97)
			s.f.BackgroundTransparency = if s1 > 0 then 1 - s1 * 0.6 else 1
		end
		local jx = if sim.strain > 0.5 then math.sin(t * 90) * (sim.strain - 0.5) * 9 else 0
		local tipY = CY - sim.edge * R
		ch.Position = UDim2.fromOffset(SX + jx, tipY)
		ch.Rotation = 7 + sim.v * 6
		halo.Position = UDim2.fromOffset(SX, CY - (sim.edge - (sim.err or 0)) * R)
		local good = sim.q and sim.q > 0.97
		haloS.Color = if good then C.brassLight elseif (sim.err or 0) < 0 then Theme.hex("#e0452c") else C.honey
		haloS.Transparency = if good then 0.05 else 0.45
		merc.Size = UDim2.fromOffset(36, 30 + sim.strain * 484)
		hot.BackgroundTransparency = 1 - math.max(0, sim.strain - 0.45) * 0.35 * (0.75 + 0.25 * math.sin(t * 16))
		if sim.hum and sim.hum > 0 then
			ch.Position += UDim2.fromOffset(math.sin(t * 140) * 7 * sim.hum, 0)
			if math.floor(t * 30) % 3 == 0 then kit.motes:burst("spark", SX + r(-40, 40), tipY - r(0, 60), 1, { color = Theme.hex("#cfe0ff"), speed = 0.5 }) end
		end
		-- shavings
		if sim.edge < 0.97 and not sim.done then
			scraps += dt * (16 + (1 - sim.edge) * 34)
			while scraps > 1 do
				scraps -= 1
				kit.motes:burst("shaving", SX - 6, tipY, 1, { dir = -2.2, colors = { col, Theme.shade(col, 1.25) } })
			end
			creaks -= dt
			if creaks <= 0 then
				creaks = 0.19
				Theme.sound("shave", { vol = 0.35 + math.min(0.5, math.max(0, -(sim.err or 0)) * 3), pitch = 0.85 + sim.edge * 0.5 })
			end
		end
		if V.lathe and V.lathe.set then V.lathe:set({ pitch = sim.speed * (1 - sim.strain * 0.2) }) end
	end
	function V.stop() if V.lathe then V.lathe:stop(0.4) end end
	return V
end
