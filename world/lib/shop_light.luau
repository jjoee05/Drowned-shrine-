-- THE LIGHT IN THE ROOMS. Owner: third chat (talk/rooms.md). Jamie, 29 Dec 20:38: "Your room does not look realistic enough, I think it's the lighting".
-- What was wrong: a Roblox lamp lights what it can see and nothing else. In a real room half of what you see is light that has already come off the floor, the walls and the ceiling; without it every shadow is black
-- and every lamp is a hole in the dark. And every lamp was one and the same orange, with nothing cool to set it off.
-- What this does, once a room is built:
--   first light    each lamp keeps its place; its colour is its own (tallow 1,900 K to oil behind glass 2,400 K), its reach that of a real one
--   second light   where a lamp strikes the floor, that patch lights the room in turn, upward, in the colour of the floor; the ceiling and walls give the rest back, downward, wide and weak (no shadows: it comes from everywhere)
--   the sky        every window lets in a little of the evening, blue against the lamps; one window in the workshop and one in the hall let the moon through, and its bars fall on the floor
-- All of them carry the attribute Planned, so Shared/LightPlan leaves them as they are. Second light is made of SpotLights: client/Windows gives shadows to the nearest PointLights only, and these must have none.
local L = {}
local OIL, TALLOW = { 255, 202, 148 }, { 255, 176, 112 }
local function mixHex(a, b, k) local s = "#" for i = 1, 3 do s ..= string.format("%02x", math.clamp(math.floor(a[i] + (b[i] - a[i]) * k + 0.5), 0, 255)) end return s end
local function hash(x, y, z) local v = math.sin(x * 12.9898 + y * 78.233 + z * 37.719) * 43758.5453 return v - math.floor(v) end
-- name, x0, x1, y0, y1, z0, z1, what the floor gives back, what the ceiling and walls give back, how much of it (pale walls much, bare stone little)
function L.rooms(One, step)
	local LOW, UP = One.CELLAR, One.UP
	return {
		{ "front", -14.5, 14.5, 0, 13.2, 1, 24.2, "#dc9a6c", "#ffd6b0", 1 }, { "work", -14.5, 14.5, 0, 12, 24.6, 45.8, "#d8a882", "#f0b896", 0.85 },
		{ "hall", 15.3, 43.6, 0, if step >= 6 then 43 else 14.6, 3.2, 45.8, "#d8986a", "#f0c09a", 0.85 }, { "vault", -14.5, -0.3, LOW, LOW + 11.6, 6.8, 24.4, "#e0b896", "#e8c8a8", 1.35 },
		{ "well", 0.8, 14.5, LOW, -0.7, 11.8, 24.4, "#e0b896", "#e0bc9c", 0.7 }, { "up", -14.5, 14.5, UP, UP + 9.4, -1.2, 24.4, "#dc9a6c", "#ffd6b0", 1 },
	}
end
-- the lamps as tools/light/fit.py worked them out: art/light/<Map>.json
local function fitted(name)
	local fs, serde = require("@lune/fs"), require("@lune/serde")
	local f = "art/light/" .. name .. ".json"
	return if fs.isFile(f) then serde.decode("json", fs.readFile(f)) else nil
end
function L.fit(kit)
	local F = fitted(kit.model.Name)
	if not F then return false end
	local Color3, V3 = require("@lune/roblox").Color3, kit.V
	for _, d in kit.model:GetDescendants() do
		if d:IsA("PointLight") and (d.Parent.Name == "Light" or d.Parent.Name == "HearthFire") then
			local at = d.Parent.CFrame.Position
			for _, e in F.lamps do
				if (V3(e.p[1], e.p[2], e.p[3]) - at).Magnitude < 0.12 then
					d.Brightness, d.Range, d.Color = e.b, e.r, Color3.fromHex("#" .. e.k)
					d:SetAttribute("Planned", true) d:SetAttribute("Dimmed", true) -- fitted as they are: LightPlan must not dim them again
				end
			end
		elseif d:IsA("Light") and d.Parent.Name == "Coals" then d:SetAttribute("Planned", true) end
	end
	local old = kit.cur
	kit.cur = kit.model
	for _, e in F.wax or {} do -- candles: named Light and close to their flames, so client/Flames makes them flicker
		local _, l = kit:light(kit.CF(e.p[1], e.p[2], e.p[3]), { color = "#" .. e.k, brightness = e.b, range = e.r })
		l:SetAttribute("Planned", true) l:SetAttribute("Dimmed", true) l:SetAttribute("Wax", true)
	end
	for _, e in F.fill do
		local _, l = kit:light(kit.CF(e.p[1], e.p[2], e.p[3]), { color = "#" .. e.k, brightness = e.b, range = e.r, shadow = false, name = "Fill" })
		l:SetAttribute("Planned", true) l:SetAttribute("Dimmed", true)
	end
	kit.cur = old
	return true
