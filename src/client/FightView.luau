--!nonstrict
-- WHAT A FIGHT SHOWS YOU. Owner: hands. Draws Combat.reticle, which until 31 Dec nobody drew: there was no crosshair, no charge and no guard to see.
--   the dot            where the spell goes; grows warm when it will find somebody
--   the closing ring   the rhythm: shrinks onto the dot, press as it arrives. Three in time and the third is the big one (three small lamps under the dot)
--   four brackets      the heavy gathering: they close in, flash white: let go NOW
--   the bar            focus. A heavy spends it, a ward burns it, standing still brings it back
--   the ticks          a hit; gold = a weak spot or a perfect one; a cross that opens = it fell
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Theme = require("./UI/Theme")
local Combat = require("./Combat")
local Maths = require("./Feel/Maths")
local C, box = Theme.C, Theme.box
local View = {}
local R = Combat.reticle
local gui, scaler, hub, dot, halo, ring, ringS, bar, fill, ghost, lamps, brackets, ticks, ends
local shown, focus, late, warm = 0, 1, 1, 0
local WHITE, HOT, COLD = Color3.new(1, 1, 1), Color3.fromHex("#ff5a3c"), Color3.fromHex("#8a7a66")
local BAR = 190
local function build()
	gui = Theme.new("ScreenGui", { Name = "FightView", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None, Enabled = false })
	hub = Theme.new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(320, 320), BackgroundTransparency = 1, Parent = gui })
	scaler = Theme.new("UIScale", { Parent = hub })
	halo = box(hub, 160, 160, 26, 26, { anchor = { 0.5, 0.5 }, corner = 0.5, color = C.shadow, trans = 0.7 })
	dot = box(hub, 160, 160, 7, 7, { anchor = { 0.5, 0.5 }, corner = 0.5, color = C.cream, z = 4 })
	ring = box(hub, 160, 160, 60, 60, { anchor = { 0.5, 0.5 }, corner = 0.5, trans = 1, z = 3 })
	ringS = Theme.stroke(ring, 2.5, C.brassLight, 1)
	brackets = {}
	for i = 1, 4 do -- corners of a square that closes
		local f = box(hub, 160, 160, 22, 22, { anchor = { 0.5, 0.5 }, z = 3 })
		local sx, sy = if i == 1 or i == 4 then -1 else 1, if i < 3 then -1 else 1
		local a = box(f, if sx < 0 then 0 else 4, if sy < 0 then 0 else 19, 18, 3, { color = C.cream })
		local b = box(f, if sx < 0 then 0 else 19, if sy < 0 then 0 else 4, 3, 18, { color = C.cream })
		brackets[i] = { f = f, a = a, b = b, sx = sx, sy = sy }
	end
	ticks = {}
	for i = 1, 4 do
		local f = box(hub, 160, 160, 16, 3.5, { anchor = { 0.5, 0.5 }, rot = 45 + (i - 1) * 90, color = C.cream, trans = 1, z = 5 })
		ticks[i] = f
	end
	lamps = {}
	for i = 1, 3 do lamps[i] = box(hub, 160 + (i - 2) * 17, 196, 7, 7, { anchor = { 0.5, 0.5 }, rot = 45, color = C.brassLight, trans = 0.75, z = 3 }) end
	bar = box(hub, 160 - BAR / 2, 212, BAR, 7, { color = C.shadow, trans = 0.45, corner = 0.5, z = 2 })
	ghost = box(bar, 0, 0, BAR, 7, { color = C.cream, trans = 0.45, corner = 0.5, z = 2 })
	fill = box(bar, 0, 0, BAR, 7, { color = C.brassLight, corner = 0.5, z = 3 })
	ends = { box(hub, 160 - BAR / 2 - 7, 215.5, 9, 9, { anchor = { 0.5, 0.5 }, rot = 45, color = C.gilt, z = 3 }), box(hub, 160 + BAR / 2 + 7, 215.5, 9, 9, { anchor = { 0.5, 0.5 }, rot = 45, color = C.gilt, z = 3 }) }
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end
-- the teacher: one line at a time in the first fights, gone as soon as it has been done
-- what one must know comes first (first = the first nights only), what one may learn comes after it, and not before the second night
local LESSONS = {
	{ id = "light", first = true, action = "Cast", text = "Tap: a quick light.", touch = "Tap Cast: a quick light.", secs = 10 },
	{ id = "heavy", first = true, action = "Cast", text = "Hold, then let go: a big one.", touch = "Hold Cast, then let go: a big one.", secs = 14 },
	{ id = "ward", first = true, action = "Ward", text = "Hold it up when something comes at you.", touch = "Hold Ward when something comes at you.", secs = 14 },
	{ id = "step", first = true, action = "Dodge", text = "Step aside. Pale blue cannot be blocked.", touch = "Tap Dodge to step aside. Pale blue cannot be blocked.", secs = 12 },
	{ id = "beat", action = "Cast", text = "Tap as the ring closes. The third in time is the big one.", touch = "Tap Cast as the ring closes, three times.", secs = 11 },
	{ id = "perfect", action = "Cast", text = "Hold. Let go in the white flash.", touch = "Hold Cast. Let go in the white flash.", secs = 12 },
	{ id = "parry", action = "Ward", text = "Raise it as the glint turns white, and it goes back at them.", touch = "Raise Ward as the glint turns white.", secs = 12 },
}
local FIRST = { { id = "first", action = "Cast", text = "Look at a lantern, and press.", touch = "Look at a lantern, then tap Cast.", secs = 40 } } -- the first spell of all: four lanterns, nobody to fight
local function due(l): boolean -- is it time for this one? He who has been out there for days is not told how one shoots
	local d = require("./ClientState").data
	local day = if d.phase == "Hall" then 5 else d.day or 1
	if l.first then return day <= 3 end
	return day >= 2 and day <= 9
