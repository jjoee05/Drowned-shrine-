--!nonstrict
-- What stands along the ride (pure, loads in Lune). Owner: nights. The same list for the player's screen (client/Missions/oak) and for our own pictures (tools/night_ride_scene).
-- Dress.piece(Ride, lay, i, small) → { { model, cf, scale, far?, lamp? }, ... } in the order they should appear: the ground first.   Dress.thing(Ride, lay, t) → { model, cf, scale }
-- Nothing is sprinkled: trees grow thick up the banks and thin out by the road, bracken fills the shoulder, stones lie where the water left them, and a lantern hangs every sixty studs because somebody lives here.
local Dress = {}
local V3, CF = Vector3.new, CFrame.new
local BIOME = {
	pine = { near = { "pine_mid", "pine_mid", "birch_mid" }, far = { "pine_far" }, low = { "bracken_real_a", "fern_real", "bracken_real_b" } },
	birch = { near = { "birch_mid", "birch_mid", "oak_mid" }, far = { "pine_far", "oak_far" }, low = { "bracken_brown", "bracken_real_b", "bush_brown" } },
	oak = { near = { "oak_mid", "oak_mid", "birch_mid" }, far = { "oak_far", "pine_far" }, low = { "bracken_brown", "fern_real", "bracken_brown" } },
}
Dress.LAMP = { color = "#ffb066", b = 3.2, r = 36 }
local function sit(Ride, lay, s, x, yaw, lean, dy)
	local at, f, r = Ride.at(lay, s, x)
	local up = Vector3.yAxis
	if lean and lean > 0 then
		local a, b = Ride.at(lay, s + 1, x), Ride.at(lay, s - 1, x)
		local c, d = Ride.at(lay, s, x + 1), Ride.at(lay, s, x - 1)
		local n = (c - d):Cross(a - b)
		if n.Y < 0 then n = -n end
		up = up:Lerp(n.Unit, lean).Unit
	end
	local z = V3(math.sin(yaw), 0, math.cos(yaw))
	local xx = up:Cross(z).Unit
	return CFrame.fromMatrix(at + V3(0, dy or 0, 0), xx, up, xx:Cross(up))
