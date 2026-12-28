--!nocheck
-- lune run tools/pack_place build/game.rbxl : gives every MaterialVariant and SurfaceAppearance in the built place its baked TexturePack. Runs in the deploy after Rojo, which may drop the property (rojo issue 1334). Owner: inside.
-- Packs come from tools/pack_lab (GitHub job "Texture pack lab"), which bakes them inside the engine. New or changed pictures need a new pack: run the lab again and put its PACKS line into tools/texture_packs.json.
local fs, R, serde, process = require("@lune/fs"), require("@lune/roblox"), require("@lune/serde"), require("@lune/process")
local file = process.args[1]
local packs = serde.decode("json", fs.readFile("tools/texture_packs.json"))
local byColor = {}
local bench = "tools/bench_look/images.json"
for name, id in if fs.isFile(bench) then serde.decode("json", fs.readFile(bench)) else {} do
	local set = string.match(name, "^(.-)_c$")
	if set and packs[set] then byColor[string.format("%.0f", id)] = packs[set] end
end
for name, id in require("../src/shared/gen/AssetIds").textures or {} do
	local set = string.match(name, "^(.-)_c$")
	if set and packs[set] then byColor[string.format("%.0f", id)] = packs[set] end
end
local place = R.deserializePlace(fs.readFile(file))
local had, gave, without = 0, 0, {}
for _, d in place:GetDescendants() do
	if d.ClassName == "MaterialVariant" or d.ClassName == "SurfaceAppearance" then
		if d.TexturePack ~= "" then had += 1 else
			local pack = byColor[string.match(d.ColorMap or "", "%d+") or ""]
			if pack then
				d.TexturePack = "rbxassetid://" .. string.format("%.0f", pack)
				gave += 1
			else without[d.Name] = (without[d.Name] or 0) + 1 end
		end
	end
end
fs.writeFile(file, R.serializePlace(place))
local l = {}
for n, k in without do table.insert(l, n .. " x" .. k) end
print(`texture packs: {had} kept, {gave} given back, without: {if #l > 0 then table.concat(l, ", ") else "none"}`)
