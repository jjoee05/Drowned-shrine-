--!nocheck
-- What gives Lantern Lane its layers and its height. Owner: bench. Models: art/models/lane_rise.mjs. Called once by world/Street.luau. Nothing here can be bumped into: walking stays exactly as it was.
return function(kit, S, Kit)
	local V, CF, A, r, pick = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick
	local NC = { collide = false }
	local function opp(x) return CF(x, 0, -34) * A(0, 180, 0) end
	-- the road: rounded stones on every slab of the old flat road
	for i = 0, 15 do
		for j = 0, 2 do
			kit:prop(pick({ "lane_setts_a", "lane_setts_b" }), CF(-94 + i * 12.5, 0, -26 + j * 5.65) * A(0, pick({ 0, 180 }), 0), { colors = {} })
		end
	end
	-- rooms across the lane, one at each side of our plot: the street goes under them
	kit:prop("lane_bridge", CF(51.5, 17.6, -17) * A(0, 90, 0))
	kit:prop("lane_bridge", CF(-53.5, 18.8, -17) * A(0, -90, 0))
	for _, x in { 51.5, -53.5 } do kit:light(CF(x, 15.6, -17), { color = "#ffc074", brightness = 1.1, range = 24, name = "StreetLight" }) end
	-- balconies on the row the shop looks at
	for _, q in { { 15.6, 11.9, -1.75, 1 }, { -66.6, 11.4, -1.5, 0.92 }, { 71.4, 11.9, -1.75, 1 }, { -22.4, 20.4, -3.2, 0.95 } } do kit:prop("lane_balcony", opp(q[1]) * CF(0, q[2], q[3]), nil, q[4]) end
	for _, q in { { -13.4, 1 }, { 8.1, 0.96 }, { 23.2, 1 }, { 62.9, 1 }, { -59.7, 1 } } do kit:prop("lane_pipe", opp(q[1]) * CF(0, 0, -0.5), nil, q[2]) end
	for _, q in { { opp(-31.2) * CF(0, 0, -0.4), 1.25 }, { opp(23) * CF(0, 0, -0.6), 1.1 }, { CF(46.6, 0, -0.4), 1.4 }, { CF(-47.4, 0, -0.4), 1.3 }, { opp(45) * CF(0, 0, -0.5), 1.2 } } do kit:prop("lane_ivy", q[1], nil, q[2]) end
	-- the hill: terraces held by old walls, crooked houses on every step
	local KIND = { "lane_home_a", "lane_home_b", "lane_home_c", "lane_home_d" }
	local n = 0
	local function home(x, y, z, turn, s)
		n += 1
		kit:prop(KIND[n % 4 + 1], CF(x, y, z) * A(0, turn + r(-9, 9), 0), nil, s)
	end
	local function terrace(z, y, d, x0, x1)
		local w = x1 - x0
		kit:box(CF((x0 + x1) / 2, y / 2 - 1, z - d / 2), V(w, y, d), "Ground", "#46402f", { collide = false, shadow = false })
		kit:box(CF((x0 + x1) / 2, y / 2 - 0.6, z + 0.3), V(w, y + 0.8, 1), "Rock", "#6a665c", { collide = false, shadow = false })
	end
	for _, t in { { -62, 19, 24 } } do -- one step is all that shows over the row; more would only cost
		terrace(t[1], t[2], t[3], -112, 118)
		local x = -104 + r(0, 6)
		while x < 112 do
			local s = 1.15 + r(0, 0.35)
			home(x, t[2] - 1, t[1] - 8, 180, s)
			x += 15 * s + r(1, 9)
		end
	end
	-- behind our plot, clear of the biggest shop
	for _, q in { { 62, 0, 62, 0 }, { 84, 3, 50, 10 }, { 108, 8, 64, 20 }, { 66, 8, 94, 0 }, { 92, 12, 86, 10 }, { 40, 8, 112, 0 }, { 14, 10, 122, 0 }, { -18, 10, 120, 0 }, { -50, 8, 114, 0 }, { -84, 6, 96, -20 }, { -74, 0, 60, -10 }, { 116, 20, 100, 20 }, { 30, 24, 146, 0 }, { -4, 26, 150, 0 }, { -36, 24, 146, 0 }, { 62, 22, 136, 0 }, { -70, 22, 138, -10 } } do
		home(q[1], q[2], q[3], q[4], 1.25 + r(0, 0.4))
		if q[2] > 0 then kit:box(CF(q[1], q[2] / 2 - 0.8, q[3] + 2), V(24, q[2] + 0.4, 26), "Rock", "#5b574c", { collide = false, shadow = false }) end
	end
	-- the Stacks, far off beyond the gate
	kit:prop("lane_stacks", CF(196, 6, -46) * A(0, 40, 0), nil, 1.15)
end
