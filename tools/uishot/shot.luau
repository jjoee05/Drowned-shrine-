--!nocheck
-- lune run tools/uishot/shot <scene> <w> <h> <device> → last line = JSON {nodes, count}. Scenes live in scenes.luau.
local process, serde = require("@lune/process"), require("@lune/serde")
local scenes = require("./scenes")
local name, w, h, device = process.args[1], tonumber(process.args[2]) or 1920, tonumber(process.args[3]) or 1080, process.args[4] or "gamepad"
local W = scenes.run(name, w, h, device)
local nodes = W.dump()
local taps = {} -- on a phone: everything a thumb must hit, and how big it is
if device == "touch" then
	local function go(i, seen)
		for _, c in i:GetChildren() do
			local on = seen
			if c:IsA("GuiObject") and not c.Visible then on = false end
			if on and c.ClassName == "TextButton" and c.Name ~= "Reach" and c.Active ~= false and not c:GetAttribute("Off") then
				local label = c:FindFirstChildWhichIsA("TextLabel", true)
				table.insert(taps, { n = c.Name, t = label and label.Text or "", w = (c:FindFirstChild("Reach") or c).AbsoluteSize.X, h = (c:FindFirstChild("Reach") or c).AbsoluteSize.Y })
			end
			if on then go(c, on) end
		end
	end
	go(W.playerGui, true)
end
print(serde.encode("json", { nodes = nodes, count = W.count(), taps = taps }))
