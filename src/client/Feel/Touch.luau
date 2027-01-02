--!nonstrict
-- Our own touch controls: a thumbstick that appears under the thumb, a look area over the rest of the glass, and brass buttons that only exist while they
-- make sense. Hit testing is ours (the discs are plain frames), so a thumb may slide off a button and keep looking round. Owner: controls.
-- Touch.start({press = fn(action), release = fn(action)}) · Touch.enable(mode) mode = "play" | "hold" | nil · Touch.setButtons{actions} · Touch.move = Vector2 · Touch.takeLook() → dx, dy
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Theme = require("../UI/Theme")
local Maths = require("./Maths")
local C = Theme.C
local Touch = { move = Vector2.zero, sprint = false }

-- places measured from the right and bottom edges (or top) in thumb units: 390 units = the height of a phone held sideways
local PLACE = {
	Cast = { x = 88, y = 96, d = 92, text = "Cast", tone = "#8c1721" },
	Ward = { x = 186, y = 62, d = 66, text = "Ward", tone = "#27395c" },
	Dodge = { x = 172, y = 146, d = 60, text = "Dodge", tone = "#3d6f5a" },
	Jump = { x = 72, y = 194, d = 62, text = "Jump", tone = "#6b4527" },
	Next = { x = 146, y = 214, d = 50, text = "Next", tone = "#6b4527" },
	Journal = { x = 36, y = 262, d = 50, text = "Book", tone = "#5d2a1c" },
	Map = { x = 168, y = 262, d = 50, text = "Map", tone = "#4f4220" },
	Flick = { x = 208, y = 214, d = 50, text = "Trick", tone = "#3a2415" },
	Inspect = { x = 102, y = 262, d = 50, text = "Look", tone = "#3a2415" },
	Greet = { x = 234, y = 262, d = 50, text = "Greet", tone = "#3d6f5a" }, -- only in the Guild Hall
	Pause = { x = 36, y = 318, d = 44, text = "", tone = "#3a2415" },
}
Touch.PLACE = PLACE -- the pause board draws the phone from this
local gui: any, layer: any, stick: any, knob: any, chevron: any
local discs = {} -- [action] = {frame, scale, glow, d}
local wanted = {}
local mode = nil
local hooks = nil
local unit = 1
local stickTouch, stickFrom = nil, nil
local looks = {} -- [InputObject] = {last = Vector2, action = string?, slack = number?}
local SLACK = 9 -- a thumb rolls as it lands on a button: that much of its travel is the press, and does not turn the head
local accX, accY = 0, 0
local hinted = 0
local looked = -9 -- when a finger last turned the view

local function round(parent, d, color, trans)
	return Theme.box(parent, 0, 0, d, d, { color = color, trans = trans, corner = 0.5 })
end
local function disc(action)
	local p = PLACE[action]
	local d = p.d * unit
	local f = Theme.box(layer, 0, 0, d, d, { anchor = { 0.5, 0.5 }, name = action })
	f.Position = UDim2.new(1, -p.x * unit, 1, -p.y * unit)
	local sc = Theme.new("UIScale", { Parent = f })
	local shadow = round(f, d, C.shadow, 0.72)
	shadow.Position = UDim2.fromOffset(d * 0.03, d * 0.07)
	local tone = Theme.hex(p.tone)
	local face = Theme.box(f, 0, 0, d, d, { grad = { C.glass:Lerp(tone, 0.45), C.glassLow:Lerp(tone, 0.2) }, corner = 0.5, stroke = math.max(1.5, d * 0.025), strokeColor = C.gilt, strokeTrans = 0.2, z = 2 })
	face.BackgroundTransparency = 0.3
	local rim = Theme.box(face, d * 0.07, d * 0.07, d * 0.86, d * 0.86, { corner = 0.5, stroke = 1, strokeColor = C.brassLight, strokeTrans = 0.6 })
	local glow = Theme.box(face, 0, 0, d, d, { color = C.lantern, trans = 1, corner = 0.5 })
	if action == "Pause" then
		for i = -1, 1 do Theme.box(rim, d * 0.43, d * (0.43 + i * 0.13), d * 0.36, math.max(2, d * 0.05), { color = C.paperLight, corner = 0.5, anchor = { 0.5, 0.5 } }) end
	else
		Theme.text(face, p.text, d * 0.08, 0, d * 0.84, d, { font = Theme.F.head, size = math.max(13, d * 0.27), color = C.paperLight, align = "c", v = "m", scaled = true, min = 11, stroke = 1, strokeColor = C.shadow, strokeTrans = 0.4 })
	end
	return { frame = f, scale = sc, glow = glow, d = d }
