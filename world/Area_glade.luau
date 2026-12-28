--!nocheck
-- THE UNICORN'S TRIAL: a silver glade round a moonlit pool; standing stones on the north-west knoll, the poachers' camp behind boulders in the east.
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_glade", 41)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_glade")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local trail, trailAt, trailLen = Land.path(Land.smooth({ { -4, 116 }, { 0, 96 }, { 10, 72 }, { -2, 50 }, { -14, 34 } }, 4))
	local function pool(x, z)
		local a = math.atan2(z + 4, x)
		return math.sqrt((x / 1.35) ^ 2 + (z + 4) ^ 2) + 2.2 * math.sin(a * 3 + 1) + 1.4 * math.sin(a * 5)
	end
	local CAMP, KNOLL = { 74, 14 }, { -56, -50 }
	local function h(x, z)
		local R = math.sqrt(x * x + z * z) + fbm(x, z, 50, 4) * 8
		local p = pool(x, z)
		local y = 2.6 * ss(22, 70, p) + 2 * fbm(x, z, 44, 1) * ss(26, 50, p)
		y = lerp(y, 6.5, ss(34, 17, math.sqrt((x - KNOLL[1]) ^ 2 + (z - KNOLL[2]) ^ 2)))
		y = lerp(y, 2, ss(24, 13, math.sqrt((x - CAMP[1]) ^ 2 + (z - CAMP[2]) ^ 2)))
		y = lerp(y, -3.4, ss(24, 14, p))
		return y + 28 * ss(100, 142, R)
	end
	local land = Land.new(kit, O, {
		xs = Land.lines(-148, 148, 24, -96, 96, 12), zs = Land.lines(-148, 148, 24, -96, 104, 12), h = h,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 28, 6)
			if up < 0.73 then return "Slate", Land.mix("#7a8798", "#667183", 0.5 + n) end
			if pool(x, z) < 21 then return "Sand", Land.mix("#8fa3ad", "#7c93a4", 0.5 + n) end
			if math.sqrt((x - CAMP[1]) ^ 2 + (z - CAMP[2]) ^ 2) < 15 then return "Ground", "#7a6a55" end
			return "Grass", Land.mix("#8fa79c", "#a9b8b4", 0.5 + n)
		end,
	})
	land.pool = pool
	kit:marker("Pool", CF(O + V(0, -0.9, -4)))
	for i = 1, 8 do
		local a = math.rad(i * 45 - 100)
		local b = math.rad(i * 45 - 55)
		local x, z = math.cos(a) * 45, math.sin(a) * 34 - 4
		land.mark("Unicorn" .. i, x, z, math.cos(b) * 45, math.sin(b) * 34 - 4)
	end
	for i, p in { { 66, 6 }, { 72, 28 }, { 62, -34 }, { -74, 22 } } do land.mark("Poacher" .. i, p[1], p[2], 0, 0) end
	for i, p in { { 18, 56 }, { -34, 52 }, { -66, 4 }, { -40, -36 }, { 14, -52 }, { 54, -10 } } do land.mark("Hide" .. i, p[1], p[2], 0, -4) end
	land.mark("Exit", 10, 98, 0, 40)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ 0, 5, -4, 7 })[i], ({ 91, 90, 95, 94 })[i], 0, 0) end
	for i, p in { { -30, 78 }, { 40, 70 }, { 80, 44 }, { 84, -30 }, { 30, -78 }, { -22, -76 }, { -84, -26 }, { -78, 44 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	kit:box(CF(O + V(0, -0.95, -4)), V(76, 0.1, 58), "Glass", "#6fa6c4", { trans = 0.45, refl = 0.25, collide = false, shadow = false })
	Set.lanternPole(kit, land.at(10, 98, 200), { shadow = true })
	Set.ringWall(kit, O, 0, 0, 106, 106, -8, 60, 20)
	Set.walk(kit, land, trailAt, 0.05, 0.97, "glade path")
	return Set.finish(kit, "Area_glade")
end
