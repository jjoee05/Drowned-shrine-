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
local Theme = require("./UI/Theme")
local Demo = {}
local INK, DIM, WOOD, BRASS = Color3.fromRGB(246, 233, 208), Color3.fromRGB(208, 188, 150), Color3.fromRGB(30, 21, 14), Color3.fromRGB(217, 154, 60)
local gui, name, sub, line, buttons, hint = nil, nil, nil, nil, {}, nil
local top, bottom, quit, list, was = nil, nil, nil, nil, nil
local UI, Hud, Viewmodel, Controls = nil, nil, nil, nil
local pick = 1 -- the night job under the controller's finger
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
	-- while a wand is being made or a night job is on, the demo gets out of the way: only Skip and Home stay
	local away = Players.LocalPlayer:GetAttribute("Away")
	local panel = UI ~= nil and UI.busy()
	local free = away == nil and not panel and not list.Visible
	if Hud and Hud.show then Hud.show(away == "night", "demo") end
	if Viewmodel and Viewmodel.show then Viewmodel.show(away == "night", "demo") end
	if away ~= was then
		was = away
		if Controls and Controls.setButtons then Controls.setButtons(if away == "night" then { "Jump", "Pause", "Cast", "Ward", "Dodge" } else nil) end
		if away then list.Visible = false end
	end
	top.Visible, bottom.Visible, hint.Visible = free, free, away == nil and not panel
	name.Visible, sub.Visible, line.Visible = free, free, free
	quit.Visible = away == "night" or (away == "craft" and UI ~= nil and UI.current == "Bench")
	quit.Text = if away == "night" then (if key then "D-pad down   Go home" else "Go home") else (if key then "D-pad down   Finish it for me" else "Finish it for me")
	put("make", "Make a wand", "LT", not people)
	put("night", "Night jobs", "LB", not people)
	put("hall", "Guild Hall", "D-pad left", not people and Players.LocalPlayer:GetAttribute("TourOK") == true) -- the owner's own test hall; nobody else is shown it
	put("play", "Play the game", "RT", not people)
	put("prev", "Previous", "LB", people)
	put("up", if people or d.mode == "town" then "Back to the shop" elseif d.i < d.last then "Upgrade" else "Start again", "X", true)
	put("town", "Town", "Y", d.mode ~= "town")
	put("next", if people then "Next" else "Customers", "RB", true)
	for r, ids in { { "make", "night", "hall", "play" }, { "prev", "up", "town", "next" } } do -- side by side round the middle: four gold ones still fit between the stick and Jump on a phone
		local w, all = {}, -10
		for _, id in ids do if buttons[id].Visible then w[id] = math.ceil(#buttons[id].Text * 10.4) + 34 all += w[id] + 10 end end
		local x = 490 - all / 2
		for _, id in ids do if w[id] then
			buttons[id].Size, buttons[id].Position = UDim2.fromOffset(w[id], 54), UDim2.fromOffset(x, 4)
			x += w[id] + 10
		end end
	end
end
-- what takes him out of where he stands is held for a third of a second (Jamie, 2 Jan 16:29: "harder to accidentally click stuff"); looking at the next shop is not
local STARTS = { make = true, play = true, hall = true }
local down = nil
local function held(b, fn)
	local began, ended, activated = Theme.holding(b, fn)
	b.InputBegan:Connect(began) b.InputEnded:Connect(ended) b.Activated:Connect(activated)
end
local pressed = -10
local function press(id)
	local d = ClientState.data.demo
	if not d or d.busy then return end
	if id == "play" or id == "hall" then
		if d.mode == "people" or os.clock() - pressed < 6 then return end
		pressed = os.clock()
	end
	if id == "night" then return Demo.nights(true) end
	if id == "up" and d.mode ~= "shop" then id = "shop" end
	Net.send("Demo", id)
end
local Ctx = Enum.ContextActionResult
local function mark()
	for _, b in list:GetChildren() do if b:IsA("TextButton") then
		local on = pad() and b.LayoutOrder == pick
		b.BackgroundColor3 = if on then BRASS else WOOD
		b.TextColor3 = if on then WOOD else INK
	end end
end
local function go(i)
	list.Visible = false
	local n = Set.nights[i]
	if n then Net.send("Demo", "night:" .. n[1]) end
	draw()
end
function Demo.nights(on: boolean)
	list.Visible = on
	pick = 1
	mark()
	draw()
end
local function free() return Players.LocalPlayer:GetAttribute("Away") == nil and not (UI and UI.busy()) end
local function build()
	local screen = make("ScreenGui", { Name = "Demo", ResetOnSpawn = false, DisplayOrder = 60, IgnoreGuiInset = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	gui = make("Frame", { Name = "All", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, screen)
	local scale = make("UIScale", {}, gui)
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(v.X / 1180, v.Y / 640), 0.55, 1.7)
		gui.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	name = text({ Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(640, 52), TextSize = 46 }, gui)
	sub = text({ Position = UDim2.fromOffset(30, 70), Size = UDim2.fromOffset(560, 30), TextSize = 23, TextColor3 = DIM, Font = Enum.Font.SourceSansSemibold }, gui)
	line = text({ Position = UDim2.fromOffset(30, 134), Size = UDim2.fromOffset(470, 120), TextSize = 25 }, gui)
	local function bar(y) return make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, y), Size = UDim2.fromOffset(980, 62), BackgroundTransparency = 1 }, gui) end
	top, bottom = bar(-92), bar(-22)
	for i, id in { "make", "night", "hall", "play", "prev", "up", "town", "next" } do
		local row = if i <= 4 then top else bottom
		local main = i <= 4
		local b = make("TextButton", { Name = id, LayoutOrder = i, Size = UDim2.fromOffset(150, 54), BackgroundColor3 = main and BRASS or WOOD, BackgroundTransparency = main and 0 or 0.12, TextColor3 = main and WOOD or INK,
			Font = Enum.Font.SourceSansBold, TextSize = 24, Text = "", Selectable = false }, row)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		if STARTS[id] then held(b, function() press(id) end) else b.Activated:Connect(function() press(id) end) end
		buttons[id] = b
	end
	hint = make("TextButton", { Position = UDim2.fromOffset(30, 99), Size = UDim2.fromOffset(460, 34), BackgroundTransparency = 1, TextColor3 = DIM, TextStrokeTransparency = 0.6, Font = Enum.Font.SourceSansSemibold, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Selectable = false }, gui)
	local Lighting = game:GetService("Lighting")
	local function turn(by) -- Jamie can say "minus two is right" and that becomes the game's own light
		local v = (Lighting:GetAttribute("Dial") or 0) + by
		if v > 1.01 then v = -1 end
		Lighting:SetAttribute("Dial", math.clamp(math.round(v * 5) / 5, -1, 1))
		draw()
	end
	hint.Activated:Connect(function() turn(0.2) end)
	-- the way home from a night job, and "finish it for me" at the bench
	quit = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = BRASS, TextColor3 = WOOD, Font = Enum.Font.SourceSansBold, TextSize = 22, Text = "", Selectable = false, Visible = false, ZIndex = 50 }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, quit)
	make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, quit)
	local function leave()
		Net.send("Demo", if Players.LocalPlayer:GetAttribute("Away") == "night" then "home" else "skip")
	end
	held(quit, leave)
	-- the seven night jobs
	list = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(640, 459), BackgroundTransparency = 1, Visible = false }, gui)
	make("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i, n in Set.nights do
		local b = make("TextButton", { Name = n[1], LayoutOrder = i, Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = WOOD, BackgroundTransparency = 0.08, TextColor3 = INK, Font = Enum.Font.SourceSansSemibold, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, Text = `{n[2]}.  {n[3]}`, Selectable = false }, list)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, b)
		held(b, function() go(i) end)
	end
	local shut = make("TextButton", { Name = "shut", LayoutOrder = 99, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = WOOD, BackgroundTransparency = 0.08, TextColor3 = DIM, Font = Enum.Font.SourceSansSemibold, TextSize = 22, Text = "Close", Selectable = false }, list)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, shut)
	shut.Activated:Connect(function() Demo.nights(false) end)
	for id, k in { yes = Enum.KeyCode.ButtonA, no = Enum.KeyCode.ButtonB } do
		CAS:BindActionAtPriority("Demo_list_" .. id, function(_, state)
			if not list.Visible then return Ctx.Pass end
			if state == Enum.UserInputState.Begin then if id == "yes" then go(pick) else Demo.nights(false) end end
			return Ctx.Sink
		end, false, 9001, k)
	end
	for id, e in { up = { Enum.KeyCode.DPadUp, 0.2 }, down = { Enum.KeyCode.DPadDown, -0.2 } } do
		CAS:BindActionAtPriority("Demo_dial_" .. id, function(_, state)
			local away = Players.LocalPlayer:GetAttribute("Away")
			if list.Visible then
				if state == Enum.UserInputState.Begin then
					pick = (pick - 1 + (if id == "up" then -1 else 1)) % #Set.nights + 1
					mark()
				end
				return Ctx.Sink
			end
			if id == "down" and quit.Visible then
				if state == Enum.UserInputState.Begin then leave() end
				return Ctx.Sink
			end
			if away ~= nil or not free() then return Ctx.Pass end
			if state == Enum.UserInputState.Begin then turn(e[2]) end
			return Enum.ContextActionResult.Sink
		end, false, 9000, e[1])
	end
	local K = Enum.KeyCode
	for id, keys in { up = { K.ButtonX, K.U }, town = { K.ButtonY, K.T }, play = { K.ButtonR2, K.P }, make = { K.ButtonL2, K.M }, hall = { K.DPadLeft, K.H }, prev = { K.ButtonL1, K.Z }, next = { K.ButtonR1, K.C } } do
		CAS:BindActionAtPriority("Demo_" .. id, function(_, state)
			if not free() then return Ctx.Pass end -- at the bench or out at night the keys are the game's own
			if list.Visible then return Ctx.Sink end
			if id == "hall" and not buttons.hall.Visible then return Ctx.Pass end
			local what = if id == "prev" and (ClientState.data.demo or {}).mode ~= "people" then "night" else id
			if not STARTS[what] then if state == Enum.UserInputState.Begin then press(what) end return Enum.ContextActionResult.Sink end
			down = if state == Enum.UserInputState.Begin then {} else nil -- held here too
			local mine = down
			if mine then task.delay(Theme.HOLD, function() if down == mine then down = nil if free() and not list.Visible then press(what) end end end) end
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
	local function get(n)
		local m = script.Parent:FindFirstChild(n)
		local ok, x = pcall(function() return m and require(m) end)
		return if ok and x then x else nil
	end
	UI, Hud, Viewmodel, Controls = get("UI"), get("Hud"), get("Viewmodel"), get("Controls")
	build()
	if UI then UI.changed:Connect(function(n)
		draw()
		if n == nil and Players.LocalPlayer:GetAttribute("Away") == "craft" then -- the book closed without a wand begun (the server knows if one is)
			task.delay(1.5, function() if not UI.busy() then Net.send("Demo", "back") end end)
		end
	end) end
	Players.LocalPlayer:GetAttributeChangedSignal("Away"):Connect(draw)
	Players.LocalPlayer:GetAttributeChangedSignal("TourOK"):Connect(draw)
	Net.on("Demo", function(m) if type(m) == "table" and sub then sub.Text = m.sub or "" end end)
	ClientState.changed:Connect(function(patch, full) if full or patch.demo or patch.phase then draw() end end)
end
return Demo
