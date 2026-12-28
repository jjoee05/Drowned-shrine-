-- what does a skinned person look like after Roblox has imported it?
local ids = require(game:GetService("ReplicatedStorage").Shared.gen.AssetIds).people or {}
for name, id in ids do
	local ok, m = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
	if not ok then print("LOAD FAIL", name, m) continue end
	print("PERSON", name)
	local function tree(i, d)
		if d > 6 then return end
		local s = string.rep("  ", d) .. i.ClassName .. " " .. i.Name
		if i:IsA("BasePart") then s ..= ` size {i.Size} pos {i.Position}` elseif i:IsA("Bone") then s ..= ` pos {i.Position} rot {i.Orientation}` elseif i:IsA("SurfaceAppearance") then s ..= ` {i.ColorMap ~= ""} {i.NormalMap ~= ""} {i.RoughnessMap ~= ""}` end
		print(s)
		for _, c in i:GetChildren() do tree(c, d + 1) end
	end
	tree(m, 0)
	break
end
