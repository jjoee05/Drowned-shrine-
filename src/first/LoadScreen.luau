--!nonstrict
-- THE LOADING SCREEN, the picture only: black, ink and gilt, and a crooked wand that lights from the grip to the tip as things arrive. Owner: hands.
-- Lives in ReplicatedFirst and needs nothing that has to be loaded: no pictures, no other module. client/Loading decides when it comes and goes.
--   Screen.show(title?, line?, quick?)   Screen.progress(0..1)   Screen.line(text)   Screen.hide(seconds)   Screen.up → bool
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Screen = { up = false }
local V2, U2 = Vector2.new, UDim2.new
local INK, GILT, PALE, WOOD, LIT = Color3.fromRGB(9, 6, 5), Color3.fromRGB(196, 145, 63), Color3.fromRGB(243, 217, 160), Color3.fromRGB(58, 36, 24), Color3.fromRGB(255, 214, 138)
local function fam(n, w, s) return Font.new("rbxasset://fonts/families/" .. n .. ".json", w or Enum.FontWeight.Regular, s or Enum.FontStyle.Normal) end
local function new(class, props)
	local i = Instance.new(class)
	if i:IsA("GuiObject") then i.BorderSizePixel = 0 end
	for k, v in props do if k ~= "Parent" then i[k] = v end end
	i.Parent = props.Parent
	return i
end
local function tween(i, t, props, style) TweenService:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Sine), props):Play() end
-- the wand: from the grip (left) to the tip, x and y in the picture's own points. It has never been straight
local WAY, THICK, N = {}, {}, 34
for i = 0, N do
	local k = i / N
	local bend = 9 * math.sin(k * 7.4 + 0.6) * (0.35 + k) + 5 * math.sin(k * 15 + 2) * k
	WAY[i + 1] = { 700 * k, bend }
	local th = if k < 0.2 then 21 + 7 * math.sin(k / 0.2 * math.pi) else 15 - 11.5 * ((k - 0.2) / 0.8) ^ 0.8 -- a swelling grip, then a long taper
	THICK[i + 1] = th + 1.6 * math.max(0, math.sin(k * 41)) * (1 - k) -- a few knots
