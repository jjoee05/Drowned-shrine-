-- are the real photographed surfaces in the game, and does the engine take them as its base materials? Owner: inside.
local Set = require(game:GetService("ReplicatedStorage").Shared.MaterialSet)
local MS = game:GetService("MaterialService")
local want, have = 0, 0
for m in Set.list do
	want += 1
	local v = MS:FindFirstChild(Set.name(m))
	if v then have += 1 else print("MISSING", m) end
end
print("variants", have, "of", want)
print("taken as base material", Set.apply(MS, { workspace }))
for _, m in { "Wood", "Brick", "Metal", "Plaster" } do
	print(m, pcall(function() return MS:GetBaseMaterialOverride((Enum.Material :: any)[m]) end))
	local p = Instance.new("Part")
	p.Material = (Enum.Material :: any)[m]
	print("   variant a new part gets", pcall(function() return MS:GetMaterialVariant(p.Material, p.MaterialVariant) end))
end
return have, want
