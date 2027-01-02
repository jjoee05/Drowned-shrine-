--!nonstrict
-- THE CUTSCENE DIRECTOR. Plays everything the server announces with Net "Cutscene"(id, params), and always gives the player his eyes back. Owner: story screens.
--   Story.play(id, params?) → bool        false = not here, not now (at the bench, too far off, somebody else has the camera)
--   Story.stop(quick?)                    ends what is running: camera, black bars, controls, forced light. Safe at any time
--   Story.busy() → id | nil               Story.changed:Connect(fn(id | nil))
-- Ids: Intro Hollow Hushed Raid Travel Ending NewCart ShopUpgrade (only when ShopBuild has no show for that step). ANY OTHER id is a beat:
--   Net.all("Cutscene", "AnyName", { seconds = 4, actor = part | at = Vector3, text = "one line", title = "bigger", shake = 0..1, dark = true })   looks at the thing, says the line, lets go.
--   This is meant for the finale mission: the lamps going out, the crowd at the door, the last blow.
-- Safety: a film ends by its own clock, by hold-to-skip, by a phase it does not belong to, or by any error; the camera function itself refuses to run on, and then Camera frees itself.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local C, F, box, text, tween = Theme.C, Theme.F, Theme.box, Theme.text, Theme.tween
local Story = { changed = Signal.new() }
local V3 = Vector3.new
local BAR, HOLD = 0.115, 0.8 -- height of a black bar (share of the screen) and how long to hold for a skip
local run = nil
local litBy = nil -- a film that ended before its phase did left the light on
local endingShown = false
local gui, canvas, bars, veil, low, high, card, skip, ring
local films = {}
local mods = {}
local function opt(n)
	if mods[n] == nil then
		local m = script.Parent:FindFirstChild(n)
		local ok, r = pcall(function() return m and require(m) end)
		mods[n] = ok and r or false
	end
	return mods[n]
end
local function call(n, fn, ...) -- another owner's module, if it is there and in a good mood
	local m = opt(n)
	if not m or type(m[fn]) ~= "function" then return nil end
	local ok, r = pcall(m[fn], ...)
	return if ok then r else nil
end
local function sound(n, vol, pitch) return call("Audio", "play", n, nil, { vol = vol, pitch = pitch }) end

-- ── finding things in the world. Everything may be missing ───────────────────────────────────────────────────────
local function marker(name) -- where the maps say it is: the shop first, then the street
	local ok, cf = pcall(function()
		local stage = ClientState.data.stage or 1
		for _, n in if stage == 1 then { "Area_road", "Area_road2", "Area_road3" } else { "Shop" .. stage, "Street" } do
			local map = workspace:FindFirstChild(n)
			local l = map and map:FindFirstChild("Markers")
			local m = l and l:FindFirstChild(name)
			if m then return m.CFrame end
		end
		return nil
	end)
	return ok and cf or nil
end
local function placeOf(p) -- feet of an actor (a part, or a model)
	if typeof(p) ~= "Instance" then return nil end
	local ok, cf = pcall(function() return if p:IsA("Model") then p:GetPivot() else p.CFrame end)
	return ok and typeof(cf) == "CFrame" and cf or nil
end
local function eye()
	local ch = Players.LocalPlayer.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return r and r.Position + V3(0, 2, 0) or nil
end
-- a camera that wants to stand at `at` to look at `face`, pulled in before the first wall
local function clear(face, at)
	local ok, p = pcall(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local skipList = {}
		for _, n in { "Actors", "ActorRigs" } do table.insert(skipList, workspace:FindFirstChild(n)) end
		if Players.LocalPlayer.Character then table.insert(skipList, Players.LocalPlayer.Character) end
		rp.FilterDescendantsInstances = skipList
		local d = at - face
		local hit = workspace:Raycast(face, d, rp)
		if not hit then return at end
		return face + d.Unit * math.max(1.8, hit.Distance - 0.6)
	end)
	return ok and p or at
end
local function look(from, to) return CFrame.lookAt(from, if (to - from).Magnitude < 0.05 then to + V3(0, 0, -1) else to) end
local function ease(k) k = math.clamp(k, 0, 1) return k * k * k * (k * (k * 6 - 15) + 10) end -- leaves and arrives like something heavy
local function flat(v, fallback)
	local f = V3(v.X, 0, v.Z)
	return if f.Magnitude > 0.05 then f.Unit else fallback or V3(0, 0, -1)
end

