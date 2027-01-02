--!nonstrict
-- Small hand-made instruments for the mission games, drawn with UI/Theme. Owner: missions.
-- Use through C:ui(name, opts) so that they vanish with the mission. All sizes are Theme design pixels (1920×1080). Every widget has .destroy().
--   hint{action, text}                      a button and what it does, bottom centre
--   swing{}      .set(x -1..1) .hit(q 0..1) .fill(k)      a swinging axe over a chalk mark
--   beat{both, side}  .add(i, t, side) .step(now) .judge(i, q, streak) .tempo    strokes run towards the saw's edge
--   dial{good, max}   .set(value, sway) .word(text)      a protractor with a needle and two stakes
--   hush{label}       .set(noise 0..1, limit 0..1, breath -1..1)     an ear trumpet: how loud we are, how deep he sleeps
--   pull{label}       .set(k 0..1, lo, hi, danger)     a strained line with a window to let go in
local Players = game:GetService("Players")
local Theme = require("../UI/Theme") :: any
local C, F = Theme.C, Theme.F
local Ui = {}
local gui, canvas
local function stage()
	if not gui or not gui.Parent then
		gui = Instance.new("ScreenGui")
		gui.Name = "MissionGui"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 6
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		canvas = Theme.canvas(gui, "Missions")
	end
	return canvas
end
-- a frame whose centre sits at the middle of the screen + (0, y from the bottom)
local function holder(w, h, up, style)
	local f = Theme.box(stage(), UDim.new(0.5, 0), UDim.new(1, -up), w, h, { anchor = { 0.5, 1 }, name = "Instrument" })
	Theme.open(f, style or "rise", true)
	local dead = false
	return f, function()
		if dead then return end
		dead = true
		Theme.close(f, style or "rise", function() f:Destroy() end, true)
	end
end
-- a ring in the world round the thing that is meant, the same as on the bench (client/UI/Lesson) → { at(position | nil), destroy }
function Ui.mark(size)
	local part, mark = Instance.new("Part"), Instance.new("BillboardGui")
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Transparency, part.Size = "Mark", true, false, false, false, 1, Vector3.new(0.1, 0.1, 0.1)
	mark.Name, mark.LightInfluence, mark.AlwaysOnTop, mark.MaxDistance, mark.Size, mark.Enabled = "Mark", 0, true, 160, UDim2.new(size or 1.7, 16, size or 1.7, 16), false
	local hoop, edge, round = Instance.new("Frame"), Instance.new("UIStroke"), Instance.new("UICorner")
	hoop.AnchorPoint, hoop.Position, hoop.Size, hoop.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8), 1
	edge.Color, edge.Thickness, round.CornerRadius = Color3.fromHex("#ffe2a8"), 3.5, UDim.new(0.5, 0)
	edge.Parent, round.Parent, hoop.Parent = hoop, hoop, mark
	mark.Parent, part.Parent = part, workspace
	return {
		at = function(pos)
			mark.Enabled = pos ~= nil
			if not pos then return end
			part.CFrame = CFrame.new(pos)
			local t = os.clock() * 4.2
			local k = 0.72 + 0.16 * math.sin(t)
			hoop.Size, edge.Transparency = UDim2.fromScale(k, k), 0.1 + 0.3 * (0.5 + 0.5 * math.sin(t))
		end,
		destroy = function() part:Destroy() end,
	}
