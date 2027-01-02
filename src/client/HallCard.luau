--!nonstrict
-- THE CARD OF THE OWNER'S TEST HALL: one tap each, so that every moment of the hall can be seen without playing forty hours. Owner: craft; its look is HANDS' to make. What the words do: server/HallTest.
-- There is none of it anywhere else: workspace has the attribute HallTest only in that one server (Shared/HallMode), and the server answers nobody but the owner.
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Me = game:GetService("Players").LocalPlayer
local Net = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Net)
local Card = {}
Card.ROWS = {
	{ "bag", "Fill my bag again" }, { "orders", "New orders for the Clerk" }, { "rank", "Rank up" }, { "apprentice", "Be an Apprentice" }, { "master", "Be a Master" },
	{ "shields", "Light all thirteen shields" }, { "dark", "Put the shields out" }, { "case", "Empty my case" }, { "home", "My game (go home)" },
}
function Card.start()
	if workspace:GetAttribute("HallTest") ~= true then return end
	local function build()
		if Card.gui or not Me:GetAttribute("TourOK") then return end
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "HallTest", false, 50
		Card.gui = gui
		local function round(f, r) local c = Instance.new("UICorner") c.CornerRadius, c.Parent = UDim.new(0, r), f end
		local function button(parent, text, x, y, w, h, color)
			local b = Instance.new("TextButton")
			b.Position, b.Size, b.BackgroundColor3, b.BackgroundTransparency = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), color, 0.08
			b.TextColor3, b.Font, b.TextSize, b.Text = Color3.fromRGB(245, 230, 200), Enum.Font.GothamMedium, 18, text
			round(b, 8)
			b.Parent = parent
			return b
		end
		local tab = button(gui, "T\nE\nS\nT", 0, 0, 34, 120, Color3.fromRGB(38, 28, 20))
		tab.Name, tab.AnchorPoint, tab.Position = "Tab", Vector2.new(0, 0.5), UDim2.new(0, 0, 0.5, 0)
		local list = Instance.new("ScrollingFrame") -- longer than a phone is tall
		list.Name, list.AnchorPoint, list.Position, list.Size = "List", Vector2.new(0, 0.5), UDim2.new(0, 40, 0.5, 0), UDim2.new(0, 300, 0.92, 0)
		list.CanvasSize, list.ScrollBarThickness, list.BorderSizePixel, list.ScrollingDirection = UDim2.fromOffset(0, #Card.ROWS * 50 + 84), 6, 0, Enum.ScrollingDirection.Y
		list.BackgroundColor3, list.BackgroundTransparency, list.Visible = Color3.fromRGB(20, 14, 10), 0.2, false
		round(list, 10)
		local said = Instance.new("TextLabel")
		said.Name, said.Position, said.Size, said.BackgroundTransparency = "Said", UDim2.fromOffset(10, 4), UDim2.new(1, -22, 0, 70), 1
		said.TextColor3, said.Font, said.TextSize, said.TextWrapped = Color3.fromRGB(220, 190, 130), Enum.Font.GothamBold, 15, true
		said.TextXAlignment, said.Text = Enum.TextXAlignment.Left, "The test hall. Only you are here, and nothing you do here is kept."
		said.Parent = list
		local first, open = nil, false
		local function show(on)
			open = on
			list.Visible = on
			tab.Text = if on then "<" else "T\nE\nS\nT"
			local pad = string.find(UIS:GetLastInputType().Name, "Gamepad") ~= nil
			if on and pad then GuiService.SelectedObject = first elseif not on and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
		end
		for i, row in Card.ROWS do
			local b = button(list, row[2], 6, 30 + i * 50, 280, 44, if row[1] == "home" then Color3.fromRGB(34, 60, 40) else Color3.fromRGB(38, 28, 20))
			b.Name = row[1]
			b.Activated:Connect(function() Net.send("HallTest", row[1]) if row[1] == "home" then show(false) end end)
			first = first or b
		end
		tab.Activated:Connect(function() show(not open) end)
		UIS.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.F8 then show(not open) elseif open and input.KeyCode == Enum.KeyCode.ButtonB then show(false) end
		end)
		Net.on("HallTest", function(d) if type(d) == "table" and type(d.say) == "string" then said.Text = d.say end end)
		list.Parent = gui
		gui.Parent = Me:WaitForChild("PlayerGui")
		show(true)
	end
	build()
	Me:GetAttributeChangedSignal("TourOK"):Connect(build)
end
return Card
