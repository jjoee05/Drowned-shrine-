--!nonstrict
-- The workbench at work: hosts the four hand games one after another, teaches them once, keeps partners in sight, sends CraftDone. Owner: panels.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Motes = require("./Motes")
local Beats = require("./CraftBeats")
local Shared = game:GetService("ReplicatedStorage").Shared
local Chain, Link = require(Shared.CraftChain), require(Shared.CraftLink)
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local views = { carve = require("./BenchCarve"), core = require("./CoreView"), bind = require("./ForgeBind"), flick = require("./FlickView") }
local Walk = require("./CraftWalkView") -- the same four games, played over the long bench with your own hands (client/CraftStage)
local order = { "carve", "core", "bind", "flick" }
local titles = { carve = "Carve", core = "Core", bind = "Bind", flick = "Flick" }
local taught = {} -- per visit
local AW, AH = 1840, 720
local verdicts = { { 0.94, "Masterly" }, { 0.84, "Lovely work" }, { 0.68, "That will do nicely" }, { 0.5, "It'll do" }, { 0.3, "Hm" }, { 0, "Oh dear" } }
local function verdict(s)
	for _, v in verdicts do if s >= v[1] then return v[2] end end
	return "Oh dear"
end
-- a tiny picture of a rune, a knife, a thread or a spark for the step medals
local function stepIcon(f, id, cx, cy, s, col)
	local L = Theme.line
	if id == "carve" then
		L(f, cx - s * 0.36, cy + s * 0.34, cx, cy - s * 0.02, s * 0.2, col, { round = true })
		L(f, cx, cy - s * 0.02, cx + s * 0.36, cy - s * 0.38, s * 0.12, col, { round = true })
	elseif id == "core" then
		for i = 0, 6 do
			local a, b = i / 7, (i + 1) / 7
			L(f, cx - s * 0.4 + a * s * 0.8, cy + math.sin(a * 9) * s * 0.18, cx - s * 0.4 + b * s * 0.8, cy + math.sin(b * 9) * s * 0.18, s * 0.11, col, { round = true })
		end
	elseif id == "bind" then Draw.poly(f, Draw.runeGlyph("leaf"), cx - s * 0.42, cy - s * 0.42, s * 0.84, s * 0.1, col)
	else for i = 0, 3 do
		local a = i * math.pi / 4
		L(f, cx - math.cos(a) * s * 0.4, cy - math.sin(a) * s * 0.4, cx + math.cos(a) * s * 0.4, cy + math.sin(a) * s * 0.4, s * 0.08, col, { round = true })
	end end