end
local function press(action, down)
	local b = discs[action]
	if b then
		Theme.tween(b.scale, if down then 0.06 else 0.22, { Scale = if down then 0.9 else 1 }, if down then Enum.EasingStyle.Quad else Enum.EasingStyle.Back)
		Theme.tween(b.glow, if down then 0.05 else 0.3, { BackgroundTransparency = if down then 0.65 else 1 })
	end
	if down then hooks.press(action) else hooks.release(action) end
end
local function layout()
	local s = layer.AbsoluteSize
	if s.X < 2 then return end
	unit = math.clamp(math.min(s.X, s.Y) / 390, 0.85, 1.5)
	for _, b in discs do b.frame:Destroy() end
	table.clear(discs)
	for _, a in wanted do if PLACE[a] then discs[a] = disc(a) end end
	local d = 124 * unit
	if stick then stick:Destroy() end
	stick = Theme.box(layer, 0, 0, d, d, { anchor = { 0.5, 0.5 }, corner = 0.5, stroke = 3, strokeColor = C.brass, strokeTrans = 0.25, color = C.shadow, trans = 0.72, name = "Stick" })
	Theme.box(stick, d * 0.06, d * 0.06, d * 0.88, d * 0.88, { corner = 0.5, stroke = 1, strokeColor = C.brassLight, strokeTrans = 0.7 })
	for i = 0, 3 do -- four studs on the ring, like the mount of a compass
		local a = i * math.pi / 2
		Theme.nail(stick, d / 2 + math.cos(a) * d * 0.44, d / 2 + math.sin(a) * d * 0.44, 7 * unit, 3)
	end
	chevron = Theme.box(stick, d / 2, -d * 0.16, d * 0.3, d * 0.2, { anchor = { 0.5, 0.5 }, name = "Run" })
	for s2 = -1, 1, 2 do Theme.line(chevron, d * 0.15, d * 0.03, d * (0.15 + s2 * 0.11), d * 0.14, 3 * unit, C.brassLight, { round = true }) end
	local k = 54 * unit
	knob = Theme.box(stick, d / 2, d / 2, k, k, { anchor = { 0.5, 0.5 }, corner = 0.5, grad = { C.brassLight, C.brass, C.brassDark }, gradRot = 60, z = 4, stroke = 2, strokeColor = Theme.hex("#3a2107"), strokeTrans = 0.2 })
	Theme.box(knob, k * 0.2, k * 0.2, k * 0.6, k * 0.6, { corner = 0.5, stroke = 2, strokeColor = C.brassDark, strokeTrans = 0.4 })
	Touch.rest()
end
local function fade(f, shown)
	for _, x in f:GetDescendants() do
		if x:IsA("UIStroke") then
			if not x:GetAttribute("T") then x:SetAttribute("T", x.Transparency) end
			x.Transparency = if shown then x:GetAttribute("T") else 1 - (1 - x:GetAttribute("T")) * 0.45
		elseif x:IsA("GuiObject") and x.BackgroundTransparency < 1 then
			if not x:GetAttribute("T") then x:SetAttribute("T", x.BackgroundTransparency) end
			x.BackgroundTransparency = if shown then x:GetAttribute("T") else 1 - (1 - x:GetAttribute("T")) * 0.45
		end
	end
end
function Touch.rest()
	stickTouch, stickFrom = nil, nil
	Touch.move, Touch.sprint = Vector2.zero, false
	if not stick then return end
	stick.Position = UDim2.new(0, 104 * unit, 1, -104 * unit)
	TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	chevron.Visible = false
	stick.Visible = mode == "play" and hinted < 4 -- a faint hint until the player has used it a few times
	fade(stick, false)
end
local function moveStick(p)
	local r = 50 * unit
	local v = p - stickFrom
	if v.Magnitude > r * 1.7 then -- the ring follows a thumb that wanders
		stickFrom = p - v.Unit * r * 1.7
		v = p - stickFrom
		local at = stickFrom - layer.AbsolutePosition
		stick.Position = UDim2.fromOffset(at.X, at.Y)
	end
	local m = math.min(1, v.Magnitude / r)
	local u = if v.Magnitude > 0 then v.Unit else Vector2.zero
	knob.Position = UDim2.new(0.5, u.X * m * r, 0.5, u.Y * m * r)
	local x, y = Maths.stick(u.X * m, -u.Y * m, 0.14, 0.95, 1.15)
	Touch.move = Vector2.new(x, y)
	local run = v.Magnitude > r * 1.35 and u.Y < -0.5
	if run ~= Touch.sprint then
		Touch.sprint = run
		chevron.Visible = run
	end
