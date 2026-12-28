--!nocheck
-- THE FALLING OAK: an amber autumn clearing around one colossal ancient oak on a rise. You arrive in the south, looking north (−Z).
-- Toggles: OakTop (everything above the saw line; pivot it about marker Hinge towards −X, between FallL and FallR), OakStump (stays),
--   OakNotch (StartHidden: pale cut faces shown once the notch is cut), OakStumpTop (StartHidden: the ringed cut face shown after the fall).
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_oak", 11)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_oak")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local OX, OZ = 0, -8
	local trail, trailAt = Land.path(Land.smooth({ { 2, 112 }, { 0, 92 }, { -10, 70 }, { 4, 48 }, { 16, 26 }, { 12, 6 } }, 4))
	local function h(x, z)
		local r = math.sqrt((x - OX) ^ 2 + (z - OZ) ^ 2)
		local R = math.sqrt(x * x + z * z) + fbm(x, z, 60, 4) * 8
		local y = 10 * ss(44, 10, r) + 1.7 * fbm(x, z, 42, 1) * ss(9, 34, r)
		y += 30 * ss(98, 146, R) + 7 * ss(100, 130, R) * fbm(x, z, 30, 2)
		-- the lane where the tree must fall: a worn shallow trough to the west
		local lane = ss(20, 9, math.abs(z - OZ)) * ss(-12, -26, x) * ss(-104, -90, x)
		y = lerp(y, y * 0.55 - 0.9, lane)
		-- the pond
		local p = math.sqrt(((x - 58) / 1.25) ^ 2 + (z - 40) ^ 2)
		y = lerp(y, -3.6, ss(18, 7, p))
		-- the woodcutter's camp and the ruined cottage stand level
		y = lerp(y, 0.6, ss(17, 9, math.sqrt((x + 36) ^ 2 + (z - 50) ^ 2)))
		y = lerp(y, 1.6, ss(20, 12, math.sqrt((x - 56) ^ 2 + (z + 46) ^ 2)))
		local d = trail(x, z)
		return y - 0.45 * ss(6, 2, d)
	end
	local land = Land.new(kit, O, {
		xs = Land.lines(-152, 152, 24, -92, 92, 11.5), zs = Land.lines(-152, 152, 24, -92, 104, 11.5), h = h,
		paint = function(x, y, z, up)
			local r = math.sqrt((x - OX) ^ 2 + (z - OZ) ^ 2)
			local n = fbm(x, z, 30, 6)
			if up < 0.72 then return "Slate", Land.mix("#5f6567", "#75705f", n) end
			if math.sqrt(((x - 58) / 1.25) ^ 2 + (z - 40) ^ 2) < 13 then return "Mud", "#5b5540" end
			if r < 36 + 8 * n then return "LeafyGrass", Land.mix("#a8702f", "#8a6a35", 0.5 + n) end
			return "Grass", Land.mix("#5f7a45", "#86803f", 0.35 + n)
		end,
	})
	kit:marker("Oak", CF(O.X + OX, O.Y + 10, O.Z + OZ))
	kit:marker("Notch", Kit.look(O + V(-13, land.y(-13, OZ), OZ), O + V(0, land.y(-13, OZ), OZ)))
	kit:marker("BackCut", Kit.look(O + V(13, land.y(13, OZ), OZ), O + V(0, land.y(13, OZ), OZ)))
	kit:marker("Hinge", CF(O + V(-5, 15, OZ)))
	land.mark("FallL", -52, OZ + 19, OX, OZ)
	land.mark("FallR", -52, OZ - 19, OX, OZ)
	for i, p in { { -19, 14 }, { 20, 12 }, { 22, -26 }, { -20, -30 } } do land.mark("Wight" .. i, p[1], p[2], 0, 40) end
	land.mark("Exit", 9, 96, 0, 60)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ -3, 2, -7, 5 })[i], ({ 90, 90, 94, 94 })[i], -4, 40) end
	for i, p in { { -48, 60 }, { 46, 58 }, { 72, 26 }, { 62, -34 }, { 20, -66 }, { -40, -62 }, { -78, 28 }, { 34, 8 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	Set.lanternPole(kit, land.at(9, 96, 200), { shadow = true })
	Set.ringWall(kit, O, 0, 0, 108, 108, -8, 70, 20)
	Set.walk(kit, land, trailAt, 0.05, 0.97, "oak path")
	return Set.finish(kit, "Area_oak")
end
