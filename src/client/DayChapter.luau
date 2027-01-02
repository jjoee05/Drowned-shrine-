--!nonstrict
-- EVERY CHAPTER HAS A CARD: five seconds, its name, one line, and the seven hollows as a row of rings, so that whoever skips every word still knows where he is. It stops nobody: no button, nothing to close. Owner: day.
-- And when we come home from one of the seven legends: that it is put right, and how many that makes.
-- When: chapter 1 after the first film; the others as soon as State.chapter goes up and no film is running. Words: Shared/DaySeven.CARD. A loaded game shows none (that is what the journal's page is for)
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Count = require(Shared.DaySeven)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local C, F = Theme.C, Theme.F
local Chapter = { LONG = 5.6 }
local waits, calm, live = {}, 0, nil :: any -- one after the other: a new chapter and a legend put right can fall on the same evening
local function sm(a, b, t) local u = math.clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
local function build(canvas, n) -- n = a chapter, or the id of a legend we have just come home from
	local new = type(n) == "string"
	local q = if new then { Count.TITLE[n], Count.DONE[n] } else Count.CARD[n]
	local root = Theme.new("Frame", { Name = "Chapter", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.19), Size = UDim2.fromOffset(1300, 380), ZIndex = 6, Parent = canvas })
	local w = { root = root, t = 0, fade = {}, n = n, new = nil, long = if new then 6.6 else Chapter.LONG }
	local function put(t, from, trans) table.insert(w.fade, { t = t, from = from, trans = trans or 0 }) return t end
	local function say(str, y, h, font, size, color, from)
		put(Theme.text(root, str, 0, y, 1300, h, { font = font, size = size, color = color, align = "c", v = "m", scaled = true, min = 26, stroke = 2, strokeColor = C.shadow, strokeTrans = 0.35 }), from)
	end
	-- a breath of dark behind it, thick in the middle and gone before the edges, so that it reads over a lamp as well as over a wood
	for i = 1, 3 do
		local g = Theme.new("Frame", { Name = "Dark", BackgroundColor3 = C.shadow, BorderSizePixel = 0, Position = UDim2.fromOffset(-60 + 90 * i, -34 + 17 * i), Size = UDim2.fromOffset(1420 - 180 * i, 440 - 34 * i), ZIndex = 0, Parent = root })
		local n = Theme.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) }) })
		n.Parent = g
		table.insert(w.fade, { t = g, box = true, from = 0, trans = 0.74 })
	end
	local won = #Count.won(ClientState.data.flags)
	say(if new then "Put right" else `Chapter {n}`, 0, 48, F.head, 40, C.brassLight, 0)
	say(q[1], 44, 122, F.title, 104, C.waxCandle, 0.25)
	say(q[2], 176, 56, F.head, 44, C.waxCandle, 1.0)
	local first = (ClientState.data.day or 2) <= 1 -- in the first minute nobody knows of any legends
	for i = 1, if first then 0 else 7 do -- the seven: as many burn as we have come home from. A new one catches while you look
		local on = i <= won
		local b = Theme.box(root, 650 + (i - 4) * 50, 272, 26, 26, { color = if on then C.lantern else C.dark, corner = 0.5, anchor = { 0.5, 0.5 } })
		local s = Theme.stroke(b, 3, C.brass, 0)
		local fresh = new and i == won
		table.insert(w.fade, { t = b, box = true, from = if fresh then 2.6 else 1.5 + i * 0.09, trans = if on then 0 else 0.45 })
		if s then table.insert(w.fade, { t = s, line = true, from = 1.5 + i * 0.09, trans = 0 }) end
		if fresh then w.new = b end
	end
	if not first then say(`{won} of 7 old legends`, 300, 48, F.head, 36, C.brassLight, if new then 2.9 else 2.2) end
	return w
end
local function show(w)
	local out = sm(w.long - 0.9, w.long, w.t)
	if w.new then -- it flares, and settles
		local x = w.t - 2.6
		local z = 26 + (if x > 0 then 30 * math.exp(-x * 3.2) * math.min(1, x * 6) else 0)
		w.new.Size = UDim2.fromOffset(z, z)
		if x > 0 and not w.rung then
			w.rung = true
			local A_ = Theme.audio()
			if A_ and A_.play then pcall(A_.play, "match_light", nil, { vol = 0.6 }) pcall(A_.play, "sparkle", nil, { vol = 0.4, pitch = 0.9 }) end
		end
	end
	for _, q in w.fade do
		local k = sm(q.from, q.from + 0.7, w.t) * (1 - out)
		local tr = 1 - k * (1 - q.trans)
		if q.box then q.t.BackgroundTransparency = tr elseif q.line then q.t.Transparency = tr else
			q.t.TextTransparency = tr
			local s = q.t:FindFirstChildWhichIsA("UIStroke")
			if s then s.Transparency = 1 - k * 0.65 else q.t.TextStrokeTransparency = 1 - k * 0.65 end
		end
	end
end
function Chapter.isUp(): boolean return live ~= nil end
function Chapter.soon(): boolean return live ~= nil or #waits > 0 and calm > 0 end -- up, or only waiting for the last note to be read: no new ones now (client/Hud)
function Chapter.due(): boolean return live ~= nil or #waits > 0 end -- up, or about to be
function Chapter.now(): any return live and live.n end
function Chapter.ask(n: any) if Count.CARD[n] or Count.DONE[n] then table.insert(waits, n) calm = 0 end end
local function step(dt, canvas)
	if live then
		live.t += dt
		if live.t >= live.long then live.root:Destroy() live = nil else show(live) end
		return
	end
	if #waits == 0 then return end
	local ok, Story = pcall(require, script.Parent.Story)
	local ok2, UI = pcall(require, script.Parent.UI)
	local d = ClientState.data
	if ok and Story.busy() or ok2 and UI.current or d.phase == "Title" or d.mission then calm = 0 return end
	calm += dt
	if calm < 0.8 or Chapter.wait and calm < 9 then return end -- the film has let go, we can see where we are
	live = build(canvas, table.remove(waits, 1))
	calm = 0
	show(live)
	local A_ = Theme.audio()
	if A_ and A_.play then pcall(A_.play, "sting_upgrade", nil, { vol = 0.35, pitch = 0.8 }) end
end
function Chapter.start(canvas)
	local was, known = nil, nil :: any
	ClientState.changed:Connect(function(patch)
		local d = ClientState.data
		if patch.flags or patch.phase == "Dawn" then -- home from one of the seven, for the first time
			local l = Count.won(d.flags)
			if known and #l > #known and d.phase ~= "Title" then
				for _, id in l do if not table.find(known, id) then Chapter.ask(id) end end
			end
			known = l
		end
		if patch.chapter then
			if was and patch.chapter == was + 1 and d.phase ~= "Title" then Chapter.ask(patch.chapter) end
			was = patch.chapter
		end
	end)
	task.spawn(function() -- the first one comes when the first film has shown us where we are
		local ok, Story = pcall(require, script.Parent.Story)
		local seen = false
		if ok and Story.changed then Story.changed:Connect(function(id)
			local d = ClientState.data
			if id == nil and not seen and (d.day or 0) <= 1 and (d.phase == "Dawn" or d.phase == "Title") and (d.chapter or 1) == 1 then seen = true Chapter.ask(1) end
		end) end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if not live and #waits == 0 then return end
		local ok, e = pcall(step, math.min(dt, 0.1), canvas)
		if not ok then
			warn("[DayChapter] " .. tostring(e))
			if live then live.root:Destroy() end
			live, waits = nil, {}
		end
	end)
end
return Chapter
