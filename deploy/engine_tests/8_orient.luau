-- Do the uploaded meshes arrive turned? Jamie's second photo (28 Dec 15:07): the shop sign reads backwards, as if seen from behind. Owner: old PM chat
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local boot = SSS:FindFirstChild("Server", true) or SSS:FindFirstChildWhichIsA("Script", true)
local Ids = require(RS.Shared.gen.AssetIds)
local InsertService = game:GetService("InsertService")
-- one pack, exactly as it arrives, before anything of ours touches it
local name, id
for n, i in Ids.packs do if string.find(n, "front", 1, true) or not name then name, id = n, i end end
local ok, res = pcall(function() return InsertService:LoadAsset(id) end)
print("pack", name, ok)
if ok then
	local buckets, n = {}, 0
	local shown = 0
	for _, d in res:GetDescendants() do
		if d:IsA("MeshPart") then
			n += 1
			local rx, ry, rz = d.CFrame:ToOrientation()
			local key = string.format("%d,%d,%d", math.round(math.deg(rx)), math.round(math.deg(ry)), math.round(math.deg(rz)))
			buckets[key] = (buckets[key] or 0) + 1
			if shown < 6 and (string.find(d.Name, "sign", 1, true) or string.find(d.Name, "letters", 1, true) or shown < 2) then
				shown += 1
				local par = d.Parent
				local prx, pry, prz = 0, 0, 0
				if par and par:IsA("Model") then prx, pry, prz = par:GetPivot():ToOrientation() end
				print("  ", d.Name, "orient", key, "pos", d.Position, "size", d.Size, "pivotOffset", d.PivotOffset.Position, "parent", par and par.ClassName, par and par.Name, math.round(math.deg(pry)))
			end
		end
	end
	print("meshparts", n)
	for k, c in buckets do print("  orientation", k, "x", c) end
	local top = res:GetChildren()
	print("top level", #top, top[1] and top[1].ClassName, top[1] and top[1].Name)
	for i = 1, math.min(3, #top) do
		local t = top[i]
		if t:IsA("PVInstance") then local a, b, c = t:GetPivot():ToOrientation() print("  top", t.Name, math.round(math.deg(a)), math.round(math.deg(b)), math.round(math.deg(c))) end
	end
end
return 0