end
-- the button that is meant, as it looks on the thing in your hands. A phone had none at all (2 Jan): "Behind you" and no word of which button. Now it is the same disc, the same colour and the same word as under the thumb
local function button(wood, action, x, y)
	local dev = Theme.device()
	if dev ~= "touch" then return Theme.glyph(wood, if action ~= "Move" then action elseif dev == "gamepad" then "L" else "WASD", x, y, 54, { z = 8 }) end
	local P = require("../Feel/Touch").PLACE[action]
	if not P and action ~= "Move" and action ~= "Look" then return nil end
	local d = Theme.box(wood, x - 4, y, 78, 78, { anchor = { 0.5, 0.5 }, color = Theme.hex(P and P.tone or "#3a2415"), corner = 0.5, stroke = 3, strokeColor = C.brass, z = 8, name = "Meant" })
	if P then Theme.text(d, P.text, 4, 0, 70, 78, { font = F.bold, size = 27, color = C.cream, align = "c", v = "m", scaled = true, min = 12, z = 9 })
	else Theme.box(d, 39, 39, 38, 38, { anchor = { 0.5, 0.5 }, color = C.cream, corner = 0.5, z = 9 }) end
	return d
end
function Ui.hint(o)
	local w = math.clamp(120 + #(o.text or "") * 17, 260, 900)
	local f, destroy = holder(w, 74, 150, "pop")
	local wood = Theme.wood(f, 0, 0, w, 74, { tone = "dark", seed = 4, nails = false, corner = 10 })
	if o.action then button(wood, o.action, 48, 37) end
	local l = Theme.text(wood, o.text or "", 94, 0, w - 108, 72, { font = F.body, size = 31, color = C.paperLight, v = "m", scaled = true, min = 22, z = 8 })
	return { destroy = destroy, text = function(t) l.Text = t end, pulse = function() Theme.pop(f, 1.08, 0.2) end }
end
-- how one leans: a knob that goes from side to side, and the words of the thing in your hands. → { destroy, at(k) } k = -1..1: where your own stick is, once you have moved it
Ui.LEAN = { touch = "Slide your left thumb to lean", gamepad = "Left stick: lean left and right", keyboard = "A and D: lean left and right" }
function Ui.lean()
	local words = Ui.LEAN[Theme.device()] or Ui.LEAN.keyboard
	local w = 640
	local f, destroy = holder(w, 112, 240, "pop") -- above the place of Ui.hint: both may be up
	local wood = Theme.wood(f, 0, 0, w, 112, { tone = "dark", seed = 6, nails = false, corner = 10 })
	Theme.text(wood, words, 20, 6, w - 40, 50, { font = F.body, size = 31, color = C.paperLight, align = "c", v = "m", scaled = true, min = 22, z = 8 })
	Theme.box(wood, w / 2 - 150, 78, 300, 8, { color = C.brassDark, corner = 4, z = 8 })
	local knob = Theme.box(wood, w / 2, 82, 40, 40, { anchor = { 0.5, 0.5 }, color = C.honey, corner = 0.5, stroke = 4, strokeColor = C.dark, z = 9 })
	return { destroy = destroy, at = function(k) knob.Position = UDim2.fromOffset(w / 2 + 130 * math.clamp(k, -1, 1), 82) end }
end
local function chalkLine(p, x1, y1, x2, y2, t, z) return Theme.line(p, x1, y1, x2, y2, t or 5, C.paperLight, { round = true, trans = 0.12, z = z or 5 }) end
function Ui.swing()
	local f, destroy = holder(560, 250, 240)
	Theme.wood(f, 40, 176, 480, 62, { tone = "oak", seed = 9, corner = 6 })
	local pts = {}
	for i = 0, 18 do
		local a = math.rad(-52 + 104 * i / 18)
		pts[i] = { 280 + math.sin(a) * 300, 480 - math.cos(a) * 330 }
	end
	for i = 0, 17 do
		local mid = i >= 7 and i <= 10
		Theme.line(f, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], if mid then 13 else 5, if mid then C.brass else C.paperLight, { round = true, trans = if mid then 0.05 else 0.45, z = 4 })
	end
	chalkLine(f, 280, 128, 280, 172, 6, 6)
	local axe = Theme.box(f, 280, 480, 2, 2, { anchor = { 0.5, 0.5 }, z = 7 })
	local shaft = Theme.box(axe, 0, -350, 14, 190, { anchor = { 0.5, 0 }, color = Theme.hex("#a0743f"), corner = 6, z = 7, stroke = 2, strokeColor = C.dark })
	Theme.box(shaft, 7, 4, 78, 46, { anchor = { 0.28, 0 }, grad = { Theme.hex("#dfe3e4"), Theme.hex("#8d9499"), Theme.hex("#565c61") }, corner = 9, stroke = 2, strokeColor = C.shadow, z = 8 })
	local tube = Theme.meter(f, 90, 190, 380, 34, { color = C.honey, z = 8 })
	return {
		destroy = destroy,
		set = function(x) axe.Rotation = x * 52 end,
		fill = function(k) tube(k) end,
		hit = function(q)
			Theme.shake(f, 5 + 12 * q, 0.22)
			local t = Theme.text(f, if q > 0.85 then "True!" elseif q > 0.5 then "Good" else "Glancing", 180, 60, 200, 50, { font = F.head, size = 44, color = if q > 0.5 then C.brassLight else C.paperGrey, align = "c", z = 10, stroke = 2, strokeColor = C.shadow })
			Theme.tween(t, 0.6, { Position = t.Position - UDim2.fromOffset(0, 46), TextTransparency = 1 })
			task.delay(0.65, function() t:Destroy() end)
		end,
	}