end
function Dress.piece(Ride, lay, i, small)
	local p = lay.pieces[i]
	local r = Ride.dice(lay.seed * 31 + i * 977)
	local out = {}
	local L = Ride.L
	local function put(model, s, x, scale, o)
		o = o or {}
		local e = { model = model, cf = sit(Ride, lay, s, x, o.yaw or r(0, 6.28), o.lean or 0, o.dy or -0.1), scale = scale, far = o.far, lamp = o.lamp }
		table.insert(out, e)
		return e
	end
	table.insert(out, { model = `night_run_{p.kind}_{if p.turn < 0 then "l" elseif p.turn > 0 then "r" else "s"}`, cf = Ride.frame(p), scale = 1, ground = true })
	local B = BIOME[p.theme]
	local function open(u) return p.kind == "gap" and u > Ride.LIP - 0.03 and u < Ride.FAR + 0.04 or p.kind == "barn" and u > 0.2 and u < 0.86 or p.kind == "last" and u > 0.86 end
	-- a lantern on a pole, one side then the other
	for n = 0, 1 do
		local u = 0.2 + n * 0.5 + r(-0.04, 0.04)
		local side = if (i + n) % 2 == 0 then 1 else -1
		if not open(u) then
			local s = p.s + u * L
			local _, _, right = Ride.at(lay, s, 0)
			local at = Ride.at(lay, s, side * 15.5)
			local cf = CFrame.fromMatrix(at + V3(0, -0.4, 0), -right * side, Vector3.yAxis) -- its arm reaches over the road
			table.insert(out, { model = "night_pole", cf = cf, scale = 1.15 })
			table.insert(out, { model = "lantern_hang", cf = cf * CF(2.35 * 1.15, 9 * 0.905 * 1.15, 0), scale = 0.9, lamp = true })
		end
	end
	for _, side in { -1, 1 } do
		local n = if small then 4 else 7
		for j = 1, n do -- the first row, right up to the bank
			local u = (j - 0.5 + r(-0.35, 0.35)) / n
			if not open(u) then put(B.near[1 + math.floor(r() * 2.99)], p.s + u * L, side * (26 + 15 * r() ^ 1.3), r(0.75, 1.25), { dy = -0.5 }) end
		end
		n = if small then 3 else 6
		for j = 1, n do -- and what stands behind it, only a shape
			local u = (j - 0.5 + r(-0.3, 0.3)) / n
			if not open(u) then put(B.far[1 + math.floor(r() * (#B.far - 0.01))], p.s + u * L, side * r(46, 72), r(0.95, 1.5), { dy = -1, far = true }) end
		end
		n = if small then 2 else 7
		for j = 1, n do -- what lies on the bank: whole patches of it, end to end, so that no slope is a bare carpet of leaves
			local u = (j - 0.5 + r(-0.3, 0.3)) / n
			if not open(u) then
				local s, x = p.s + u * L, side * (15.5 + 15 * r())
				local _, f = Ride.at(lay, s, x)
				put(({ "night_bank_fern", "night_bank_log", "night_bank_fern", "night_bank_stone" })[1 + math.floor(r() * 3.99)], s, x, r(0.85, 1.25), { lean = 0.97, dy = -0.2, yaw = math.atan2(f.X, f.Z) + math.pi / 2 + r(-0.6, 0.6) + (if r() < 0.5 then math.pi else 0) })
			end
		end
		n = if small then 2 else 7
		for j = 1, n do -- the shoulder: bracken in drifts
			local u = (j - 0.5 + r(-0.4, 0.4)) / n
			if not open(u) then put(B.low[1 + math.floor(r() * 2.99)], p.s + u * L, side * (12.5 + 17 * r() ^ 1.2), r(1, 1.9), { lean = 0.8 }) end
		end
		if not small then
			for _ = 1, 3 do
				local u = r()
				if not open(u) then put(({ "rock_real_a", "rock_real_b", "rock_real_c", "branch_real" })[1 + math.floor(r() * 3.99)], p.s + u * L, side * r(9, 22), r(0.9, 1.9), { lean = 0.9 }) end
			end
		end
	end
	if p.kind == "gap" then -- broken rock at the two edges
		for j = 1, if small then 3 else 6 do
			put("boulder_real_c", p.s + (if j % 2 == 0 then Ride.LIP - 0.012 else Ride.FAR + 0.03) * L, (if j % 4 < 2 then -1 else 1) * r(17, 34), r(1, 1.9), { dy = -1.2 })
		end
	elseif p.kind == "barn" then
		local s = p.s + 63
		local at, _, right = Ride.at(lay, s, 0)
		local cf = CFrame.fromMatrix(at, right, Vector3.yAxis) * CFrame.Angles(math.atan2(-Ride.D, L), 0, 0)
		table.insert(out, 2, { model = "night_barn", cf = cf, scale = 1 })
		for _, z in { 14, -14 } do table.insert(out, { model = "lantern_hang", cf = cf * CF(if z > 0 then 6 else -6, 15.8, z), scale = 1.2, lamp = true }) end
		for j = 1, 5 do table.insert(out, { model = if j % 2 == 0 then "real_crate" else "real_barrel", cf = cf * CF((if j % 2 == 0 then 1 else -1) * r(12.5, 14.5), Ride.bank(13) - 0.4, -20 + j * 7), scale = r(1, 1.3) }) end
	end
	return out
end
local SIZE = { rock = 1.25, barrel = 1.2, crate = 1.5, sack = 1.5, hurdle = 1.15 }
local LOOK = { rock = "boulder_real_c", barrel = "real_barrel", crate = "real_crate", sack = "real_sack", hurdle = "hurdle", sheep = "night_sheep", acorn = "night_acorn", trunk = "log_real", door = "night_barn_door" }
function Dress.thing(Ride, lay, t)
	local at, f, right = Ride.at(lay, t.s, t.x)
	local kind = t.kind
	local model = LOOK[kind]
	local v = t.i * 2.399
	if kind == "acorn" then return { model = model, cf = CF(at + V3(0, t.h + 2.4, 0)), scale = 0.9 } end
	if kind == "pine" then
		local th = Ride.pieceAt(lay, t.s).theme
		return { model = if th == "pine" then "pine_mid" else "birch_mid", cf = CF(at + V3(0, -0.4, 0)) * CFrame.Angles(0, v, 0), scale = 1.05 }
	end
	if kind == "trunk" then -- all the way across, bark and moss and all
		return { model = model, cf = CFrame.fromMatrix(at + V3(0, -0.9, 0), right, Vector3.yAxis), scale = V3(3.5, 1.05, 1.05) }
	end
	if kind == "door" then
		local p = Ride.pieceAt(lay, t.s)
		local mid, _, r2 = Ride.at(lay, p.s + 63, 0)
		local cf = CFrame.fromMatrix(mid, r2, Vector3.yAxis) * CFrame.Angles(math.atan2(-Ride.D, Ride.L), 0, 0)
		return { model = model, cf = cf * (if t.back then CF(0, 0, -23) else CF(0, 0, 23)), scale = 1 }
	end
	if kind == "hurdle" then return { model = model, cf = CFrame.fromMatrix(at + V3(0, -0.1, 0), right, Vector3.yAxis), scale = SIZE.hurdle } end
	return { model = model, cf = CF(at + V3(0, if kind == "rock" then -0.5 else -0.1, 0)) * CFrame.fromMatrix(Vector3.zero, right, Vector3.yAxis) * CFrame.Angles(0, if kind == "sheep" then math.pi + math.sin(v) * 0.5 else v, 0), scale = SIZE[kind] or 1 }
end
return Dress
