--!nonstrict
-- BIND on screen: burn the rune into the grip before the fuse eats the glow. Owner: panels. Maths: BindSim.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./BindSim")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local S, OY = 600, 62 -- size of the rune in px, its top
return function(area, p, kit)
	local W = p.w
	local OX = W / 2 - S / 2
	local rune = Draw.find(Draw.items().runes, p.rune) or { name = "No rune" }
	local core = Draw.mat(p.core)
	local sim = Sim.new({ glyph = rune.glyph or Draw.runeGlyph(p.rune), tier = p.tier, seed = p.seed, assist = p.assist, skill = p.skill, temper = core.temper })
	local wcol, gcol = Theme.hex(Draw.mat(p.wood).color or "#ab8054"), Theme.hex(core.id and core.id ~= "none" and core.color or "#ffb45a")
	local wild = sim.shake > 0.06
	local V = { sim = sim, name = "Bind", say = if p.rune == "none" or not p.rune then "One plain line, to close it up." elseif wild then `{rune.name}. The core is wild: it will shake your hand.` else `{rune.name}. {rune.desc or ""}`,
		teach = { icon = "trace", text = "Follow the rune before the fuse catches you", touch = "Trace the rune with a finger, ahead of the fuse" } }
	-- the grip, enormous
	local slab = box(area, W / 2, OY + S / 2, S + 420, S + 110, { grad = { Theme.shade(wcol, 0.5), Theme.shade(wcol, 1.12), Theme.shade(wcol, 1), Theme.shade(wcol, 0.4) }, gradRot = 90, corner = 90, anchor = { 0.5, 0.5 }, z = 2, name = "Slab" })
	Theme.stroke(slab, 6, Theme.shade(wcol, 0.25), 0.05)
	local r = Theme.rng((p.seed or 1) + 3)
	for i = 1, 30 do box(slab, r(20, 500), 20 + i * 22, r(200, 700), r(1, 3), { color = Theme.shade(wcol, if i % 3 == 0 then 1.25 else 0.55), trans = r(0.35, 0.7), corner = 0.5, rot = r(-0.8, 0.8) }) end
	for _, x in { 34, S + 420 - 66 } do Theme.brass(slab, x, 6, 32, S + 98, { screws = false, corner = 6, z = 2 }) end
	local cvs = box(area, OX, OY, S, S, { z = 5, name = "Rune" })
	local g = rune.glyph or Draw.runeGlyph(p.rune)
	for i = 2, #g do -- the groove waiting to be cut: scorched bed, then a soft glow
		line(cvs, g[i - 1][1] * S, g[i - 1][2] * S, g[i][1] * S, g[i][2] * S, sim.tol * S * 1.7, Theme.shade(wcol, 0.42), { round = true, trans = 0.35, z = 1 })
	end
	local glows = {}
	local STEP = 3
	for i = 1 + STEP, sim.n + STEP - 1, STEP do
		local a, b = sim.pts[i - STEP], sim.pts[math.min(i, sim.n)]
		table.insert(glows, { i = math.min(i, sim.n), f = line(cvs, a[1] * S, a[2] * S, b[1] * S, b[2] * S, 9, gcol, { round = true, trans = 0.45, z = 2 }), state = "wait" })
	end
	local pins = {}
	for k, ni in sim.nodes do
		local pt = sim.pts[ni]
		pins[k] = Theme.nail(cvs, pt[1] * S, pt[2] * S, if k == 1 then 30 else 22, 6)
	end
	local fuse = box(cvs, 0, 0, 1, 1, { z = 9 })
	for i, q in { { 74, "#ff8a2c", 0.75 }, { 40, "#ffb45a", 0.35 }, { 18, "#fffbe8", 0 } } do box(fuse, 0, 0, q[1], q[1], { color = Theme.hex(q[2]), trans = q[3], corner = 0.5, anchor = { 0.5, 0.5 }, z = i }) end
	-- the graver
	local nib = box(cvs, 0, 0, 1, 1, { z = 12, name = "Graver" })
	local tool = box(nib, 0, 0, 1, 1, { rot = 38 })
	box(tool, 0, -46, 9, 50, { grad = { Theme.hex("#f3f6f8"), Theme.hex("#77828a") }, gradRot = 0, anchor = { 0.5, 0 }, corner = 3 })
	Theme.brass(tool, -11, -70, 22, 28, { screws = false, corner = 4, z = 2 })
	Theme.wood(tool, -15, -236, 30, 170, { tone = "red", vertical = true, corner = 13, z = 1 })
	local tip = box(nib, 0, 0, 26, 26, { color = gcol, trans = 0.3, corner = 0.5, anchor = { 0.5, 0.5 } })
	local lead = Theme.meter(area, 54, 560, 300, 44, { color = gcol, z = 20 })
	text(area, "Ahead of the fuse", 24, 606, 360, 44, { font = F.head, size = 32, color = C.honey, align = "c", z = 20 })
	local loop = Theme.sound("rune", { loop = true })
	local scr = 0
	function V.event(e)
		if e.kind == "node" then
			local x, y = OX + e.x * S, OY + e.y * S
			if e.clean then
				kit.motes:burst("spark", x, y, 12, { color = Theme.shade(gcol, 1.25) })
				Theme.sound("perfect", { pitch = 0.85 + math.min(e.n, 9) * 0.07, vol = 0.8 })
				kit.rumble(0.1, 0.35, 0.08)
				if e.n >= 2 then kit.praise(if e.n >= 5 then "Beautifully turned" else "Neat corner", e.n, W / 2 + 330, 40) end
			else Theme.sound("knot", { vol = 0.4 }) end
		elseif e.kind == "caught" then
			kit.shout("The fuse has you. Go!", C.inkRed)
			Theme.sound("bad")
			kit.rumble(0.5, 0.3, 0.3)
		elseif e.kind == "escaped" then
			kit.shout("Away again", C.inkGreen)
			Theme.sound("good")
		elseif e.kind == "lift" then kit.shout("Put the point back where you left off", C.inkSoft)
		elseif e.kind == "fade" then kit.shout("The glow has gone", C.inkRed)
		elseif e.kind == "done" and sim.finished then
			kit.flash(Theme.shade(gcol, 1.3), 0.5)
			Theme.sound("chime")
			for _, q in glows do Theme.tween(q.f, 0.4, { BackgroundColor3 = Theme.shade(gcol, 1.5) }) end
			for _, q in pins do Theme.pop(q, 1.8) end
		end
	end
	function V.pointer(px, py, down) return { px = (px - OX) / S, py = (py - OY) / S, down = down } end
	function V.axis(x, y) return { x = x, y = y } end
	function V.progress() return sim.i / sim.n end
	function V.render(dt)
		nib.Position = UDim2.fromOffset(sim.x * S, sim.y * S)
		tool.Rotation = 38 + math.sin(sim.t * 34) * (if sim.spd > 0.1 then 2.4 else 0.4) + sim.vx * 14
		local fi = math.clamp(math.floor(sim.fuse * sim.n) + 1, 1, sim.n)
		fuse.Position = UDim2.fromOffset(sim.pts[fi][1] * S, sim.pts[fi][2] * S)
		fuse.Visible = sim.fuse > 0 and sim.fuse < 1 and not sim.done
		if fuse.Visible and math.floor(sim.t * 30) % 2 == 0 then kit.motes:burst("ember", OX + sim.pts[fi][1] * S, OY + sim.pts[fi][2] * S, 1, {}) end
		for _, q in glows do
			if q.i <= sim.i then
				if q.state ~= "ink" then
					q.state = "ink"
					local v = sim.quality[q.i]
					q.f.BackgroundColor3 = if v > 0.9 then Theme.shade(gcol, 1.35) elseif v > 0.6 then C.brass else Theme.hex("#8a6a4a")
					q.f.BackgroundTransparency = 0
					q.f.Size = UDim2.fromOffset(q.f.Size.X.Offset, if v > 0.9 then 17 elseif v > 0.6 then 13 else 9)
				end
			elseif q.i <= fi and q.state == "wait" then
				q.state = "burnt"
				Theme.tween(q.f, 0.25, { BackgroundColor3 = Theme.hex("#1c0f08"), BackgroundTransparency = 0.2 })
			end
		end
		tip.BackgroundTransparency = if sim.dev < sim.tol * 0.4 then 0.1 else 0.6
		lead(0.5 + (sim.i / sim.n - sim.fuse) * 2.4, true, if sim.isCaught then Theme.hex("#a32a20") else gcol)
		if sim.spd > 0.12 and not sim.done then
			scr -= dt
			if scr <= 0 then
				scr = 0.16
				Theme.sound("quill", { vol = 0.5 })
				kit.motes:burst("spark", OX + sim.x * S, OY + sim.y * S, 2, { color = gcol, speed = 0.45, size = 0.7 })
			end
		end
	end
	function V.stop() if loop then loop:stop(0.3) end end
	return V
end