end
return function(ui, job)
	local cs = ui.canvas.Size
	local cw, chh = cs.X.Offset, cs.Y.Offset
	local root = box(ui.canvas, 0, 0, 0, 0, { name = "Bench" })
	-- how much is shown: 2 = the very first wand, words and a hand of light; 1 = the other wands of the first day, only the ring, and the words if he is stuck; 0 = he knows
	local led = if job.tutorial then 2 elseif ui.data.day == 1 and ui.data.phase ~= "Demo" and not ui.data.demo then 1 else 0
	root.Size = UDim2.fromOffset(cw, chh)
	Theme.desk(root, -40, -40, cw + 80, chh + 80, { z = 1, planks = 6 })
	local stage = Theme.stage(root, 1880, 1050, { z = 3, pad = 0 })
	local design = job.design or {}
	local wood, core = Draw.mat(job.wood), Draw.mat(job.core)
	local p = { root = root, style = "rise", context = "craft", full = true, dim = 0.7, scores = {}, openSound = "drawer" }
	-- one record for the whole wand: every step leaves something in it that the next one starts from (CraftChain)
	local work = Chain.new({ pattern = design.pattern, wood = job.wood, core = job.core, rune = design.rune, handle = design.handle, length = design.length })
	Chain.result(work, "choose")
	local log, skipBeat = Link.new(), nil
	local steps = {}
	for _, s in order do if table.find(job.steps or order, s) then table.insert(steps, s) end end
	-- header: what is on the bench
	local plate = Theme.brass(stage, 940, 8, 700, 84, { anchor = { 0.5, 0 }, z = 5 })
	local head = text(plate, "", 50, 0, 600, 82, { font = F.head, size = 48, align = "c", v = "m", scaled = true, z = 5, })
	local medals = {}
	local walking = Walk.open(ui, root, job, design)
	for i, id in order do
		local x = 1500 + (i - 1) * 104 -- to the right of the title: on the left lie Roblox's own buttons, on a phone and on a computer, and Leave
		local m = box(stage, x, 50, 84, 84, { grad = { C.glass, C.glassLow }, corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 2.5, strokeColor = C.gilt, z = 5 })
		local face = box(m, 9, 9, 66, 66, { color = C.gilt, trans = 0.9, corner = 0.5 })
		stepIcon(face, id, 33, 33, 46, C.honey)
		if i < 4 then box(stage, x + 52, 50, 24, 6, { color = C.gilt, trans = 0.4, anchor = { 0, 0.5 }, z = 4 }) end
		local mine = table.find(steps, id) ~= nil
		local veil = box(m, 0, 0, 84, 84, { color = Theme.hex("#120a05"), trans = 0.35, corner = 0.5, z = 9 })
		medals[id] = { m = m, veil = veil, mine = mine }
	end
	local area = box(stage, 20, 128, AW, AH, { z = 4, name = "Area" })
	-- bottom: the trick of this wood or core, progress ruler, help
	local ruler = box(stage, 440, 884, 1000, 6, { color = C.glassLow, trans = 0.2, z = 5, corner = 3, stroke = 1.4, strokeColor = C.gilt, strokeTrans = 0.5 })
	for i = 0, 40 do box(ruler, 10 + i * 24.5, 0, 2, if i % 5 == 0 then 18 else 10, { color = C.ink, trans = 0.2, z = 4 }) end
	local slider = box(ruler, 0, 3, 22, 22, { anchor = { 0.5, 0.5 }, color = C.brassLight, rot = 45, corner = 3, z = 6, stroke = 6, strokeColor = C.ember, strokeTrans = 0.72 })
	local slip = box(stage, 940, 984, 1100, 92, { anchor = { 0.5, 0.5 }, z = 6, rot = -0.5 })
	local slipC = Theme.slate(slip, 0, 0, 1100, 92, { seed = 9, mug = false })
	local slipT = text(slipC, "", 30, 6, 1040, 80, { font = F.hand, size = 38, align = "c", v = "m", scaled = true })
	local motes = Motes.new(stage, 110)
	motes.layer.Position = UDim2.fromOffset(20, 128)
	local flashF = box(root, 0, 0, 0, 0, { color = C.white, trans = 1, z = 50 })
	flashF.Size = UDim2.fromScale(1, 1)
	local dimF = box(area, -200, -200, AW + 400, AH + 400, { color = C.shadow, trans = 1, z = 3 })
	local Controls, Camera = ui.optional("Controls"), ui.optional("Camera")
	local kit = { motes = motes }
	function kit.shake(px, t) Theme.shake(area, px, t) end
	function kit.flash(c, a)
		if Theme.calm then a *= 0.35 end
		flashF.BackgroundColor3 = c
		flashF.BackgroundTransparency = 1 - a
		Theme.tween(flashF, 0.5, { BackgroundTransparency = 1 })
	end
	function kit.dim(a) Theme.tween(dimF, 0.4, { BackgroundTransparency = 1 - a }) end
	function kit.rumble(a, b, t) if Controls and Controls.rumble then pcall(Controls.rumble, a, b, t) end end
	local praiseBox
	function kit.praise(str, n, x, y, col)
		if praiseBox then praiseBox:Destroy() end
		local w = #str * 30 + 26 -- the words, then the seal after them, all of it on the desk
		x = math.min(x, AW - w - 110)
		local f = box(area, x, y, w + 100, 92, { z = 40, rot = -4 })
		praiseBox = f
		text(f, str, 0, 0, w, 80, { font = F.head, size = 66, color = col or C.brassLight, v = "m", stroke = 2, strokeColor = C.shadow, strokeTrans = 0.45, wrap = false })
		if n and n > 1 then
			Theme.waxSeal(f, w + 40, 42, 76, { color = C.wax, seed = n })
			text(f, "×" .. n, w, 4, 80, 76, { font = F.bold, size = 34, color = C.white, align = "c", v = "m", z = 9 })
		end
		Theme.pop(f, 1.5, 0.28)
		Theme.tween(f, 0.9, { Position = f.Position + UDim2.fromOffset(10, -26) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.95, function()
			if praiseBox == f then praiseBox = nil end
			f:Destroy()
		end)
	end
	function kit.shout(str, col)
		local w = math.clamp(#str * 21 + 90, 240, 900)
		local f = box(area, AW / 2, 34, w, 78, { anchor = { 0.5, 0.5 }, z = 42, rot = 1.2 })
		local c = Theme.slate(f, 0, 0, w, 78, { seed = #str, tone = "white", mug = false, stain = false })
		text(c, str, 20, 0, w - 40, 76, { font = F.handBold, size = 42, color = col or C.ink, align = "c", v = "m", scaled = true })
		Theme.pop(f, 0.4, 0.3)
		task.delay(1.15, function()
			if f.Parent then
				Theme.tween(f, 0.25, { Position = f.Position + UDim2.fromOffset(0, -150) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(0.26, function() f:Destroy() end)
			end
		end)
	end
	local buttons = {}
	function kit.actionButton(label, x, y, w, h, fn, whole) -- big thumb button on touch, a hint with the glyph elsewhere
		local touch = Theme.device() == "touch"
		local b
		if touch and not whole then
			b = Theme.brassButton(area, x, y, w, h, { text = label, color = "green", on = fn, z = 30 })
			b.Selectable = false
		elseif not touch then
			b = box(area, x, y, w, h, { z = 30 })
			Theme.glyph(b, "Confirm", w / 2, h * 0.36, 74)
			text(b, label, 0, h * 0.74, w, 44, { font = F.head, size = 34, color = C.honey, align = "c" })
		else b = box(area, 0, 0, 1, 1) end
		table.insert(buttons, b)
		return b
	end
	-- partners -----------------------------------------------------------------------------------------------
	local rail = box(stage, 1860, 108, 380, 110, { anchor = { 1, 0 }, z = 6, name = "Partners" })
	local function partners()
		local c = (ui.data.crafting or {})[job.jobId]
		local out = {}
		for uid, roles in c and c.roles or {} do
			if uid ~= ui.me then
				local q = (ui.data.players or {})[uid]
				if q then table.insert(out, { name = q.name, coat = q.coat or 1, roles = roles, done = c.done or {} }) end
			end
		end
		table.sort(out, function(a, b) return a.coat < b.coat end)
		return out
	end
	local railSig
	local function drawRail()
		local l = partners()
		local s = ""
		for _, q in l do
			s ..= q.name
			for _, ro in q.roles do s ..= ro .. tostring(q.done[ro]) end
		end
		if s == railSig then return end
		railSig = s
		Theme.clear(rail)
		for i, q in l do
			local x = 380 - i * 122
			local col = Theme.ink[(q.coat - 1) % 4 + 1]
			local all = true
			for _, ro in q.roles do if not q.done[ro] then all = false end end
			Theme.waxSeal(rail, x + 60, 42, 72, { color = col, letter = string.upper(string.sub(q.name or "?", 1, 1)), seed = i })
			text(rail, if all then "Done" else titles[q.roles[1]] or "", x, 80, 120, 36, { font = F.hand, size = 28, color = if all then C.brassLight else C.waxCandle, align = "c" })
			if all then Theme.sound("tick") end
		end
		for id, m in medals do
			local c = (ui.data.crafting or {})[job.jobId]
			if c and c.done and c.done[id] and not m.stamped and not m.mine then
				m.stamped = true
				Theme.pop(m.m, 1.3)
				m.veil.BackgroundTransparency = 0.6
			end
		end
	end
	drawRail()
	-- one step -----------------------------------------------------------------------------------------------
	local V, running, over, busy = nil, false, false, 0
	local pointer = { x = 0, y = 0, down = false, at = -9 }
	local axisAt = 0
	local brace = nil
	local nextBrace = 5
	local function skillFor(id)
		local s = 0
		for uid, on in ui.data.upgrades or {} do
			local u = on and Draw.items().upgrade and Draw.items().upgrade[uid]
			if u and u.effect then s += u.effect["skill_" .. id] or 0 end
		end
		return math.min(0.2, s)
	end
	local seed = Draw.hash(tostring(job.jobId or "x"))
	local function toArea(pos)
		local a, s = area.AbsolutePosition, area.AbsoluteSize
		return (pos.X - a.X) / math.max(1, s.X) * AW, (pos.Y - a.Y) / math.max(1, s.Y) * AH
	end
	local function track(i, down)
		pointer.x, pointer.y = toArea(i.Position)
		pointer.at = os.clock()
		pointer.mouse = i.UserInputType ~= Enum.UserInputType.Touch
		if down ~= nil then pointer.down = down end
	end
	ui.bin:add(UserInputService.InputBegan:Connect(function(i)
		if p.asking or p.onLeave and p.onLeave(i.Position) then return end -- that press is for the button, not for the knife
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			if i.UserInputType == Enum.UserInputType.Touch and pointer.down and pointer.touch and pointer.touch ~= i then return end -- the second finger is for buttons
			pointer.touch = i
			track(i, true)
		end
	end))
	ui.bin:add(UserInputService.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseMovement or (i.UserInputType == Enum.UserInputType.Touch and i == pointer.touch) then track(i) end
	end))
	ui.bin:add(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i == pointer.touch then
			pointer.down = false
			pointer.touch = nil
		end
	end))
	local function gather()
		local mv = if Controls and Controls.axis then Controls.axis("Move") else Vector2.zero
		if mv.Magnitude > 0.06 then axisAt = os.clock() end
		local dv = Theme.device()
		local usePointer = dv == "touch" or (dv == "keyboard" and pointer.at > axisAt)
		if usePointer and pointer.at > 0 then return V.pointer(pointer.x, pointer.y, pointer.down, pointer.mouse and dv ~= "touch") end
		return V.axis(mv.X, mv.Y)
	end
	local startStep, finishAll
	-- over the long bench nothing ever waits for a card: what comes next is said along the bottom while the eye walks there, and it is gone soon after the hands can begin
	local function teachWalking(first, go)
		if led > 0 or V.lesson or not first then return go() end -- told once in a visit is enough. The very first wand: no card, the hand of light shows it (UI/Lesson)
		local t, mine = V.teach, V
		local f = box(area, AW / 2, AH - 128, 1240, 128, { anchor = { 0.5, 0.5 }, z = 45, name = "Teach" })
		local c = Theme.slate(f, 0, 0, 1240, 128, {})
		local touch = Theme.device() == "touch"
		-- the name of it stands on top of the screen already: here is only what to do, as large as it goes; and while it is there the short line under the hands (UI/PlayView) keeps quiet
		text(c, if touch then t.touch else t.text, 36, 8, 1168, 112, { font = F.body, size = 42, align = "c", v = "m", wrap = true, scaled = true, min = 27 })
		mine.teaching = true
		Theme.open(f, "rise", true)
		local lived, gone, con = nil, false, nil
		local function leave()
			if gone then return end
			gone = true
			mine.teaching = nil
			con:Disconnect()
			Theme.close(f, "rise", function() f:Destroy() end, true)
		end
		p.skipTeach = nil
		local t0 = os.clock()
		con = RunService.RenderStepped:Connect(function()
			local now = os.clock()
			if V ~= mine then return leave() end
			if not lived and walking.live() then lived = now end
			if lived and now - lived > (if first then 2.2 else 0.5) and now - t0 > (if first then 3.6 else 1.6) or now - t0 > 14 then leave() end
		end)
		ui.bin:add(con)
		go()
	end
	local function teach(first, go)
		if walking and walking.live and V.game then return teachWalking(first, go) end
		if not first then -- he has done this one already: a breath, and the hands begin
			local mine = V
			task.delay(0.5, function() if V == mine then go() end end)
			return
		end
		local t = V.teach
		local w, h = 900, 330
		local f = box(area, AW / 2, AH / 2, w, h, { anchor = { 0.5, 0.5 }, z = 45, name = "Teach" })
		local c = Theme.slate(f, 0, 0, w, h, { seed = 12, mug = false })
		text(c, t.title or titles[steps[p.at]], 40, 22, w - 80, 76, { font = F.title, size = 66, align = "c", v = "m", scaled = true })
		local touch = Theme.device() == "touch"
		text(c, if touch then t.touch else t.text, 300, 104, w - 350, 150, { font = F.body, size = 40, v = "m", scaled = true })
		-- a little moving hand shows how
		local demo = box(c, 60, 100, 200, 180, { color = Theme.hex("#cfae72"), corner = 14, stroke = 3, strokeColor = C.inkFaint })
		local dot = box(demo, 100, 90, 1, 1, { z = 3 })
		if touch then
			box(dot, 0, 0, 50, 50, { color = C.inkSoft, trans = 0.25, corner = 0.5, anchor = { 0.5, 0.5 } })
		else
			Theme.glyph(dot, if t.icon == "press" then "Confirm" else "Stick", 0, 0, 66, {})
		end
		local path = box(demo, 0, 0, 200, 180, { z = 2 })
		if t.icon == "updown" then
			for i = 0, 9 do Theme.line(path, 10 + i * 18, 90 + math.sin(i * 0.7) * 36, 10 + (i + 1) * 18, 90 + math.sin((i + 1) * 0.7) * 36, 4, C.white, { round = true }) end
		elseif t.icon == "circle" then box(path, 100, 90, 110, 110, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 4, strokeColor = C.white })
		elseif t.icon == "trace" then Draw.poly(path, Draw.runeGlyph("mending"), 40, 30, 120, 5, C.white) end
		local ring = if t.icon == "press" then box(path, 100, 90, 10, 10, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 6, strokeColor = C.white }) else nil
		if t.second and not touch then
			Theme.glyph(c, "Confirm", 330, 276, 52)
			text(c, t.second, 368, 250, 470, 52, { font = F.hand, size = 34, v = "m", color = C.inkSoft, scaled = true })
		end
		Theme.open(f, "drop", true)
		Theme.sound("paper")
		local t0 = os.clock()
		local need = if first then 2.6 else 1.1
		local gone = false
		local con
		local function leave()
			if gone then return end
			gone = true
			con:Disconnect()
			Theme.close(f, "down", function() f:Destroy() end, true)
			go()
		end
		p.skipTeach = function() if os.clock() - t0 > 0.45 then leave() end end
		con = RunService.RenderStepped:Connect(function()
			local e = os.clock() - t0
			if t.icon == "updown" then dot.Position = UDim2.fromOffset(100 + math.sin(e * 1.3) * 60, 90 + math.sin((100 + math.sin(e * 1.3) * 60 - 10) / 18 * 0.7) * 36)
			elseif t.icon == "circle" then dot.Position = UDim2.fromOffset(100 + math.sin(e * 5) * 40 * math.exp(-(e % 1.6) * 2), 90 + math.cos(e * 4) * 34 * math.exp(-(e % 1.6) * 2))
			elseif t.icon == "trace" then
				local g = Draw.runeGlyph("mending")
				local k = (e * 1.5) % (#g - 1)
				local a, b, u = g[math.floor(k) + 1], g[math.floor(k) + 2], k % 1
				dot.Position = UDim2.fromOffset(40 + (a[1] + (b[1] - a[1]) * u) * 120, 30 + (a[2] + (b[2] - a[2]) * u) * 120)
			elseif ring then
				local k = 1 - e % 1
				ring.Size = UDim2.fromOffset(66 + k * 90, 66 + k * 90)
			end
			if e > need then leave() end
		end)
		ui.bin:add(con)
	end
	-- how it went, said in passing: a line of gold at the top that comes and goes while the feet are already moving
	local function passing(score, why)
		local f = box(stage, 940, 150, 760, 92, { anchor = { 0.5, 0.5 }, z = 46, name = "Passing" })
		f:SetAttribute("Glass", true)
		box(f, 0, 0, 760, 92, { color = C.glassLow, grad = { C.glassLow }, gradRot = 0, gradTrans = { 1, 0.15, 0.15, 1 }, z = 0 })
		text(f, verdict(score), 0, 0, 760, 58, { font = F.title, size = 54, color = if score >= 0.84 then C.brassLight else C.cream, align = "c", v = "m", scaled = true })
		local set = Theme.meter(f, 190, 62, 380, 26, { color = if score >= 0.84 then C.brassLight elseif score >= 0.5 then C.lantern else C.ash })
		set(0, true)
		set(score)
		if why then -- and what would have made it better
			local g = box(f, 380, 130, 760, 56, { anchor = { 0.5, 0.5 }, z = 1, name = "Why" })
			box(g, 0, 0, 760, 56, { color = C.glassLow, grad = { C.glassLow }, gradRot = 0, gradTrans = { 1, 0.15, 0.15, 1 }, z = 0 })
			text(g, why, 0, 4, 760, 48, { font = F.hand, size = 42, color = C.cream, align = "c", v = "m", scaled = true })
		end
		Theme.pop(f, 0.86, 0.35)
		Theme.sound(if score >= 0.84 then "perfect" else "tick", { vol = 0.7 })
		kit.rumble(0.25 + 0.3 * score, 0.3, 0.12)
		task.delay(if why then 3.2 else 1.9, function() if f.Parent then Theme.tween(f, 0.4, { Position = f.Position + UDim2.fromOffset(0, -330) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) task.delay(0.42, function() f:Destroy() end) end end)
	end
	local tagOfStep
	local function stampStep(id, score, done)
		local w = 560
		local f = box(area, AW / 2, AH / 2, w, 190, { anchor = { 0.5, 0.5 }, z = 46, rot = -3 })
		local c = Theme.slate(f, 0, 0, w, 190, { seed = 15, tone = "white", mug = false })
		text(c, verdict(score), 30, 18, w - 200, 90, { font = F.title, size = 62, v = "m", scaled = true })
		Draw.pips(c, 34, 142, math.floor(score * 5 + 0.5), 5, 34, C.wax, 2)
		Theme.open(f, "drop", true)
		Theme.sound("paper")
		task.delay(0.34, function()
			if not f.Parent then return end
			local col = if score >= 0.84 then C.wax elseif score >= 0.5 then C.bottle else Theme.hex("#5a4632")
			local s = Theme.waxSeal(f, w - 96, 96, 136, { color = col, letter = tostring(math.floor(score * 100 + 0.5)), seed = 6, z = 8, rot = 9 })
			Theme.pop(s, 2.4, 0.22)
			Theme.sound("seal")
			kit.rumble(0.7, 0.3, 0.12)
			task.delay(0.12, function() motes:burst("wax", AW / 2 + w / 2 - 96, AH / 2, 14) end)
			Theme.shake(area, 8, 0.2)
		end)
		tagOfStep = f
		task.delay(1.5, function()
			if f.Parent then Theme.close(f, "left", function() f:Destroy() end, true) end
			done()
		end)
	end
	startStep = function(i)
		p.at = i
		local id = steps[i]
		for _, b in buttons do b:Destroy() end
		buttons = {}
		for k, m in medals do
			m.veil.BackgroundTransparency = if k == id then 1 elseif p.scores[k] then 0.75 else 0.35
			Theme.tween(m.m, 0.3, { Size = UDim2.fromOffset(if k == id then 98 else 84, if k == id then 98 else 84) }, Enum.EasingStyle.Back)
		end
		dimF.BackgroundTransparency = 1
		V = (if walking then Walk[id] else views[id])(area, { w = AW, h = AH, wood = job.wood, core = job.core, rune = design.rune, handle = design.handle, tier = math.max(if id == "carve" then wood.tier or 1 elseif id == "core" or id == "flick" then core.tier or 1 else math.max(wood.tier or 1, core.tier or 1), 1), seed = seed + i, assist = if led == 2 then 1 elseif led == 1 then math.max(0.7, ui.assist()) else ui.assist(), lesson = led > 0, quiet = led == 1, skill = skillFor(id), id = job.jobId, pattern = design.pattern, stage = ui.data.stage, chain = Chain.setup(work, id, Draw.items()) }, kit)
		log = Link.new()
		head.Text = if V.title then V.title elseif id == "carve" then "Shaping the wood" elseif id == "core" then (if job.core == "none" then "Stuffing it with string" else `Threading: {string.lower(core.name)}`) elseif id == "bind" then "Binding the rune" else "The first flick"
		slipT.Text = if job.lucky and i == 1 then "Every tenth wand is a lucky one, and this is it: five times the luck." else V.say or ""
		slip.Position = UDim2.fromOffset(940, 984)
		Theme.pop(slip, 0.8)
		if V.brief then -- the hands are the picture: the tip says its piece and gets out of their way
			local mine = V
			task.delay(V.brief, function()
				if V == mine and slip.Parent then Theme.tween(slip, 0.5, { Position = UDim2.fromOffset(940, 1240) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
			end)
		end
		V.render(0)
		local first = not taught[V.key or id]
		taught[V.key or id] = true
		teach(first, function()
			running = true
			Theme.sound("good", { vol = 0.4 })
		end)
	end
	local function wipe()
		if V then V.stop() end
		V = nil
		for _, c in area:GetChildren() do if c ~= dimF and c.Name ~= "Teach" then c:Destroy() end end
		praiseBox = nil
	end
	finishAll = function()
		over = true
		local msg = { jobId = job.jobId }
		for k, v in p.scores do msg[k] = v end
		msg.marks = Chain.finish(work).marks
		if not p.sent then
			p.sent = true
			ui.send("CraftDone", msg)
		end
		slip.Position = UDim2.fromOffset(940, 984)
		head.Text = "On the cushion"
		local w = box(area, AW / 2, AH / 2, 10, 10, { z = 5 })
		w.Visible = not walking -- over the long bench the wand itself is there, in the hand
		Theme.slate(w, -600, -130, 1200, 260, { seed = 21, tone = "old", rot = 1 })
		Draw.wand(w, 0, 0, 1000, { wood = job.wood, core = job.core, rune = design.rune, handle = design.handle, pattern = design.pattern, id = job.jobId }, { thick = 84, rot = -1.5, z = 4 })
		local l = partners()
		slipT.Text = "It is making up its mind."
		for _, q in l do for _, ro in q.roles do if not q.done[ro] then slipT.Text = `{q.name} is still at it: {string.lower(titles[ro] or ro)}.` end end end
		p.waiting = os.clock()
		Theme.pop(slip, 0.8)
	end
	local function endStep()
		running = false
		local id = steps[p.at]
		local sc = V.sim:score()
		p.scores[id] = math.floor(sc * 1000 + 0.5) / 1000
		if walking and walking.good then -- well done, again and again: the wand wakes up
			local n = walking.good(sc)
			local words = { nil, "It stirs", "It hums", "It is alive" }
			if sc >= 0.85 and n and words[n] then task.delay(0.2, function() if root.Parent then kit.shout(words[n]) end end) end
		end
		local before = #work.marks
		local slips = V.slips
		if slips == nil and type(V.result) == "function" then -- the live lathe and the furnace report through V.result()
			local okR, r = pcall(V.result)
			if okR and type(r) == "table" then slips = r.slips end
		end
		Chain.result(work, id, Link.result(log, id, p.scores[id], V.sim, slips))
		busy = os.clock()
		if job.coop and steps[p.at + 1] then -- each part is handed in as it is done: the friends see it ticked off, and if he has to go only what is left goes to somebody else
			ui.send("CraftDone", { jobId = job.jobId, [id] = p.scores[id], marks = Chain.finish(work).marks })
		end
		if walking and walking.live and V.game then -- straight on: the walk is the breath between two games
			local okW, why = pcall(function() return require(Shared.CraftLesson).why(V.game, sc) end)
			passing(sc, if okW then why else nil)
			local beat = Link.after[id]
			if beat then
				Chain.setup(work, beat, Draw.items())
				Chain.result(work, beat)
			end
			task.defer(function()
				if not root.Parent or over then return end
				wipe()
				if steps[p.at + 1] then startStep(p.at + 1) else finishAll() end
			end)
			return
		end
		task.delay(0.45, function()
			if not root.Parent then return end
			stampStep(id, sc, function()
				if not root.Parent then return end
				wipe()
				local beat = Link.after[id]
				if p.scores[id] == nil or not beat then return end
				local hints = Chain.setup(work, beat, Draw.items())
				Chain.result(work, beat)
				local fresh = {}
				for i = before + 1, #work.marks do table.insert(fresh, work.marks[i]) end
				slip.Position = UDim2.fromOffset(940, 984)
				head.Text = Beats.list[beat].title
				slipT.Text = Beats.list[beat].say
				skipBeat = Beats.play({ id = beat, area = area, w = AW, h = AH, wand = { wood = job.wood, core = job.core, rune = if beat == "bore" or beat == "seal" then "none" else design.rune, handle = design.handle, pattern = design.pattern, id = job.jobId },
					hints = hints, marks = fresh, motes = motes, kit = kit, station = if walking then walking else ui.optional(if beat == "quench" then "ForgeView" elseif beat == "label" then "WandInspect" else "CoreDesk"), done = function()
						skipBeat = nil
						if not root.Parent or over then return end
						if steps[p.at + 1] then startStep(p.at + 1) else finishAll() end
					end })
			end)
		end)
	end
	-- a partner leans on the bench: brace for a small reward, or lose your line for a moment
	local function braceStart(name)
		local f = box(area, 330, 210, 470, 150, { anchor = { 0.5, 0.5 }, z = 43, rot = -4 })
		local c = Theme.slate(f, 0, 0, 470, 150, { tone = "rose", seed = 5, mug = false })
		text(c, "Brace!", 26, 8, 300, 70, { font = F.title, size = 58, color = C.inkRed, v = "m" })
		text(c, `{name} is hammering`, 26, 80, 330, 54, { font = F.hand, size = 32, scaled = true, v = "m" })
		local b = Theme.button(f, 350, 24, 104, 104, { z = 9, on = function() if brace then brace.hit() end end })
		b.Selectable = false
		if Theme.device() == "touch" then Theme.waxSeal(b, 52, 52, 100, { letter = "!" }) else Theme.glyph(b, "Alt", 52, 52, 88) end
		Theme.open(f, "left", true)
		Theme.sound("knot", { pitch = 0.8, vol = 0.6 })
		brace = { t = 1.05, f = f }
		local function fin(ok)
			brace = nil
			Theme.close(f, "left", function() f:Destroy() end, true)
			nextBrace = 3.6
			if ok then
				p.braced = (p.braced or 0) + 1
				Theme.sound("wood")
				kit.shout("Held", C.inkGreen)
			elseif V then
				V.sim:jolt(0.09)
				kit.shake(18, 0.3)
				Theme.sound("thump")
			end
		end
		brace.hit = function() fin(true) end
		brace.miss = function() fin(false) end
	end
	local told, born = os.clock(), os.clock()
	ui.bin:add(RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 1 / 20)
		local now = os.clock()
		if not over and now - told > 7 and now - math.max(pointer.at or 0, axisAt or 0, p.acted or 0, born) < 14 then -- slow, but here: nobody takes the work away (server/Crafting.working)
			told = now
			ui.send("CraftStart", { at = job.jobId })
		end
		if V then
			if running and not p.asking then
				local inp = gather()
				if V.feed then V.feed(inp) end
				-- fixed small steps, so a slow frame plays the same game
				local n = math.max(1, math.ceil(dt / (1 / 60) - 0.01))
				for k = 1, n do
					local evs = if V.stepWith then V.stepWith(dt / n, inp) else V.sim:step(dt / n, inp)
					if k == 1 then inp.pinch, inp.press = nil, nil end
					for _, e in evs do
						Link.hear(log, steps[p.at], e, V.sim)
						V.event(e)
					end
				end
				if job.coop and #steps < 4 and led == 0 and not walking then -- over the long bench nobody is asked to "Brace!" every four seconds in the middle of a game: it covered the work on a phone, gave nothing, and cost nothing but the thread
					if brace then
						brace.t -= dt
						if brace.t <= 0 then brace.miss() end
					else
						nextBrace -= dt
						if nextBrace <= 0 and V.progress() < 0.85 then
							local l = partners()
							local who
							for _, q in l do for _, ro in q.roles do if not q.done[ro] then who = q.name end end end
							if who then braceStart(who) else nextBrace = 4 end
						end
					end
				end
				if V.sim.done then
					if brace then brace.hit() end
					endStep()
				end
			end
			if V then
				V.render(dt)
				slider.Position = UDim2.new(0, 10 + 980 * V.progress(), 0, 17)
			end
		elseif over and p.waiting and os.clock() - p.waiting > 25 then
			p.waiting = nil
			ui.close()
		end
	end))
	-- steady hands
	local assistB = Theme.button(stage, 1500, 948, 350, 74, { z = 8, reach = 20, name = "Assist", sound = "press", on = function() p.toggleAssist() end })
	local ac = Theme.slate(assistB, 0, 0, 350, 74, { seed = 3, tone = "old", mug = false, stain = false })
	local al = text(ac, "", 64, 0, 270, 72, { font = F.hand, size = 31, v = "m", scaled = true })
	Theme.glyph(assistB, "Extra", 36, 37, 46)
	assistB.Selectable = false
	if led > 0 then assistB.Visible, slip.Visible = false, false end -- one thing at a time: the line under the hands
	local function assistText() al.Text = if ui.assist() > 0 then "Steady hands: on" else "Steady hands: off" end
	assistText()
	function p.toggleAssist()
		if led > 0 then return end
		ui.UI.setAssist(ui.assist() == 0)
		assistText()
		Theme.pop(assistB, 1.08)
		if p.at and not running and not p.scores[steps[p.at]] and V and V.sim.t == 0 then -- not begun yet: takes effect now
			local i = p.at
			if p.skipTeach then p.skipTeach() end
			running = false
			wipe()
			startStep(i)
		end
	end
	-- LEAVE: top left on every screen, from the first moment to the last; B on a pad, Esc on keys. Nothing cut yet: gone at once. Otherwise it is asked once, and the work stands still meanwhile (Jamie, 2 Jan 16:29)
	do
		local touch = Theme.device() == "touch"
		local free = touch and (function() local okB, r = pcall(function() return (game:GetService("GuiService") :: any).TopbarInset end) return okB and typeof(r) == "Rect" and r.Height or 58 end)() or 0
		local k = ui.canvas.AbsoluteSize.Y / math.max(1, chh)
		local lv = Theme.brassButton(root, 24, if touch then free / math.max(k, 0.01) + 10 else 116, 230, if touch then 100 else 80, { name = "Leave", text = "Leave", size = if touch then 46 else 38, z = 60, sound = "back", on = function() p.leave() end })
		lv.Selectable = false
		if not touch then Theme.glyph(lv, "Back", 226, 76, 40, { z = 12 }) end
		function p.onLeave(at)
			if not touch and Theme.device() ~= "keyboard" then return false end
			local a, s = lv.AbsolutePosition, lv.AbsoluteSize
			return at.X > a.X - 8 and at.X < a.X + s.X + 8 and at.Y > a.Y - 8 and at.Y < a.Y + s.Y + 8
		end
		local function go()
			if over then return end
			over, running, p.sent, p.asking = true, false, true, nil
			ui.send("CraftStart", { leave = job.jobId })
			ui.close()
		end
		local function stay()
			local q = p.asking
			p.asking = nil
			pointer.down, pointer.touch = false, nil
			if q then Theme.close(q, "pop", function() q:Destroy() end, true) end
			if Theme.device() == "gamepad" then game:GetService("GuiService").SelectedObject = nil end
		end
		function p.leave()
			if over and p.waiting then return ui.close() end -- his part is handed in and a friend is still at his: he may go and do something else, the wand is shown to him all the same when it is done
			if over then return end
			if p.asking then return stay() end
			if next(p.scores) == nil and not (V and running and V.progress() > 0.02) then return go() end
			local q = box(root, cw / 2, chh / 2, 1000, 430, { anchor = { 0.5, 0.5 }, z = 70, name = "AskLeave" })
			p.asking = q
			local sl = Theme.slate(q, 0, 0, 1000, 430, { seed = 4, z = 1 })
			text(sl, "Leave this wand?", 50, 34, 900, 90, { font = F.title, size = 64, color = C.brassLight, align = "c", v = "m", z = 5 })
			text(sl, if job.coop then "Your part goes to the others at the bench." else "What you have cut so far is lost. The wood goes back on the shelf.", 70, 130, 860, 110, { font = F.body, size = 38, color = C.cream, align = "c", v = "m", scaled = true, min = 28, z = 5 })
			local keep = Theme.brassButton(sl, 60, 274, 420, 110, { name = "Keep", text = "Keep going", color = "green", size = 44, z = 6, on = stay })
			Theme.brassButton(sl, 520, 274, 420, 110, { name = "LeaveIt", text = "Leave it", color = "red", size = 44, z = 6, on = go })
			Theme.open(q, "pop")
			Theme.focus(keep)
		end
	end
	function p.action(a)
		p.acted = os.clock()
		if p.asking then return end
		if a == "Extra" then return p.toggleAssist() end
		if a == "Alt" and brace then return brace.hit() end
		if not running then
			if (a == "Confirm" or a == "Cast" or a == "Interact") and skipBeat then return skipBeat() end
			if a == "Confirm" or a == "Cast" or a == "Interact" then if p.skipTeach then p.skipTeach() end end
			return
		end
		if a == "Confirm" or a == "Cast" or a == "Alt" then
			if V and V.press and not (a == "Cast" and Theme.device() == "touch" and V.noTouchPress) then V.press() end
		end
	end
	function p.back()
		if not over then
			p.leave()
			return true
		end
		return p.waiting ~= nil and os.clock() - p.waiting < 6
	end
	-- somebody left the bench: their steps are ours now
	function p.more(j)
		if j.jobId ~= job.jobId then return false end
		local extra = {}
		for _, s in order do if table.find(j.steps or {}, s) and p.scores[s] == nil and not table.find(steps, s) then table.insert(extra, s) end end
		for _, s in extra do
			table.insert(steps, s)
			medals[s].mine = true
		end
		if #extra > 0 and over then
			over, p.waiting, p.sent = false, nil, false
			wipe()
			startStep(#steps - #extra + 1) -- the record goes on: the marks of both halves are sent again and the server keeps only the new steps
		end
		return true
	end
	function p.update(patch) if patch.crafting or patch.players then
		if patch.crafting and not over and not patch.crafting[job.jobId] then -- the shop moved, or the job ran out of time: the wood is back on the shelf
			over, running, p.sent = true, false, true
			Theme.sound("bad", { vol = 0.4 })
			ui.close()
			return
		end
		local j = (ui.data.crafting or {})[job.jobId]
		if not over and j and not j.lobby and type(j.roles) == "table" and next(j.roles) and j.roles[ui.me] == nil then -- we were away too long and somebody has taken our part (server/Crafting): no work for nothing
			over, running, p.sent = true, false, true
			ui.close()
			local H = script.Parent.Parent:FindFirstChild("Hud")
			if H then require(H).toast({ text = "You were a while. Somebody has finished your part.", tone = "info", icon = "wand" }) end
			return
		end
		if patch.crafting and not over and j and not j.lobby and type(j.roles) == "table" and j.roles[ui.me] then -- a friend with his hands free has taken a part of ours that we had not come to (server/Crafting.share)
			local mine, here = j.roles[ui.me], p.at or 0
			for i = #steps, 1, -1 do
				local s = steps[i]
				if i >= here and here > 0 and #mine > 0 and p.scores[s] == nil and not table.find(mine, s) then
					table.remove(steps, i)
					medals[s].mine = false
					if i == here then -- it had just begun when he took it: it is his
						running = false
						wipe()
						p.at = here - 1
						finishAll()
					end
				end
			end
		end
		drawRail()
		if over and p.waiting then
			for _, q in partners() do for _, ro in q.roles do if not q.done[ro] then slipT.Text = `{q.name} is still at it: {string.lower(titles[ro] or ro)}.` end end end
		end
	end end
	function p.forced() -- the phase ended under our hands: hand in what there is
		if p.sent then return end
		p.sent = true
		local msg = { jobId = job.jobId }
		for _, s in steps do msg[s] = p.scores[s] or (V and steps[p.at] == s and V.sim:score() * V.progress()) or 0 end
		msg.marks = Chain.finish(work).marks
		ui.send("CraftDone", msg)
	end
	function p.destroy()
		if V then V.stop() end
		if walking then walking.close() end
		motes:destroy()
	end
	p.debug = function() return { V = V, running = running, over = over, steps = steps } end
	task.delay(0.35, function() if root.Parent then startStep(1) end end)
	return p
end
