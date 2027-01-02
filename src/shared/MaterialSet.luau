--!strict
-- Real photographed surfaces for every Roblox material the game uses: which picture set (assets/textures/<set>_c|n|r|m.jpg, licences in assets/CREDITS.md) and how many studs one tile covers. Owner: inside.
-- tools/materials.luau turns this into MaterialVariants in MaterialService when the game is built; Materials.apply (below) makes them the game's own base materials, so parts and meshes all change at once and new ones too.
-- The colour pictures are light grey multipliers: a part keeps its own Color.
local M = {}
export type Row = { set: string, studs: number, organic: boolean? }
M.list = {
	Wood = { set = "wood", studs = 4 }, WoodPlanks = { set = "planks", studs = 6 },
	Metal = { set = "metal", studs = 4, organic = true }, Foil = { set = "metal", studs = 3, organic = true }, CorrodedMetal = { set = "iron", studs = 4, organic = true },
	Brick = { set = "brick", studs = 7 }, Slate = { set = "slate", studs = 6, organic = true }, Limestone = { set = "stone", studs = 7, organic = true }, Marble = { set = "stone", studs = 9, organic = true },
	Rock = { set = "rock", studs = 9, organic = true }, Granite = { set = "rock", studs = 8, organic = true }, Basalt = { set = "basalt", studs = 9, organic = true }, Sandstone = { set = "sandstone", studs = 7, organic = true },
	RoofShingles = { set = "shingles", studs = 7 }, Plaster = { set = "plaster", studs = 8, organic = true }, Concrete = { set = "concrete", studs = 7, organic = true },
	Fabric = { set = "cloth", studs = 1.6 }, Leather = { set = "leather", studs = 2.4, organic = true }, Cobblestone = { set = "cobbles", studs = 9 },
	Grass = { set = "grass", studs = 8, organic = true }, LeafyGrass = { set = "grass", studs = 6, organic = true }, Ground = { set = "ground", studs = 8, organic = true }, Mud = { set = "ground", studs = 7, organic = true },
} :: { [string]: Row }
-- photo sheets that bring their OWN colours (tools/scans/sheets.py; owner: ground chat). A part with the attribute Skin = one of these names wears it instead of its material's set: meshes by their
-- own texture coordinates (art/models/_wild.mjs), blocks and wedges tiled. fine = the most pixels a side up close: these are many, and a device has only so much room for editable pictures
M.skins = {
	snow = { set = "wild_snow", studs = 11, fine = 512 }, ash = { set = "wild_ash", studs = 9, fine = 512 }, shingle = { set = "wild_shingle", studs = 7, fine = 512 }, -- the mountain and the beach (people chat)
	leaves = { set = "wild_leaves", studs = 8, fine = 1024 }, moss = { set = "wild_moss", studs = 8, fine = 512 }, leaf = { set = "wild_leaf", studs = 8, fine = 512 }, mud = { set = "wild_mud", studs = 8, fine = 512 }, road = { set = "wild_road", studs = 8, fine = 512 },
	stone = { set = "wild_stone", studs = 8, fine = 512 }, boulder = { set = "wild_boulder", studs = 8, fine = 512 }, wood = { set = "wild_wood", studs = 8, fine = 512 }, oak = { set = "wild_oak", studs = 8, fine = 512 }, pine = { set = "wild_pine", studs = 8, fine = 512 },
	-- scanned objects, four to a sheet (art/models/real_props.mjs, tools/scans/props.mjs), and what wood, cloth, rope and old stone are made of (old PM chat)
	lane_kit_a = { set = "lane_kit_a", studs = 8, fine = 1024 }, lane_kit_b = { set = "lane_kit_b", studs = 8, fine = 1024 }, lane_kit_c = { set = "lane_kit_c", studs = 8, fine = 1024 }, -- scanned goods in the shop windows (tools/scans/lanesheets.py; surfaces chat)
	kit_a = { set = "wild_kit_a", studs = 8, fine = 1024 }, kit_b = { set = "wild_kit_b", studs = 8, fine = 1024 }, kit_c = { set = "wild_kit_c", studs = 8, fine = 1024 },
	plank = { set = "wild_plank", studs = 6, fine = 512 }, beam = { set = "wild_beam", studs = 6, fine = 512 }, board = { set = "wild_board", studs = 6, fine = 512 }, jute = { set = "wild_jute", studs = 2, fine = 512 }, canvas = { set = "wild_canvas", studs = 3, fine = 512 }, lichen = { set = "wild_lichen", studs = 6, fine = 512 },
	setts = { set = "wild_setts", studs = 12.5, fine = 1024 }, flagstone = { set = "wild_flag", studs = 5, fine = 512 }, iron = { set = "wild_iron", studs = 4, fine = 512 }, -- the town's ground (art/models/town_ground.mjs)
	coat = { set = "wild_coat", studs = 2, fine = 512 }, -- short hair (tools/coat_bake.py; nights)
	whale = { set = "wild_whale", studs = 16, fine = 512 }, -- wet slate skin (tools/whale_bake.py; nights)
	wool = { set = "wild_wool", studs = 1.7, fine = 512 }, -- a fleece (tools/wool_bake.py; nights)
	ashlar = { set = "stone", studs = 7, fine = 1024 }, -- cut stone, clean: the drowned church paints its own damp and moss over it (art/models/church_set.mjs)
	crag = { set = "rock", studs = 16, fine = 1024 }, -- bare split rock for cliffs and gorges: the lichen of a garden boulder, sixty studs high, looked like an army tent (nights, 1 Jan)
	birch = { set = "wild_birch", studs = 8, fine = 512 }, sprays = { set = "wild_sprays", studs = 8, fine = 1024 }, pinetrunk = { set = "wild_pinetrunk", studs = 8, fine = 512 },
	-- the town (tools/scans/townsheets.py)
	cobble = { set = "town_cobble", studs = 6.25, fine = 512 }, ochre = { set = "town_ochre", studs = 7.5, fine = 512 }, lime = { set = "town_lime", studs = 8.5, fine = 512 }, worn = { set = "town_worn", studs = 8, fine = 512 },
	brick = { set = "town_brick", studs = 6, fine = 512 }, slab = { set = "town_slab", studs = 7.2, fine = 512 }, roof = { set = "town_roof", studs = 7, fine = 512 }, rubble = { set = "town_stone", studs = 7.5, fine = 512 }, paint = { set = "town_paint", studs = 5, fine = 512 }, bits = { set = "surf_bits", studs = 7.2, fine = 1024 }, lamp = { set = "town_lamp", studs = 8, fine = 512 },
	-- the rooms and what stands in them (tools/scans/roomsheets.py, art/models/shop_*.mjs; third chat, talk/rooms.md). kit_*: four scanned objects a sheet. paper: wand boxes, books, page edges, wax
	room_kit_a = { set = "room_s_kit_a", studs = 8, fine = 1024 }, room_kit_b = { set = "room_s_kit_b", studs = 8, fine = 1024 }, room_kit_c = { set = "room_s_kit_c", studs = 8, fine = 1024 }, room_kit_e = { set = "room_s_kit_e", studs = 8, fine = 512 },
	room_plaster = { set = "room_s_plaster", studs = 7, fine = 512 }, room_walnut = { set = "room_s_walnut", studs = 3.4, fine = 512 }, room_mirror = { set = "room_s_mirror", studs = 8, fine = 1024 }, room_chair = { set = "room_s_chair", studs = 8, fine = 1024 }, room_paper = { set = "room_s_paper", studs = 8, fine = 1024 }, room_rug = { set = "room_s_rug", studs = 8, fine = 1024 }, room_floor = { set = "room_s_floor", studs = 7, fine = 1024 }, room_oak = { set = "room_s_oak", studs = 4, fine = 512 },
	room_work = { set = "room_s_work", studs = 8, fine = 1024 }, room_vault = { set = "room_s_vault", studs = 9, fine = 1024 },
	room_hide = { set = "room_s_hide", studs = 2.4, fine = 512 }, room_velvet = { set = "room_s_velvet", studs = 3, fine = 512 }, room_brass = { set = "room_s_brass", studs = 3, fine = 512 },
} :: { [string]: { set: string, studs: number, fine: number } }
function M.name(material: string): string return "CW_" .. material end
-- every server and client: our variants become the base materials. If the engine will not have that, each part is given its variant by name instead. Returns how many took
function M.apply(service: any, roots: { Instance }?): number
	local n, refused = 0, false
	for material in M.list do
		local ok, e = pcall(function() return (Enum.Material :: any)[material] end)
		if ok and service:FindFirstChild(M.name(material)) then
			local done, err = pcall(function() service:SetBaseMaterialOverride(e, M.name(material)) end)
			if done then n += 1 else
				if not refused then warn("[Materials] " .. tostring(err)) end
				refused = true
			end
		end
	end
	if refused then
		local function dress(d: any)
			if d:IsA("BasePart") and M.list[d.Material.Name] and d.MaterialVariant == "" then d.MaterialVariant = M.name(d.Material.Name) end
		end
		for _, r in roots or {} do
			(r :: any).DescendantAdded:Connect(dress)
			for _, d in r:GetDescendants() do dress(d) end
		end
	end
	return n
end
-- a surface whose pictures do not reach this player goes back to the plain Roblox material: never a bare, flat one
function M.guard(service: any)
	local back = {}
	local function heard(text: string)
		local m = string.match(text, "Failed to load MaterialService%.CW_(%w+)")
		if not m or back[m] or not M.list[m] then return end
		back[m] = true
		pcall(function() service:SetBaseMaterialOverride((Enum.Material :: any)[m], "") end)
	end
	local Log = game:GetService("LogService")
	Log.MessageOut:Connect(heard)
	pcall(function() for _, l in Log:GetLogHistory() do heard(l.message) end end)
end
return M
