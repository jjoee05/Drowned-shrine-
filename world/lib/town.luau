--!nocheck
-- THE TOWN, MADE REAL (owner: ground chat; Jamie, 28 Dec 20:19: "as realistic if not more than the ground at the start"). One line at the end of a map, before lane_age:
--   require("./lib/town").real(kit, Kit, { lane = true })
-- Whatever the map's own builder laid down in plain blocks is looked at by material, shape and size, and wears its real twin: hewn timbers, walls of photographed plaster or stone with their own relief,
-- single roof tiles, worn kerbs, a lane of separate setts with standing water. Places, names, lamps and lights are not touched, so the layout stays its builder's (bench). Models: art/models/town_set.mjs, town_twins.mjs.
-- The blocks stay blocks in the map file; server/Meshes swaps them when the game runs, as it does every prop. A block people can walk into keeps an unseen solid of its old size.
-- Walls are made to measure: sizes this file meets for the first time are written to art/scans/town_walls.json. Then: node art/build.mjs, and build the map once more.
local Kit = require("./Kit")
local V, CF, A = Kit.V, Kit.CF, Kit.A
local C3, CFr, Enum = Kit.roblox.Color3, Kit.roblox.CFrame, Kit.roblox.Enum
local fs, serde = require("@lune/fs"), require("@lune/serde")
local T = {}
local WALLS = "art/scans/town_walls.json"
local BOWLS = { a = { { 1.4, 3.2, 3.1, 1.7 } }, b = { { -2.2, -3.4, 2.4, 1.5 }, { 3.4, 5.2, 1.5, 1 } }, c = {}, d = { { 0.5, -0.4, 2, 1.2 } } } -- as in town_set.mjs
local function hash(p, k) -- 0..1 by where a thing stands: the same every build
	local v = math.sin(p.X * 12.9 + p.Y * 78.2 + p.Z * 37.7 + (k or 0) * 11.3) * 43758.5
	return v - math.floor(v)
end
local function hsv(c)
	local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local h = 0
	if mx > mn then
		if mx == c.R then h = ((c.G - c.B) / (mx - mn)) % 6 elseif mx == c.G then h = (c.B - c.R) / (mx - mn) + 2 else h = (c.R - c.G) / (mx - mn) + 4 end
	end
	return h * 60, if mx > 0 then (mx - mn) / mx else 0, mx
end
local function rgb(r, g, b) return C3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1)) end
local function painted(c) -- a shop's own colour, not the brown of wood
	local h, s, v = hsv(c)
	return s > 0.12 and not (h > 8 and h < 44) or (s < 0.12 and v < 0.35) or (h <= 44 and s > 0.62 and v > 0.4)
end
-- the photograph brings its own colour; the old colour only turns it
local function tint(c, skin, at)
	local v = 0.72 + 0.28 * hash(at, 1)
	if skin == "beam" then
		local _, _, k = hsv(c)
		v *= 0.62 + math.min(0.42, k * 0.75)
		return rgb(v * 1.02, v * 0.97, v * 0.9)
	elseif skin == "paint" then
		local k = 1.55 * (0.9 + 0.1 * v)
		local g = (c.R + c.G + c.B) / 3 -- years of sun: a third of the colour gone
		return rgb((c.R * 0.72 + g * 0.28) * k, (c.G * 0.72 + g * 0.28) * k, (c.B * 0.72 + g * 0.28) * k)
	elseif skin == "tiles" then
		return rgb(c.R * 1.75 * v + 0.05, c.G * 1.75 * v + 0.05, c.B * 1.75 * v + 0.05)
	end
	local m = math.max(c.R, c.G, c.B, 0.01)
	local soft = 0.45
	v = 0.82 + 0.18 * hash(at, 2)
	return rgb((c.R / m * soft + 1 - soft) * v, (c.G / m * soft + 1 - soft) * v, (c.B / m * soft + 1 - soft) * v)
end
local function near(list, x) -- the nearest by proportion
	local best, bd = list[1], 1e9
	for _, q in list do
		local d = math.abs(math.log(x / q))
		if d < bd then best, bd = q, d end
	end
	return best
end
local function num(x) return (string.gsub(tostring(x), "%.", "_")) end
local AX = { "X", "Y", "Z" }
-- the part's own three directions, longest first: { { length, unit vector } .. }
local function axes(p)
	local l = { { p.Size.X, p.CFrame.RightVector }, { p.Size.Y, p.CFrame.UpVector }, { p.Size.Z, -p.CFrame.LookVector } }
	table.sort(l, function(a, b) return a[1] > b[1] end)
	return l