end
function Ui.beat(o)
	local W = 860
	local f, destroy = holder(W, 190, 190)
	-- the saw itself is the track: a long blade with teeth, two turned handles
	Theme.box(f, 60, 70, W - 120, 52, { grad = { Theme.hex("#cfd3d2"), Theme.hex("#9aa0a2"), Theme.hex("#63696c") }, stroke = 2, strokeColor = C.shadow, z = 2, corner = 4 })
	for i = 0, 36 do Theme.box(f, 74 + i * 20, 122, 15, 15, { anchor = { 0.5, 0.5 }, rot = 45, color = Theme.hex("#83898c"), z = 1 }) end
	for _, x in { 34, W - 34 } do Theme.box(f, x, 96, 34, 128, { anchor = { 0.5, 0.5 }, grad = { Theme.hex("#8a5a33"), Theme.hex("#5a371d") }, gradRot = 0, corner = 15, stroke = 2, strokeColor = C.shadow, z = 4 }) end
	local X0 = W / 2
	Theme.line(f, X0, 40, X0, 152, 8, C.brassLight, { round = true, z = 6 })
	local ring = Theme.box(f, X0, 96, 84, 84, { anchor = { 0.5, 0.5 }, corner = 0.5, stroke = 6, strokeColor = C.brass, z = 6 })
	local marks, streakL = {}, Theme.text(f, "", X0 - 200, 0, 400, 40, { font = F.head, size = 38, color = C.brassLight, align = "c", v = "m", z = 9, stroke = 2, strokeColor = C.shadow })
	local both, mine = o.both, o.side
	return {
		destroy = destroy,
		role = function(b, s) both, mine = b, s end,
		add = function(i, t, side)
			if marks[i] then return end
			local ours = both or side == mine
			local m = Theme.box(f, X0, 96, 64, 64, { anchor = { 0.5, 0.5 }, z = 7 })
			Theme.box(m, 0, 0, 64, 64, { corner = 0.5, color = if ours then C.dark else Theme.hex("#6d7274"), trans = if ours then 0 else 0.35, stroke = 3, strokeColor = if ours then C.brass else C.paperGrey, z = 7 })
			if ours then Theme.glyph(m, if side == 1 then "Cast" else "Ward", 32, 32, 50, { z = 8 }) end
			marks[i] = { f = m, t = t, dir = if side == 1 then 1 else -1, ours = ours }
		end,
		step = function(now)
			for i, m in marks do
				local d = m.t - now
				if d < -0.45 then
					m.f:Destroy()
					marks[i] = nil
				else
					m.f.Position = UDim2.fromOffset(X0 + m.dir * d * 250, 96)
				end
			end
			local near = 1
			for _, m in marks do if m.ours then near = math.min(near, math.abs(m.t - now)) end end
			ring.Size = UDim2.fromOffset(84 + 22 * math.max(0, 1 - near * 4), 84 + 22 * math.max(0, 1 - near * 4))
		end,
		judge = function(i, q, streak)
			local m = marks[i]
			if m then
				marks[i] = nil
				Theme.tween(m.f, 0.18, { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(X0, 60) })
				task.delay(0.18, function() m.f:Destroy() end)
			end
			Theme.pop(ring, 1 + 0.35 * q, 0.25)
			if q < 0.3 then Theme.shake(f, 8, 0.2) end
			streakL.Text = if streak >= 6 then "In the swing of it  ×" .. streak elseif q > 0.85 then "Sweet" elseif q < 0.3 then "It judders" else ""
			if streakL.Text ~= "" then Theme.pop(streakL, 1.2, 0.25) end
		end,
		late = function() streakL.Text = "Missed the pull" Theme.shake(f, 6, 0.2) end,
	}