-- ── the picture: bars, black, captions ─────────────────────────────────────────────────────────────────────────
local function build()
	if gui then return end
	gui = Theme.new("ScreenGui", { Name = "Story", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 17, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	veil = Theme.new("Frame", { Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.hex("#080504"), BackgroundTransparency = 1, ZIndex = 5, Parent = gui })
	bars = {}
	for i = 1, 2 do
		local top = i == 1
		local b = Theme.new("Frame", { Name = if top then "BarTop" else "BarLow", AnchorPoint = Vector2.new(0, if top then 1 else 0), Position = UDim2.fromScale(0, if top then 0 else 1), Size = UDim2.new(1, 0, BAR, 2), BackgroundColor3 = Theme.hex("#0b0705"), ZIndex = 2, Parent = gui })
		Theme.new("Frame", { Name = "Edge", AnchorPoint = Vector2.new(0, if top then 1 else 0), Position = UDim2.fromScale(0, if top then 1 else 0), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.brass, BackgroundTransparency = 0.45, Parent = b }, { Theme.new("UIGradient", { Transparency = Theme.nseq({ 1, 0.1, 1 }) }) })
		bars[i] = b
	end
	canvas = Theme.canvas(gui, "Captions")
	canvas.ZIndex = 8
	local function cap(name, anchorY, y, font, size)
		local t = text(canvas, "", 0, 0, 1500, 104, { font = font, size = size, color = C.waxCandle, align = "c", v = "m", scaled = true, min = 26, stroke = 2, strokeColor = C.shadow, strokeTrans = 0.35, trans = 1, name = name })
		t.AnchorPoint, t.Position = Vector2.new(0.5, anchorY), UDim2.new(0.5, 0, anchorY, y)
		return t
	end
	low, high = cap("Low", 1, -10, F.head, 46), cap("High", 0, 10, F.head, 46)
	card = box(canvas, 0, 0, 1200, 300, { name = "Card" })
	card.AnchorPoint, card.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	-- hold to skip: a brass ring that fills with wax drops, bottom right, over the bar
	skip = Theme.new("TextButton", { Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -48, 1, -16), Size = UDim2.fromOffset(250, 88), Visible = false, ZIndex = 9, Selectable = false, Parent = canvas })
	text(skip, "Hold to skip", 0, 0, 160, 88, { font = F.hand, size = 29, color = C.waxCandle, align = "r", v = "m" })
	local c = box(skip, 208, 44, 74, 74, { anchor = { 0.5, 0.5 } })
	box(c, 13, 13, 48, 48, { color = C.dark, corner = 0.5, stroke = 3, strokeColor = C.brass })
	Theme.glyph(c, "Back", 37, 37, 44, { z = 3 })
	ring = {}
	for i = 1, 12 do
		local a = (i / 12) * math.pi * 2 - math.pi / 2
		ring[i] = box(c, 37 + math.cos(a) * 34, 37 + math.sin(a) * 34, 9, 9, { color = C.lantern, trans = 0.85, corner = 0.5, anchor = { 0.5, 0.5 }, z = 4 })
	end
	skip.InputBegan:Connect(function(i) if run and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then run.finger = true end end)
	skip.InputEnded:Connect(function(i) if run and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then run.finger = false end end)
end
local function bar(on, t)
	tween(bars[1], t or 0.7, { Position = UDim2.fromScale(0, if on then BAR else 0) }, Enum.EasingStyle.Quint)
	tween(bars[2], t or 0.7, { Position = UDim2.fromScale(0, if on then 1 - BAR else 1) }, Enum.EasingStyle.Quint)
end
local function black(on, t) tween(veil, t or 0.4, { BackgroundTransparency = if on then 0 else 1 }, Enum.EasingStyle.Sine) end
local function hush(t)
	for _, l in { low, high } do tween(l, t or 0.3, { TextTransparency = 1 }) end
	for _, d in card:GetChildren() do if d:IsA("GuiObject") then d:Destroy() end end
end

-- ── a film's own tools: everything it starts dies with it ──────────────────────────────────────────────────────────
local Film = {}
Film.__index = Film
function Film:after(t, fn)
	task.delay(t, function()
		if run ~= self then return end
		local ok, e = pcall(fn)
		if not ok then
			warn(`[Story] {self.id}: {e}`)
			Story.stop(true)
		end
	end)
end
function Film:say(t, str, keep, where)
	self:after(t, function()
		local l = if where == "high" then high else low
		l.Text = str
		l.TextTransparency = 1
		tween(l, 0.55, { TextTransparency = 0 }, Enum.EasingStyle.Sine)
		self:after(keep or 3, function() if l.Text == str then tween(l, 0.45, { TextTransparency = 1 }, Enum.EasingStyle.Sine) end end)
	end)
end
-- fn(t) → CFrame, fov. A film without a camera (nobody to look at) is still a film
function Film:shoot(fn, blend, sway)
	local Camera = opt("Camera")
	if not Camera or not Camera.cutscene then return false end
	local over = self.length + 4
	local ok = pcall(function()
		self.shot = Camera.cutscene(function(t)
			if t > over then error("the film is over") end -- nobody stopped us: Camera catches this and lets the player go
			return fn(t)
		end, { hold = true, blend = blend or 0.6, sway = if Theme.calm then 0 else sway or 0.5 })
	end)
	self.camera = ok and self.shot ~= nil
	return self.camera
end
function Film:mood(key)
	self.lit = true
	call("Atmosphere", "set", key, 0)
end
local function release(film, seconds)
	if not film.camera then return end
	film.camera = false
	local Camera = opt("Camera")
	-- only what is ours: a bench or a close-up that took the camera since keeps it
	if Camera and Camera.release and film.shot and not film.shot.done then pcall(Camera.release, seconds or 0.7) end
end

function Story.busy() return run and run.id or nil end
function Story.stop(quick)
	local film = run
	if not film then return end
	run = nil
	release(film, if film.cutBack then 0 elseif quick then 0.45 else film.back or 0.9)
	if film.loop then pcall(film.loop.stop, film.loop, 0.4) end
	if film.lit then
		if film.keepLight and ClientState.data.phase == "Title" then litBy = film.id else call("Atmosphere", "set", nil, 1) end
	end
	local Controls = opt("Controls")
	if Controls and Controls.context == "cutscene" and Controls.setContext then
		local UI = opt("UI")
		pcall(Controls.setContext, if UI and UI.busy and UI.busy() then "ui" else "play")
	end
	bar(false, if quick then 0.35 else 0.7)
	black(false, if quick then 0.35 else 0.8)
	hush()
	skip.Visible = false
	if film.word then film.word() end
	if film.after_ then
		local ok, e = pcall(film.after_, quick)
		if not ok then warn(`[Story] {film.id}, afterwards: {e}`) end
	end
	Story.changed:Fire(nil)
end

-- ── the films ───────────────────────────────────────────────────────────────────────────────────────────────
-- each: fn(film, params) → false to decline. phases = where it may run; everything else ends it
-- the way points of the forest road (world/lib/road.luau), and a smooth line through any list of points
local function curve(l, u)
	local n = #l - 1
	local i = math.clamp(math.floor(u), 0, n - 1)
	local k = u - i
	local a, b, c, d = l[math.max(1, i)], l[i + 1], l[i + 2], l[math.min(n + 1, i + 3)]
	return (b * 2 + (c - a) * k + (a * 2 - b * 5 + c * 4 - d) * (k * k) + (b * 3 - a - c * 3 + d) * (k * k * k)) * 0.5
end
-- the first evening: along the forest road, trees and more trees, until there is a light in them
local function road(film)
	local w1, w2, w3, till = marker("WalkA1"), marker("WalkA2"), marker("WalkA3"), marker("Till")
	if not (w1 and w2 and w3 and till) then return false end
	film:mood("Area_road")
	local s = till.Position
	local path = { w1.Position + V3(0, 6.5, 0), w2.Position + V3(0, 5.6, 0), w3.Position + V3(-2, 4.8, 0), s + V3(-6.5, 4.4, -15.5), s + V3(-1.5, 4, -11.5) }
	local aims = { w2.Position + V3(0, 6, 0), w3.Position + V3(0, 5.4, 0), s + V3(0, 4.5, -4), s + V3(1, 3.4, -2), s + V3(1.5, 2.9, -3) }
	film:shoot(function(t)
		local k = math.clamp(t / film.length, 0, 1)
		local u = (k * 0.35 + ease(k) * 0.65) * (#path - 1)
		return look(curve(path, u), curve(aims, math.min(#aims - 1, u + 0.12))), 58 - 12 * ease(k * 1.15 - 0.15)
	end, 0, 0.4)
	call("Audio", "music", "dawn", 2)
	film.music = true
	film:say(0.7, "The forest road. Nobody stops here.", 2.4)
	film:say(3.7, "There has never been a light.", 2.6)
	film.after_ = function() call("Audio", "music", nil, 2) end
	return true
end
local function pitch(map) -- where it stands: the middle of the wagon's own cloth, or the marker of a cart; -Z = the front
	local l = map:FindFirstChild("Markers")
	local m = l and l:FindFirstChild("Cart")
	if m then return CFrame.lookAt(m.Position, m.Position + flat(m.CFrame.LookVector)) end
	for _, d in map:GetDescendants() do if d:IsA("BasePart") and d.Name == "canvas" then return CFrame.new(d.Position.X - 3, 0, d.Position.Z) end end
	return nil
end
-- MOVING TO TOWN (owner: day): the wagon with a horse before it, past you on the forest road; then from its own bench over the horse's ears down the Lane; then it stands there and its lamps wake (unveil).
-- Where everything is at any moment: Shared/DayRide. All of it only on this screen. The horse is the unicorn's body in another coat; is it not loaded, then the wagon knows the way by itself.
local function horse(parent) local H = opt("DayHorse") return H and H.new(parent) or nil end
local unveil_ -- further down
local function toTown(film, p)
	local R = require(Shared.DayRide)
	local map = workspace:FindFirstChild("Area_road3")
	local m, w4, w5, w6 = marker("Cart"), marker("WalkA4"), marker("WalkA5"), marker("WalkA6")
	if not (map and m and w4 and w5 and w6) then return false end
	local hold = Instance.new("Folder")
	hold.Name = "WagonRide"
	local parts, hidden = {}, {}
	local function clear_(inside, T) -- what stands at the camp (or is there before we are) is not seen while it is on the road
		for _, d in inside:GetDescendants() do
			if d:IsA("BasePart") and R.inBox(T:PointToObjectSpace(d.Position)) and not (d.Parent and string.find(d.Parent.Name, "floor", 1, true)) then
				table.insert(hidden, { d, d.Transparency })
				d.Transparency = 1
			elseif d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") and R.inBox(T:PointToObjectSpace(d.Parent.Position)) and d.Enabled then
				table.insert(hidden, { d })
				d.Enabled = false
			end
		end
	end
	local function show_()
		for _, q in hidden do if q[1].Parent then if q[2] then q[1].Transparency = q[2] else q[1].Enabled = true end end end
		table.clear(hidden)
	end
	local T = CFrame.new(m.Position) * CFrame.new(3, 0, -0.4)
	local hubs = {}
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and d.Parent then
			local at = T:ToObjectSpace(d.CFrame)
			if not (R.goes(d.Parent.Name) and R.inBox(at.Position)) then continue end
			local c = d:Clone()
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
			c.Parent = hold
			local wheel = string.find(d.Parent.Name, "wheel") ~= nil
			local key = (if at.X > 0 then "f" else "b") .. (if at.Z > 0 then "l" else "r")
			if wheel and d.Name == "hub" then hubs[key] = CFrame.new(at.Position) end
			table.insert(parts, { c = c, at = if d.Name == "shafts" then R.LIFT * at else at, key = if wheel then key else nil })
		end
	end
	if #parts < 8 then hold:Destroy() return false end
	clear_(map, T)
	local lamps, straps = {}, {}
	for i, q in R.LAMPS do
		local lamp = Instance.new("Part")
		lamp.Size, lamp.Transparency, lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = V3(0.1, 0.1, 0.1), 1, true, false, false, false
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows, l.Parent = Color3.fromRGB(255, 176, 106), q[2], q[3], i == 1, lamp
		lamp.Parent = hold
		lamps[i] = lamp
	end
	hold.Parent = workspace
	local ox = horse(hold)
	local over = false
	local function away() if over then return end over = true if ox then pcall(ox.rig.destroy, ox.rig) end hold:Destroy() show_() end
	film.after_ = away
	local function put(f, dt)
		for _, q in parts do
			local hub = q.key and hubs[q.key]
			q.c.CFrame = f.wagon * (if hub then hub * CFrame.Angles(0, 0, -f.roll / 1.74) * hub:Inverse() * q.at else q.at)
		end
		for i, q in R.LAMPS do lamps[i].CFrame = f.wagon * CFrame.new(q[1]) end
		if not ox then return end
		ox.step(f.horse, f.speed, dt)
		for i, q in R.shafts(f.wagon, f.horse) do
			local s = straps[i]
			if not s then
				s = Instance.new("Part")
				s.Shape, s.Material, s.Color = Enum.PartType.Cylinder, (Enum.Material :: any)[q.mat], Color3.fromHex(q.color)
				s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
				s.Parent = hold
				straps[i] = s
			end
			s.Size, s.CFrame = q.size, q.cf
		end
	end
	local function ride(way, at) -- a camera that moves everything it looks at
		local t0, last = os.clock(), os.clock()
		film:shoot(function()
			local now = os.clock()
			local f = at(way, now - t0)
			if not over then put(f, math.max(1 / 240, now - last)) end
			last = now
			return f.cam, f.fov
		end, 0, 0.25)
	end
	film:mood("Area_road")
	film.length = 40
	film.canSkip, film.wait = true, true -- hold to skip: while we are on the road the town is still being put up, so it is granted at the end of the road
	black(true, 0)
	veil.BackgroundTransparency = 0
	local a, b, c = w4.Position, w5.Position, w6.Position
	ride(R.road({ a + V3(-6, 0, 0), a + V3(8, 0, 0), b, c, c + V3(26, 0, -3) }), R.onRoad)
	film:after(0.15, function() black(false, 0.8) end)
	film:say(0.9, if ox then "Nine miles. The horse knew the way." else "Nine miles. The wagon knew the way.", 3)
	film:after(R.ROAD - 0.8, function() black(true, 0.7) end)
	film:after(R.ROAD + 0.1, function()
		local from = os.clock()
		while run == film and not (workspace:FindFirstChild("Street") and workspace:FindFirstChild("Shop2") and pitch(workspace.Shop2)) and os.clock() - from < 8 do task.wait(0.1) end
		if run ~= film then return end
		local shop = workspace:FindFirstChild("Shop2")
		local F = shop and pitch(shop)
		if not F then return Story.stop(true) end
		task.wait(0.5) -- the last of it streams in
		if run ~= film then return end
		film.wait = nil
		if film.asked then -- we are put down in the new shop a moment after it stands
			task.wait(0.6)
			if run == film then Story.stop(true) end
			return
		end
		film:mood("Closing")
		local P = (F * CFrame.new(3, 0, 0)).Position
		clear_(shop, CFrame.new(P))
		ride(R.lane({ V3(-90, 0, -17.5), V3(-60, 0, -18.5), V3(-30, 0, -19.5), V3(0, 0, -19), V3(40, 0, -19) }), function(way, t) return R.inLane(way, t, 69, P + V3(1, 2.6, -1.4)) end)
		black(false, 0.8)
		sound("shop_bell", 0.25, 0.7)
		film:say(0.8, "Lantern Lane, Crookwick.", 2.6)
		film:after(R.LANE - 0.6, function() black(true, 0.5) end)
		film:after(R.LANE, function()
			away()
			unveil_(film, p, "Shop2", 0.3)
		end)
	end)
	return true
end
-- the first morning: down the Lane at first light, past the dead lamps, to one stool
films.Intro = { phases = { Title = true, Dawn = true }, seconds = 9, play = function(film, p)
	local UI = opt("UI")
	if UI and UI.isOpen and UI.isOpen("Title") then UI.close("Title") end
	film:mood("Dawn")
	film.keepLight = true -- the title's dusk must not come back for a second: the phase takes over by itself
	film.length = math.max(6, film.length - 2) -- the server sets the first morning going a second before its own number
	film.back = 1.3
	black(true, 0)
	veil.BackgroundTransparency = 0
	film:after(0.25, function() black(false, 1.6) end)
	if (ClientState.data.stage or 1) == 1 then return road(film) end
	local till = marker("Till")
	local s = if till then till.Position else V3(-3.5, 0, -3.6)
	local path = { V3(-70, 14, -21.6), V3(-50, 11, -20.5), V3(-24, 7.4, -20.5), V3(s.X + 5.5, 5, -18.5), V3(s.X + 3, 4.3, -13.6) }
	local aims = { V3(-36, 9, -15), V3(-18, 8, -14), V3(4, 6.4, -9), V3(s.X, 3.2, s.Z - 1), V3(s.X, 2.7, s.Z - 2) }
	local n = #path - 1
	local function at(l, u)
		local i = math.clamp(math.floor(u), 0, n - 1)
		local k = u - i
		local a, b, c, d = l[math.max(1, i)], l[i + 1], l[i + 2], l[math.min(n + 1, i + 3)]
		return (b * 2 + (c - a) * k + (a * 2 - b * 5 + c * 4 - d) * (k * k) + (b * 3 - a - c * 3 + d) * (k * k * k)) * 0.5
	end
	film:shoot(function(t)
		local k = math.clamp(t / film.length, 0, 1)
		local u = (k * 0.35 + ease(k) * 0.65) * n
		return look(at(path, u), at(aims, math.min(n, u + 0.12))), 58 - 12 * ease(k * 1.15 - 0.15)
	end, 0, 0.4)
	call("Audio", "music", "dawn", 2)
	film.music = true
	film:say(1, "Lantern Lane, Crookwick.", 2.6)
	film:say(4.3, "Thirteen wandshops. All shut since the winter of 297.", 3.3)
	film:say(8.4, "And, as of this morning, a stool.", 2.8)
	film.after_ = function() call("Audio", "music", nil, 2) end
	return true
end }

-- he has been your customer. Slowly closer, and the shop goes quiet round him
films.Hollow = { phases = { Day = true, Finale = true }, seconds = 6, play = function(film, p)
	local cf = placeOf(p.actor) or marker("Customer")
	if not cf then return false end
	local face = cf.Position + V3(0, 4.9, 0)
	local dir = flat(cf.LookVector)
	local side = V3(-dir.Z, 0, dir.X)
	local a, b = clear(face, face + dir * 7.5 + side * 2.6 + V3(0, 0.3, 0)), clear(face, face + dir * 3.1 + side * 0.5 + V3(0, -0.35, 0))
	film:shoot(function(t)
		local k = ease(t / film.length)
		return look(a:Lerp(b, k), face + V3(0, 0.1 - 0.25 * k, 0)), 50 - 16 * k
	end, 1.1, 0.35)
	film.back = 0.7
	call("Audio", "music", "", 1.4)
	film.after_ = function() call("Audio", "music", nil, 1.5) end
	film.loop = sound("heartbeat_loop", 0.5)
	film:after(0.5, function() sound("sting_hushed", 0.8) end)
	film:say(0.9, if p.sold then "He paid. The coins are too cold to pick up." else "He bowed. He was very polite about it.", 2.5)
	film:say(3.7, "Nobody heard the door.", 1.5)
	film:after(math.max(1, film.length - 0.7), function() black(true, 0.55) end) -- and when it is light again he is not there
	return true
end }

-- the thirteenth lamp (Shared/DayMakers): down the whole Lane once, and one after the other they flare as we pass
films.Thirteen = { phases = { Dawn = true, Day = true, Closing = true, Night = true }, seconds = 9, play = function(film)
	film:shoot(function(t) -- at the height of the signs, close enough to read them; the last second it climbs and looks up the whole row
		local k = math.clamp((t - 0.3) / (film.length - 0.8), 0, 1)
		local e = k * k * (3 - 2 * k) * 0.55 + k * 0.45
		local up = ease((t - film.length + 3) / 3)
		local p = V3(-50 + 84 * e, 7.7 + 3.4 * up, -22.5 + 3.5 * up)
		return look(p, p + V3(10 - 22 * up, 0.55 - 1.7 * up, -8.2 + 3.2 * up)), 54 + 6 * up
	end, 0.9, 0.3)
	film.back = 1.1
	call("DayMakers", "wave")
	call("Audio", "music", "dawn", 2)
	film.after_ = function() call("Audio", "music", nil, 2) end
	film:say(1.2, "Thirteen lamps.", 2.4)
	film:say(5.0, "They can find their way home now.", 3)
	return true
end }
-- the Inspector, when he thinks he is alone (Shared/DayHook). No word is said; one lamp, far off
films.Alone = { phases = { Closing = true, Night = true, Dawn = true, Finale = true }, seconds = 6, play = function(film, p)
	local q = require(Shared.DayHook)[p.n]
	local cf = placeOf(p.actor)
	if not q or typeof(p.at) ~= "CFrame" or not cf then return false end
	local at = p.at
	film.length = q.long
	film.back = 0.7
	if p.n < 6 then film:mood("Closing") end
	black(true, 0)
	veil.BackgroundTransparency = 0
	local lamp = Instance.new("Part")
	lamp.Size, lamp.Transparency, lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = V3(0.1, 0.1, 0.1), 1, true, false, false, false
	lamp.CFrame = at * CFrame.new(q.from.X * 0.9, 6.4, -3.4)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows, l.Parent = Color3.fromRGB(255, 190, 122), 2.8, 17, true, lamp
	pcall(function() lamp.Parent = workspace end)
	local a, b = clear((at * CFrame.new(q.aimA)).Position, (at * CFrame.new(q.from)).Position), clear((at * CFrame.new(q.aimB)).Position, (at * CFrame.new(q.to)).Position)
	film:shoot(function(t)
		local k = ease(t / film.length * 0.92 + 0.04)
		return look(a:Lerp(b, k), (at * CFrame.new(q.aimA:Lerp(q.aimB, k))).Position), q.fovA + (q.fovB - q.fovA) * k
	end, 0, 0.35)
	call("Audio", "music", "", 1.2)
	film.after_ = function() pcall(lamp.Destroy, lamp) call("Audio", "music", nil, 1.5) end
	film:after(0.15, function() black(false, 1.0) end)
	film:after(q.long - 0.8, function() black(true, 0.7) end)
	return true
end }
-- the mask falls: a whip round to the face, one hard knock, and the name comes off
films.Hushed = { phases = { Day = true, Night = true, Finale = true, Closing = true }, seconds = 3.5, play = function(film, p)
	local cf, me = placeOf(p.actor), eye()
	if not cf or (me and (me - cf.Position).Magnitude > 55) then return false end
	local face = cf.Position + V3(0, 4.8, 0)
	local dir = flat(cf.LookVector)
	local cam = opt("Camera")
	local from = me or face + dir * 6
	local a, b = clear(face, face + flat(from - face, dir) * math.clamp((from - face).Magnitude, 3, 7)), clear(face, face + dir * 3.4 + V3(0, -0.5, 0))
	film.back = 0.6
	film:shoot(function(t)
		local k = ease(t / 0.8)
		local creep = ease((t - 0.8) / film.length)
		return look(a:Lerp(b, k * 0.8 + creep * 0.2), face), 62 - 20 * k - 6 * creep
	end, 0.3, 0.9)
	film:after(0.75, function()
		if cam and cam.shake then cam.shake(0.45, 0.8) end
		call("Controls", "rumble", 0.7, 0.4, 0.35)
	end)
	if type(p.name) == "string" and p.name ~= "" then
		film:say(0.3, p.name, film.length, "high")
		film:after(1.3, function() -- struck out, as in a ledger
			local w = math.min(1100, #p.name * 24 + 60)
			local s = box(high, 0, 0, 0, 6, { color = C.waxCandle, corner = 0.5, name = "Strike", rot = -1.2, anchor = { 0, 0.5 } })
			s.Position = UDim2.new(0.5, -w / 2, 0.52, 0)
			tween(s, 0.35, { Size = UDim2.fromOffset(w, 6) })
			sound("quill_2", 0.8)
			film.strike = s
		end)
		film.after_ = function() if film.strike then film.strike:Destroy() end end
	end
	return true
end }

-- at nightfall, somebody who does not know he is watched (server/Hooks; films.Alone is the Inspector by himself, after a move). A slow walk of the eye, and no words
films.Unseen = { phases = { Night = true, Closing = true }, seconds = 9, play = function(film, p)
	for _, k in { "from", "to", "at0", "at1" } do if typeof(p[k]) ~= "Vector3" then return false end end
	local me = eye()
	if me and (me - p.at0).Magnitude > 220 then return false end
	black(true, 0)
	black(false, 1.1)
	local a, b = clear(p.at0, p.from), clear(p.at1, p.to)
	film:shoot(function(t)
		local k = ease(t / film.length)
		return look(a:Lerp(b, k), p.at0:Lerp(p.at1, k)), (p.fov0 or 46) + ((p.fov1 or 34) - (p.fov0 or 46)) * k
	end, 0, 0.35)
	call("Audio", "music", "", 1.2)
	film.after_ = function() call("Audio", "music", nil, 1.5) end
	film:after(math.max(1, film.length - 0.7), function() black(true, 0.6) end)
	return true
end }

-- from the Lane, at night, towards our own door: what they see
films.Raid = { phases = { Night = true, Finale = true }, seconds = 3, play = function(film)
	local door = marker("Raid1") or marker("Door")
	local d = if door then V3(door.Position.X, 0, math.min(door.Position.Z, 1)) else V3(-8, 0, 0) -- the door has never been anywhere else
	film.cutBack = true
	veil.BackgroundTransparency = 0
	black(false, 0.5)
	local a, b = d + V3(-21, 8.5, -25), d + V3(-3.4, 4.6, -11)
	film:shoot(function(t)
		local k = ease(t / (film.length + 0.6))
		return look(a:Lerp(b, k), d + V3(0, 6.2 - 1.6 * k, 0)), 54 - 10 * k
	end, 0, 1)
	film:after(0.2, function() sound("sting_raid", 0.9) end)
	film:say(0.35, "The lamps are going out along the Lane.", 2.1)
	film:after(film.length - 0.3, function() black(true, 0.25) end)
	return true
end }

-- a title card over the journey: black, a lantern, where we are going. It lifts when we have arrived
films.Travel = { phases = { Night = true, Finale = true }, seconds = 2, noSkip = true, noBars = true, play = function(film, p)
	film.length = 5 -- until Teleported, never longer
	film.arrives = true
	black(true, 0.45)
	film:after(0.3, function()
		if type(p.title) ~= "string" then return end
		local set = require("./UI/Draw").candle(card, 600, 118, 78, { z = 2 })
		set(1)
		local t = text(card, p.title, 0, 128, 1200, 96, { font = F.title, size = 78, color = C.brassLight, align = "c", v = "m", scaled = true, min = 40, trans = 1 })
		Theme.rule(card, 400, 236, 400, C.brass)
		tween(t, 0.5, { TextTransparency = 0 })
		sound("match_light", 0.7)
	end)
	return true
end }

-- A NEW CART, OR THE WAGON IN ITS NEW PLACE (owner: day). The moth lights it, lamp by lamp, and the neighbours look on: Shared/DayUnveil.
-- name = the map it stands in (it need not be there yet), after = seconds from now that it stays dark at least, black_ = the screen is black already
local function unveil(film, p, name, after)
	local U = require(Shared.DayUnveil)
	local Guide, Flames = opt("DayGuide"), opt("Flames")
	local dark, map, u = {}, nil, nil
	local function light(all) -- whatever happens, nobody is left with a dark cart
		for _, q in dark do
			if q.lamp and q.lamp.Parent then q.lamp.Enabled, q.lamp.Brightness = true, q.b end
			if q.flame and q.flame.Parent then q.flame.Transparency, q.flame.Size, q.flame.CFrame = q.tr, q.size, q.cf end
			if q.glass and q.glass.Parent then q.glass.Material, q.glass.Color, q.glass.Transparency = q.was[1], q.was[2], q.was[3] end
		end
		if all and map and map.Parent and Flames and Flames._ then task.spawn(pcall, Flames._.bind, map) end
	end
	local before = film.after_
	film.after_ = function()
		if before then pcall(before) end
		if Guide and Guide.lead then Guide.lead(nil) end
		light(true)
		black(false, 0.5)
	end
	local t0, F = nil, nil
	local function ready() -- the new one is there: put its lamps out, before anybody sees it
		map = workspace:FindFirstChild(name)
		F = map and pitch(map)
		if not F then return false end
		if Flames and Flames._ then pcall(Flames._.unbind, map) end
		local lamps = {}
		local function mine(at)
			local q = F:PointToObjectSpace(at)
			return if math.abs(q.X - 3) < 7.5 and math.abs(q.Z) < 7 and q.Y > 3.5 then q else nil
		end
		for _, d in map:GetDescendants() do
			if d:IsA("PointLight") and d.Parent:IsA("BasePart") then
				local q = mine(d.Parent.Position)
				if q then
					table.insert(lamps, q)
					table.insert(dark, { lamp = d, b = d.Brightness, at = q })
					d.Enabled = false
				end
			elseif d:IsA("BasePart") and d.Name == "flame" and d.Material == Enum.Material.Neon then
				local q = mine(d.Position)
				if q then
					table.insert(dark, { flame = d, tr = d.Transparency, size = d.Size, cf = d.CFrame, at = q })
					d.Transparency = 1
					local g = d.Parent:FindFirstChild("glass") -- lantern glass is lit from within (client/Flames does it on every other evening)
					if g and g:IsA("BasePart") then dark[#dark].glass, dark[#dark].was = g, { g.Material, g.Color, g.Transparency } end
				end
			end
		end
		if #lamps == 0 then return false end
		local v = workspace.CurrentCamera.ViewportSize
		u = U.new(U.order(lamps), if v.Y > 1 then v.X / v.Y else nil)
		for _, q in dark do -- a flame belongs to the lamp next to it
			local best, d = 1, 1e9
			for i, l in u.lamps do local e = (l - q.at).Magnitude if e < d then best, d = i, e end end
			q.i = best
		end
		return true
	end
	local from = os.clock()
	while run == film and not workspace:FindFirstChild(name) and os.clock() - from < 7 do task.wait(0.1) end
	-- and all of it, not its first part: on a phone a place comes in bursts, and a cart lit with half its boards still on the way is what Jamie called glitchy (2 Jan). Nothing new for half a second, and as many pieces as the server says there are (Maps.load), or six seconds and no more
	do
		local m, n, still = workspace:FindFirstChild(name), -1, 0
		while m and run == film and os.clock() - from < 13 do
			local now = #m:GetDescendants()
			if now == n then still += 0.1 else n, still = now, 0 end
			local due = m:GetAttribute("Pieces")
			if still >= 0.5 and (type(due) ~= "number" or now >= due or still >= 3) then break end
			task.wait(0.1)
		end
	end
	task.wait(math.max(0.2, after - (os.clock() - from)))
	if run ~= film then return end
	if not ready() then return Story.stop(true) end
	film.length = os.clock() - film.born + u.long
	t0 = os.clock()
	local rung, woke = false, 0
	film:shoot(function()
		local t = os.clock() - t0
		local go = U.moth(u, t)
		if Guide and Guide.lead then
			if go then Guide.lead((F * CFrame.new(go)).Position, (F * CFrame.new(u.lamps[1] + V3(3.5, -2.4, -5))).Position) else Guide.lead(nil) end
		end
		for _, q in dark do
			local k = U.glow(u, q.i, t)
			if q.lamp and q.lamp.Parent then q.lamp.Enabled, q.lamp.Brightness = k > 0, q.b * k * (0.95 + 0.05 * math.sin(t * 13 + q.i * 2))
			elseif q.flame and q.flame.Parent then
				q.flame.Transparency = if k > 0 then q.tr else 1
				local s = math.clamp(k, 0.05, 1.25)
				if q.glass and q.glass.Parent and k > 0 then
					q.glass.Material, q.glass.Color, q.glass.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 158, 74), 1 - 0.42 * math.min(1, k)
				end
				q.flame.Size = V3(q.size.X, q.size.Y * s, q.size.Z)
				q.flame.CFrame = q.cf * CFrame.new(0, q.size.Y * (s - 1) / 2, 0)
			end
		end
		while woke < u.n and t >= u.wake[woke + 1] do
			woke += 1
			sound("match_light", 0.75, 0.86 + 0.09 * woke)
		end
		if not rung and t > u.all then
			rung = true
			sound("sting_upgrade", 0.8)
		end
		local cf, fov = U.shot(u, t)
		return F * cf, fov
	end, 0, 0.3)
	black(false, 1.1)
	film:say(u.all + 0.5, if type(p.name) == "string" then p.name else "The new cart", 3.2, "high")
	if type(p.line) == "string" then film:say(u.all + 1.1, p.line, 2.6) end
end
unveil_ = unveil
films.NewCart = { phases = { Closing = true, Dawn = true, Night = true }, seconds = 14, play = function(film, p)
	black(true, 0.7)
	task.delay(0.9, function() call("RealSurfaces", "move", true) task.wait(5) call("RealSurfaces", "move", false) end) -- in the dark: its surfaces before the lamps
	film:after(1.0, function() unveil(film, p, ({ "Area_road", "Area_road2", "Area_road3" })[p.cart] or "Area_road2", require(Shared.DayUnveil).DARK - 1) end)
	return true
end }

-- moving up in the world where there is no builder's show: a kind black while the map changes
films.ShopUpgrade = { phases = { Closing = true, Dawn = true, Night = true }, seconds = 7, noSkip = true, noBars = true, play = function(film, p)
	if call("ShopBuild", "busy") then return false end
	if p.from == 1 and p.to == 2 and toTown(film, p) then return true end
	film.length = 3
	black(true, 0.75)
	task.spawn(function() -- dark until the last wall is here, not until the clock says so (2 Jan)
		local t0, name = os.clock(), "Shop" .. tostring(p.to)
		task.wait(0.3)
		call("RealSurfaces", "move", true)
		while run == film and os.clock() - t0 < 10 and not (call("ShopBuild", "whole", name) == true and (call("RealSurfaces", "left") or 0) == 0 and os.clock() - t0 > 2.2) do
			film.length = os.clock() - t0 + 1.2
			task.wait(0.2)
		end
		call("RealSurfaces", "move", false)
		if run == film then
			local was = workspace:FindFirstChild("Shop" .. (tonumber(p.to) or 3) - 1)
			for _, d in if was then was:GetDescendants() else {} do if d:IsA("BasePart") then d.Transparency = 1 elseif d:IsA("Light") or d:IsA("SurfaceGui") or d:IsA("ParticleEmitter") then d.Enabled = false end end
		end
	end)
	film:after(0.7, function()
		text(card, if type(p.name) == "string" then p.name else "Up in the world", 0, 90, 1200, 110, { font = F.title, size = 88, color = C.brassLight, align = "c", v = "m", scaled = true, min = 40 })
		Theme.rule(card, 400, 214, 400, C.brass)
		sound("sting_upgrade", 0.8)
	end)
	return true
end }

-- the morning after: out through our own door, up, and the whole Lane below. Then the credits, which are a panel (UI/Ending)
local function credits(params)
	if endingShown or ClientState.data.phase ~= "Ending" then return end
	endingShown = true
	local UI = opt("UI")
	if UI and UI.open then UI.open("Ending", params) end
end
films.Ending = { phases = { Ending = true, Finale = true }, seconds = 75, play = function(film, p)
	film.length = math.min(13, film.length)
	film.cutBack = true
	film.after_ = function() credits(p) end
	film:mood("LastDawn") -- it gets light at the end of the credits, when the last of the thirteen is home (client/DayEnding)
	veil.BackgroundTransparency = 0
	black(false, 1.8)
	local door = marker("Door")
	local d = if door then V3(door.Position.X, 0, 0) else V3(-8, 0, 0)
	local a, b, c = d + V3(0.5, 5.2, -9), d + V3(-10, 9, -21), d + V3(-52, 17, -21.5)
	film:shoot(function(t)
		local k = ease(t / film.length)
		local q = a:Lerp(b, k):Lerp(b:Lerp(c, k), k)
		return look(q, (d + V3(0, 7, 2)):Lerp(d + V3(14, 9, -14), k)), 52 + 8 * k
	end, 0, 0.35)
	film:say(1.6, "Nearly morning.", 2.6)
	film:say(5.2, "Thirteen lamps over thirteen doors.", 2.6)
	film:say(8.6, "They take a flame, now.", 2.8)
	film:after(9, function() sound("match_light", 0.7) end)
	film:after(film.length - 0.8, function() black(true, 0.75) end)
	return true
end }

-- anything else the server thinks of
local beat = { phases = nil, seconds = 4, play = function(film, p)
	local cf = placeOf(p.actor)
	local at = if typeof(p.at) == "Vector3" then p.at elseif typeof(p.at) == "CFrame" then p.at.Position else cf and cf.Position + V3(0, 4.6, 0)
	if at then
		local me = eye()
		if me and (me - at).Magnitude > 160 then return false end
		local dir = if cf then flat(cf.LookVector) else flat((me or at + V3(0, 0, -8)) - at)
		local a, b = clear(at, at + dir * 9 + V3(0, 1.2, 0)), clear(at, at + dir * 5 + V3(0, 0.2, 0))
		film:shoot(function(t)
			local k = ease(t / film.length)
			return look(a:Lerp(b, k), at), 56 - 12 * k
		end, 0.7, 0.6)
	end
	if type(p.title) == "string" then film:say(0.3, p.title, film.length - 0.9, "high") end
	if type(p.text) == "string" then film:say(0.6, p.text, film.length - 1.2) end
	if type(p.shake) == "number" then film:after(0.4, function() call("Camera", "shake", math.clamp(p.shake, 0, 1), 0.9) end) end
	if p.dark == true then film:after(film.length - 0.6, function() black(true, 0.5) end) end
	return at ~= nil or p.title ~= nil or p.text ~= nil
end }

-- ── playing them ─────────────────────────────────────────────────────────────────────────────────────────────
local TAKES = { Bench = true, Reveal = true, Pause = true, Certificate = true } -- hands full: the film goes by unseen
function Story.play(id, params)
	local def = films[id] or beat
	local p = if type(params) == "table" then params else {}
	build()
	local UI, Camera = opt("UI"), opt("Camera")
	if UI and TAKES[UI.current or ""] and id ~= "Ending" and id ~= "Travel" then return false end
	if run then Story.stop(true) end
	-- a bench, a close-up or the builders have the camera: leave it to them (unless this is the end of the game, or only a black screen)
	if Camera and Camera.mode and Camera.mode ~= "play" and not def.noBars and id ~= "Ending" then return false end
	local secs = if type(p.seconds) == "number" and p.seconds == p.seconds then math.clamp(p.seconds, 0.5, 120) else def.seconds
	local film = setmetatable({ id = id, def = def, length = secs, born = os.clock(), held = 0 }, Film)
	run = film
	hush(0)
	for _, l in { low, high } do l.TextTransparency = 1 end
	local ok, played = pcall(def.play, film, p)
	if not ok then warn(`[Story] {id}: {played}`) end
	if not ok or played == false then
		film.after_ = if id == "Ending" then film.after_ else nil
		if run == film then Story.stop(true) end
		if id == "Ending" then credits(p) end
		return false
	end
	if not def.noBars then
		bar(true)
		local Controls = opt("Controls")
		if Controls and Controls.setContext and not (UI and UI.busy and UI.busy()) then pcall(Controls.setContext, "cutscene") end
	end
	Story.changed:Fire(id)
	return true
end

local function beatClock(dt) -- every frame: the clock, the thumb on the button
	local film = run
	if not film then return end
	local t = os.clock() - film.born
	if t >= film.length then
		Story.stop()
		return
	end
	if film.def.noSkip and not film.canSkip then return end
	if t > 0.9 and not skip.Visible then skip.Visible = true end
	local Controls = opt("Controls")
	local down = film.finger == true
	if not down and Controls and Controls.isDown and t > 0.4 then
		local ok, d = pcall(function() return Controls.isDown("Back") or Controls.isDown("Confirm") end)
		down = ok and d == true
	end
	film.held = if down then film.held + dt else math.max(0, film.held - dt * 3)
	local n = math.floor(film.held / HOLD * #ring + 0.01)
	if n ~= film.lamps then
		if n > (film.lamps or 0) then sound("ui_tick", 0.4, 0.9 + n * 0.04) end
		film.lamps = n
		for i, r in ring do r.BackgroundTransparency = if i <= n then 0 else 0.85 end
	end
	if film.held >= HOLD then
		if not film.wait then
			Net.send("FilmLeft", film.id)
			return Story.stop(true)
		end
		if not film.asked then -- not yet: the place we would come out in is still being put up. It is remembered
			film.asked = true
			sound("ui_tick", 0.5, 1.3)
			local l = skip:FindFirstChildWhichIsA("TextLabel")
			if l then
				local was = l.Text
				l.Text = "Nearly there"
				film.word = function() l.Text = was end
			end
		end
	end
end

function Story.init()
	build()
	local UI = opt("UI")
	-- the credits are ours to open, after the last scene and the last film. (UI opens them itself after endingWait seconds, which is far too early while people are still talking.)
	if UI then UI.endingWait = 600 end
	Net.on("Cutscene", function(id, params)
		if type(id) ~= "string" then return end
		if id == "ShopUpgrade" then -- the builders first
			task.delay(0.1, function() if not call("ShopBuild", "busy") then Story.play(id, params) end end)
		else Story.play(id, params) end
	end)
	Net.on("Teleported", function()
		if run and run.arrives then
			local film = run
			film:after(0.5, function() Story.stop() end)
		end
	end)
	ClientState.changed:Connect(function(patch, full)
		if patch.phase == nil then return end
		local film = run
		if film and film.def.phases and not film.def.phases[patch.phase] then Story.stop(true) end
		if litBy and patch.phase ~= "Title" then -- the borrowed morning: the real one is here
			litBy = nil
			call("Atmosphere", "set", nil, 1)
		end
		if patch.phase == "Ending" then
			-- came in late, or the film never came: the credits still do
			task.delay(if full then 2 else 150, function() if ClientState.data.phase == "Ending" and not run then credits(UI and UI.endingData) end end)
		else
			endingShown = false
			if UI then UI.endingWait, UI.endingData = 600, nil end
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function() if run and run.camera and run.id ~= "Intro" and run.id ~= "Ending" then Story.stop(true) end end)
	RunService.Heartbeat:Connect(beatClock)
end
return Story
