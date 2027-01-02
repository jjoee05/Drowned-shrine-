--!nocheck
-- Set-dressing helpers for the night areas (owner: wilds).
local Kit = require("./Kit")
local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
local Set = {}
-- mesh prop with non-uniform scale (s = number or Vector3)
function Set.prop(kit, name, cf, s, colors)
	if s == nil or type(s) == "number" then return kit:prop(name, cf, colors and { colors = colors }, s or 1) end
	local g = kit:prop(name, cf, colors and { colors = colors }, 1)
	for _, p in g:GetChildren() do
		if p:IsA("BasePart") then
			local rel = cf:ToObjectSpace(p.CFrame).Position
			p.Size = V(p.Size.X * s.X, p.Size.Y * s.Y, p.Size.Z * s.Z)
			p.CFrame = cf * CF(rel.X * s.X, rel.Y * s.Y, rel.Z * s.Z)
		end
	end
	return g
end
-- upright invisible trunk collider
function Set.trunk(kit, cf, d, h) return kit:post(cf * CF(0, h / 2, 0), d, h, "SmoothPlastic", "#ffffff", { trans = 1, shadow = false, name = "Solid" }) end
-- invisible wall along local points {{x,z},...}
function Set.wall(kit, O, pts, y0, y1, thick)
	for i = 1, #pts - 1 do
		local a, b = V(pts[i][1], (y0 + y1) / 2, pts[i][2]) + O, V(pts[i + 1][1], (y0 + y1) / 2, pts[i + 1][2]) + O
		kit:solid(look((a + b) / 2, b), V(thick or 3, y1 - y0, (b - a).Magnitude + 2))
	end
end
function Set.ringWall(kit, O, cx, cz, rx, rz, y0, y1, n)
	local p = {}
	for i = 0, n do
		local a = i / n * math.pi * 2
		p[i + 1] = { cx + math.cos(a) * rx, cz + math.sin(a) * rz }
	end
	Set.wall(kit, O, p, y0, y1, 4)
end
-- hanging rope / chain between two world points. o: d, sag, n, mat, color, collide
function Set.rope(kit, a, b, o)
	o = o or {}
	local n, sag = o.n or 6, o.sag or 1.5
	local prev = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - V(0, sag * 4 * t * (1 - t), 0)
		kit:cyl(look((prev + p) / 2, p) * A(0, 90, 0), o.d or 0.3, (p - prev).Magnitude + (o.d or 0.3) * 0.5, o.mat or "Fabric", o.color or "#8a6c4e", { shadow = o.shadow == true, collide = false, vary = 0.08 })
		prev = p
	end
end
-- beam between two world points (square section)
function Set.beam(kit, a, b, w, h, mat, color, o)
	return kit:box(look((a + b) / 2, b), V(w, h, (b - a).Magnitude), mat or "Wood", color or "#5d4129", o or { vary = 0.08 })
end
-- lantern hanging from a leaning pole, the light has a visible source. returns the lantern CFrame
function Set.lanternPole(kit, cf, o)
	o = o or {}
	local h = o.h or 9
	if kit.real then -- a real pole: a young tree with its bark on, a branch left for an arm, stones packed round the foot (art/models/night_dress)
		kit:prop("night_pole", cf, nil, h / 9)
		Set.lantern(kit, cf * CF(2.35 * h / 9, h * 0.905, 0), o)
		Set.trunk(kit, cf, 0.8, h)
		return
	end
	kit:post(cf * CF(0, h / 2 - 0.4, 0) * A(1.5, 0, -2), 0.55, h + 0.8, "Wood", "#4d3824", { vary = 0.1 })
	kit:box(cf * CF(0.9, h - 0.3, 0) * A(0, 0, 8), V(2.9, 0.4, 0.4), "Wood", "#5d4129", {})
	kit:box(cf * CF(0.55, h - 1.2, 0) * A(0, 0, 48), V(1.7, 0.28, 0.28), "Wood", "#5d4129", { shadow = false })
	kit:ball(cf * CF(-0.1, 0.1, 0.1), V(1.9, 1, 1.7), "Slate", "#5a5f66", { vary = 0.1 })
	Set.lantern(kit, cf * CF(2.0, h - 0.15, 0), o)
	Set.trunk(kit, cf, 0.8, h)
end
-- props' lantern hung at cf (top of chain) with its light
function Set.lantern(kit, cf, o)
	o = o or {}
	local g = kit:prop("lantern_hang", cf, nil, o.scale or 0.8)
	for _, p in g:GetDescendants() do if p:IsA("BasePart") then p.CastShadow = false end end -- its own cage stood in its own light: a hard black square on the ground under every lamp
	kit:light(cf * CF(0, -2 * (o.scale or 0.8), 0), { color = o.color or "#ffb566", brightness = o.brightness or 1.6, range = o.range or 26, shadow = o.shadow })
