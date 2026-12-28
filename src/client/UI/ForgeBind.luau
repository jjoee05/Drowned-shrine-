--!nonstrict
-- BIND at the furnace. Owner: forge. Drop-in for BindView (same shape: the bench calls sim, event, pointer, axis, press, stepWith, progress, render, stop). Maths: BindSim, untouched.
-- The desk is cleared away and the real furnace (ForgeView) fills the picture:
--   AIR    squeeze the bellows in time: a ring closes on the beat, the brass dial climbs from SULK to ROAR. Three good squeezes do once you know how. Then it takes over: gulp, hush, ptoo
--   TRACE  the rune hangs in the air beside the wand like hot metal; as you trace it, the iron burns the same stroke into the wood
--   SHOW   the brass runs in (brass and carved handles), the rune wakes. Only then does the bench hear that the step is done
-- No furnace in the world, no rune, or anything missing: the old BindView, so a craft can never get stuck on this.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./BindSim")
local plain = require("./BindView")
local RS = game:GetService("ReplicatedStorage")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local S = 540 -- side of the rune, px
local BEAT = 0.62
local seen = 0 -- how many times this player has watched the long version
return function(area, p, kit)
	local ok, FV = pcall(function() return require("../ForgeView") end)
	local okH, Heat = pcall(function() return require(RS.Shared.ForgeHeat) end)
	local rune = Draw.find(Draw.items().runes, p.rune)
	if not ok or not okH or type(FV) ~= "table" or not rune or rune.id == "none" then return plain(area, p, kit) end
	local metal = p.handle == "brass" or p.handle == "carved"
	local quick = seen >= 1 or Theme.calm
	-- what the core and the bore have done to it (CraftChain.setup(work, "bind"); absent = an ordinary wand)
	local ch = type(p.chain) == "table" and p.chain or {}
	local MOOD = { hot = "A hot core: it is eager.", cold = "A cold core: it will sulk. Be patient.", wild = "A wild core: it will gulp.", stubborn = "A stubborn core: warm it slowly.", coiling = "The fire has gone green. That is the serpent." }
	if not FV.show({ wood = p.wood, core = p.core, handle = p.handle, rune = p.rune }, p.rune, { metal = metal, eager = (quick or ch.eager == true) and not ch.sulky, brisk = quick, gulps = math.clamp((ch.gulps or 2) + (if quick then 0 else 2), 1, 5), trace = true, temper = ch.temper, sulky = ch.sulky == true, depth = ch.depth, keepHot = p.chain ~= nil }) then return plain(area, p, kit) end
	seen += 1

	local W, H = p.w, p.h
	local OX, OY = W - S - 60, 84 -- the rune hangs on the right; wand and iron work on the left
	local core = Draw.mat(p.core)
	local inner = Sim.new({ glyph = rune.glyph, tier = p.tier, seed = p.seed, assist = p.assist, skill = p.skill, temper = core.temper })
	local function hot(t)
		local r, g, b = Heat.iron(t)
		return Color3.new(r, g, b)
	end
	-- what the bench sees: BindSim's own numbers, but not "done" until the furnace has finished showing off
	local sim = setmetatable({ done = false }, { __index = inner })
	function sim.score() return inner:score() end
	function sim.jolt(_, a) inner:jolt(a) end
	local V = { sim = sim, name = "Bind", say = if MOOD[ch.temper] then `{rune.name}. {MOOD[ch.temper]}` elseif metal then `{rune.name}, in brass. Air first, then a steady hand.` else `{rune.name}. Air first, then a steady hand.`,
		teach = { icon = "press", text = "Squeeze the bellows as the ring closes. Then trace the rune, ahead of the fuse", touch = "Tap as the ring closes. Then trace the rune with a finger" } }

	-- ── see through to the furnace ──────────────────────────────────────────────────────────────────────────────
	local undo = {}
	local function hide(i, prop, v)
		if not i then return end
		local was = i[prop]
		i[prop] = v
		table.insert(undo, function() if i.Parent then i[prop] = was end end)
	end
	local root = area
	while root and root.Name ~= "Bench" do root = root.Parent end
	hide(root and root:FindFirstChild("Desk"), "Visible", false)
	local gui = area:FindFirstAncestorOfClass("ScreenGui")
	local function clearVeil() -- the panel fades its veil and blur in over .3 s: keep them off while we are up
		local layer = gui and gui.Parent
		for _, v in if layer then layer:GetDescendants() else {} do if v.Name == "Vignette" and v:IsA("Frame") then hide(v, "Visible", false) end end
		hide(game:GetService("Lighting"):FindFirstChild("PanelBlur"), "Enabled", false)
	end
	clearVeil()

	-- ── AIR ──────────────────────────────────────────────────────────────────────────────────────────────────
	local air = box(area, 0, 0, W, H, { z = 6, name = "Air" })
	-- the dial: the damper's own two words on a brass face
	local dial = box(air, 60, H - 330, 330, 330, { grad = { C.brassLight, C.brass, C.brassDark }, gradRot = 60, corner = 0.5, z = 6 })
	local face = box(dial, 18, 18, 294, 294, { grad = { Theme.hex("#f1dfb4"), Theme.hex("#c9a86c") }, gradRot = 70, corner = 0.5, stroke = 5, strokeColor = C.brassDark, z = 3 })
	for i = 0, 12 do
		local k = i / 12
		local a = math.rad(-120 + 240 * k)
		local r0 = if i % 3 == 0 then 104 else 114
		line(face, 147 + math.sin(a) * r0, 147 - math.cos(a) * r0, 147 + math.sin(a) * 132, 147 - math.cos(a) * 132, if i % 3 == 0 then 8 else 5, if k > 0.7 then C.inkRed else C.inkSoft, { z = 4 })
	end
	text(face, "SULK", 22, 206, 110, 40, { font = F.bold, size = 30, color = C.inkSoft, align = "c", z = 4 })
	text(face, "ROAR", 162, 206, 110, 40, { font = F.bold, size = 30, color = C.inkRed, align = "c", z = 4 })
	local needle = box(face, 147, 147, 1, 1, { rot = -120, z = 7 })
	box(needle, 0, -112, 9, 150, { color = Theme.hex("#2a1606"), corner = 4, anchor = { 0.5, 0 }, z = 2 })
	box(face, 147, 147, 40, 40, { grad = { C.brassLight, C.brassDark }, gradRot = 50, corner = 0.5, anchor = { 0.5, 0.5 }, z = 9 })
	-- the beat: a ring that closes on the button
	local bx, by = W - 330, H - 230
	local spot = box(air, bx, by, 1, 1, { z = 8 })
	box(spot, 0, 0, 430, 430, { color = C.shadow, trans = 0.62, corner = 0.5, anchor = { 0.5, 0.5 }, z = 1 })
	local goal = box(spot, 0, 0, 176, 176, { color = C.shadow, trans = 0.25, corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 8, strokeColor = C.brass, z = 2 })
	local ring = box(spot, 0, 0, 400, 400, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 12, strokeColor = C.lantern, z = 3 })
	local ringStroke = ring:FindFirstChildOfClass("UIStroke")
	local touch = Theme.device() == "touch"
	if touch then text(goal, "Pump", 0, 0, 176, 176, { font = F.head, size = 58, color = C.brassLight, align = "c", v = "m", z = 4 }) else Theme.glyph(goal, "Confirm", 88, 88, 104, { z = 4 }) end
	local word = text(air, "Pump the bellows", bx - 330, by + 112, 660, 74, { font = F.head, size = 56, color = C.waxCandle, align = "c", v = "m", z = 8, stroke = 6, strokeColor = C.shadow, strokeTrans = 0.1 })
	local dialK, combo = 0, 0

	-- ── TRACE ────────────────────────────────────────────────────────────────────────────────────────────────
	local trace = box(area, OX, OY, S, S, { z = 5, name = "Rune" })
	trace.Visible = false
	box(trace, S / 2, S / 2, S + 170, S + 170, { color = Theme.hex("#0d0705"), trans = 0.26, corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 5, strokeColor = C.brassDark, strokeTrans = 0.25, z = 1 })
	local g = rune.glyph
	for i = 2, #g do line(trace, g[i - 1][1] * S, g[i - 1][2] * S, g[i][1] * S, g[i][2] * S, math.max(20, inner.tol * S * 1.6), Theme.hex("#3a2117"), { round = true, trans = 0.15, z = 2 }) end
	local strokes = {}
	local STEP = 3
	for i = 1 + STEP, inner.n + STEP - 1, STEP do
		local a, b = inner.pts[i - STEP], inner.pts[math.min(i, inner.n)]
		local wide = line(trace, a[1] * S, a[2] * S, b[1] * S, b[2] * S, 30, hot(0.55), { round = true, trans = 1, z = 3 })
		local f = line(trace, a[1] * S, a[2] * S, b[1] * S, b[2] * S, 7, C.honey, { round = true, trans = 0.4, z = 4 })
		table.insert(strokes, { i = math.min(i, inner.n), f = f, wide = wide, state = "wait", at = 0 })
	end
	local pins = {}
	for k, ni in inner.nodes do pins[k] = Theme.nail(trace, inner.pts[ni][1] * S, inner.pts[ni][2] * S, if k == 1 then 32 else 24, 6) end
	local fuse = box(trace, 0, 0, 1, 1, { z = 9 })
	for i, q in { { 74, "#ff8a2c", 0.75 }, { 40, "#ffb45a", 0.35 }, { 18, "#fffbe8", 0 } } do box(fuse, 0, 0, q[1], q[1], { color = Theme.hex(q[2]), trans = q[3], corner = 0.5, anchor = { 0.5, 0.5 }, z = i }) end
	local nib = box(trace, 0, 0, 1, 1, { z = 12, name = "Iron" })
	for i, q in { { 92, 0.45, 0.82 }, { 54, 0.72, 0.5 }, { 28, 1, 0 } } do box(nib, 0, 0, q[1], q[1], { color = hot(q[2]), trans = q[3], corner = 0.5, anchor = { 0.5, 0.5 }, z = i }) end
	local loop = nil
	local phase, clock, scr, startAt = "air", 0, 0, 0

	-- ── what the bench calls ─────────────────────────────────────────────────────────────────────────────────────
	function V.press()
		if phase ~= "air" then return end
		local st = FV.state()
		if not st or st.act ~= "stoke" then return end
		local q = FV.pump(1)
		if q >= 0.95 then
			combo += 1
			if combo >= 2 then kit.praise(if combo >= 4 then "It likes you" else "In time", combo, bx - 250, by - 330) end
			kit.motes:burst("ember", bx, by, 10, {})
		elseif st.sulk <= 0 then
			combo = 0
			if q < 0.5 then word.Text = "Let them fill" end
		end
		Theme.pop(goal, 1.18, 0.2)
	end
	function V.stepWith(dt, inp)
		if phase ~= "trace" then return {} end
		return inner:step(dt, inp)
	end
	-- for Chain.result(work, "bind", V.result())
	local stalls = 0
	function V.result() return { score = inner:score(), stalls = stalls } end
	function V.pointer(px, py, down) return { px = (px - OX) / S, py = (py - OY) / S, down = down } end
	function V.axis(x, y) return { x = x, y = y } end
	function V.progress() return if phase == "air" then 0 else inner.i / inner.n end
	function V.event(e)
		if e.kind == "node" then
			if e.clean then
				kit.motes:burst("spark", OX + e.x * S, OY + e.y * S, 14, { color = hot(0.95) })
				Theme.sound("perfect", { pitch = 0.85 + math.min(e.n, 9) * 0.07, vol = 0.8 })
				kit.rumble(0.1, 0.35, 0.08)
				if e.n >= 2 then kit.praise(if e.n >= 5 then "Beautifully turned" else "Neat corner", e.n, OX - 470, 40) end
			else Theme.sound("knot", { vol = 0.4 }) end
		elseif e.kind == "caught" then
			stalls += 1
			kit.shout("The fuse has you. Go!", C.inkRed)
			Theme.sound("bad")
			kit.rumble(0.5, 0.3, 0.3)
		elseif e.kind == "escaped" then
			kit.shout("Away again", C.inkGreen)
			Theme.sound("good")
		elseif e.kind == "lift" then kit.shout("Put the point back where you left off", C.inkSoft)
		elseif e.kind == "fade" then kit.shout("The glow has gone", C.inkRed)
		elseif e.kind == "done" then
			phase, startAt = "show", clock
			if loop then loop:stop(0.3) end
			for _, q in pins do Theme.pop(q, 1.6) end
			Theme.tween(trace, 0.5, { Position = UDim2.fromOffset(OX + W * 0.6, OY) }, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0.35) -- out of the way of the furnace's big moment
		end
	end
	local function airRender(dt, st)
		local want = math.clamp((st.fire - 0.3) / 0.75, 0, 1)
		if st.sulk > 0 then want = 0 end
		dialK += (want - dialK) * math.min(1, dt * 9)
		needle.Rotation = -120 + 240 * dialK + math.sin(clock * 31) * 1.6 * dialK
		local pumping = st.act == "stoke"
		dial.Visible = pumping or st.act == "swallow" or st.act == "chew" or st.act == "arrive"
		spot.Visible = pumping
		word.Visible = pumping
		if pumping then
			local k = math.clamp(st.last / BEAT, 0, 1.6)
			local d = 176 + 230 * math.max(0, 1 - k)
			ring.Size = UDim2.fromOffset(d, d)
			local now = k > 0.8 and k < 1.55
			ringStroke.Color = if now then C.brassLight else C.lantern
			ringStroke.Transparency = if k >= 1.6 then 0.4 + 0.3 * math.sin(clock * 6) else 0.05
			goal.BackgroundColor3 = if now then Theme.hex("#7a3a12") else C.shadow
			if st.sulk > 0 then
				word.Text = "It is sulking. Give it a moment"
			elseif st.last > 0.4 then
				word.Text = if st.iron > 0.85 and st.metal and st.melt < 1 then "Nearly: keep the brass moving" elseif st.fire > 0.95 then "That's the stuff" else "Pump the bellows"
			end
		end
	end
	function V.render(dt)
		clock += dt
		local st = FV.state()
		if not st then -- somebody closed the furnace under us: hand in what there is
			if phase == "air" then phase = "trace" end
			if inner.done then sim.done = true end
		end
		if phase == "air" and st then
			airRender(dt, st)
			if st.act == "ready" then
				phase = "trace"
				air.Visible = false
				trace.Visible = true
				Theme.pop(trace, 0.9, 0.3)
				loop = Theme.sound("rune", { loop = true })
			end
		end
		if phase == "trace" then
			FV.brand(0.14 + 0.72 * inner.i / inner.n) -- down at once; the press follows the hand
			nib.Position = UDim2.fromOffset(inner.x * S, inner.y * S)
			local fi = math.clamp(math.floor(inner.fuse * inner.n) + 1, 1, inner.n)
			fuse.Position = UDim2.fromOffset(inner.pts[fi][1] * S, inner.pts[fi][2] * S)
			fuse.Visible = inner.fuse > 0 and inner.fuse < 1
			for _, q in strokes do
				if q.i <= inner.i then
					if q.state ~= "lit" then
						q.state, q.at = "lit", clock
						local v = inner.quality[q.i]
						local thick = if v > 0.9 then 20 elseif v > 0.6 then 15 else 9
						q.f.Size = UDim2.fromOffset(q.f.Size.X.Offset, thick)
						q.f.BackgroundTransparency = 0
						q.top = if v > 0.9 then 1 elseif v > 0.6 then 0.84 else 0.66
					end
					local age = clock - q.at
					local heat = q.top * (0.62 + 0.38 * math.exp(-age * 1.1))
					q.f.BackgroundColor3 = hot(heat)
					q.wide.BackgroundColor3 = hot(heat * 0.72)
					q.wide.BackgroundTransparency = 0.55 + 0.25 * math.min(1, age)
				elseif q.i <= fi and q.state == "wait" and inner.fuse > 0 then
					q.state = "burnt"
					Theme.tween(q.f, 0.25, { BackgroundColor3 = Theme.hex("#1c0f08"), BackgroundTransparency = 0.2 })
				end
			end
			if inner.spd > 0.12 then
				scr -= dt
				if scr <= 0 then
					scr = 0.12
					kit.motes:burst("spark", OX + inner.x * S, OY + inner.y * S, 2, { color = hot(0.9), speed = 0.45, size = 0.7 })
				end
			end
		elseif phase == "show" then
			FV.brand(1)
			local a = st and st.act
			if a == "done" or (a == "cool" and st.at > (if quick then 1.7 else 3.0)) or clock - startAt > 9 then sim.done = true end
		end
	end
	function V.stop()
		if loop then loop:stop(0.3) end
		for i = #undo, 1, -1 do undo[i]() end
		undo = {}
		FV.hide()
	end
	V.debugPhase = function() return phase, inner end
	return V
end
