--!nonstrict
-- CARVE on the live bench. Owner: carve. Drop-in for CarveView (same shape: sim, event, pointer, axis, stepWith, progress, render, stop). Maths: CarveSim, untouched.
-- The desk is cleared away and the real lathe (BenchView) fills the picture. What the player reads is in the world: chalk on the wood, two beads where the cut is, and the shaving:
-- CHAIN (Shared/CraftChain.luau): reads p.chain.pattern (or p.pattern) and chalks that pattern on the blank first; afterwards V.result() = { score, slips = {{x, kind}} } for Chain.result(work, "carve", …).
-- keep the cut clean and it grows into one long curl, slip and it snaps. No bench in the world: the old CarveView, so a craft can never get stuck on this.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./CarveSim")
local plain = require("./CarveView")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local seen = 0
return function(area, p, kit)
	local ok, BV = pcall(function() return require("../BenchView") end)
	if not ok or type(BV) ~= "table" then return plain(area, p, kit) end
	local mat = Draw.mat(p.wood)
	local inner = Sim.new({ wood = p.wood, tier = p.tier, seed = p.seed, assist = p.assist, skill = p.skill })
	local quick = seen >= 1
	local outline
	pcall(function() -- the shape chosen in the book: its pattern, or the shape this wood has always had
		local Items = Draw.items()
		outline = require(game:GetService("ReplicatedStorage").Shared.CarveOutline)[Items.wandModel({ wood = p.wood, pattern = p.chain and p.chain.pattern or p.pattern })]
	end)
	if not BV.show(Theme.hex(mat.color or "#ab8054"), inner, { quick = quick, calm = Theme.calm, seed = p.seed, outline = outline }) then return plain(area, p, kit) end
	seen += 1
	local W, H = p.w, p.h
	-- what the bench sees: CarveSim's own numbers, but not "done" until the wand has had its moment
	local sim = setmetatable({ done = false }, { __index = inner })
	function sim.score() return inner:score() end
	function sim.jolt(_, a) inner:jolt(a) end
	local V = { sim = sim, name = "Carve", say = inner.trick.say, teach = { icon = "updown", text = "Keep the beads on the chalk line", touch = "Slide a finger up and down: keep the beads on the chalk line" } }

	-- ── see through to the lathe ────────────────────────────────────────────────────────────────────────────────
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
	local layer = gui and gui.Parent
	for _, v in if layer then layer:GetDescendants() else {} do if v.Name == "Vignette" and v:IsA("Frame") then hide(v, "Visible", false) end end
	hide(game:GetService("Lighting"):FindFirstChild("PanelBlur"), "Enabled", false)

	-- ── strain: a slim glass on the left. Everything else is told by the wood ────────────────────────────────────
	local tube = Theme.brass(area, 30, 150, 44, 420, { screws = false, corner = 22, dull = true, z = 10 })
	local glass = box(tube, 9, 9, 26, 402, { color = Theme.hex("#150b06"), corner = 13, z = 2, clip = true })
	local merc = box(glass, 0, 402, 26, 10, { grad = { C.lantern, Theme.hex("#c4381c") }, anchor = { 0, 1 }, corner = 13 })
	local label = text(area, "Strain", -8, 576, 120, 38, { font = F.head, size = 30, color = C.honey, align = "c", z = 10, stroke = 4, strokeColor = C.shadow, strokeTrans = 0.2 })
	-- the lesson: one line under the wood while the camera arrives and for the first moments of the cut
	local tip = box(area, W / 2, H - 78, 1080, 92, { anchor = { 0.5, 0.5 }, z = 12, name = "Lesson" })
	box(tip, 0, 0, 1080, 92, { color = Theme.hex("#0d0705"), trans = 0.34, corner = 16, z = 1 })
	local touch = Theme.device() == "touch"
	if not touch then Theme.glyph(tip, "Stick", 58, 46, 66, { z = 3 }) end
	text(tip, if touch then V.teach.touch else V.teach.text, if touch then 30 else 110, 0, if touch then 1020 else 940, 90, { font = F.head, size = 46, color = C.waxCandle, align = "c", v = "m", z = 3, scaled = true })
	local tipLife = if quick then 2.4 else 6.4
	local slips, deep = {}, 0
	local function slip(kind)
		local x = math.floor(inner.x * 1000 + 0.5) / 1000
		for _, q in slips do if q.kind == kind and math.abs(q.x - x) < 0.05 then return end end -- one mark for one mistake
		table.insert(slips, { x = x, kind = kind })
		BV.slip(kind, x)
	end
	function V.result() return { score = inner:score(), slips = slips } end
	V.lathe = Theme.sound("lathe", { loop = true })
	local live, clock, told = false, 0, false

	-- ── what the bench calls ─────────────────────────────────────────────────────────────────────────────────────
	function V.stepWith(dt, inp)
		if BV.act() ~= "work" and BV.act() ~= nil then return {} end
		live = true
		local evs = inner:step(dt, inp)
		-- too deep for a fifth of a second: that is a gouge, and it stays on the wand
		if inner.x > 0.03 and (inner.err or 0) < -inner.tol * 1.5 then deep += dt else deep = 0 end
		if deep > 0.2 then
			deep = -0.5
			slip("gouge")
		end
		return evs
	end
	-- the wood's top edge on the screen is R above its axis: BenchShow.workCamera puts the axis a hair under the middle and the stock at 0.136 of the picture's height
	function V.pointer(_, py)
		local a, s = area.AbsolutePosition, area.AbsoluteSize
		local vh = gui and gui.AbsoluteSize.Y or 0
		local y = if vh > 0 and s.Y > 0 then (a.Y + py / H * s.Y) / vh else (py + 143) / 1080
		return { target = math.clamp((0.52 - y) / 0.136, 0, 1) }
	end
	function V.axis(_, y) return { y = y } end
	function V.progress() return inner.x end
	function V.event(e)
		BV.event(e)
		if e.kind == "crack" then slip("crack") elseif e.kind == "knot" then slip("chatter") end
		if e.kind == "combo" then
			if e.n >= 2 then kit.praise(if e.n >= 7 then "Like butter" elseif e.n >= 4 then "One long curl" else "Clean", e.n, W * 0.7, 60) end
			Theme.sound("combo", { pitch = 1 + math.min(e.n, 10) * 0.05, vol = 0.7 })
		elseif e.kind == "knot" then kit.shout("Knot!", C.inkRed)
		elseif e.kind == "shaved" then kit.shout("Over it, by a whisker", C.inkGreen)
		elseif e.kind == "crack" then kit.shout(if e.n == 1 then "It cracked" elseif e.n == 2 then "One more and it's kindling" else "Kindling.", C.inkRed)
		elseif e.kind == "saved" then kit.shout("Saved it", C.inkGreen)
		elseif e.kind == "bolt" then kit.flash(Theme.hex("#cfe0ff"), 0.3)
		elseif e.kind == "done" and not inner.broken then
			if V.lathe then V.lathe:stop(0.9) end
			V.lathe = nil
		end
	end
	function V.render(dt)
		clock += dt
		local card = area:FindFirstChild("Teach") -- the lesson is under the wood instead: the card would cover the shot
		if card and card.Visible then card.Visible = false end
		BV.step(dt, live)
		local act = BV.act()
		if inner.done and (act == "done" or act == nil) then sim.done = true end
		if act == "finish" and not told then
			told = true
			local inches = math.floor(BV.long() * 11 + 0.5)
			kit.shout(if inches >= 14 then `A {inches}-inch shaving. Keep that one.` else `Longest shaving: {inches} inches`, C.ink)
			Theme.tween(tube, 0.4, { Position = UDim2.fromOffset(-160, 150) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			label.Visible = false
		end
		if clock > tipLife and tip.Visible and not tip:GetAttribute("Going") then
			tip:SetAttribute("Going", true)
			Theme.tween(tip, 0.35, { Position = UDim2.fromOffset(W / 2, H + 160) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
		local s = inner.strain
		merc.Size = UDim2.fromOffset(26, 22 + s * 380)
		tube.Rotation = if s > 0.7 then math.sin(clock * 60) * (s - 0.7) * 8 else 0
		if V.lathe and V.lathe.set then V.lathe:set({ pitch = (0.9 + 0.1 * inner.speed) * (1 - s * 0.2) }) end
	end
	function V.stop()
		if V.lathe then V.lathe:stop(0.4) end
		V.lathe = nil
		for i = #undo, 1, -1 do undo[i]() end
		undo = {}
		BV.hide()
	end
	V.debugPhase = function() return BV.act() or "none", inner end
	return V
end