end
local gui, stage, group, title, line, spark, glow, bits, conn
local want, now, at = 0, 0, 0
local function build()
	gui = new("ScreenGui", { Name = "LoadScreen", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 200, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None, Enabled = false })
	stage = new("CanvasGroup", { Name = "All", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, Active = true, Parent = gui }) -- Active: nothing underneath can be touched
	local warm = new("Frame", { Size = UDim2.fromScale(1, 0.62), Position = UDim2.fromScale(0, 0.38), BackgroundColor3 = Color3.fromRGB(70, 38, 18), Parent = stage })
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.62), NumberSequenceKeypoint.new(1, 1) }), Parent = warm })
	group = new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1500, 620), BackgroundTransparency = 1, Parent = stage })
	new("UIScale", { Name = "Fit", Parent = group })
	title = new("TextLabel", { Size = UDim2.fromOffset(1500, 150), Position = UDim2.fromOffset(0, 110), BackgroundTransparency = 1, FontFace = fam("Balthazar"), TextSize = 104, TextColor3 = Color3.new(1, 1, 1), Text = "", TextWrapped = false, Parent = group })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 250, 240)), ColorSequenceKeypoint.new(0.5, PALE), ColorSequenceKeypoint.new(1, GILT) }), Parent = title })
	for _, y in { 268, 274 } do
		local r = new("Frame", { AnchorPoint = V2(0.5, 0), Position = UDim2.fromOffset(750, y), Size = UDim2.fromOffset(if y == 268 then 620 else 380, if y == 268 then 2 else 1), BackgroundColor3 = GILT, Parent = group })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = r })
	end
	local wand = new("Frame", { Position = UDim2.fromOffset(400, 372), Size = UDim2.fromOffset(700, 1), BackgroundTransparency = 1, Parent = group })
	bits = {}
	for i = 1, #WAY - 1 do
		local a, b = WAY[i], WAY[i + 1]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local len, turn, th = math.sqrt(dx * dx + dy * dy), math.deg(math.atan2(dy, dx)), (THICK[i] + THICK[i + 1]) / 2
		local seat = { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset((a[1] + b[1]) / 2, (a[2] + b[2]) / 2), Size = UDim2.fromOffset(len + math.min(5, th * 0.5), th), Rotation = turn, Parent = wand }
		local base = new("Frame", seat)
		base.BackgroundColor3, base.ZIndex = WOOD, 2
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = base })
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(105, 95, 90)), Parent = base })
		local lit = new("Frame", seat)
		lit.BackgroundColor3, lit.ZIndex, lit.BackgroundTransparency = GILT:Lerp(LIT, i / N), 3, 1
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = lit })
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(235, 225, 205)), ColorSequenceKeypoint.new(0.3, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 105, 70)) }), Parent = lit })
		bits[i] = { from = a[1] / 700, to = b[1] / 700, f = lit }
	end
	for _, q in { { -3, 30, 15, 1 }, { 8, 22, 5, 2 }, { 140, 28, 10, 7 }, { 150, 21, 5, 8 } } do -- rings of brass, and the knob
		local r = new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(q[1], WAY[q[4]][2]), Size = UDim2.fromOffset(q[3], q[2]), BackgroundColor3 = GILT, ZIndex = 4, Parent = wand })
		new("UICorner", { CornerRadius = UDim.new(0.4, 0), Parent = r })
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 170, 150)), ColorSequenceKeypoint.new(0.3, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 70, 50)) }), Parent = r })
	end
	glow = {}
	for i = 1, 14 do -- a soft light round the point where it has got to
		local f = new("Frame", { AnchorPoint = V2(0.5, 0.5), Size = UDim2.fromOffset(i * 13, i * 13), BackgroundColor3 = LIT, BackgroundTransparency = 0.93 + i * 0.0035, ZIndex = 5, Parent = wand })
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
		glow[i] = f
	end
	spark = {}
	for i = 1, 2 do
		spark[i] = new("Frame", { AnchorPoint = V2(0.5, 0.5), Size = UDim2.fromOffset(if i == 1 then 54 else 3, if i == 1 then 3 else 54), BackgroundColor3 = Color3.fromRGB(255, 246, 222), ZIndex = 6, Parent = wand })
		new("UIGradient", { Rotation = if i == 1 then 0 else 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = spark[i] })
	end
	line = new("TextLabel", { Size = UDim2.fromOffset(1200, 110), Position = UDim2.fromOffset(150, 452), BackgroundTransparency = 1, FontFace = fam("Merriweather", nil, Enum.FontStyle.Italic), TextSize = 34, TextColor3 = Color3.fromRGB(214, 196, 164), Text = "", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = group })
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end
local function draw(dt)
	local s = gui.AbsoluteSize
	if s.Y > 0 then group.Fit.Scale = math.min(s.X / 1560, s.Y / (if s.Y < 560 then 640 else 860)) end
	now += (want - now) * (1 - math.exp(-dt * 5))
	at += dt
	for _, b in bits do
		local k = math.clamp((now - b.from) / (b.to - b.from), 0, 1)
		b.f.BackgroundTransparency = 1 - k
	end
	local x, y = math.clamp(now, 0, 1) * 700, 0
	for i = 1, #WAY - 1 do
		local a, b = WAY[i], WAY[i + 1]
		if x >= a[1] and x <= b[1] then y = a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end
	end
	local puff = 1 + 0.12 * math.sin(at * 7.3) + 0.07 * math.sin(at * 17.1)
	for i, f in glow do f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(i * 13 * puff, i * 13 * puff) end
	for i, f in spark do
		f.Position = UDim2.fromOffset(x, y)
		f.Rotation = 14 * math.sin(at * 2.1)
		f.Size = if i == 1 then UDim2.fromOffset(58 * puff, 3) else UDim2.fromOffset(3, 58 * puff)
	end
end
function Screen.line(text)
	if not line or line.Text == text then return end
	line.TextTransparency = 1
	line.Text = text
	tween(line, 0.5, { TextTransparency = 0 })
end
function Screen.show(name, text, quick)
	if not gui then build() end
	if not Screen.up then
		want, now = 0, 0
		stage.GroupTransparency = 1
	end
	Screen.up = true
	gui.Enabled = true
	title.Text = name or "The Crooked Wand"
	title.TextSize = if #title.Text > 26 then 74 else 104
	Screen.line(text or "")
	if quick then stage.GroupTransparency = 0 else tween(stage, 0.35, { GroupTransparency = 0 }) end
	conn = conn or RunService.RenderStepped:Connect(draw)
	draw(0)
end
function Screen.progress(k) want = math.max(want, math.clamp(k, 0, 1)) end
function Screen.hide(seconds)
	if not Screen.up then return end
	Screen.up = false
	tween(stage, seconds or 0.9, { GroupTransparency = 1 })
	task.delay((seconds or 0.9) + 0.05, function()
		if Screen.up then return end
		gui.Enabled = false
		if conn then conn:Disconnect() end
		conn = nil
	end)
end
return Screen
