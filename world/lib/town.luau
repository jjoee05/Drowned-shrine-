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
local PROPS = "art/scans/town_props.json"
local BOWLS = { a = { { 1.2, 3.4, 4.2, 2.3 }, { -3.6, -2.6, 1.9, 1.1 } }, b = { { -1.8, -3.4, 3.5, 2.1 }, { 3.2, 4.9, 2.2, 1.4 } }, c = {}, d = { { 0.5, -0.6, 2.9, 1.7 } } } -- as in town_set.mjs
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
	elseif skin == "cloth" then
		return rgb(c.R * 1.5, c.G * 1.5, c.B * 1.5)
	elseif skin == "room_velvet" then -- the photograph of the velvet is grey: all the red is ours (it was washed out to pink, 31 Dec)
		return c
	elseif skin == "tiles" then
		return rgb(c.R * 1.75 * v + 0.05, c.G * 1.75 * v + 0.05, c.B * 1.75 * v + 0.05)
	end
	local m = math.max(c.R, c.G, c.B, 0.01)
	local soft = if skin == "roof" then 0.6 elseif skin == "brick" or skin == "rubble" then 0.3 else 0.35
	v = (if skin == "roof" then 0.6 else 0.86) + 0.14 * hash(at, 2)
	return rgb((c.R / m * soft + 1 - soft) * v, (c.G / m * soft + 1 - soft) * v, (c.B / m * soft + 1 - soft) * v)
end
-- small things (surf_bits): metal, paper and straw bring their own colour, the rest are grey and take the map's. Nothing is whiter than old linen
local function small(c, own, at)
	local v = 0.84 + 0.16 * hash(at, 1)
	if own then return rgb(v, v, v) end
	local m = math.max(c.R, c.G, c.B)
	local k = 1.22 * v * (if m > 0.72 then 0.72 / m else 1)
	local g = (c.R + c.G + c.B) / 3
	return rgb((c.R * 0.86 + g * 0.14) * k, (c.G * 0.86 + g * 0.14) * k, (c.B * 0.86 + g * 0.14) * k)