end
View.due = function() local r = {} for _, l in LESSONS do if due(l) then table.insert(r, l.id) end end return r end -- tests
local lesson, line, lineK, lastDone, learnt = nil, nil, 0, 0, {}
function View.learnt(id) learnt[id] = true end
local function teach(dt, t)
	if lesson and (learnt[lesson.id] or lesson.t > lesson.secs or lesson == FIRST[1] and require("./ClientState").data.tut ~= "spell") then
		learnt[lesson.id] = true
		lesson, lastDone = nil, t
	end
	if not lesson and t - lastDone > 1.6 then
		for _, l in (if require("./ClientState").data.tut == "spell" then FIRST else LESSONS) do if not learnt[l.id] and (l == FIRST[1] or due(l)) then
			lesson = l
			lesson.t = 0
			if line then line:Destroy() end
			line = Theme.new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(900, 64), BackgroundTransparency = 1, GroupTransparency = 1, Parent = gui })
			line.Position = UDim2.new(0.5, 0, 0.5, math.floor(86 * scaler.Scale))
			Theme.new("UIScale", { Scale = scaler.Scale * (if gui.AbsoluteSize.Y < 560 then 0.85 else 1.25), Parent = line }) -- a television stands three metres off
			local words = if Theme.device() == "touch" then l.touch or l.action .. ": " .. string.lower(string.sub(l.text, 1, 1)) .. string.sub(l.text, 2) else l.text -- a phone has no letters on its buttons, but a name
			local w = math.min(800, 13.6 * #words)
			Theme.glyph(line, l.action, 450 - w / 2 - 34, 32, 50, { z = 3 })
			Theme.text(line, words, 450 - w / 2 + 4, 0, 860 - (450 - w / 2), 64, { font = Theme.F.head, size = 34, color = C.cream, v = "m", stroke = 1.6, strokeColor = C.shadow, strokeTrans = 0.35, wrap = false, z = 3 })
			break
		end end
	end
	if lesson then lesson.t += dt end
	lineK += ((if lesson then 1 else 0) - lineK) * Maths.damp(8, dt)
	if line then line.GroupTransparency = 1 - lineK end
end
-- another wand in the hand: what this one does, for a moment, over the crosshair
local arts, artsK, artsT, holding = nil, 0, -9, nil
local function names(dt, t)
	if require("./ClientState").data.tut ~= nil then -- the first day: what the blows are called comes with the first fight, not with the first lantern
		if arts then arts.Visible = false end
		return
	end
	if arts then arts.Visible = true end
	local a = Combat.arts and Combat.arts()
	local key = a and a.light.name .. "|" .. a.heavy.name -- by name, not by table: the wand arrives as a new table with every word from the server, and this was built again every frame
	if key and key ~= holding then
		holding = key
		artsT = t
		if arts then arts:Destroy() end
		arts = Theme.new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, math.floor((if gui.AbsoluteSize.Y < 560 then -92 else -100) * scaler.Scale)), Size = UDim2.fromOffset(700, 86), BackgroundTransparency = 1, GroupTransparency = 1, Parent = gui })
		Theme.new("UIScale", { Scale = scaler.Scale * (if gui.AbsoluteSize.Y < 560 then 0.9 else 1.2), Parent = arts })
		for i, q in { { "Tap", a.light.name }, { "Hold", a.heavy.name } } do
			Theme.text(arts, q[1], 0, (i - 1) * 42, 300, 42, { font = Theme.F.italic, size = 26, color = C.honey, align = "r", v = "m", stroke = 1.6, strokeColor = C.shadow, strokeTrans = 0.35, wrap = false })
			Theme.text(arts, q[2], 316, (i - 1) * 42, 384, 42, { font = Theme.F.head, size = 35, color = C.cream, v = "m", stroke = 1.6, strokeColor = C.shadow, strokeTrans = 0.35, wrap = false, name = if i == 1 then "Light" else "Heavy" })
		end
	end
	artsK += ((if t - artsT < 2.6 then 1 else 0) - artsK) * Maths.damp(8, dt)
	if arts then arts.GroupTransparency = 1 - artsK end
