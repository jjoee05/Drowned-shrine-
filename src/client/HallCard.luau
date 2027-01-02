--!nonstrict
-- THE CARD OF THE OWNER'S TEST HALL: one tap each, so that every moment of the hall can be seen without playing forty hours. Owner: craft; its look is HANDS' to make. What the words do: server/HallTest.
-- There is none of it anywhere else: workspace has the attribute HallTest only in that one server (Shared/HallMode), and the server answers nobody but the owner.
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Me = game:GetService("Players").LocalPlayer
local Net = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Net)
local Card = {}
Card.ROWS = { -- what it does, its words, where it stands: column, row, how many columns wide (of two)
	{ "next", "Show me the next thing", 1, 1, 2, "green" },
	{ "bag", "Fill my bag", 1, 2 }, { "orders", "New orders", 2, 2 },
	{ "rank", "Rank up", 1, 3 }, { "case", "Empty my case", 2, 3 },
	{ "apprentice", "Be an Apprentice", 1, 4 }, { "master", "Be a Master", 2, 4 },
	{ "shields", "Light the shields", 1, 5, 2 },
	{ "home", "Go home to my game", 1, 6, 2, "red" },
}
Card.W, Card.H = 720, 860
local BW, BH, GAP = 326, 98, 14
function Card.at(i) -- where the i-th button stands on the card
	local q = Card.ROWS[i]
	local wide = q[5] or 1
	return { x = 27 + (q[3] - 1) * (BW + GAP), y = 168 + (q[4] - 1) * (BH + GAP), w = BW * wide + GAP * (wide - 1), h = BH }
end
function Card.start()
	if workspace:GetAttribute("HallTest") ~= true then return end
	local Theme = require("./UI/Theme")
	local C, F = Theme.C, Theme.F
	local function build()
		if Card.gui or not Me:GetAttribute("TourOK") then return end
		local gui = Theme.new("ScreenGui", { Name = "HallTest", ResetOnSpawn = false, DisplayOrder = 50, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets }) -- clear of the notch (2 Jan: half of TEST would have been under it)
		Card.gui = gui
		gui.Parent = Me:WaitForChild("PlayerGui")
		local canvas = Theme.canvas(gui, "HallCard")
		local box = Theme.box(canvas, 0, 0, Card.W, Card.H, { name = "List", z = 20 })
		box.AnchorPoint, box.Position, box.Visible = Vector2.new(0, 0.5), UDim2.new(0, 218, 0.5, 0), false
		local slate = Theme.slate(box, 0, 0, Card.W, Card.H, { seed = 9, z = 1 })
		Theme.text(slate, "The test hall", 36, 18, Card.W - 72, 62, { font = F.title, size = 52, color = C.brassLight, v = "m", z = 5 })
		local said = Theme.text(slate, "Only you are here, and nothing you do here is kept.", 36, 80, Card.W - 72, 78, { font = F.body, size = 29, color = C.cream, v = "m", wrap = true, scaled = true, min = 20, z = 5 })
		said.Name = "Said"
		local first, open, tab = nil, false, nil
		local function aside() -- on glass Roblox's own buttons have the top left: the list stands to the right of them
			local okBar, free = pcall(function() return (GuiService :: any).TopbarInset end)
			local k = canvas.AbsoluteSize.X / math.max(1, canvas.Size.X.Offset)
			local x = if Theme.device() == "touch" and okBar and typeof(free) == "Rect" and k > 0 then (free.Min.X - gui.AbsolutePosition.X) / k + 16 else 218
			box.Position = UDim2.new(0, math.clamp(x, 218, math.max(218, canvas.Size.X.Offset - Card.W - 20)), 0.5, 0)
		end
		local function show(on)
			if on then aside() end
			if on == open and box.Visible == on then return end
			open = on
			if on then Theme.open(box, "pop") else Theme.close(box, "pop", function() if not open then box.Visible = false end end) end
			tab.Name = if on then "TabShut" else "Tab"
			local pad = string.find(UIS:GetLastInputType().Name, "Gamepad") ~= nil
			if on and pad then GuiService.SelectedObject = first elseif not on and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
		end
		for i, row in Card.ROWS do
			local a = Card.at(i)
			local b = Theme.brassButton(slate, a.x, a.y, a.w, a.h, { name = row[1], hold = row[1] == "home", text = if row[1] == "home" and workspace:GetAttribute("HallFrom") == "demo" then "Back to the first screen" else row[2], size = 34, color = row[6], z = 6, on = function()
				local what = row[1]
				local UI = require(script.Parent.UI)
				if what == "next" and UI.current and UI.current ~= "Trade" then UI.close() end -- a page that is up would hide where he is led (from the table the server lets him rise)
				Net.send("HallTest", what)
				if what == "home" or what == "next" or what == "rank" or what == "master" then show(false) end -- what they start fills the screen -- on a phone it lies over the thumb that walks
			end })
			first = first or b
		end
		tab = Theme.brassButton(canvas, 0, 0, 190, 124, { name = "Tab", text = "TEST", size = 46, color = "green", z = 21, on = function() show(not open) end })
		tab.AnchorPoint, tab.Position = Vector2.new(0, 0.5), UDim2.new(0, 14, 0.42, 0)
		local key = Theme.text(tab, "D-pad left", 0, 124, 190, 34, { font = F.body, size = 24, color = C.cream, align = "c", v = "m", stroke = 2, strokeColor = C.shadow })
		key.Visible = Theme.device() == "gamepad"
		local function page() local UI = require(script.Parent.UI) return UI.current ~= nil end -- on a page the D-pad steers, and the tab would lie over it
		task.spawn(function() while gui.Parent do tab.Visible = open or not page() task.wait(0.15) end end)
		UIS.InputBegan:Connect(function(input)
			if (input.KeyCode == Enum.KeyCode.DPadLeft and (open or not page())) or input.KeyCode == Enum.KeyCode.F8 then show(not open) elseif open and input.KeyCode == Enum.KeyCode.ButtonB then show(false) end
		end)
		Net.on("HallTest", function(d) if type(d) == "table" and type(d.say) == "string" then said.Text = d.say end end)
	end
	build()
	Me:GetAttributeChangedSignal("TourOK"):Connect(build)
end
return Card
