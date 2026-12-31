--!nonstrict
-- EVERY CHAPTER HAS A CARD: five seconds, its name, one line, and the seven hollows as a row of rings, so that whoever skips every word still knows where he is. It stops nobody: no button, nothing to close. Owner: day.
-- When: chapter 1 after the first film; the others as soon as State.chapter goes up and no film is running. Words: Shared/DaySeven.CARD. A loaded game shows none (that is what the journal's page is for)
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Count = require(Shared.DaySeven)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local C, F = Theme.C, Theme.F
local Chapter = { LONG = 5.6 }
local waits, calm, live = nil, 0, nil
local function sm(a, b, t) local u = math.clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
local function build(canvas, n)
	local q = Count.CARD[n]
	local root = Theme.new("Frame", { Name = "Chapter", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.19), Size = UDim2.fromOffset(1300, 330), ZIndex = 6, Parent = canvas })
	local w = { root = root, t = 0, fade = {}, n = n }
	local function put(t, from, trans) table.insert(w.fade, { t = t, from = from, trans = trans or 0 }) return t end
	local function say(str, y, h, font, size, color, from)
		put(Theme.text(root, str, 0, y, 1300, h, { font = font, size = size, color = color, align = "c", v = "m", scaled = true, min = 26, stroke = 2, strokeColor = C.shadow, strokeTrans = 0.35 }), from)
	end
	say(`Chapter {n}`, 0, 48, F.head, 40, C.brassLight, 0)
	say(q[1], 44, 122, F.title, 104, C.waxCandle, 0.25)
	say(q[2], 176, 56, F.head, 44, C.waxCandle, 1.0)
	local laid = Count.laid(ClientState.data.flags)
	for i = 1, 7 do -- the same seven he carries in his case
		local b = Theme.box(root, 650 + (i - 4) * 46, 270, 24, 24, { color = if i <= laid then C.lantern else C.dark, corner = 0.5, anchor = { 0.5, 0.5 } })
		local s = Theme.stroke(b, 3, C.brass, 0)
		table.insert(w.fade, { t = b, box = true, from = 1.5 + i * 0.09, trans = if i <= laid then 0 else 0.45 })
		if s then table.insert(w.fade, { t = s, line = true, from = 1.5 + i * 0.09, trans = 0 }) end
	end
	return w
end
local function show(w)
	local out = sm(Chapter.LONG - 0.9, Chapter.LONG, w.t)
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
function Chapter.now(): number? return live and live.n end
function Chapter.ask(n: number) if Count.CARD[n] then waits, calm = n, 0 end end
local function step(dt, canvas)
	if live then
		live.t += dt
		if live.t >= Chapter.LONG then live.root:Destroy() live = nil else show(live) end
		return
	end
	if not waits then return end
	local ok, Story = pcall(require, script.Parent.Story)
	local ok2, UI = pcall(require, script.Parent.UI)
	local d = ClientState.data
	if ok and Story.busy() or ok2 and UI.current or d.phase == "Title" or d.mission then calm = 0 return end
	calm += dt
	if calm < 0.8 then return end -- the film has let go, we can see where we are
	live = build(canvas, waits)
	waits = nil
	show(live)
	local A_ = Theme.audio()
	if A_ and A_.play then pcall(A_.play, "sting_upgrade", nil, { vol = 0.35, pitch = 0.8 }) end
end
function Chapter.start(canvas)
	local was = nil
	ClientState.changed:Connect(function(patch)
		local d = ClientState.data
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
		if not live and not waits then return end
		local ok, e = pcall(step, math.min(dt, 0.1), canvas)
		if not ok then
			warn("[DayChapter] " .. tostring(e))
			if live then live.root:Destroy() end
			live, waits = nil, nil
		end
	end)
end
return Chapter