end
function Ui.dial(o)
	local f, destroy = holder(520, 250, 200)
	local cx, cy, r = 260, 236, 200
	local plate = Theme.box(f, cx, cy, r * 2 + 44, r * 2 + 44, { anchor = { 0.5, 0.5 }, corner = 0.5, grad = { Theme.hex("#f0d9a0"), C.brass, C.brassDark }, stroke = 4, strokeColor = C.shadow, z = 1 })
	f.ClipsDescendants = true
	local face = Theme.box(plate, 22, 22, r * 2, r * 2, { corner = 0.5, color = C.paperOld, z = 2 })
	local function at(deg, d) local a = math.rad(deg) return cx + math.sin(a) * d, cy - math.cos(a) * d end
	for d = -60, 60, 10 do
		local x1, y1 = at(d, r - 8)
		local x2, y2 = at(d, r - (if d % 30 == 0 then 36 else 22))
		Theme.line(f, x1, y1, x2, y2, 4, C.inkSoft, { z = 4 })
	end
	local k = 60 / (o.max or 40)
	for _, s in { -1, 1 } do -- the stakes
		local x1, y1 = at(s * (o.good or 14) * k, r - 2)
		local x2, y2 = at(s * (o.good or 14) * k, r - 70)
		Theme.line(f, x1, y1, x2, y2, 11, Theme.hex("#8c1721"), { round = true, z = 5 })
	end
	local needle = Theme.box(f, cx, cy, 2, 2, { anchor = { 0.5, 0.5 }, z = 6 })
	Theme.box(needle, 0, -r + 26, 12, r - 26, { anchor = { 0.5, 0 }, color = C.dark, corner = 6, z = 6 })
	Theme.box(needle, 0, -r + 30, 66, 60, { anchor = { 0.5, 0.35 }, color = Theme.hex("#7a5226"), corner = 0.5, stroke = 3, strokeColor = C.dark, z = 7 })
	Theme.box(f, cx, cy, 60, 60, { anchor = { 0.5, 0.5 }, corner = 0.5, grad = { C.brassLight, C.brassDark }, stroke = 3, strokeColor = C.shadow, z = 8 })
	local shown = nil
	return { destroy = destroy, set = function(v, sway) -- + is the left-hand stake, so the needle goes left
		local want = -v * k + (sway or 0) * 2.5
		shown = if shown then shown + (want - shown) * 0.25 else want
		needle.Rotation = shown
		face.BackgroundColor3 = if math.abs(v) < (o.good or 14) then C.paperLight else C.paperOld
	end }