end
-- small glowing plants: mushrooms with a faint real light every now and then
function Set.glow(kit, cf, s, o)
	o = o or {}
	kit:prop("mushroom_glow", cf, o.colors and { colors = o.colors } or nil, s or 1)
	if o.light then kit:light(cf * CF(0, 1.2 * (s or 1), 0), { color = o.color or "#5fe0c8", brightness = o.brightness or 0.9, range = o.range or 11 }) end
end
-- scatter props. o: n, tries, region=function(x,z,y,up)->bool, x0,x1,z0,z1, list={{name, sMin, sMax, trunkD?, trunkH?, sink?, lean?, colors?}}, gap, keep (list of {x,z,r})
function Set.scatter(kit, land, o)
	local placed, n, tries = o.placed or {}, 0, 0
	while n < o.n and tries < o.n * 30 do
		tries += 1
		local x, z = kit.r(o.x0, o.x1), kit.r(o.z0, o.z1)
		local ok = true
		local y, up = land.y(x, z)
		if o.region and not o.region(x, z, y, up.Y) then ok = false end
		if ok then
			for _, k in o.keep or {} do
				if (k[1] - x) ^ 2 + (k[2] - z) ^ 2 < k[3] ^ 2 then ok = false break end
			end
		end
		if ok and o.gap then
			for _, k in placed do
				if (k[1] - x) ^ 2 + (k[2] - z) ^ 2 < math.max(o.gap, k[3] or 0) ^ 2 then ok = false break end
			end
		end
		if ok then
			n += 1
			local it = kit.pick(o.list)
			local s = kit.r(it[2], it[3])
			table.insert(placed, { x, z, o.gap })
			local cf = land.lean(x, z, kit.r(0, 360), it.lean or 0.3, -(it.sink or 0.15) * s)
			if it.tilt then cf = cf * A(kit.r(-it.tilt, it.tilt), 0, kit.r(-it.tilt, it.tilt)) end
			local flat = it.colorsPick and kit.pick(it.colorsPick) or it.colors
			local sc = s
			if it.stretch then sc = V(s * kit.r(1 - it.stretch, 1 + it.stretch), s * kit.r(1 - it.stretch * 0.6, 1 + it.stretch * 0.6), s * kit.r(1 - it.stretch, 1 + it.stretch)) end
			local g = Set.prop(kit, it[1], cf, sc, flat)
			if it.trunk then Set.trunk(kit, land.at(x, z), it.trunk * s, it.trunkH or 14) end
			if it.solid then kit:solid(cf * CF(0, it.solid.Y * s / 2, 0), it.solid * s) end
			if o.each then o.each(g, cf, s, x, z, it) end
		end
	end
	return placed
end
-- make a group invisible at the start: code shows it by restoring attributes T (transparency) and C (collide)
function Set.hide(group)
	group:SetAttribute("StartHidden", true)
	for _, p in group:GetDescendants() do
		if p:IsA("BasePart") then
			p:SetAttribute("T", p.Transparency)
			p:SetAttribute("C", p.CanCollide)
			p.Transparency = 1
			p.CanCollide = false
		elseif p:IsA("Light") or p.ClassName == "ParticleEmitter" then
			p.Enabled = false
		end
	end
end
-- climbable ladder: invisible truss + visible crooked timbers. base cf at the foot, wall behind is +Z, you climb looking +Z... height h
function Set.ladder(kit, cf, h, o)
	o = o or {}
	h = math.ceil(h / 2) * 2
	kit:_part("TrussPart", cf * CF(0, h / 2, 0), V(2, h, 2), "Wood", "#5d4129", { trans = 1, shadow = false, name = "Climb" })
	for _, s in { -1, 1 } do
		kit:box(cf * CF(s * 1.25, h / 2 + 0.6, -0.8) * A(0, 0, s * 0.4), V(0.4, h + 2.2, 0.5), "Wood", "#6b4c30", { vary = 0.1, collide = false })
	end
	local n = math.floor(h / 1.5)
	for i = 1, n do
		kit:cyl(cf * CF(0, i * 1.5 - 0.4, -0.95) * A(0, 0, kit.r(-3, 3)), 0.32, 2.7, "Wood", "#8a6540", { vary = 0.14, collide = false, shadow = false })
	end
	for i = 1, 2 do
		kit:box(cf * CF(0, h * (i == 1 and 0.22 or 0.85), -0.35), V(3.1, 0.5, 0.5), "CorrodedMetal", "#5b5048", { collide = false, shadow = false })
	end
end
-- soft irregular ground patches (squashed ellipsoids half sunk into the ground): hides facets, draws paths, moss, leaf litter
function Set.patch(kit, land, x, z, w, d, mat, color, o)
	o = o or {}
	if kit.real and kit.real.patch(kit, land, x, z, w, d, mat, color, o) then return nil end
	return kit:ball(land.lean(x, z, kit.r(0, 180), 1, (o.dy or 0) - 0.06), V(w, o.t or 0.62, d), mat, color, { collide = false, shadow = false, vary = o.vary or 0.06 })
