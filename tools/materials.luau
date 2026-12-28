--!nocheck
-- lune run tools/materials : build/materials/*.rbxm, one MaterialVariant for each row of Shared/MaterialSet whose pictures have been uploaded (gen/AssetIds.textures). Runs in the deploy, after the uploads and before Rojo. Owner: inside.
local fs, R = require("@lune/fs"), require("@lune/roblox")
local Set = require("../src/shared/MaterialSet")
local ids = require("../src/shared/gen/AssetIds").textures or {}
if fs.isDir("build/materials") then fs.removeDir("build/materials") end
fs.writeDir("build/materials")
fs.writeFile("build/materials/README.txt", "") -- Rojo wants the folder even when nothing is ready
-- A published game draws a variant only with its baked TexturePack (asset ids in tools/texture_packs.json, by set). Studio bakes those; a place sent by Open Cloud has none, and players then see
-- "PBR textures may not be visible in game" and a bare surface. So: no pack, no variant, and the plain Roblox material stays.
local packs = if fs.isFile("tools/texture_packs.json") then require("@lune/serde").decode("json", fs.readFile("tools/texture_packs.json")) else {}
local n, miss = 0, {}
for material, row in Set.list do
	if packs[row.set] and ids[row.set .. "_c"] and ids[row.set .. "_n"] and ids[row.set .. "_r"] then
		local v = R.Instance.new("MaterialVariant")
		v.Name = Set.name(material)
		v.BaseMaterial = R.Enum.Material[material]
		v.StudsPerTile = row.studs
		v.MaterialPattern = R.Enum.MaterialPattern[row.organic and "Organic" or "Regular"]
		for prop, k in { ColorMap = "c", NormalMap = "n", RoughnessMap = "r", MetalnessMap = "m" } do
			local id = ids[`{row.set}_{k}`]
			if id then
				if not pcall(function() v[prop] = `rbxassetid://{id}` end) then v[prop .. "Content"] = R.Content.fromUri(`rbxassetid://{id}`) end
			end
		end
		v.TexturePack = `rbxassetid://{packs[row.set]}`
		fs.writeFile(`build/materials/{v.Name}.rbxm`, R.serializeModel({ v }))
		n += 1
	else table.insert(miss, material) end
end
print(`materials: {n} made` .. (if #miss > 0 then `, no pictures or no pack for {table.concat(miss, ", ")}` else ""))