end
local function turn(p, x, y, sx, sy, sz) -- stand the part's block the other way about without moving it
	local at = p.CFrame.Position
	p.Size = V(sx, sy, sz)
	p.CFrame = CFr.fromMatrix(at, x, y, x:Cross(y))
end
function T.real(kit, _, o)
	o = o or {}
	local Models = require("../../src/shared/gen/Models")
	local made, missing, count = {}, {}, { beam = 0, planks = 0, stone = 0, wall = 0, tiles = 0, props = 0, solid = 0, gone = 0 }
	local known, isKnown = if fs.isFile(WALLS) then serde.decode("json", fs.readFile(WALLS)) else {}, {}
	for _, w in known do isKnown[table.concat(w, "|")] = true end
	local fresh = false
	local function solid(p)
		if p.CanCollide and p.CFrame.Position.Y - p.Size.Magnitude / 2 < 9 and p.Size.X * p.Size.Y * p.Size.Z > 3 then
			kit:solid(p.CFrame, p.Size)
			count.solid += 1
		end
	end
	local function wear(p, model, piece, skin, kind)
		if not Models[model] then missing[model] = true return false end
		p.Color = tint(p.Color, kind or skin, p.CFrame.Position)
		p.CanCollide, p.CanQuery, p.CanTouch, p.Reflectance = false, false, false, 0
		p.Name = piece
		p:SetAttribute("Mesh", model .. "__" .. piece)
		p:SetAttribute("Skin", skin)
		p:AddTag("MeshSwap")
		return true
	end
	-- a wall to measure
	local function wall(p, kind, sheet)
		local s = p.Size
		local w, h, d = math.floor(s.X * 2 + 0.5) / 2, math.floor(s.Y * 2 + 0.5) / 2, math.max(0.5, math.floor(s.Z * 2 + 0.5) / 2)
		local key = table.concat({ kind, sheet, w, h, d }, "|")
		if not isKnown[key] then
			isKnown[key] = true
			table.insert(known, { kind, sheet, w, h, d })
			fresh = true
		end
		solid(p)
		if wear(p, `town_{kind}_{sheet}_{num(w)}x{num(h)}x{num(d)}`, "face", sheet) then count.wall += 1 end
	end
	local PLASTER = { "ochre", "lime", "ochre", "worn", "lime" }
	local function wood(p)
		local l = axes(p)
		local a, b, c = l[1][1], l[2][1], l[3][1]
		if a < 0.35 then return end
		local skin = if painted(p.Color) then "paint" else "beam"
		solid(p)
		if b > 1.25 and b / c > 2.4 or (b > 1.9 and c > 1.2) then -- a board wall, a door, the box under a window: boards side by side
			local n = near({ 2, 4, 7 }, b / 0.8)
			local L = near({ 3, 6, 12 }, a / (b / n))
			local x, y = l[1][2], l[3][2]
			turn(p, x, y, a, c, b)
			if wear(p, `town_planks_{n}_{L}`, "wood", skin) then count.planks += 1 end
		else
			local flat = b / c > 1.55
			local thick = if flat then c / 0.37 * 0.6 else math.sqrt(b * c)
			local L = near({ 1.2, 2, 3.3, 5.5, 9, 15, 24, 38 }, a / thick * 0.6)
			local two = not flat and L > 3 and L < 20 and hash(p.CFrame.Position, 3) > 0.5
			turn(p, l[1][2], l[3][2], a, c, b)
			if wear(p, `town_beam_{num(L)}_{if flat then 2 else 1}{if two then "b" else "a"}`, "wood", skin) then count.beam += 1 end
		end
	end
	local function stone(p)
		local l = axes(p)
		local a, b, c = l[1][1], l[2][1], l[3][1]
		if a < 0.4 then return end
		solid(p)
		local flat = b / c > 1.8
		local L = near(if flat then { 1, 2, 4, 8, 16 } else { 1, 2, 4, 8, 16 }, if flat then a / c else a / math.sqrt(b * c))
		turn(p, l[1][2], l[3][2], a, c, b)
		if wear(p, `town_block_{L}_{if flat then 3 else 1}`, "stone", "lichen") then count.stone += 1 end
	end
	local function tiles(p)
		local cf, s = p.CFrame, p.Size
		local alongZ = math.abs(cf.RightVector.Y) < math.abs(cf.LookVector.Y) -- the slope runs along the part's own z
		local up, row, run, width
		if alongZ then up, run, width = -cf.LookVector, s.Z, s.X else up, run, width = cf.RightVector, s.X, s.Z end
		if up.Y < 0 then up = -up end
		if run > 4.8 or width < 1.4 or s.Y > 0.7 then return end
		row = cf.UpVector:Cross(up) -- x of the course: y cross z
		p.Size = V(width, math.max(s.Y, 0.34), run)
		p.CFrame = CFr.fromMatrix(cf.Position, row, cf.UpVector, up)
		if wear(p, `town_tiles_{num(near({ 2.4, 4, 6.5, 10, 14, 19 }, width))}`, "tiles", "lichen", "tiles") then count.tiles += 1 end
	end
	-- old props for the scanned ones the old PM chat made, and for photographed twins
	local REAL = { barrel = "real_barrel", crate = "real_crate", bucket = "real_bucket", basket = "real_basket", stool = "real_stool", sack = "real_sack", lamp_post = "town_lamp" }
	local WIDE = { crate = 2.4 / 2.4, basket = 1.5 }
	local groups, parts = {}, {}
	for _, d in kit.model:GetDescendants() do
		if d:IsA("Model") and string.sub(d.Name, 1, 5) == "Prop_" then table.insert(groups, d) elseif d:IsA("BasePart") then table.insert(parts, d) end
	end
	local inProp = {}
	for _, g in groups do
		local name = string.sub(g.Name, 6)
		for _, p in g:GetChildren() do inProp[p] = true end
		local old, new = Models[name], REAL[name]
		if new and Models[new] and old and #g:GetChildren() > 0 then
			-- where the old one stood: undo the first piece's own place
			local pc, p = old.pieces[1], nil
			for _, q in g:GetChildren() do if q:GetAttribute("Mesh") == name .. "__" .. pc.id then p = q end end
			if p then
				local k = p.Size.Y / math.max(pc.size[2], 0.02)
				local cf = p.CFrame * CF(pc.pos[1] * k, pc.pos[2] * k, pc.pos[3] * k):Inverse()
				kit:prop(new, cf, nil, k * old.height / Models[new].height * (WIDE[name] or 1) * (if name == "crate" then 0.86 elseif name == "basket" then 0.5 else 1))
				for _, q in g:GetChildren() do inProp[q] = true end
				g:Destroy()
				count.props += 1
				continue
			end
		end
		local twin = Models["town_is_" .. name]
		if twin then
			local by = {}
			for _, pc in twin.pieces do by[pc.id] = pc end
			for _, p in g:GetChildren() do
				local pc = p:IsA("BasePart") and by[p.Name]
				if pc then
					p:SetAttribute("Mesh", "town_is_" .. name .. "__" .. pc.id)
					if pc.skin then
						p:SetAttribute("Skin", pc.skin)
						p.Color = tint(p.Color, pc.skin, p.CFrame.Position)
					end
				end
			end
			count.props += 1
		end
	end
	for _, p in parts do
		if inProp[p] or p:GetAttribute("Mesh") or p.Transparency > 0.05 or p.Name == "Pane" or p.Name == "Solid" or p:FindFirstChildOfClass("SurfaceGui") or p:FindFirstChildOfClass("SpecialMesh") or p:FindFirstChildOfClass("CylinderMesh") then continue end
		local m, s, at = p.Material.Name, p.Size, p.CFrame.Position
		if o.lane and at.Y < 0.2 and math.abs(at.X) < 101 and at.Z > -34.05 and at.Z < 0 and (m == "Slate" or m == "Limestone" or m == "Cobblestone") and (s.Y > 0.9 or m == "Cobblestone") then -- the old lane: gutters, kerbs, flags, slabs
			p:Destroy()
			count.gone += 1
			continue
		end
		if o.lane and (p.Name == "PuddleBed" or p.Name == "Water") then p:Destroy() continue end
		if p.ClassName == "WedgePart" then
			if m == "Plaster" and s.Y > 2 and s.Z > 2 then
				local house = CF(math.floor(at.X / 11), 0, math.floor(at.Z / 20)).Position
				wall(p, "gable", PLASTER[math.floor(hash(house, 4) * #PLASTER) + 1])
			end
			continue
		end
		if p.ClassName ~= "Part" or p.Shape ~= Enum.PartType.Block then continue end
		if m == "Wood" or m == "WoodPlanks" then wood(p)
		elseif m == "RoofShingles" then tiles(p)
		elseif m == "Plaster" or m == "Brick" or m == "Limestone" or m == "Rock" then
			local big = s.Y > 4 and math.max(s.X, s.Z) > 5
			if big then
				local sheet = if m == "Brick" then "brick" elseif m == "Plaster" then PLASTER[math.floor(hash(CF(math.floor(at.X / 11), 0, math.floor(at.Z / 20)).Position, 4) * #PLASTER) + 1] else "rubble"
				if s.X < s.Z and s.X < 2.2 then turn(p, p.CFrame.LookVector, p.CFrame.UpVector, s.Z, s.Y, s.X) end -- a wall that shows its long side along z
				wall(p, "wall", sheet)
			elseif m == "Plaster" then
				if s.X * s.Y > 6 then
					p:SetAttribute("Skin", "ochre")
					p.Color = tint(p.Color, "ochre", at)
				end
			elseif m ~= "Brick" then stone(p)
			elseif s.Y > 1.5 then
				wall(p, "wall", "brick")
			else stone(p) end
		elseif m == "Slate" and s.X * s.Y * s.Z < 60 then stone(p) end
	end
	local shores = {}
	for _, d in kit.model:GetChildren() do if o.lane and string.sub(d.Name, 1, 15) == "Prop_lane_shore" then table.insert(shores, d) end end
	for _, d in shores do d:Destroy() end
	if o.lane then T.lane(kit) end
	if fresh then
		fs.writeFile(WALLS, serde.encode("json", known))
		print(`  town: {#known} wall sizes now in {WALLS}. Run node art/build.mjs, then build this map again`)
	end
	local miss = {}
	for k in missing do table.insert(miss, k) end
	print(`  town: {count.beam} timbers, {count.planks} boarded faces, {count.stone} stones, {count.wall} walls, {count.tiles} courses of tiles, {count.props} props, {count.solid} solids, {count.gone} old lane blocks gone` .. (if #miss > 0 then `, {#miss} models missing (first: {miss[1]})` else ""))
	return count
end
-- the lane itself, x -100..100: setts z -28.9..-11.4, a gutter and kerb on each side, pavements behind them
local ROW = { "town_road_c", "town_road_b", "town_road_d", "town_road_a", "town_road_c", "town_road_b" }
function T.lane(kit)
	local r = kit.r
	kit:solid(CF(0, -0.75, -4.6), V(200, 1.5, 9.9)) kit:solid(CF(0, -0.75, -32.4), V(200, 1.5, 3.3))
	for i = 0, 15 do
		local x = -93.75 + i * 12.5
		local close = math.abs(x) < 52
		local name = if close then ROW[(i * 5 + 2) % #ROW + 1] else "town_road_far"
		kit:prop(name, CF(x, 0, -20.15))
		if close then
			for _, b in BOWLS[string.sub(name, -1)] do -- the water, over a dark bed until client/LaneMirror hangs the street under it
				local at, size = CF(x + b[1], 0, -20.15 + b[2]), V(b[3] * 2.5, 0.03, b[4] * 2.5)
				kit:box(at * CF(0, -0.32, 0), V(size.X, 0.06, size.Z), "Slate", "#1a1e26", { collide = false, shadow = false, name = "PuddleBed" })
				kit:box(at * CF(0, -0.07, 0), size, "Glass", "#10151c", { collide = false, shadow = false, trans = 0.82, refl = 0, name = "Water" })
			end
		end
		kit:prop(if i % 2 == 0 then "town_gutter_a" else "town_gutter_b", CF(x, 0, -10.9))
		kit:prop(if i % 2 == 0 then "town_gutter_b" else "town_gutter_a", CF(x, 0, -29.42) * A(0, 180, 0))
		kit:prop(if i % 2 == 0 then "town_flags_n_a" else "town_flags_n_b", CF(x, 0, -4.8))
		kit:prop(if i % 2 == 0 then "town_flags_s_b" else "town_flags_s_a", CF(x, 0, -32.4) * A(0, 180, 0))
	end
end
return T