end
function Ui.hush(o)
	local f, destroy = holder(620, 132, 210)
	local content = Theme.slate(f, 0, 0, 620, 132, { tone = "old", seed = 12, stain = true })
	Theme.text(content, o.label or "", 26, 8, 560, 40, { font = F.hand, size = 32, color = C.ink, v = "m", scaled = true })
	local set, tube = Theme.meter(f, 96, 62, 490, 44, { color = C.bottle, z = 6 })
	local mark = Theme.line(tube, 200, -6, 200, 50, 6, C.wax, { round = true, z = 9 })
	-- the ear trumpet
	Theme.box(f, 54, 84, 62, 62, { anchor = { 0.5, 0.5 }, corner = 0.5, grad = { C.brassLight, C.brassDark }, stroke = 3, strokeColor = C.shadow, z = 7 })
	local ear = Theme.box(f, 54, 84, 34, 34, { anchor = { 0.5, 0.5 }, corner = 0.5, color = C.shadow, z = 8 })
	return { destroy = destroy, set = function(noise, limit, breath)
		local over = noise / math.max(limit, 0.01)
		set(noise, true, if over > 0.9 then C.bad elseif over > 0.6 then C.honey else C.bottle)
		mark.Position = UDim2.fromOffset(6 + 478 * math.clamp(limit, 0, 1), 22)
		local s = 26 + 16 * math.max(0, breath or 0)
		ear.Size = UDim2.fromOffset(s, s)
	end, label = function(t) local l = content:FindFirstChildWhichIsA("TextLabel", true) if l then l.Text = t end end, jolt = function() Theme.shake(f, 12, 0.35) end }
end
function Ui.pull(o)
	local f, destroy = holder(640, 120, 210)
	local wood = Theme.wood(f, 0, 0, 640, 120, { tone = "walnut", seed = 21, corner = 12 })
	Theme.text(wood, o.label or "", 30, 6, 580, 42, { font = F.body, size = 30, color = C.paperLight, align = "c", v = "m", scaled = true, z = 6 })
	local set, tube = Theme.meter(f, 40, 56, 560, 46, { color = C.lantern, z = 6 })
	local win = Theme.box(tube, 100, 6, 80, 34, { color = C.good, trans = 0.35, corner = 6, z = 8 })
	return { destroy = destroy, set = function(k, lo, hi, danger)
		set(k, true, if k > hi then C.bad else C.lantern)
		win.Position = UDim2.fromOffset(6 + 548 * lo, 6)
		win.Size = UDim2.fromOffset(548 * (hi - lo), 34)
		if danger then f.Rotation = math.sin(os.clock() * 60) * 0.8 else f.Rotation = 0 end
	end }
