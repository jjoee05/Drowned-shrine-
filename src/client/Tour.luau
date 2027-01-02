--!nonstrict
-- THE FLICK-THROUGH. Owner: old PM chat. Jamie, 28 Dec: "a flick through on the left hand side where I can see all of the levels myself without having to play
-- through the game". A tab on the left edge, for the game's owner only (the server marks him with the attribute TourOK and checks again on every request).
-- Open it (tap TEST, or D-pad left on a controller), pick a level, and the shop becomes that level. "My game" puts things back. Nothing is saved meanwhile.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Items = require(Shared.Items)
local Tour = {}
local gui, list, tab, first
local open = false
local function show(on)
	open = on
	if not list then return end
	list.Visible = on
	tab.Text = on and "CLOSE" or "TEST"
	if on and UIS.GamepadEnabled and UIS:GetLastInputType().Name:find("Gamepad") then GuiService.SelectedObject = first
	elseif not on and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end
local function button(text, y, h, parent, bg)
	local b = Instance.new("TextButton")
	b.Size, b.Position = UDim2.new(1, -12, 0, h), UDim2.fromOffset(6, y)
	b.BackgroundColor3, b.BackgroundTransparency = bg or Color3.fromRGB(38, 28, 20), 0.08
	b.TextColor3, b.Font, b.TextSize, b.Text = Color3.fromRGB(245, 230, 200), Enum.Font.GothamMedium, 20, text
	b.TextXAlignment, b.AutoButtonColor = Enum.TextXAlignment.Left, true
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.Parent = UDim.new(0, 12), b
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, 8), b
	b.Parent = parent
	return b
end
local function build()
	if gui then return end
	local me = Players.LocalPlayer
	gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Tour", false, 200 -- over the title, the end of the loading screen, the lesson, everything
	tab = Instance.new("TextButton") -- JAMIE, 2 Jan 16:02: "I can't see 'levels list'". It was 34 wide, dark, with its letters one under the other. Now brass, and it says TEST
	tab.Name = "Tab"
	tab.AnchorPoint, tab.Position, tab.Size = Vector2.new(0, 0.5), UDim2.new(0, 8, 0.36, 0), UDim2.fromOffset(84, 52) -- over the stick, under what one is to do; Roblox itself keeps it clear of the notch
	tab.BackgroundColor3, tab.BackgroundTransparency = Color3.fromRGB(217, 154, 60), 0
	tab.TextColor3, tab.Font, tab.TextSize, tab.Text = Color3.fromRGB(38, 28, 20), Enum.Font.GothamBold, 22, "TEST"
	tab.TextWrapped = false
	do
		local c, l = Instance.new("UICorner"), Instance.new("UIStroke")
		c.CornerRadius, c.Parent = UDim.new(0, 8), tab
		l.Color, l.Thickness, l.ApplyStrokeMode, l.Parent = Color3.fromRGB(38, 28, 20), 2, Enum.ApplyStrokeMode.Border, tab
	end
	tab.Parent = gui
	local n = #Items.stages
	list = Instance.new("ScrollingFrame") -- it is longer than a phone is tall
	list.Name = "Levels"
	list.AnchorPoint, list.Position = Vector2.new(0, 0.5), UDim2.new(0, 102, 0.5, 0)
	local NIGHTS = { { "oak", "The Falling Oak" }, { "wood", "The Walking Wood" }, { "bridge", "The Bridge Troll" }, { "glade", "The Unicorn" }, { "church", "The Drowned Bell" }, { "cliffs", "The Last Ember" }, { "dragon", "The Dragon" } }
	local rows = n + 5 + #NIGHTS
	list.Size = UDim2.new(0, 340, 0.92, 0)
	list.CanvasSize = UDim2.fromOffset(0, 52 * rows + 46)
	list.ScrollBarThickness, list.BorderSizePixel, list.ScrollingDirection = 6, 0, Enum.ScrollingDirection.Y
	list.BackgroundColor3, list.BackgroundTransparency, list.Visible = Color3.fromRGB(20, 14, 10), 0.2, false
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, 10), list
	local head = Instance.new("TextLabel")
	head.Size, head.Position, head.BackgroundTransparency = UDim2.new(1, -12, 0, 34), UDim2.fromOffset(12, 4), 1
	head.TextColor3, head.Font, head.TextSize, head.TextXAlignment = Color3.fromRGB(220, 190, 130), Enum.Font.GothamBold, 16, Enum.TextXAlignment.Left
	head.Text = "Every level (only you see this)"
	head.Parent = list
	local hall = button("The Guild Hall (to try things)", 40, 46, list, Color3.fromRGB(96, 62, 26)) -- on top: on a phone it lay under fifteen rows (hands, 2 Jan)
	hall.Name = "Hall"
	hall.Activated:Connect(function() Net.send("Tour", "hall") show(false) end)
	for i, st in Items.stages do
		local b = button(`{i}   {st.name}`, 40 + i * 52, 46, list)
		b.Name = "Level" .. i
		b.Activated:Connect(function() Net.send("Tour", i) show(false) end)
		first = first or b
	end
	for i, e in { { "road", "Forest road: the handcart" }, { "road2", "Forest road: the bigger cart" }, { "road3", "Forest road: the wagon" } } do
		local b = button("1   " .. e[2], 40 + (n + i) * 52, 46, list, Color3.fromRGB(52, 44, 24))
		b.Name = "Road" .. i
		b.Activated:Connect(function() Net.send("Tour", e[1]) show(false) end)
	end
	for i, e in NIGHTS do
		local b = button("night   " .. e[2], 40 + (n + 3 + i) * 52, 46, list, Color3.fromRGB(26, 34, 58))
		b.Name = "Night" .. i
		b.Activated:Connect(function() Net.send("Tour", "night:" .. e[1]) show(false) end)
	end
	local home = button("My game (put it back)", 40 + (rows - 1) * 52, 46, list, Color3.fromRGB(34, 60, 40))
	home.Name = "Home"
	home.Activated:Connect(function() Net.send("Tour", "home") show(false) end)
	list.Parent = gui
	tab.Activated:Connect(function() show(not open) end)
	gui.Parent = me:WaitForChild("PlayerGui")
end
function Tour.start()
	local me = Players.LocalPlayer
	local function check() if me:GetAttribute("TourOK") then build() end end
	check()
	me:GetAttributeChangedSignal("TourOK"):Connect(check)
	UIS.InputBegan:Connect(function(input, taken)
		if not gui then return end
		if input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.F8 then show(not open)
		elseif open and input.KeyCode == Enum.KeyCode.ButtonB then show(false) end
	end)
end
return Tour