end
local put = Theme.put
local up = 0 -- how long he has held it up, all in all
local function step(dt)
	local want = if R.show or R.warding then 1 else 0
	if want == 0 and shown == 0 then return end
	shown += (want - shown) * Maths.damp(if want == 1 then 14 else 9, dt)
	if want == 0 and shown < 0.02 then
		shown = 0
		put(gui, "Enabled", false)
		return
	end
	local t = os.clock()
	put(gui, "Enabled", true)
	put(hub, "GroupTransparency", 1 - shown)
	local h = gui.AbsoluteSize.Y
	put(scaler, "Scale", if h < 560 then 0.78 else math.max(0.8, h / 1080))
	if R.warding then up += dt if up > 0.4 then learnt.ward = true end end
	names(dt, t)
	teach(dt, t)
	-- the dot
	warm += (R.hot - warm) * Maths.damp(16, dt)
	local st = Combat.stats()
	local mine = Color3.fromHex(st.color)
	put(dot, "BackgroundColor3", C.cream:Lerp(mine, warm))
	local d = 6 + 3 * warm
	put(dot, "Size", UDim2.fromOffset(d, d))
	-- the rhythm: from the cast until just after the wand is ready again
	local left = (R.readyAt or 0) - t
	local on = left > -0.12 and left < 0.6 and not R.warding and R.charge <= 0
	local k = math.clamp(left * st.rate, 0, 1)
	put(ring, "Size", UDim2.fromOffset(18 + 52 * k, 18 + 52 * k))
	put(ringS, "Color", if left < 0.07 then WHITE else C.brassLight)
	put(ringS, "Transparency", if not on then 1 elseif left < 0.07 then 0.05 else 0.75 - 0.45 * (1 - k))
	for i, l in lamps do
		local lit = i <= (R.beat or 0) and t - (R.beatT or -9) < 1.1
		put(l, "BackgroundTransparency", if lit then 0 else 0.78)
		put(l, "BackgroundColor3", if lit and R.beat == 3 then WHITE else C.brassLight)
		local s = if lit and i == R.beat then 7 + 9 * math.max(0, 1 - (t - R.beatT) * 5) else 7
		put(l, "Size", UDim2.fromOffset(s, s))
	end
	-- the heavy
	local c = R.charge
	local flash = R.fullAt and t >= R.fullAt and t <= R.fullAt + st.perfect
	local r = if flash then 15 else 46 - 27 * c * c
	for _, b in brackets do
		put(b.f, "Position", UDim2.fromOffset(160 + b.sx * r, 160 + b.sy * r))
		local col = if flash then WHITE else C.cream:Lerp(mine, c)
		local tr = if c <= 0 then 1 elseif flash then 0 else 0.55 - 0.45 * c
		put(b.a, "BackgroundColor3", col)
		put(b.b, "BackgroundColor3", col)
		put(b.a, "BackgroundTransparency", tr)
		put(b.b, "BackgroundTransparency", tr)
	end
	put(halo, "Size", if flash then UDim2.fromOffset(64, 64) else UDim2.fromOffset(24, 24))
	put(halo, "BackgroundColor3", if flash then mine else C.shadow)
	put(halo, "BackgroundTransparency", if flash then 0.6 else 0.72)
	-- hits
	local age, crit, kill = t - R.hitT, t - R.critT < 0.4, t - R.killT < 0.5
	local a = math.clamp(1 - age / (if kill then 0.42 else 0.2), 0, 1)
	for i, f in ticks do
		local ang = math.rad(45 + (i - 1) * 90)
		local out = (if kill then 20 + 22 * (1 - a) else 17 + 5 * (1 - a))
		put(f, "Position", UDim2.fromOffset(160 + math.cos(ang) * out, 160 + math.sin(ang) * out))
		put(f, "BackgroundTransparency", 1 - a)
		put(f, "BackgroundColor3", if kill then HOT elseif crit then C.lantern else WHITE)
		put(f, "Size", UDim2.fromOffset(if crit or kill then 20 else 14, 3.5))
	end
	-- focus
	focus += (R.guard - focus) * Maths.damp(18, dt)
	late = if focus > late then focus else math.max(focus, late - dt * 0.45)
	local low = R.broken or R.guard < st.cost * 0.6
	put(fill, "Size", UDim2.fromOffset(BAR * focus, 7))
	put(ghost, "Size", UDim2.fromOffset(BAR * late, 7))
	put(fill, "BackgroundColor3", if R.broken then COLD elseif low then HOT else C.brassLight)
	local quiet = if focus > 0.985 and not R.warding and c <= 0 then 0.55 else 0 -- full and unused: it steps back
	put(bar, "BackgroundTransparency", 0.45 + quiet * 0.6)
	put(fill, "BackgroundTransparency", if low then 0.15 + 0.25 * math.sin(t * 14) else quiet)
	for _, e in ends do put(e, "BackgroundTransparency", quiet) end
end
function View.start()
	build()
	local shots = 0
	Combat.fired:Connect(function(charge, beat, perfect)
		shots += 1
		if shots >= 3 then learnt.light = true end
		if (charge or 0) > 0 then learnt.heavy = true end
		if beat == 3 then learnt.beat = true end
		if perfect then learnt.perfect = true end
	end)
	Combat.parried:Connect(function() learnt.parry = true end)
	Combat.stepped:Connect(function() learnt.step = true end)
	RunService:BindToRenderStep("FightView", Enum.RenderPriority.Camera.Value + 9, step)
end
View._ = { step = step, build = build }
return View
