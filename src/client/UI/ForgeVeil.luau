--!nocheck
-- See through the crafting bench to the furnace behind it. Owner: forge.   local back = Veil.lift(area)   ...   back()  puts everything back; calling it twice is fine.   lift also returns again() and moved()
local Veil = {}
function Veil.lift(area)
	local undo = {}
	local function hide(i, prop, v)
		if not i then return end
		local was = i[prop]
		i[prop] = v
		table.insert(undo, function() if i.Parent then i[prop] = was end end)
	end
	local root = area
	while root and root.Name ~= "Bench" do root = root.Parent end
	hide(root and root:FindFirstChild("Desk"), "Visible", false)
	local gui = area:FindFirstAncestorOfClass("ScreenGui")
	local layer, again = gui and gui.Parent, nil
	function again() -- the panel fades its veil and blur in over .3 s: call it again while up
		for _, v in if layer then layer:GetDescendants() else {} do if v.Name == "Vignette" and v:IsA("Frame") and v.Visible then hide(v, "Visible", false) end end
		local blur = game:GetService("Lighting"):FindFirstChild("PanelBlur")
		if blur and blur.Enabled then hide(blur, "Enabled", false) end
	end
	again()
	local had = #area:GetChildren()
	return function()
		for i = #undo, 1, -1 do undo[i]() end
		undo = {}
	end, again, function() return not area.Parent or #area:GetChildren() > had end -- true once the bench has put its next game on the desk
end
return Veil