end
local function hit(p)
	local best, by = nil, 1.18 -- a little forgiving round the edge
	for a, b in discs do
		local c = b.frame.AbsolutePosition + b.frame.AbsoluteSize / 2
		local k = (p - c).Magnitude / (b.d / 2)
		if k < by then best, by = a, k end
	end
	return best
end
local function flat(input) return Vector2.new(input.Position.X, input.Position.Y) end
local function began(input, processed)
	if input.UserInputType ~= Enum.UserInputType.Touch or processed or not mode then return end
	local p = flat(input)
	if mode == "hold" then
		looks[input] = { last = p, action = "Cast" }
		hooks.press("Cast")
		return
	end
	local a = hit(p)
	if a then
		looks[input] = { last = p, action = a, slack = SLACK * unit }
		press(a, true)
		return
	end
	local size, at = layer.AbsoluteSize, layer.AbsolutePosition
	if not stickTouch and p.X - at.X < size.X * 0.42 and p.Y - at.Y > size.Y * 0.22 then
		stickTouch, stickFrom = input, p
		hinted += 1
		local q = p - at
		stick.Position = UDim2.fromOffset(q.X, q.Y)
		stick.Visible = true
		fade(stick, true)
		moveStick(p)
		return
	end
	looks[input] = { last = p }
end
local function changed(input)
	if input == stickTouch then
		moveStick(flat(input))
		return
	end
	local l = looks[input]
	if not l or mode ~= "play" then return end
	local p = flat(input)
	if l.slack then -- still pressing: once it has slid out, the look starts from the edge, without a jump
		local v = p - l.last
		if v.Magnitude <= l.slack then return end
		l.last += v.Unit * l.slack
		l.slack = nil
	end
	if (p - l.last).Magnitude > 1 then looked = os.clock() end
	accX += p.X - l.last.X
	accY += p.Y - l.last.Y
	l.last = p
end
local function ended(input)
	if input == stickTouch then
		Touch.rest()
		return
	end
	local l = looks[input]
	looks[input] = nil
	if l and l.action then press(l.action, false) end
end
-- standing still and not looking round: only then does a thing in the world take a tap (client/Hud; Jamie, 2 Jan: "accidentally click stuff"). A thumb that only rests on the stick is no matter
function Touch.calm(): boolean return Touch.move.Magnitude < 0.12 and os.clock() - looked > 0.5 end
-- look travel since the last call in screen heights, with flicks carried a little further (not while a charge is being aimed: steady)
function Touch.takeLook(dt, steady)
	local h = math.max(1, layer and layer.AbsoluteSize.Y or 1)
	local x, y = accX / h, accY / h
	accX, accY = 0, 0
	local g = if steady then 1 else Maths.flick(math.sqrt(x * x + y * y) / math.max(dt, 1e-3))
	return x * g, y * g
end
function Touch.enable(m)
	if m == mode then return end
	mode = m
	if not layer then return end
	for input, l in looks do
		looks[input] = nil
		if l.action then press(l.action, false) end
	end
	accX, accY = 0, 0
	Touch.rest()
	for _, b in discs do b.frame.Visible = m == "play" end
end
function Touch.setButtons(list)
	local same = #list == #wanted
	for i, a in list do if wanted[i] ~= a then same = false end end
	if same then return end
	local old = {}
	for _, a in wanted do old[a] = true end
	wanted = table.clone(list)
	if not layer then return end
	for a, b in discs do
		if not table.find(wanted, a) then
			for input, l in looks do
				if l.action == a then
					l.action = nil
					hooks.release(a)
				end
			end
			b.frame:Destroy()
			discs[a] = nil
		end
	end
	for _, a in wanted do
		if PLACE[a] and not old[a] then
			local b = disc(a)
			b.frame.Visible = mode == "play"
			b.scale.Scale = 0
			Theme.tween(b.scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			discs[a] = b
		end
	end
end
function Touch.start(h)
	hooks = h
	if not UserInputService.TouchEnabled then return end
	gui = Theme.new("ScreenGui", { Name = "TouchControls", ResetOnSpawn = false, DisplayOrder = 4, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	layer = Theme.new("Frame", { Name = "Layer", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layout()
		for _, b in discs do b.frame.Visible = mode == "play" end
	end)
	layout()
	UserInputService.InputBegan:Connect(began)
	UserInputService.InputChanged:Connect(changed)
	UserInputService.InputEnded:Connect(ended)
	UserInputService.WindowFocusReleased:Connect(function()
		local m = mode
		Touch.enable(nil)
		Touch.enable(m)
	end)
end
return Touch