end
-- last of all: a part that lies in a corner no lamp explains is painted a little darker, one by the fire a little lighter (each part has its own tint, so this costs nothing)
function L.tint(kit)
	local F = fitted(kit.model.Name)
	if not F then return end
	local Color3 = require("@lune/roblox").Color3
	for _, p in kit.model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.5 and p.Material.Name ~= "Neon" then
			local c = p.CFrame.Position
			local function r(v) local q = math.floor((v + 1e-6) * 10 + 0.5) / 10 return string.format("%.1f", if q == 0 then 0 else q) end
			local k = F.tint[(p:GetAttribute("Mesh") or "") .. "|" .. r(c.X) .. "," .. r(c.Y) .. "," .. r(c.Z)]
			if k then
				k = k ^ (1 / 2.2)
				p.Color = Color3.new(math.min(1, p.Color.R * k), math.min(1, p.Color.G * k), math.min(1, p.Color.B * k))
			end
		end
	end
end
-- the evening outside, one real light with shadows at each big window: the leading draws its bars on the floor, and there is something cool in the picture for the lamps to be warm against
function L.evening(kit, step)
	local V, old = kit.V, kit.cur
	kit.cur = kit.model
	local function put(from, to, b, r, a)
		local _, l = kit:light(kit.look(V(table.unpack(from)), V(table.unpack(to))), { kind = "Spot", face = "Front", color = "#8fa9f0", brightness = b, range = r, angle = a, shadow = true, name = "Evening" })
		l:SetAttribute("Planned", true)
	end
	put({ 7.5, 9.6, -7 }, { 2.5, 1.5, 10 }, 4, 38, 70) -- the front window, on to the floor before the counter
	if step >= 2 then put({ 7.6, 11, 52 }, { 2.5, 0, 38 }, 3.2, 34, 60) end -- the workshop's
	if step >= 3 then
		put({ 32, 16, 53.5 }, { 28, 0, 34 }, 3.4, 42, 56)
		put({ 51, 15, 17 }, { 33, 0, 20 }, 3, 38, 60)
	end
	if step >= 5 then put({ 2.5, 29, 31 }, { -2.5, 13.8, 14 }, 3.2, 36, 60) end
	kit.cur = old
