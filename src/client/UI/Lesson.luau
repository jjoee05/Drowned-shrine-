--!nonstrict
-- THE HAND OF LIGHT: over the very first wand, a fingertip (or the stick of the pad) shows what to do, where it is to be done, until it has been done once. Owner: hands. What and where: Shared/CraftLesson.
--   local l = Lesson.new(area, { w, h }, game)    l.step(dt, live)    l.say() → the line for now, or nil = the game's own    l.stop()
local RunS = game:GetService("RunService")
local What = require(game:GetService("ReplicatedStorage").Shared.CraftLesson)
local Theme = require("./Theme")
local C, box = Theme.C, Theme.box
local Lesson = {}
Lesson.STUCK = 5 -- seconds without getting any further: the hand comes back
local sin, cos, min, max, exp = math.sin, math.cos, math.min, math.max, math.exp
local function smooth(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
function Lesson.new(area, p, g)
	local touch, mouse = Theme.device() ~= "gamepad", Theme.device() == "keyboard" -- a mouse points like a finger
	local root = box(area, 0, 0, p.w, p.h, { z = 30, name = "Lesson" })
	root.BackgroundTransparency = 1
	local function disc(size, color, tr, z)
		local d = box(root, 0, 0, size, size, { color = color, trans = tr, corner = 0.5, anchor = { 0.5, 0.5 }, z = z })
		return d
	end
	-- the ring: here
	local ring = disc(120, C.white, 1, 2)
	local ringS = Theme.stroke(ring, 6, C.honey, 0.1)
	local wide = disc(120, C.white, 1, 2)
	local wideS = Theme.stroke(wide, 5, C.honey, 0.5)
	-- the finger of light and its trail
	local tail = {}
	for i = 1, 7 do tail[i] = disc(46 - i * 4, Theme.hex("#ffe2a8"), 1, 3) end
	local tip = disc(54, Theme.hex("#fff4d8"), 1, 4)
	local tipS = Theme.stroke(tip, 7, C.honey, 1)
	-- the pad: a stick that is pushed the way it should go
	local pad, knob = nil, nil
	if not touch then
		pad = disc(104, C.shadow, 0.3, 5)
		Theme.stroke(pad, 5, C.gilt, 0.15)
		knob = box(pad, 52, 52, 58, 58, { color = C.cream, corner = 0.5, anchor = { 0.5, 0.5 }, z = 6 })
		Theme.stroke(knob, 4, C.shadow, 0.3)
	end
	-- Ambrose, over your shoulder: why this is done at all. Once at the beginning of each step
	local quiet = p.quiet == true -- the second wand: the ring and the hand, not a word, unless he gets no further
	local why = if quiet then nil else What.WHY[g.kind]
	local said, saidT = nil, 0
	if why then
		said = Theme.new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(p.w / 2, 96), Size = UDim2.fromOffset(1120, 74), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 31, Parent = area })
		box(said, 0, 0, 1120, 72, { color = C.glassLow, grad = { C.glassLow }, gradRot = 0, gradTrans = { 1, 0.25, 0.15, 0.25, 1 }, z = 1 })
		Theme.text(said, `<font color="#{C.honey:ToHex()}">Ambrose:</font>  {why}`, 60, 0, 1000, 72, { font = Theme.F.hand, size = 42, color = C.cream, align = "c", v = "m", scaled = true, min = 28, rich = true, z = 2 })
	end
	local key = nil
	local t, still, was, shown, q = 0, 0, -1, 0, nil
	local known = {}
	local l = {}
	local function place(x, v3) -- a place of the game, in the area's own pixels
		local cam = workspace.CurrentCamera
		local view = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
		local u, v = What.project(g, v3, view.X / max(1, view.Y))
		local a, size = area.AbsolutePosition, area.AbsoluteSize
		local gui = area:FindFirstAncestorOfClass("ScreenGui")
		local inset = if gui and not gui.IgnoreGuiInset then gui.AbsolutePosition.Y else 0
		return Vector2.new((u * view.X - a.X) / max(1, size.X) * p.w, (v * view.Y - inset - a.Y) / max(1, size.Y) * p.h)
	end
	local function at(f, v) f.Position = UDim2.fromOffset(v.X, v.Y) end
	local function see(a) -- how much of it all is seen
		ringS.Transparency = 1 - 0.9 * a
		tip.BackgroundTransparency, tipS.Transparency = 1 - 0.85 * a, 1 - 0.5 * a
	end
	local MOUSE = { { "Slide your finger", "Move the mouse" }, { "Hold your finger on the pot", "Hold the button down on the pot" }, { "slide up", "drag up" }, { "Tap", "Click" } }
	function l.say()
		if not q then return nil end
		if quiet and still < Lesson.STUCK and q.how ~= "stop" then return "" end
		local str = if touch then q.touch else q.say
		if mouse then for _, w in MOUSE do str = string.gsub(str, w[1], w[2]) end end
		return str
	end
	local spot = nil
	function l.spot() return if q and touch and shown > 0.3 then spot else nil, q and q.how == "slide" end -- where the ring is, is it a long stroke: the words stand right over it
	function l.debug() return q, shown end
	function l.step(dt, live)
		t += dt
		q = if live then What.of(g, not touch) else nil
		-- the later games have ways of their own (what an obedient player does with them: tools/tests/craft_lessons); to the eye they are these
		if q then
			if q.how == "pull" or q.how == "lead" then q.how = "drag" elseif q.how == "flick" then q.how = "go" elseif q.how == "wait" then q.how, q.off = "press", true end
		end
		if q and touch and q.how == "go" then q.how, q.a, q.b = "press", q.b, nil end -- a finger does not travel: it taps the thing itself
		if q and q.key ~= key then key, t, still = q.key, 0, 0 end
		if q and q.learned then known[q.key] = true end
		local pr = g:progress()
		if math.abs(pr - was) > 0.004 then was, still = pr, 0 else still += dt end
		local want = if not q then 0 elseif known[q.key] and q.how ~= "stop" and still < Lesson.STUCK then 0 else 1
		shown += (want - shown) * (1 - exp(-dt * 9))
		root.Visible = shown > 0.02
		if said then
			local gui = area:FindFirstAncestorOfClass("ScreenGui")
			if live and not (gui and gui:FindFirstChild("Dialogue", true)) then saidT += dt elseif saidT > 0 and live then saidT = 0 end -- somebody else is talking up there: he waits his turn
			said.GroupTransparency = 1 - smooth(saidT / 0.4) * (1 - smooth((saidT - 5.5) / 0.6))
			if saidT > 6.2 then said:Destroy() said = nil end
		end
		if not root.Visible or not q then return end
		see(if quiet and still < Lesson.STUCK then shown * 0.75 else shown)
		local a = place(nil, q.a)
		local b = q.b and place(nil, q.b) or a
		local where, size, lit, dir = a, 120, shown, Vector2.zero
		local trail = nil
		if q.how == "slide" then
			-- from where his own hand is, on to the end of the wood, again and again
			local fwd = q.way < 0
			local from, to = place(nil, q.at), if fwd then b else a
			local len = (if q.quick then 0.55 else 1.5) * math.clamp((to - from).Magnitude / max(1, (b - a).Magnitude), 0.3, 1)
			local k = (t / (len + 0.25)) % 1
			local function on(k2) return from:Lerp(to, smooth(k2 * (len + 0.25) / len)) end
			where, trail = on(k), function(i) return on(max(0, k - i * 0.03)) end
			dir = (b - a).Unit * (if fwd then 1 else -1)
			at(ring, if fwd then b else a) at(wide, if fwd then b else a)
		elseif q.how == "drag" or q.how == "go" then
			local k = (t / 1.35) % 1
			local e = smooth(k / 0.7)
			where, trail = a:Lerp(b, e), function(i) return a:Lerp(b, smooth((k - i * 0.03) / 0.7)) end
			if k > 0.82 then lit *= 1 - (k - 0.82) / 0.18 end
			local d = b - a
			dir = if d.Magnitude > 4 then d.Unit * smooth(k / 0.2) else Vector2.zero
			at(ring, b) at(wide, b)
		else
			where = a
			at(ring, a) at(wide, a)
		end
		spot = if q.how == "slide" then (a + b) / 2 elseif q.how == "drag" and b.Y < a.Y then b else if q.how == "drag" then a else ring.Position and Vector2.new(ring.Position.X.Offset, ring.Position.Y.Offset)
		local pulse = 0.5 + 0.5 * sin(t * (if q.now then 13 else 5))
		if q.how == "press" then size = if q.now then 96 + 14 * pulse else 132 end
		ring.Size = UDim2.fromOffset(size, size)
		local w = (t * 1.1) % 1
		wide.Size = UDim2.fromOffset(size + 90 * w, size + 90 * w)
		wideS.Transparency = 1 - 0.55 * (1 - w) * shown
		local col = if q.how == "stop" then Theme.hex("#ff5a3c") elseif q.now then Theme.hex("#fff0b8") else C.honey
		ringS.Color, wideS.Color = col, col
		-- on the pad the finger is a stick beside the ring; a finger stays a finger
		local tap = if q.how == "press" and not q.off then 1 - 0.3 * pulse else 1
		tip.Visible = touch and q.how ~= "stop" and not q.off
		at(tip, where)
		tip.Size = UDim2.fromOffset(54 * tap, 54 * tap)
		tip.BackgroundTransparency = 1 - 0.85 * lit
		tipS.Transparency = 1 - 0.5 * lit
		for i, d in tail do
			d.Visible = trail ~= nil
			if trail then at(d, trail(i)) d.BackgroundTransparency = 1 - (0.5 - i * 0.06) * lit end
		end
		if pad then
			pad.Visible = q.how ~= "press" and q.how ~= "stop"
			pad.BackgroundTransparency = 1 - 0.7 * shown
			at(pad, Vector2.new(p.w / 2 - 690, p.h - 38)) -- beside the line under the hands
			knob.Position = UDim2.fromOffset(52 + dir.X * 26, 52 + dir.Y * 26)
			knob.BackgroundTransparency = 1 - shown
		end
	end
	function l.stop()
		root:Destroy()
		if said then said:Destroy() said = nil end
	end
	return l
end
return Lesson