end
local CELL = { CorrodedMetal = "rust", Leather = "leather", Fabric = "wool", Cardboard = "paper", Sandstone = "cork", SmoothPlastic = "glaze", Plastic = "glaze", Marble = "glaze", Limestone = "cork", Slate = "tin", Concrete = "cork", Foil = "brass" }
local OWN = { iron = true, rust = true, brass = true, brown = true, paper = true, straw = true }
local function cell(p)
	local c, h, s, v = CELL[p.Material.Name], hsv(p.Color)
	if p.Material.Name == "Metal" or p.Material.Name == "DiamondPlate" then return if v > 0.45 and s > 0.3 and h > 20 and h < 60 then (if v > 0.75 then "brass" else "brown") elseif v < 0.45 then "iron" else "tin" end
	if c == "glaze" and p.ClassName == "Part" and p.Shape == Enum.PartType.Block then return "wax" end
	return c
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
	local SIGNS = "art/scans/lane_signs.json"
	local signs, freshSigns = if fs.isFile(SIGNS) then serde.decode("json", fs.readFile(SIGNS)) else {}, false
	local function hidden(p) -- inside a thing the game switches on and off, and off just now
		local a = p.Parent
		while a and a ~= kit.model do
			if string.sub(a.Name, 1, 7) == "Toggle_" and a:GetAttribute("On") == false then return true end
			a = a.Parent
		end
		return false
	end
	local feet = {}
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
		if kind == "wall" and s.X > 3 and s.Y > 4 and p.CFrame.Position.Y - s.Y / 2 < 0.6 and p.CFrame.Position.Y - s.Y / 2 > -1.5 then table.insert(feet, { p.CFrame, s }) end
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
		local s = p.Size
		if c > 1.2 and b > 1.9 and a / b < 7 and math.abs(p.CFrame.UpVector.Y) > 0.9 and s.Y > 1.4 and s.Y < 4 then -- the box under a shop window
			if s.Z > s.X then turn(p, p.CFrame.LookVector, p.CFrame.UpVector, s.Z, s.Y, s.X) end
			local n = near({ 2, 4, 7, 11 }, p.Size.X / p.Size.Y * 2.7)
			local foot, size, cf = nil, p.Size, p.CFrame
			local mw, ms = Models[`town_case_{n}`].pieces[1], Models[`town_case_{n}`].pieces[2]
			foot = kit:box(cf * CF(ms.pos[1] / n * size.X, ms.pos[2] / 2.7 * size.Y, ms.pos[3] / 2.4 * size.Z), V(ms.size[1] / n * size.X, ms.size[2] / 2.7 * size.Y, ms.size[3] / 2.4 * size.Z), "Limestone", "#a09c94", { collide = false, shadow = false })
			wear(foot, `town_case_{n}`, "stone", "slab")
			p.Size = V(mw.size[1] / n * size.X, mw.size[2] / 2.7 * size.Y, mw.size[3] / 2.4 * size.Z)
			p.CFrame = cf * CF(mw.pos[1] / n * size.X, mw.pos[2] / 2.7 * size.Y, mw.pos[3] / 2.4 * size.Z)
			p.CanCollide = false
			if wear(p, `town_case_{n}`, "wood", skin) then count.planks += 1 end
			return
		end
		if b > 1.25 and b / c > 2.4 or (b > 1.9 and c > 1.2) then -- a board wall, a door, the box under a window: boards side by side
			local n = near({ 2, 4, 7 }, b / 0.8)
			local L = near({ 3, 6, 12 }, a / (b / n))
			local x, y = l[1][2], l[3][2]
			if math.abs(y.Y) > 0.98 and c > 0.3 then -- a floor: a thick slab would stand its boards up like steps. The boards are thin and their tops stay where the floor was
				p.CFrame += V(0, (c - 0.3) / 2 - 0.02, 0)
				c = 0.3
			end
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
		if wear(p, `town_block_{L}_{if flat then 3 else 1}`, "stone", "slab") then count.stone += 1 end
	end
	local function tiles(p)
		local cf, s = p.CFrame, p.Size
		local alongZ = math.abs(cf.RightVector.Y) < math.abs(cf.LookVector.Y) -- the slope runs along the part's own z
		local up, row, run, width
		if alongZ then up, run, width = -cf.LookVector, s.Z, s.X else up, run, width = cf.RightVector, s.X, s.Z end
		if up.Y < 0 then up = -up end
		if run > 4.8 or width < 1.4 or s.Y > 0.7 then
			p:SetAttribute("Skin", "roof")
			p.Color = tint(p.Color, "roof", p.CFrame.Position)
			return
		end
		row = cf.UpVector:Cross(up) -- x of the course: y cross z
		p.Size = V(width, math.max(s.Y, 0.34), run)
		p.CFrame = CFr.fromMatrix(cf.Position, row, cf.UpVector, up)
		if wear(p, `town_tiles_{num(near({ 2.4, 4, 6.5, 10, 14, 19 }, width))}`, "tiles", "lichen", "tiles") then count.tiles += 1 end
	end
	-- old props for the scanned ones the old PM chat made, and for photographed twins
	local REAL = { barrel = "real_barrel", crate = "real_crate", bucket = "real_bucket", basket = "real_basket", stool = "real_stool", sack = "real_sack", lamp_post = "town_lamp", lane_tuft_a = "town_weed_a", lane_tuft_b = "town_weed_b", lane_leaves_a = "town_drift_a", lane_leaves_b = "town_drift_b", lane_ivy = "town_ivy", door_shop = "surf_door", bench_street = "surf_bench", real_seat = "surf_bench", flower_box = "town_flowers" }
	local WIDE = { crate = 2.4 / 2.4, basket = 1.5 }
	local groups, parts = {}, {}
	for _, d in kit.model:GetDescendants() do
		if d:IsA("Model") and string.sub(d.Name, 1, 5) == "Prop_" then table.insert(groups, d) elseif d:IsA("BasePart") then table.insert(parts, d) end
	end
	local inProp, seen = {}, {}
	local props, freshProps = if fs.isFile(PROPS) then serde.decode("json", fs.readFile(PROPS)) else {}, false
	for _, n in props do seen[n] = true end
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
				local put = kit:prop(new, cf, nil, k * old.height / Models[new].height * (WIDE[name] or 1) * (if string.sub(name, 1, 9) == "lane_tuft" then 1.05 elseif string.sub(name, 1, 11) == "lane_leaves" then 2.6 else 1) * (if name == "crate" then 0.86 elseif name == "basket" then 0.5 else 1))
				local bloom, was = put:FindFirstChild("bloom_a"), g:FindFirstChild("bloom_a")
				local panel, before = put:FindFirstChild("wood"), g:FindFirstChild("wood")
				if name == "door_shop" and panel and before then panel.Color = tint(before.Color, "paint", before.CFrame.Position) end
				if bloom and was then bloom.Color = rgb(was.Color.R * 1.7, was.Color.G * 1.55, was.Color.B * 1.55) end
				g:Destroy()
				count.props += 1
				continue
			end
		end
		local twin = Models["town_is_" .. name]
		if not twin and old then -- a prop nobody has photographed yet: its name goes on the list, if any of it is plain
			for _, pc in old.pieces do
				if not pc.skin and pc.mat ~= "Neon" and pc.mat ~= "Glass" and not seen[name] then
					seen[name] = true
					table.insert(props, name)
					freshProps = true
				end
			end
		end
		if twin then
			local by = {}
			for _, pc in twin.pieces do by[pc.id] = pc end
			for _, p in g:GetChildren() do
				local pc = p:IsA("BasePart") and by[p.Name]
				if pc then
					p:SetAttribute("Mesh", "town_is_" .. name .. "__" .. pc.id)
					if pc.skin then
						p:SetAttribute("Skin", pc.skin)
						p.Color = if pc.skin == "bits" then small(p.Color, pc.color == "#ffffff", p.CFrame.Position) else tint(p.Color, pc.skin, p.CFrame.Position)
					end
				end
			end
			if name == "inner_rug" then for _, p in g:GetChildren() do if p:IsA("BasePart") then p.CFrame += V(0, 0.1, 0) end end end -- the boards under it are real boards now, and stand up a little
			count.props += 1
		end
	end
	for _, p in parts do
		if not inProp[p] and p.Name == "Pane" and p.Material.Name == "Neon" and p:GetAttribute("Lit") and p.Size.Y > 2 then -- a lit window upstairs is somebody's room: a half curtain drawn across, things on the sill
			local s, at = p.Size, p.CFrame.Position
			local q = hash(at, 7)
			if q < 0.62 then
				local c = kit:box(p.CFrame * CF(0, -s.Y * 0.27, -0.09), V(s.X * 0.99, s.Y * 0.44, 0.09), "Fabric", ({ "#a08058", "#94765a", "#8a7a60" })[math.floor(hash(at, 8) * 3) + 1], { collide = false, shadow = false })
				wear(c, "town_curtain_a", "cloth", "canvas", "cloth")
			end
			if q > 0.4 then kit:prop(({ "town_sill_a", "town_sill_b", "town_sill_c" })[math.floor(hash(at, 9) * 3) + 1], p.CFrame * CF(0, -s.Y / 2 + 0.05, -0.13), nil, s.X / 3) end
		end
		if o.props then continue end -- a place in the wild: only its props and small things, the land is its own
		if o.lane and not inProp[p] and (p.Name == "PuddleBed" or p.Name == "Water") then p:Destroy() continue end
		if inProp[p] or p:GetAttribute("Mesh") or p.Transparency > 0.05 or p.Name == "Pane" or p.Name == "Solid" or p:FindFirstChildOfClass("SurfaceGui") or p:FindFirstChildOfClass("SpecialMesh") or p:FindFirstChildOfClass("CylinderMesh") then continue end
		if not o.lane and (p.Name == "PuddleBed" or p.Name == "Water") then continue end -- bench's pools and their mirror stay when the lane's ground is not this file's (old PM)
		local m, s, at = p.Material.Name, p.Size, p.CFrame.Position
		if o.lane and at.Y < 0.2 and math.abs(at.X) < 101 and at.Z > -34.05 and at.Z < 0 and (m == "Slate" or m == "Limestone" or m == "Cobblestone") and (s.Y > 0.9 or m == "Cobblestone") then -- the old lane: gutters, kerbs, flags, slabs
			p:Destroy()
			count.gone += 1
			continue
		end
		if p.ClassName == "WedgePart" then
			if m == "Plaster" and s.Y > 2 and s.Z > 2 then
				local house = CF(math.floor(at.X / 11), 0, math.floor(at.Z / 20)).Position
				wall(p, "gable", PLASTER[math.floor(hash(house, 4) * #PLASTER) + 1])
			elseif m == "RoofShingles" and s.Y < 1.6 and s.Z < 5 and s.X > 2 then -- the little roof over a bay: a course of real tiles laid on its slope
				local run = math.sqrt(s.Y * s.Y + s.Z * s.Z)
				local q = kit:box(p.CFrame * A(-math.deg(math.atan2(s.Y, s.Z)), 0, 0), V(s.X, 0.34, run + 0.2), "RoofShingles", p.Color, { collide = false })
				tiles(q)
				p.Color = C3.fromHex("#2a231d")
			elseif m == "Brick" and s.Y > 2 and s.Z > 2 then wall(p, "gable", "brick")
			elseif (m == "Slate" or m == "Limestone" or m == "Rock") and s.Y > 1.5 and s.Z > 1.5 and s.X < 26 then wall(p, "gable", "rubble")
			else
				local k = if m == "RoofShingles" or m == "Slate" then "roof" elseif m == "Wood" or m == "WoodPlanks" then "beam" elseif m == "Plaster" then "lime" elseif m == "Brick" then "brick" else "slab"
				p:SetAttribute("Skin", k)
				p.Color = tint(p.Color, k, at)
			end
			continue
		end
		if m == "Fabric" and p.ClassName == "Part" and s.Z < 0.07 and s.Y > 1.8 and s.X < 1.6 then -- a curtain
			p.Size = V(s.X * 1.15, s.Y, 0.16)
			wear(p, if hash(at, 6) > 0.5 then "town_curtain_a" else "town_curtain_b", "cloth", "canvas", "cloth")
			continue
		end
		if p.ClassName ~= "Part" or p.Shape ~= Enum.PartType.Block then continue end
		if m == "Wood" or m == "WoodPlanks" then wood(p)
		elseif m == "RoofShingles" then tiles(p)
		elseif m == "Plaster" or m == "Brick" or m == "Limestone" or m == "Rock" then
			if m == "Rock" and s.X == 24 and s.Z == 26 then -- the terraces far off stop short of the houses on them: sky showed through
				p.Size = V(24, s.Y + 1.6, 26)
				p.CFrame *= CF(0, 0.8, 0)
				s = p.Size
			end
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
		elseif m == "Slate" and s.X * s.Y * s.Z < 60 then stone(p)
		elseif m == "Slate" then
			p:SetAttribute("Skin", "roof")
			p.Color = tint(p.Color, "roof", at)
		end
	end
	-- what is still a bare cylinder, ball or box: the same shape in a real material (art/models/surf_set.mjs)
	local plain = 0
	for _, p in parts do
		if not p.Parent or inProp[p] or p.ClassName ~= "Part" or p:GetAttribute("Mesh") or p:GetAttribute("Skin") or p.Transparency > 0.05 or #p:GetTags() > 0 or p:FindFirstChildOfClass("SurfaceGui") or p:FindFirstChildOfClass("SpecialMesh") then continue end
		local s, m = p.Size, p.Material.Name
		local wood = m == "Wood" or m == "WoodPlanks"
		local c = cell(p)
		if m == "LeafyGrass" and p.Shape == Enum.PartType.Ball and s.X < 6 then c = "moss" end
		if (not c and not wood) or math.max(s.X, s.Y, s.Z) > 34 then continue end
		local model, piece, skin
		if p.Shape == Enum.PartType.Cylinder then
			local d = math.max(s.Y, s.Z)
			if wood and s.X < d * 0.5 then model, piece, skin = "surf_disc", "post", "board"
			elseif wood and d > 0.3 and s.X > d then
				model, piece, skin = `surf_post_{near({ 2, 4, 8, 16 }, s.X / d)}`, "post", "beam"
			elseif c then model, piece = `surf_rod_{c}_{num(near({ 0.3, 1, 3, 9, 30 }, s.X / d))}`, "rod" end
		elseif p.Shape == Enum.PartType.Ball then
			if c then model, piece = `surf_ball_{c}`, "ball" if c == "moss" then skin = "moss" end end
		elseif c then
			local l = axes(p)
			if l[1][1] < 0.12 then continue end
			solid(p)
			turn(p, l[1][2], l[2][2], l[1][1], l[2][1], l[3][1])
			model, piece = `surf_box_{c}_{near({ 1, 3, 9 }, l[1][1] / math.max(math.sqrt(l[2][1] * l[3][1]), 0.05))}`, "box"
		end
		if not model then continue end
		if not Models[model] then missing[model] = true continue end
		if p.Shape ~= Enum.PartType.Block then solid(p) end
		p.Color = if skin then tint(p.Color, skin, p.CFrame.Position) else small(p.Color, OWN[c], p.CFrame.Position)
		p.CanCollide, p.CanQuery, p.CanTouch, p.Reflectance = false, false, false, 0
		p:SetAttribute("Mesh", model .. "__" .. piece)
		p:SetAttribute("Skin", skin or "bits")
		p:AddTag("MeshSwap")
		plain += 1
	end
	print(`  town: {plain} plain cylinders, balls and boxes in real materials`)
	-- painted boards that carry a name: the paint is a photograph too. The land outside is earth
	for _, p in parts do
		if not p.Parent then continue end
		local lettered = p:FindFirstChildOfClass("SurfaceGui")
		if lettered and p.ClassName == "Part" and p.Transparency < 0.05 and lettered.Face == Enum.NormalId.Front and p.Size.Z < 0.4 and (p.Material.Name == "Metal" or p.Material.Name == "SmoothPlastic" or p.Material.Name == "Fabric" or p.Material.Name == "Plastic") then
			-- the writing stays where it is; what it is written on becomes a real plate, or paper that has hung in the rain
			local s, metal = p.Size, p.Material.Name == "Metal"
			local _, _, v = hsv(p.Color)
			local q = kit:box(p.CFrame * CF(0, 0, if metal then 0.02 else -0.06), V(s.X * 1.03, s.Y * 1.03, if metal then 0.1 else 0.13), if metal then "Metal" else "Fabric", p.Color, { collide = false, shadow = false })
			local model = if metal then "surf_plate_a" elseif v < 0.5 then "surf_plate_b" else ({ "surf_paper_a", "surf_paper_b", "surf_paper_c" })[math.floor(hash(p.CFrame.Position, 5) * 3) + 1]
			local before = p.Color
			if wear(q, model, if string.find(model, "plate") then "plate" else "paper", "bits") then
				q.Color = small(before, model ~= "surf_plate_b", p.CFrame.Position)
				p.Transparency = 1
				p.CFrame *= CF(0, 0, if metal then -0.045 else -0.115) -- the letters lie on the paper, not in it
			end
			continue
		end
		-- a sign: a joiner's board with real letters on it (art/models/lane_signs.mjs) in place of a plank with a screen on its face
		local seen = p:GetAttribute("ShowT") or p.Transparency
		local slate = p.Material.Name == "Slate"
		if p:FindFirstChildOfClass("SurfaceGui") and (if slate then p.Size.X > 1.6 and p.Size.Y > 0.3 else seen < 0.05 and p.Size.X > 1.6 and p.Size.Y > 0.7) and (slate or p.Material.Name == "Wood" or p.Material.Name == "Limestone") then
			local text = p:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("TextLabel").Text
			local kind = if slate then "slate" elseif p.Material.Name == "Limestone" then "stone" elseif p.Size.Z < 0.09 and p.Size.Y > 1.9 then "hang" else "board"
			local key = string.sub(string.gsub(string.lower(text), "[^%a]+", "_"), 1, 22) .. "_" .. string.gsub(num(math.round(p.Size.X * 10) / 10) .. "x" .. num(math.round(p.Size.Y * 10) / 10), "[^%w]", "_")
			key = string.gsub(key, "__+", "_") -- two in a row part a model from its piece
			local known = false
			for _, q in signs do if q.key == key then known = true end end
			if not known then
				table.insert(signs, { key = key, text = text, w = p.Size.X, h = p.Size.Y, d = p.Size.Z, kind = kind, light = kind == "hang" and p.Color.R * 0.3 + p.Color.G * 0.59 + p.Color.B * 0.11 > 0.5 })
				freshSigns = true
			end
			if Models["lane_sign_" .. key] then
				local c = p.Color
				local l = c.R * 0.3 + c.G * 0.59 + c.B * 0.11 -- the letters are light, so the board is dark: a cream board becomes ox-blood
				local group = kit:prop("lane_sign_" .. key, p.CFrame, { colors = { paint = if l > 0.5 and kind == "hang" then "#d8bd86" elseif l > 0.5 then "#5a2e26" else "#" .. C3.new(math.min(1, c.R * 0.95), math.min(1, c.G * 0.95), math.min(1, c.B * 0.95)):ToHex() } })
				if p:HasTag("HallName") then kit:tag("HallName", group) end -- its letters come with the Guild's letter (client/HallDoor)
				group.Parent = p.Parent
				if hidden(p) then
					for _, d in group:GetDescendants() do
						if d:IsA("BasePart") then
							d:SetAttribute("ShowT", d.Transparency)
							d.Transparency = 1
						end
					end
				end
				if kind == "stone" or slate then p:FindFirstChildOfClass("SurfaceGui"):Destroy() else p:Destroy() end
				count.signs = (count.signs or 0) + 1
				if kind ~= "stone" and not slate then continue end
			else missing["lane_sign_" .. key] = true end
		end
		if o.props then continue end
		if p:FindFirstChildOfClass("SurfaceGui") and (p.Material.Name == "Wood" or p.Material.Name == "WoodPlanks") and not p:GetAttribute("Skin") then
			p:SetAttribute("Skin", "paint")
			p.Color = tint(p.Color, "paint", p.CFrame.Position)
		elseif p.Material.Name == "Cobblestone" and not p:GetAttribute("Mesh") and p.ClassName == "Part" and p.Size.X * p.Size.Z > 20 then
			p:SetAttribute("Skin", "cobble")
			p.Color = C3.new(0.95, 0.93, 0.9)
		elseif p.Material.Name == "Ground" and p.Size.X > 20 then
			p:SetAttribute("Skin", "mud")
			p.Color = C3.new(0.82, 0.8, 0.78)
		end
	end
	for _, g in kit.model:GetDescendants() do -- unlit panes of the houses far off are dark
		if g:IsA("BasePart") and g.Name == "lit" and g.Material.Name == "Neon" and g:GetAttribute("Mesh") then g.Color = C3.fromHex(({ "#d98c3a", "#c97a2e", "#e3a052", "#b86a2a" })[math.floor(hash(g.CFrame.Position, 5) * 4) + 1]) end
		if g:IsA("BasePart") and g.Name == "glass" and g:GetAttribute("Mesh") and string.find(g:GetAttribute("Mesh"), "lane_home") then g.Color = C3.fromHex("#141a22") end
	end
	-- green at the foot of every wall the street or the yard can see, more in the corners
	if not o.props then
		for _, f in feet do
			local cf, s = f[1], f[2]
			for _, side in { 1, -1 } do
				if side == -1 and s.Z > 2.2 then continue end
				local face = cf * CF(0, -s.Y / 2, -side * (s.Z / 2 + 0.1)) * A(0, if side == 1 then 0 else 180, 0)
				local n = math.max(1, math.floor(s.X / 2.7))
				for i = 1, n do
					local at = face * CF(-s.X / 2 + (i - 0.5) * s.X / n, 0, 0)
					local q = hash(at.Position, 11)
					if q > 0.97 or math.abs(at.Position.X) > 90 or at.Position.Z < -47.5 or at.Position.Z > 1.5 then continue end -- only where the street sees it
					kit:prop(({ "surf_foot_a", "surf_foot_b", "surf_foot_c" })[math.floor(q / 0.97 * 2.999) + 1], CF(0, 0.02 - at.Position.Y, 0) * at, nil, 0.8 + 0.5 * hash(at.Position, 12))
				end
			end
		end
	end
	for _, p in kit.model:GetDescendants() do -- the scanned crate came out of the scanner orange, and new canvas white: weather on both
		if not p:IsA("BasePart") then continue end
		local e = p:GetAttribute("Mesh")
		if e and string.sub(e, 1, 10) == "real_crate" then p.Color = rgb(p.Color.R * 0.7, p.Color.G * 0.86, p.Color.B * 0.92)
		elseif p:GetAttribute("Skin") == "canvas" then
			local m = math.max(p.Color.R, p.Color.G, p.Color.B)
			if m > 0.7 then p.Color = rgb(p.Color.R * 0.7 / m, p.Color.G * 0.68 / m, p.Color.B * 0.64 / m) end
		end
	end
	local shores = {}
	for _, d in kit.model:GetChildren() do if o.lane and string.sub(d.Name, 1, 15) == "Prop_lane_shore" then table.insert(shores, d) end end
	for _, d in shores do d:Destroy() end
	if o.lane then T.lane(kit) end
	if fresh then
		fs.writeFile(WALLS, serde.encode("json", known))
		print(`  town: {#known} wall sizes now in {WALLS}. Run node art/build.mjs, then build this map again`)
	end
	if freshSigns then
		fs.writeFile(SIGNS, serde.encode("json", signs))
		print(`  town: {#signs} signs to letter now in {SIGNS}. Run node art/build.mjs, then build this map again`)
	end
	if freshProps then
		table.sort(props)
		fs.writeFile(PROPS, serde.encode("json", props))
		print(`  town: {#props} props to photograph now in {PROPS}. Run node art/build.mjs, then build this map again`)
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
	kit:box(CF(0, -0.42, -5.2), V(200, 0.2, 11.6), "Ground", "#2a241d", { collide = false, shadow = false }) kit:box(CF(0, -0.42, -31.6), V(200, 0.2, 5.4), "Ground", "#2a241d", { collide = false, shadow = false }) -- nothing shows between two stones but earth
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