end
-- how it went: the seal, what you did (a bar each), and what would have made it better. Goes by itself.   medal{grade, rows = {{text,k,n}}, tip, best}
local METAL = { gold = Color3.fromHex("#e8b647"), silver = Color3.fromHex("#b9c4cf"), bronze = Color3.fromHex("#b06a3a") }
function Ui.medal(o)
	local rows = o.rows or {}
	local z = o.prize
	local h = 128 + #rows * 46 + (if z then 50 else 0) + (if o.tip then 62 else 14)
	local f = Theme.box(stage(), UDim.new(0.5, 0), UDim.new(0, 118), 860, h, { anchor = { 0.5, 0 }, name = "Medal" })
	local pane = Theme.glass(f, 0, 0, 860, h, { clear = 0.12 })
	local col = METAL[o.grade] or METAL.bronze
	Theme.text(pane, string.upper(o.grade) .. (if o.red then ", UNDER A RED MOON" else ""), 176, 22, if o.red then 660 else 400, 74, { font = F.head, size = if o.red then 44 else 62, color = col, v = "m", z = 6 })
	local seal = Theme.waxSeal(pane, 92, 64, 100, { color = col, seed = 4, z = 7, letter = string.upper(string.sub(o.grade, 1, 1)) })
	seal.Visible = false
	local better = o.best and o.best ~= o.grade and not (o.best == "gold")
	if better and not o.red then Theme.text(pane, "Before: " .. o.best, 560, 34, 264, 50, { font = F.italic, size = 27, color = C.mist, align = "r", v = "m", z = 6 }) end
	for i, r in rows do
		local y = 118 + (i - 1) * 46
		Theme.text(pane, r.text, 40, y, 420, 42, { size = 28, color = C.cream, v = "m", scaled = true, min = 20, z = 6 })
		local set = Theme.meter(pane, 474, y, 190, 42, { color = if r.k > 0.7 then METAL.gold elseif r.k > 0.4 then METAL.silver else METAL.bronze, z = 6 })
		set(0, true)
		Theme.text(pane, r.n or "", 682, y, 146, 42, { size = 26, color = C.mist, align = "r", v = "m", scaled = true, min = 18, z = 6 })
		task.delay(0.35 + i * 0.28, function()
			if not f.Parent then return end
			set(math.max(0.02, r.k))
			Theme.sound("ui_move", { pitch = 0.9 + 0.12 * i })
		end)
	end
	if z then -- what it was worth, or would have been
		local won = z.n > 0
		local say = if z.n >= 2 then `Brought home for the gold: {z.n} {z.name}` elseif won then `Brought home for the silver: 1 {z.name}. Gold brings 2` else `Silver brings home 1 {z.name}, gold 2`
		Theme.text(pane, say, 40, 122 + #rows * 46, 780, 44, { size = 28, color = if won then C.honey else C.mist, align = "c", v = "m", scaled = true, min = 20, z = 6 })
	end
	if o.tip then Theme.text(pane, "Next time: " .. o.tip, 40, h - 62, 780, 50, { font = F.italic, size = 26, color = C.gilt, align = "c", v = "m", scaled = true, min = 18, z = 6 }) end
	Theme.open(f, "pop", true)
	task.delay(0.5 + #rows * 0.28, function()
		if not f.Parent then return end
		seal.Visible = true
		Theme.pop(seal, 1.9, 0.28)
		Theme.shake(f, 6, 0.2)
	end)
	local gone = false
	local function destroy()
		if gone then return end
		gone = true
		Theme.close(f, "pop", function() f:Destroy() end, true)
	end
	Ui.busy = os.clock() + (o.time or 8.5) -- the two cards share a place: what came home waits for how it went
	task.delay(o.time or 8.5, destroy)
	return { destroy = destroy, land = 0.5 + #rows * 0.28 }
end
-- what came home with you: every thing by itself, counted up, and the first time what it is for.   haul{list = {{id, n}}, first, half}
-- a log's end, a feather or a drop, in the thing's own colour
local function lump(parent, m, cx, cy, d)
	local col = Theme.hex(m.color or "#8a6a48")
	local function disc(s, c, tr, z) return Theme.box(parent, cx, cy, s, s, { anchor = { 0.5, 0.5 }, color = c, trans = tr, corner = 0.5, z = z }) end
	if m.kind == "wood" then
		Theme.stroke(disc(d, Theme.shade(col, 1.15), 0, 7), 7, Theme.shade(col, 0.45), 0)
		for i = 1, 3 do Theme.stroke(disc(d * (0.9 - i * 0.24), col, 1, 7 + i), 2.5, Theme.shade(col, 0.6), 0.2) end
	elseif string.find(m.name, "feather") then
		local f = Theme.box(parent, cx, cy, d, d, { anchor = { 0.5, 0.5 }, rot = 38, z = 7 })
		f.BackgroundTransparency = 1
		Theme.box(f, d * 0.5, d * 0.42, d * 0.36, d * 0.92, { anchor = { 0.5, 0.5 }, color = col, corner = 0.5, z = 7 })
		for i = 1, 4 do Theme.line(f, d * 0.5, d * (0.14 + i * 0.16), d * 0.34, d * (0.05 + i * 0.16), 2.5, Theme.shade(col, 0.62), { round = true, z = 8 }) Theme.line(f, d * 0.5, d * (0.14 + i * 0.16), d * 0.66, d * (0.05 + i * 0.16), 2.5, Theme.shade(col, 0.62), { round = true, z = 8 }) end
		Theme.line(f, d * 0.5, d * 0.06, d * 0.5, d * 1.08, 4, C.cream, { round = true, z = 9 })
	else
		disc(d * 1.25, col, 0.72, 6)
		disc(d * 0.8, col, 0, 7)
		Theme.box(parent, cx - d * 0.13, cy - d * 0.15, d * 0.2, d * 0.2, { anchor = { 0.5, 0.5 }, color = C.cream, trans = 0.25, corner = 0.5, z = 8 })
	end
end
local FOR = { wood = "wood for a wand", core = "goes inside it" }
function Ui.haul(o)
	local list = o.list or {}
	local n = math.min(#list, 6)
	local cell = 176
	local foot = o.good or if o.first then "It is all in the cart now. Make tomorrow's wands out of it" else nil
	local w, h = math.max(620, n * cell + 60), if foot then 344 else 272
	local f = Theme.box(stage(), UDim.new(0.5, 0), UDim.new(0, 118), w, h, { anchor = { 0.5, 0 }, name = "Haul" })
	f.BackgroundTransparency = 1
	local pane = Theme.glass(f, 0, 0, w, h, { clear = 0.12 })
	Theme.text(pane, if o.half then "Brought home: half of it" else "Brought home", 30, 12, w - 60, 58, { font = F.head, size = 46, color = C.honey, align = "c", v = "m", z = 6 })
	for i = 1, n do
		local m, k = o.list[i].m, o.list[i].n
		local x = w / 2 + (i - (n + 1) / 2) * cell
		lump(pane, m, x, 122, 74)
		local t = Theme.text(pane, "", x + 22, 138, 72, 48, { font = F.bold, size = 38, color = C.cream, align = "c", v = "m", z = 10, stroke = 3 })
		Theme.text(pane, m.name, x - cell / 2 + 4, 178, cell - 8, 40, { size = 27, color = C.cream, align = "c", v = "m", scaled = true, min = 19, z = 6 })
		if FOR[m.kind] then Theme.text(pane, FOR[m.kind], x - cell / 2 + 2, 214, cell - 4, 34, { font = F.italic, size = 22, color = C.mist, align = "c", v = "m", scaled = true, min = 18, z = 6 }) end
		task.delay(0.3 + i * 0.35, function()
			for j = 1, k do
				if not f.Parent then return end
				t.Text = "x" .. j
				if j <= 6 then Theme.sound("ui_move", { pitch = 0.85 + 0.07 * j }) end
				task.wait(0.07)
			end
			if t.Parent then Theme.pop(t, 1.35, 0.2) end
		end)
	end
	if foot then Theme.text(pane, foot, 30, 256, w - 60, 72, { font = F.italic, size = 28, color = C.gilt, align = "c", v = "m", scaled = true, min = 20, z = 6 }) end
	Theme.open(f, "pop", true)
	local gone = false
	local function destroy()
		if gone then return end
		gone = true
		Theme.close(f, "pop", function() f:Destroy() end, true)
	end
	task.delay(if foot then 8 else 5.5, destroy)
	return { destroy = destroy }
end
Ui.Theme, Ui.stage = Theme, stage
-- which way a danger outside the view lies: an inked claw at the edge of the page
function Ui.claw(angle, color)
	local s = stage()
	local r = 430
	local x, y = 960 + math.sin(angle) * r * 1.45, 540 - math.cos(angle) * r
	local f = Theme.box(s, 0, 0, 120, 120, { anchor = { 0.5, 0.5 }, rot = math.deg(angle), z = 3, name = "Claw" })
	f.Position = UDim2.new(0.5, x - 960, 0.5, y - 540)
	for i = -1, 1 do Theme.line(f, 60 + i * 26, 96 - math.abs(i) * 6, 60 + i * 9, 18 + math.abs(i) * 12, 13 - math.abs(i) * 3, color or C.wax, { round = true, trans = 0.15, z = 4 }) end
	return f
end
return Ui
