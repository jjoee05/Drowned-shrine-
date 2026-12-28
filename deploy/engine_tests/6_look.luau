-- which light and which materials does the place really run with?
local L, M = game:GetService("Lighting"), game:GetService("MaterialService")
for _, q in { { L, "Technology" }, { L, "LightingStyle" }, { L, "PrioritizeLightingQuality" }, { L, "GlobalShadows" }, { L, "EnvironmentDiffuseScale" }, { M, "Use2022Materials" } } do
	local ok, v = pcall(function() return q[1][q[2]] end)
	print(q[2], ok, v)
end
local ok, e = pcall(function() M:SetBaseMaterialOverride(Enum.Material.Wood, "") end)
print("override allowed", ok, e)
