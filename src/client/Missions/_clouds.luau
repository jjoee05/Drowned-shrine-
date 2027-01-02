--!nonstrict
-- A sea of cloud, from pictures of real light in real vapour (tools/cloud_bake.py) that turn to face you. Owner: nights. (The unicorn's own, Missions/glade, came first and keeps its extras.)
--   local sky = Clouds(C)   sky.sea(eye, height)  every frame you are near it    sky.air(roll) once a frame, after the camera    sky.puff(at, wide, velocity, life, trans)    sky.off()
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS:WaitForChild("Shared").gen.AssetIds)
local V3, CF = Vector3.new, CFrame.new
local clamp, floor = math.clamp, math.floor
local CELL = { { 0, 0 }, { 512, 0 }, { 0, 256 }, { 512, 256 }, { 0, 512 }, { 512, 512 }, { 0, 768 }, { 512, 768 } } -- 1..4 float, 5..7 banks for the sea, 8 a rag of mist
local function dice(seed)
	local s = seed % 2147483646 + 1
	for _ = 1, 3 do s = s * 48271 % 2147483647 end
	return function(a, b)
		s = s * 48271 % 2147483647
		local u = s / 2147483647
		return if a then a + (b - a) * u else u
	end
end
return function(C, o)
	o = o or {}
	local small = C.small
	local SHEET = Ids.images and Ids.images.night_clouds
	local AIR, TINT = Color3.fromHex(o.air or "#34446e"), Color3.fromHex(o.tint or "#ffffff")
	local cards, spare, puffs = {}, {}, {}
	local S: any = { shown = 1 }
	local function card(n, at, wide, p)
		local c = table.remove(spare)
		if not c then
			c = { p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 }) }
			c.g = Instance.new("BillboardGui")
			c.g.LightInfluence, c.g.AlwaysOnTop, c.g.MaxDistance, c.g.ClipsDescendants = 0, false, 2500, false
			c.i = Instance.new("ImageLabel")
			c.i.BackgroundTransparency, c.i.Size, c.i.AnchorPoint, c.i.Position = 1, UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			if SHEET then c.i.Image = "rbxassetid://" .. string.format("%.0f", SHEET) end
			c.i.Parent, c.g.Parent = c.g, c.p
		end
		c.at, c.wide, c.trans = at, wide, p or 0
		c.i.ImageRectOffset, c.i.ImageRectSize = Vector2.new(CELL[n][1], CELL[n][2]), Vector2.new(512, 256)
		c.g.Size = UDim2.fromScale(wide, wide / 2)
		c.p.CFrame = CF(at)
		c.g.Enabled = true
		cards[c] = true
		return c
	end
	local function uncard(c)
		cards[c] = nil
		c.g.Enabled = false
		table.insert(spare, c)
	end
	function S.air(roll)
		local cam = workspace.CurrentCamera
		if not cam then return end
		local eye, turn, now = cam.CFrame.Position, math.deg(roll or 0), C:now()
		for i = #puffs, 1, -1 do
			local q = puffs[i]
			local age = now - q.t
			if age > q.life then
				uncard(q.c)
				table.remove(puffs, i)
			else
				q.c.at = q.p + q.v * age
				q.c.p.CFrame = CF(q.c.at)
				local k = age / q.life
				q.c.trans = 1 - (1 - q.a) * math.sin(math.min(1, k * 1.15) * math.pi) ^ 0.7
			end
		end
		for c in cards do
			local d = (c.at - eye).Magnitude
			local far = clamp((d - 120) / 760, 0, 1) ^ 0.7
			local open = clamp((d - c.wide * 0.16) / (c.wide * 0.34), 0, 1)
			c.i.ImageColor3 = TINT:Lerp(AIR, far * 0.86)
			c.i.ImageTransparency = 1 - (1 - c.trans) * open * (1 - clamp((d - 760) / 240, 0, 1)) * S.shown
			c.i.Rotation = turn
		end
	end
	function S.puff(at, wide, v, life, trans) table.insert(puffs, { c = card(8, at, wide, 1), p = at, v = v, t = C:now(), life = life, a = trans or 0.2 }) end
	local key, laid = nil, {}
	function S.sea(at, height)
		local k0 = floor(at.X / 20) .. "," .. floor(at.Z / 20)
		if k0 ~= key then
			key = k0
			local want = {}
			for L, q in (if small then { { 62, 0, 180, 1 }, { 150, 180, 720, 2.1 } } else { { 40, 0, 150, 1 }, { 80, 150, 340, 1.6 }, { 200, 340, 900, 3.2 } }) do
				local cell, r0, r1, k = q[1], q[2], q[3], q[4]
				local n = math.ceil(r1 / cell)
				local ci, cj = floor(at.X / cell), floor(at.Z / cell)
				for i = ci - n, ci + n do for j = cj - n, cj + n do
					local h = dice((i * 7919 + j * 104729 + L * 31) % 1e6 + 11)
					local x, z = (i + 0.5 + h(-0.42, 0.42)) * cell, (j + 0.5 + h(-0.42, 0.42)) * cell
					local d = V3(x - at.X, 0, z - at.Z).Magnitude
					if d >= r0 and d < r1 then want[L .. "," .. i .. "," .. j] = { x = x, z = z, w = cell * h(2.3, 3.4) + 12, n = floor(h(5, 7.99)), y = h(-3, 5) * k } end
				end end
			end
			local l = {}
			for id, c in laid do if want[id] then l[id] = c else uncard(c) end end
			for id, q in want do l[id] = l[id] or card(q.n, V3(q.x, height - 3 + q.y, q.z), q.w) end
			laid = l
		end
		if not S.floor then S.floor = C:part({ Size = V3(2000, 1, 2000), Color = Color3.fromHex(o.under or "#141d38"), Material = Enum.Material.SmoothPlastic }) end
		S.floor.CFrame = CF(at.X, height - 110, at.Z) -- deep: the clouds stand in it up to their middles, and a floor at their waist cut every one of them along a ruler
		S.floor.Transparency = 1 - S.shown * clamp((at.Y - height - 6) / 14, 0, 1) -- only from above: from inside it is a hard edge
	end
	function S.off()
		for c in cards do uncard(c) end
		laid, key, puffs = {}, nil, {}
		if S.floor then S.floor:Destroy() end
		S.floor = nil
	end
	return S
end
