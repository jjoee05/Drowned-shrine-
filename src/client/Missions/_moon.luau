--!nonstrict
-- The moon of the nights: one picture (tools/moon_bake.py) that faces you, with its own light round it. Owner: nights.
--   local moon = Moon(C)   moon.at(position, radius, roll?)   moon.off()
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS:WaitForChild("Shared").gen.AssetIds)
return function(C)
	local M = { r = 0 }
	local p = C:part({ Name = "Moon", Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(0, -900, 0) })
	local function sheet(name, color, trans, bright)
		local id = Ids.images and Ids.images[name]
		local g, i = Instance.new("BillboardGui"), Instance.new("ImageLabel")
		g.LightInfluence, g.AlwaysOnTop, g.MaxDistance, g.ClipsDescendants, g.Brightness = 0, false, 5000, false, bright
		i.BackgroundTransparency, i.Size, i.AnchorPoint, i.Position = 1, UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		i.ImageColor3, i.ImageTransparency = color, trans
		if id then i.Image = "rbxassetid://" .. string.format("%.0f", id) end
		g.Name = name
		i.Parent, g.Parent = g, p
		return g, i
	end
	local halo = sheet("fx_glow", Color3.fromHex("#b9c9f2"), 0.62, 1)
	local face, img = sheet("night_moon", Color3.new(1, 1, 1), 0, 1.35)
	function M.at(pos, r, roll)
		p.CFrame = CFrame.new(pos)
		if math.abs(r - M.r) > M.r * 0.003 then
			M.r = r
			face.Size, halo.Size = UDim2.fromScale(r * 2, r * 2), UDim2.fromScale(r * 7, r * 7)
		end
		img.Rotation = -12 + math.deg(roll or 0)
		face.Enabled, halo.Enabled = true, true
	end
	function M.off() face.Enabled, halo.Enabled = false, false end
	return M
end
