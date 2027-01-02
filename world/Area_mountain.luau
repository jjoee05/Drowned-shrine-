--!nocheck
-- THE DRAGON. Burnt farm (south, y=0) → snow pass climbing 40 studs → crystal cave → open caldera (floor y=40, centre z −148, radius 74) → lair at its north end. Owner: dragon.
-- Dressing: lib/mountain_dress.luau. Extra markers: Pen Cart Trough Look Butt1-4 Rod1-4; groups BallistaTop1-2 turn about marker * CF(0, 4.4, -4).
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_mountain", 71)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local O = Kit.offset("Area_mountain")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local AZ, AR, FLOOR = -148, 74, 40
	local ROUTE = Land.smooth({ { 0, 250, 0 }, { 0, 226, 0 }, { -6, 186, 0 }, { 14, 136, 1 }, { -20, 100, 12 }, { 20, 64, 24 }, { -10, 32, 35 }, { 0, 8, 40 }, { 10, -18, 41 }, { -6, -46, 41 }, { 0, -72, FLOOR }, { 0, -260, FLOOR } }, 6)
	local near, at, len = Land.path(ROUTE)
	-- distance outside the play space (negative inside)
	local function outside(x, z)
		local d = near(x, z)
		local farm = (math.sqrt((x / 1.3) ^ 2 + (z - 186) ^ 2) - 56)
		local pass = d - (z < 12 and z > -64 and 9.5 or 10.5)
		local arena = math.sqrt(x * x + (z - AZ) ^ 2) - AR
		local lair = math.sqrt((x / 1.2) ^ 2 + (z + 236) ^ 2) - 27
		return math.min(farm, pass, arena, lair)
	end
	local function h(x, z)
		local _, py = near(x, z)
		local e = outside(x, z) + 2.4 * fbm(x, z, 16, 3)
		if z > 150 then py = 0 elseif z < -74 then py = FLOOR end
		local y = py + 0.9 * fbm(x, z, 22, 1)
		local wall = z < -60 and 46 or z > 124 and 26 or 34
		if e > 0 then y += wall * ss(0, 13, e) * (1 + 0.28 * Land.n(x, z, 24, 5)) + 6 * ss(12, 30, e) + (if z > 6 and z < 132 then 9 * ss(9, 24, e) * Land.n(x, z, 15, 8) else 0) end -- over the pass the crest is broken
		return y
	end
	require("./lib/ground").real(kit, O, function(x, z) return (near(x, z)) end) -- photographed ground, real plants, rocks and trees
	local land = Land.new(kit, O, {
		xs = Land.lines(-112, 112, 15.5, -40, 40, 11.4), zs = Land.lines(-282, 256, 13.6), h = h, jit = 0.2, thick = 3,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 26, 6)
			if outside(x, z) > 27 then return nil end
			if z > 132 then
				local lie = 0 -- the lie of the hill, not of one facet: single dark shards lay all over the rock face
				for a = 0, 5 do
					local px, pz = x + math.cos(a * 1.047) * 9, z + math.sin(a * 1.047) * 9
					local gx, gz = h(px + 4, pz) - h(px - 4, pz), h(px, pz + 4) - h(px, pz - 4)
					lie += 8 / math.sqrt(64 + gx * gx + gz * gz) / 6
				end
				if lie < 0.8 or up < 0.5 then return "Slate", Land.mix("#5a5450", "#6b625a", 0.5 + n) end
				return if n > 0.1 then "Ground" else "Grass", Land.mix("#c9bfba", "#e8ddd2", 0.5 + n), { skin = "ash" } -- the dragon has been: burnt ground, all of it. A last patch of meadow lay there with hard edges, brown, and the signpost stood on it
			elseif z > 17 then -- no snow blows in under the roof
				-- the lie of the hill, not of one facet: that left angular holes in the snow and in the rock
				local up2 = 0
				for a = 0, 5 do
					local px, pz = x + math.cos(a * 1.047) * 13, z + math.sin(a * 1.047) * 13
					local gx, gz = h(px + 5, pz) - h(px - 5, pz), h(px, pz + 5) - h(px, pz - 5)
					up2 += 10 / math.sqrt(100 + gx * gx + gz * gz) / 6
				end
				local bare = Land.ss(0.8, 0.46, up2 * 0.85 + up * 0.15)
				bare = math.max(bare, Land.ss(0.1, 0.34, Land.fbm(x, z + y * 0.9, 13, 9) + 0.5 * (0.9 - up2)) * Land.ss(5, 11, near(x, z))) -- and bands of it where the wind has stripped the slope
				return if bare > 0.8 then "Slate" else "Snow", Land.mix("#9fafc6", "#8c9cb4", 0.5 + n):Lerp(Kit.hex("#4c5464"), bare)
			elseif z > -66 then return "Slate", Land.mix("#565c72", "#6b6f86", 0.5 + n) end
			if up < 0.7 then return "Basalt", Land.mix("#4d4a50", "#6a6260", 0.5 + n) end
			if outside(x, z) > 1.5 then return "Slate", Land.mix("#6b5f58", "#5a5356", 0.5 + n) end
			return "Ground", Land.mix("#c2b6ac", "#a1979a", 0.5 + n), { skin = "ash" } -- the bowl he lives in: ash and cinder, not a mossy boulder (31 Dec)
		end,
	})
	land.mark("Farm", -6, 190, 14, 136)
	land.mark("Cave", 2, 14, 0, 0)
	for i, t in { 0.13, 0.25, 0.33, 0.41, 0.5, 0.6 } do
		local x, z = at(t)
		local x2, z2 = at(t + 0.03)
		land.mark("Track" .. i, x, z, x2, z2)
	end
	land.mark("Arena", 0, AZ, 0, -80)
	land.mark("Lair", 0, -226, 0, -100)
	for i, p in { { -48, -112 }, { 50, -120 }, { 46, -190 }, { -50, -184 } } do
		local y = land.y(p[1], p[2])
		kit:prop("crag_a", CF(O + V(p[1], y - 1, p[2])) * A(0, i * 60 + 11, 0), nil, 1.36)
		kit:solid(CF(O + V(p[1], y + 15, p[2])) * A(0, i * 60 + 11, 0), V(11, 36, 10))
		kit:marker("Perch" .. i, look(O + V(p[1], y + 34.1, p[2]), O + V(0, y + 34.1, AZ)))
	end
	for i, s in { -1, 1 } do
		local m = land.mark("Ballista" .. i, s * 30, -88, 0, AZ) or land.face(s * 30, -88, 0, AZ)
		local cf = typeof(m) == "CFrame" and m or m.CFrame
		local g = kit:prop("ballista", cf * CF(0, 0, -4), nil, 1)
		kit:group("BallistaTop" .. i, function(top)
			for _, p in g:GetChildren() do if p.Name ~= "base" then p.Parent = top end end
		end)
		kit:solid(cf * CF(0, 2, -4.4), V(4, 4, 3.4))
	end
	for i, p in { { -20, -118 }, { 24, -128 }, { -34, -148 }, { 32, -164 }, { -18, -176 }, { 8, -196 } } do
		land.mark("Rock" .. i, p[1], p[2], 0, -90)
		local cf = land.at(p[1], p[2], kit.r(0, 360), -0.6)
		kit:group("HideRock" .. i, function() -- what you hide behind, until it bursts
			kit:prop(i % 2 == 0 and "crag_b" or "boulder", cf, nil, i % 2 == 0 and 0.78 or 1.5)
			kit:solid(cf * CF(0, 4, 0), V(9, 9, 8))
		end)
	end
	require("./lib/mountain_dress")(kit, land, { O = O, outside = outside, near = near, at = at, AZ = AZ, FLOOR = FLOOR, AR = AR, len = len })
	land.mark("Exit", 12, 230, 0, 150)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ 0, 4, -4, 7 })[i], ({ 223, 223, 227, 226 })[i], -4, 170) end
	for i, p in { { -40, 200 }, { 44, 178 }, { -34, 158 }, { 24, 100 }, { -10, 60 }, { 12, 26 }, { -52, -146 }, { 54, -150 } } do land.mark("Forage" .. i, p[1], p[2], 0, 100) end
	Set.lanternPole(kit, land.at(12, 230, 200), { shadow = true })
	-- keep people off the walls: solids follow the outline where the ground is about 6 studs outside the play space
	local function guard(x, z, x2, z2, y0, y1)
		local mx, mz = (x + x2) / 2, (z + z2) / 2
		if outside(mx, mz) > 3 and outside(x, z) > 2 and outside(x2, z2) > 2 then Set.wall(kit, O, { { x, z }, { x2, z2 } }, y0, y1, 3) end
	end
	local function ring(cz, rx, rz, n, y0, y1)
		for i = 0, n - 1 do
			local a, b = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
			guard(math.cos(a) * rx, cz + math.sin(a) * rz, math.cos(b) * rx, cz + math.sin(b) * rz, y0, y1)
		end
	end
	ring(186, 79, 62, 26, -4, 50)
	ring(AZ, AR + 5, AR + 5, 34, 36, 110)
	ring(-236, 39, 33, 16, 36, 90)
	for _, s in { -1, 1 } do
		local px, pz
		for i = 0, 26 do
			local x, z, y, tx, tz = at(0.2 + i / 26 * 0.42)
			x, z = x - tz * s * 15, z + tx * s * 15
			if px and z > -70 then guard(px, pz, x, z, y - 8, y + 60) end
			px, pz = x, z
		end
	end
	Set.walk(kit, land, at, 0.05, 0.93, "mountain route")
	-- underfoot, where people stand: the cart's own ground (Jamie, 28 Dec 19:42)
	require("./lib/ground").cover(kit, land, { x0 = -20, x1 = 24, z0 = 168, z1 = 238, max = 26, gap = 7.6, focus = { { 1, 224, 12 }, { -4, 184, 12 }, { 14, 184, 7 }, { 0, 205, 8 } }, kind = function(x, z) if (near(x, z)) < 1.5 then return nil end return "mud" end })
	-- behind you, between the two cliffs, lay nothing at all: now the next mountains, far down in the mist
	for _, q in { { -70, 345, 20, 5.2, -34 }, { -18, 372, 140, 6.4, -46 }, { 34, 350, 250, 4.6, -36 }, { 78, 380, 60, 6.8, -44 } } do
		for _, d in kit:prop("crag_a", CF(O + V(q[1], q[5], q[2])) * A(0, q[3], 0), nil, q[4]):GetDescendants() do if d:IsA("BasePart") then d.CastShadow, d.CanCollide = false, false end end
	end
	-- the roof's first block stood in the gap over the pass as a flat pale slab against the sky (seen from the farm): a ridge of real crags before it
	for _, q in { { -17, 12, 35, 2.0 }, { 2, 13, 110, 2.1 }, { 21, 12, 80, 2.2 } } do
		for _, d in kit:prop("crag_a", CF(O + V(q[1], 62, q[2])) * A(0, q[3], 0), nil, q[4]):GetDescendants() do if d:IsA("BasePart") then d.CastShadow, d.CanCollide = false, false end end
	end
	require("./lib/town").real(kit, Kit, { props = true }) -- rope, iron, cloth, boards and stone in photographed materials, as on the forest road
	-- nothing green lives up here: in the pass the cushions on the stones are caps of snow, in the burnt bowl, in the cave and under its roof there are none
	for _, p in kit.model:GetDescendants() do
		local moss = p:IsA("BasePart") and string.match(p:GetAttribute("Mesh") or "", "__moss$")
		if p:IsA("BasePart") and (moss or p:GetAttribute("Skin") == "leaves") then
			local z = p.CFrame.Position.Z - O.Z
			if z < 6 or p.CFrame.UpVector.Y < -0.3 then p:Destroy() elseif moss and z < 20 then p:Destroy() elseif moss and z < 132 then
				p:SetAttribute("Skin", "snow")
				p.Material = Kit.roblox.Enum.Material.Snow
				p.Color = Kit.hex("#dbe2ee")
			end
		end
	end
	require("./lib/shop_lib").finish(kit, { Fabric = "jute", Wood = "beam", WoodPlanks = "plank", Slate = "crag", Grass = "moss", Basalt = "crag" })
	-- a forest floor does not lie on a burnt mountain: of the trodden ground only its stones stay, and under them the ash shows (PM, 2 Jan 05:24 and 06:29: the signpost stood on red leaves on bare rock)
	for _, p in kit.model:GetDescendants() do
		local m = p:IsA("BasePart") and p:GetAttribute("Mesh")
		if m and (string.match(m, "^floor_mud") or string.match(m, "^floor_path")) and not string.match(m, "__stones$") then p:Destroy() end
	end
	-- the teeth are of the roof's own stone: the lichen of a garden boulder does not grow in there
	for _, p in kit.model:GetDescendants() do
		if p:IsA("BasePart") and string.match(p:GetAttribute("Mesh") or "", "^stalagmites") then
			p:SetAttribute("Skin", "crag")
			p.Color = Kit.hex("#5d5b5f")
		end
	end
	-- the cave's roof is plain blocks between the crags: in the same photograph, but in full sun. Seen through the gaps over the mouth they were as white as snow
	for _, p in kit.model:GetDescendants() do
		if p:IsA("BasePart") and not p:GetAttribute("Mesh") and p:GetAttribute("Skin") == "crag" and p.Size.X > 30 then
			p.Color = Kit.roblox.Color3.new(p.Color.R * 0.4, p.Color.G * 0.4, p.Color.B * 0.43)
		end
	end
	-- the crags that line the bowl and the cave stand against rock that is darker than any shadow of theirs: they throw none (half a million triangles less for the lamp to draw). Those out on the floor, that you hide behind, keep theirs
	local arena = kit.markers:FindFirstChild("Arena")
	for _, p in kit.model:GetDescendants() do
		if arena and p:IsA("BasePart") and p.CastShadow and string.match(p:GetAttribute("Mesh") or "", "^cliff_real") then
			local d = (p.CFrame.Position - arena.CFrame.Position) * V(1, 0, 1)
			if p.CFrame.Position.Z - O.Z < 6 and d.Magnitude > 46 then p.CastShadow = false end
		end
	end
	return Set.finish(kit, "Area_mountain")
end