end
-- a trodden path along a Land.path point function. o: from, to, step, w, mat, colors, stones
function Set.trail(kit, land, at, len, o)
	if kit.real then return kit.real.path(kit, land, at, len, o) end
	local s = (o.from or 0) * len
	while s < (o.to or 1) * len do
		local x, z, _, tx, tz = at(s / len)
		local off = kit.r(-0.8, 0.8)
		Set.patch(kit, land, x - tz * off, z + tx * off, (o.w or 7) * kit.r(0.85, 1.25), (o.w or 7) * kit.r(0.85, 1.25), o.mat or "Ground", kit.pick(o.colors), { t = kit.r(0.5, 0.8) })
		if o.stones and kit.R() < o.stones then
			local e = kit.pick({ -1, 1 }) * (o.w or 7) * kit.r(0.42, 0.62)
			kit:prop(kit.pick({ "rock_a", "rock_b", "rock_c" }), land.lean(x - tz * e, z + tx * e, kit.r(0, 360), 0.6, -0.15), nil, kit.r(0.35, 0.8))
		end
		s += (o.step or 4.2) * kit.r(0.8, 1.2)
	end
end
-- build-time check: warns when a route is steeper than a Humanoid should walk (40 degrees)
function Set.walk(kit, land, at, t0, t1, name)
	local worst, wx, wz, px, pz, py = 0, 0, 0, nil, nil, nil
	for i = 0, 160 do
		local x, z = at(t0 + (t1 - t0) * i / 160)
		local y = land.y(x, z)
		if px then
			local run = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
			local a = run > 0.05 and math.deg(math.atan2(math.abs(y - py), run)) or 0
			if a > worst then worst, wx, wz = a, x, z end
		end
		px, pz, py = x, z, y
	end
	print(string.format("  %s: steepest %.0f deg at %.0f, %.0f%s", name, worst, wx, wz, worst > 40 and "  <-- TOO STEEP" or ""))
end
-- count of all BaseParts incl. invisible ones (budget is 4500)
-- the moon's shadow draws every shape a second time. Far from where anybody walks nobody sees it: big things throw one within 55 studs of a mark, low ones (a rock no higher than your knee, half in the ground) within 36, small ones within 24
function Set.thinShade(kit)
	local at, off = {}, 0
	for _, m in kit.markers:GetChildren() do if m:IsA("BasePart") then table.insert(at, m.CFrame.Position) end end
	if #at == 0 then return 0 end
	for _, d in kit.model:GetDescendants() do
		if d:IsA("BasePart") and d.CastShadow then
			local p, s, best, foot = d.CFrame.Position, math.max(d.Size.X, d.Size.Y, d.Size.Z), math.huge, 0
			for _, q in at do local e = (q.X - p.X) ^ 2 + (q.Z - p.Z) ^ 2 if e < best then best, foot = e, q.Y end end
			local up = math.abs(d.CFrame.RightVector.Y) * d.Size.X + math.abs(d.CFrame.UpVector.Y) * d.Size.Y + math.abs(d.CFrame.LookVector.Y) * d.Size.Z
			local high = p.Y - up / 2 - foot > 24 and string.match(d:GetAttribute("Mesh") or "", "^cliff_") -- crags on the rim: their shadow falls on the rock behind them
			if high or math.sqrt(best) > (if s < 3 then 24 elseif up < 3.2 then 36 else 55 + s * 0.35) then
				d.CastShadow = false
				off += 1
			end
		end
	end
	return off
end
function Set.finish(kit, name)
	for _, p in kit.model:GetDescendants() do -- a fir has two sheets of needles, one through the other: one of them throws the shadow, nobody can tell, and the lamps have a tenth less to draw
		if p:IsA("BasePart") and p.CastShadow and string.match(p:GetAttribute("Mesh") or "", "^pine_.*__leaves2$") then p.CastShadow = false end
	end
	-- the signpost one comes home by (server/Stroll, 2 Jan): where the way out begins, its arms the same everywhere. Not where the cart stands for it (the oak)
	if string.match(name, "^Area_%a+$") and name ~= "Area_road" and name ~= "Area_oak" then
		local e = kit.markers:FindFirstChild("Exit")
		local a = kit.markers:FindFirstChild("Arrive1")
		if e and a then
			local at, look = e.CFrame.Position, a.CFrame.Position
			local d = (look - at) * V(1, 0, 1)
			local u = if d.Magnitude > 0.1 then d.Unit else V(0, 0, 1)
			kit:prop("real_signpost", CF(at - V(u.Z, 0, -u.X) * 4.6 - V(0, 0.35, 0)) * A(0, math.deg(math.atan2(u.X, u.Z)) + 70, 0), nil, 0.78) -- beside the lantern that hangs there
		end
	end
	require("./wild_land").flush(kit)
	if string.match(name, "^Area_%a+$") then print(string.format("  %s: %d far shapes throw no shadow", name, Set.thinShade(kit))) end
	local n = 0
	for _, d in kit.model:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	print(string.format("  %s: %d parts in total", name, n))
	return kit.model
end
return Set