end
function L.apply(kit, One, step)
	local V, CF, A = kit.V, kit.CF, kit.A
	local Color3 = require("@lune/roblox").Color3
	local list = {}
	for _, d in kit.model:GetDescendants() do
		if d:IsA("PointLight") and (d.Parent.Name == "Light" or d.Parent.Name == "HearthFire") then table.insert(list, d) end
	end
	-- a lamp stands inside its own lantern: the cage would throw a great black blot on every wall
	for _, l in list do
		local at = l.Parent.CFrame.Position
		for _, d in kit.model:GetDescendants() do if d:IsA("BasePart") and d.CastShadow and math.max(d.Size.X, d.Size.Y, d.Size.Z) < 3.2 and (d.CFrame.Position - at).Magnitude < 1.7 then d.CastShadow = false end end
	end
	if L.fit(kit) then L.evening(kit, step) return end -- what follows is only for a map that has not been fitted yet
	local function put(cf, face, col, bri, range, angle, shadow)
		local _, l = kit:light(cf, { kind = "Spot", face = face, color = col, brightness = bri, range = range, angle = angle, shadow = shadow, name = "Bounce" })
		l:SetAttribute("Planned", true)
	end
	for _, d in kit.model:GetDescendants() do if d:IsA("Light") and d.Parent.Name == "Coals" then d:SetAttribute("Planned", true) end end
	local old = kit.cur
	for _, room in L.rooms(One, step) do
		local _, x0, x1, y0, y1, z0, z1, floorCol, wallCol, much = table.unpack(room)
		local here, sum = {}, 0
		for _, l in list do
			local p = l.Parent.CFrame.Position
			if p.X >= x0 and p.X <= x1 and p.Y >= y0 and p.Y <= y1 and p.Z >= z0 and p.Z <= z1 then
				local hex = string.lower(l.Color:ToHex())
				local fire = hex == "ff8a3a"
				local k = hash(p.X, p.Y, p.Z)
				if not fire then l.Color = Color3.fromHex(mixHex(TALLOW, OIL, k)) else l.Color = Color3.fromHex("#ff9150") end
				l.Brightness = l.Brightness * (if fire then 1.05 else 1.5 * (0.9 + 0.2 * k))
				l.Range = l.Range * (if fire then 1.05 else 1.12)
				l:SetAttribute("Planned", true)
				sum += l.Brightness * l.Range / 24
				table.insert(here, { l = l, p = p, b = l.Brightness, fire = fire })
			end
		end
		if #here > 0 then
			kit.cur = here[1].l.Parent.Parent
			table.sort(here, function(a, b) return a.b * a.l.Range > b.b * b.l.Range end)
			local used, h = {}, math.min(y1 - y0, 15)
			for _, q in here do
				local near = false
				for _, u in used do if math.sqrt((u.X - q.p.X) ^ 2 + (u.Z - q.p.Z) ^ 2) < 6 then near = true end end
				if near or #used >= 5 then continue end
				table.insert(used, q.p)
				local x, z = math.clamp(q.p.X, x0 + 2, x1 - 2), math.clamp(q.p.Z - (if q.fire then 2.2 else 0), z0 + 2, z1 - 2)
				local base = if q.p.Y - y0 > 16 then q.p.Y - 14 else y0 -- in the tall hall, light from the galleries
				put(CF(x, base + 0.5, z), "Top", if q.fire then "#e08a58" else floorCol, math.min(0.62, 0.3 * q.b) * much, h + 7, 178, false)
			end
			local area = (x1 - x0) * (z1 - z0) / 670
			local e = math.min(0.6, 0.17 * sum / area ^ 0.7) * much
			local n = if z1 - z0 > 30 then 3 elseif x1 - x0 > 20 then 2 else 1
			for i = 1, n do
				local k = (i - 0.5) / n
				local at = if n == 3 then V((x0 + x1) / 2, math.min(y1, y0 + 14.6) - 0.7, z0 + (z1 - z0) * k) else V(x0 + (x1 - x0) * k, y1 - 0.7, (z0 + z1) / 2)
				put(kit.CF(at.X, at.Y, at.Z), "Bottom", wallCol, e, h + 11, 178, false)
			end
		end
	end
	-- behind the counter, where the shopkeeper stands: the shelves give back what the lamp over the till throws on them
	kit.cur = kit.model put(CF(1, 3.2, 21.6), "Front", "#f0b88c", 0.3, 13, 150, false)
	-- the evening at the windows: S.leaded remembers where it put them (its back is the room)
	local wins = { { cf = CF(5, 2.8, 1.4), w = 11, h = 7.8, group = kit.model } } -- the front's own window
	for _, w in kit.wins or {} do table.insert(wins, w) end
	local rooms = L.rooms(One, step)
	for _, w in wins do
		local p, inside = (w.cf * CF(0, w.h * 0.5, 2)).Position, false
		for _, q in rooms do if p.X > q[2] and p.X < q[3] and p.Y > q[4] and p.Y < q[5] and p.Z > q[6] and p.Z < q[7] then inside = true end end
		if inside and (w.group == kit.model or w.group.Parent) then kit.cur = w.group put(w.cf * CF(0, w.h * 0.55, 0.9), "Back", "#8ea6e4", 0.62, 9 + w.w * 0.6 + w.h * 0.3, 160, false) end
	end
	kit.cur = kit.model
	if step >= 2 then put(kit.look(V(8.8, 14.5, 56), V(3.4, 0, 37)), "Front", "#a9bdf2", 1.5, 40, 34, true) end
	if step >= 3 then put(kit.look(V(57, 20, 13), V(34, 0, 17.5)), "Front", "#a9bdf2", 1.5, 48, 34, true) end
	kit.cur = old
end
return L
