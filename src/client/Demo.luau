--!nonstrict
-- THE GRAPHICS DEMO, the buttons (Shared/DemoMode, server/Demo). Three of them: Upgrade, Town, Customers. Fingers and mouse press them; on a controller X, Y and the two shoulder buttons do the same. Owner: people chat.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Set = require(Shared.DemoMode)
local ClientState = require("./ClientState")
local Demo = {}
local INK, DIM, WOOD, BRASS = Color3.fromRGB(246, 233, 208), Color3.fromRGB(208, 188, 150), Color3.fromRGB(30, 21, 14), Color3.fromRGB(217, 154, 60)
local gui, name, sub, line, buttons, hint = nil, nil, nil, nil, {}, nil
local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do i[k] = v end
	i.Parent = parent
	return i
end
local function text(props, parent)
	local t = make("TextLabel", { BackgroundTransparency = 1, TextColor3 = INK, Font = Enum.Font.Garamond, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextStrokeTransparency = 0.55, TextStrokeColor3 = Color3.new() }, parent)
	for k, v in props do t[k] = v end
	return t
end
local fps = 0 -- so that Jamie can read us a number off his Xbox
local function pad() return UIS:GetLastInputType().Name:find("Gamepad") ~= nil end
local function draw()
	local d = ClientState.data.demo
	if not gui then return end
	if not d then
		name.Text, sub.Text, line.Text = "The Crooked Wand", "Loading the shapes and surfaces. The first time takes up to a minute", ""
		for _, b in buttons do b.Visible = false end
		return
	end
	name.Text, sub.Text, line.Text = d.name or "", d.sub or "", d.line and `"{d.line}"` or ""
	local key = pad()
	local function put(id, label, k, on)
		local b = buttons[id]
		b.Visible = on
		b.Text = if key then `{k}  {label}` else label
		b.AutoButtonColor = not d.busy
		b.TextTransparency = if d.busy then 0.5 else 0
	end
	local dial = game:GetService("Lighting"):GetAttribute("Dial") or 0
	hint.Text = `Light {if dial > 0 then "+" else ""}{math.round(dial * 5)}   {if key then "D-pad up / down" else "tap for lighter or darker"}   {fps} fps`
	local people = d.mode == "people"
	put("play", "Play the game", "RT", not people)
	put("prev", "Previous", "LB", people)
	put("up", if people or d.mode == "town" then "Back to the shop" elseif d.i < d.last then "Upgrade" else "Start again", "X", true)
	put("town", "Town", "Y", d.mode ~= "town")
	put("next", if people then "Next" else "Customers", "RB", true)
end
local pressed = -10
local function press(id)
	local d = ClientState.data.demo
	if not d or d.busy then return end
	if id == "play" then
		if d.mode == "people" or os.clock() - pressed < 6 then return end
		pressed = os.clock()
	end
	if id == "up" and d.mode ~= "shop" then id = "shop" end
	Net.send("Demo", id)
end
local function build()
	gui = make("ScreenGui", { Name = "Demo", ResetOnSpawn = false, DisplayOrder = 60, IgnoreGuiInset = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local scale = make("UIScale", {}, gui)
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(v.X / 1180, v.Y / 640), 0.55, 1.7)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	name = text({ Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(640, 52), TextSize = 46 }, gui)
	sub = text({ Position = UDim2.fromOffset(30, 70), Size = UDim2.fromOffset(560, 30), TextSize = 23, TextColor3 = DIM, Font = Enum.Font.SourceSansSemibold }, gui)
	line = text({ Position = UDim2.fromOffset(30, 102), Size = UDim2.fromOffset(470, 120), TextSize = 25 }, gui)
	local row = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(980, 62), BackgroundTransparency = 1 }, gui)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, id in { "play", "prev", "up", "town", "next" } do
		local main = id == "play"
		local b = make("TextButton", { Name = id, LayoutOrder = i, Size = UDim2.fromOffset(0, main and 60 or 54), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = main and BRASS or WOOD, BackgroundTransparency = main and 0 or 0.12, TextColor3 = main and WOOD or INK,
			Font = Enum.Font.SourceSansBold, TextSize = main and 28 or 24, Text = "", Selectable = false }, row)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		make("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) }, b)
		b.Activated:Connect(function() press(id) end)
		buttons[id] = b
	end
	hint = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 18), Size = UDim2.fromOffset(420, 34), BackgroundTransparency = 1, TextColor3 = DIM, TextStrokeTransparency = 0.6, Font = Enum.Font.SourceSansSemibold, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Selectable = false }, gui)
	local Lighting = game:GetService("Lighting")
	local function turn(by) -- Jamie can say "minus two is right" and that becomes the game's own light
		local v = (Lighting:GetAttribute("Dial") or 0) + by
		if v > 1.01 then v = -1 end
		Lighting:SetAttribute("Dial", math.clamp(math.round(v * 5) / 5, -1, 1))
		draw()
	end
	hint.Activated:Connect(function() turn(0.2) end)
	for id, e in { up = { Enum.KeyCode.DPadUp, 0.2 }, down = { Enum.KeyCode.DPadDown, -0.2 } } do
		CAS:BindActionAtPriority("Demo_dial_" .. id, function(_, state)
			if state == Enum.UserInputState.Begin then turn(e[2]) end
			return Enum.ContextActionResult.Sink
		end, false, 9000, e[1])
	end
	local K = Enum.KeyCode
	for id, keys in { up = { K.ButtonX, K.U }, town = { K.ButtonY, K.T }, play = { K.ButtonR2, K.P }, prev = { K.ButtonL1, K.Z }, next = { K.ButtonR1, K.C } } do
		CAS:BindActionAtPriority("Demo_" .. id, function(_, state)
			if state == Enum.UserInputState.Begin and (id ~= "prev" or (ClientState.data.demo or {}).mode == "people") then press(id) end
			return Enum.ContextActionResult.Sink
		end, false, 9000, table.unpack(keys))
	end
	UIS.LastInputTypeChanged:Connect(draw)
	local n, t0 = 0, os.clock()
	game:GetService("RunService").Heartbeat:Connect(function()
		n += 1
		if os.clock() - t0 >= 1 then
			fps, n, t0 = math.round(n / (os.clock() - t0)), 0, os.clock()
			draw()
		end
	end)
	draw()
end
function Demo.start()
	if not Set.on then return end
	build()
	Net.on("Demo", function(m) if type(m) == "table" and sub then sub.Text = m.sub or "" end end)
	ClientState.changed:Connect(function(patch, full) if full or patch.demo or patch.phase then draw() end end)
end
return Demo
