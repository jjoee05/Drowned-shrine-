-- do uploaded meshes load, keep their proportions and face the right way?
local RS = game:GetService("ReplicatedStorage")
local ids = require(RS.Shared.gen.AssetIds)
local models = require(RS.Shared.gen.Models)
local n, bad, total = 0, 0, 0
for m, d in models do total += #d.pieces end
for name, id in ids.packs do
	local ok, r = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
	if not ok then print("LOAD FAIL", name, r) continue end
	for _, p in r:GetDescendants() do
		if p:IsA("MeshPart") then
			local model, piece = string.match(p.Name, "^(.-)__([%w_]+)")
			n += 1
			if n <= 3 then print(p:GetFullName(), p.Size, p.MeshSize, p.CFrame, p.Color, p.TextureID) end
			local def
			for _, q in (models[model] or { pieces = {} }).pieces do if q.id == piece then def = q end end
			if not def then
				print("UNMATCHED", p.Name)
			else
				local s = p.MeshSize
				local k = s.X / def.size[1]
				if math.abs(s.Y / def.size[2] - k) > 0.05 * k or math.abs(s.Z / def.size[3] - k) > 0.05 * k then
					bad += 1
					if bad < 10 then print("PROPORTION", p.Name, s, table.concat(def.size, ",")) end
				end
			end
		end
	end
end
print("meshes", n, "of", total, "odd proportions", bad)
return n
