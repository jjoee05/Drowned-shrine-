--!nocheck
-- Where the wear lies on Lantern Lane. Owner: bench. Models: art/models/lane_wear.mjs. It lies where it would: grass where nobody treads, leaves where the water left them, broken plaster low on the damp
-- walls with its rubble under it, bills where the Watch does not look. Nothing collides, nothing casts a shadow worth paying for.
return function(kit, S, Kit)
	local V, CF, A, r, pick, R = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick, kit.R
	local function opp(x) return CF(x, 0, -34) * A(0, 180, 0) end
	-- foot of the walls and the seams of the kerbs
	local function busy(x, z) -- the cart, the paper stand and the mouths of doors are trodden bare
		return z > -14 and x > -31 and x < 24 and (z > -9.2 or math.abs(x) < 9)
	end
	for i = 1, 58 do
		local x, side = r(-92, 86), i % 4
		local z = if side == 0 then -33.65 elseif side == 1 then -30.95 elseif side == 2 then -9.4 else -0.55
		if side == 3 and x > -46 and x < 45 then x = if x < 0 then x - 46 else x + 45 end
		if not busy(x, z) and math.abs(x) < 95 then
			kit:prop(if R() < 0.3 then "lane_moss" else pick({ "lane_tuft_a", "lane_tuft_b" }), CF(x, 0.03, z) * A(0, r(0, 360), 0), nil, 0.7 + R() * 0.7)
		end
	end
	-- leaves: in both gutters, against the kerbs, and drifted round the puddles
	for i = 1, 34 do
		local x = r(-88, 84)
		local z = if i % 3 == 0 then -10.9 + r(-0.3, 0.3) elseif i % 3 == 1 then -29.4 + r(-0.3, 0.3) else r(-27, -12.5)
		local y = if i % 3 == 2 then 0.015 else -0.1
		kit:prop(pick({ "town_drift_a", "town_drift_b" }) --[[ real leaves from photographs (art/models/town_ground.mjs, old PM chat) in place of the flat flakes ]], CF(x, y, z) * A(0, if i % 3 == 2 then r(0, 360) else pick({ 0, 180 }) + r(-8, 8), 0), nil, 0.7 + R() * 0.55)
	end
	for _, q in { { 50, -17 }, { -44, -31.8 }, { 12, -4.4 }, { -70, -20 }, { 66, -15.4 } } do kit:prop("lane_straw", CF(q[1], 0.03, q[2]) * A(0, r(0, 360), 0), nil, 1.2) end
	-- plaster: { house middle, x along it, height, how far the wall stands out, which patch, size }
	for _, q in {
		{ -83, 0.2, 13.4, -1.55, "a", 1 }, { -66.6, 3.2, 12.6, -1.35, "b", 0.8 }, { -48.7, -8.6, 13.6, -1.95, "c", 0.9 }, { -48.7, 2.7, 22.2, -3.15, "b", 0.8 }, { -22.4, 0, 13.4, -1.85, "b", 0.9 },
		{ -2.6, -3.4, 13.4, -2.05, "a", 0.95 }, { -2.6, 3.6, 22.6, -3.25, "c", 0.8 }, { 15.6, -5.6, 14.6, -1.55, "b", 0.8 }, { 54.2, 2.9, 13.2, -1.65, "a", 0.9 }, { 71.4, 0, 13.6, -1.55, "b", 0.95 },
	} do kit:prop("lane_patch_" .. q[5], opp(q[1]) * CF(q[2], q[3], q[4]) * A(0, 0, r(-6, 6)), nil, q[6]) end
	for _, q in { { 57.4, 12.2, 5, "a", 1.5 }, { 57.4, 12.2, 15, "b", 1.4 }, { -58, -11.8, 6, "b", 1.6 }, { -58, -11.8, 16.5, "a", 1.3 } } do -- the blind gables that look at our plot
		local s = if q[2] > 0 then -1 else 1
		local x = q[1] - s * -q[2] * -1
		local wall = CF(q[1] + (if s < 0 then -12.25 else 11.85), q[3], 5.5) * A(0, if s < 0 then 90 else -90, 0)
		kit:prop("lane_patch_" .. q[4], wall, nil, q[5])
		kit:prop("lane_crack", wall * CF(2.4, 0.6, 0), nil, 1.2)
		if q[3] < 8 then kit:prop("lane_rubble", CF(wall.X + s * 0.7, 0, 5.5) * A(0, 90, 0), nil, 1.5) end
	end
	for _, q in { { -83, -8.3, 11.9 }, { -48.7, 0, 20.2 }, { -22.4, 7.6, 19.6 }, { -2.6, 9.6, 20.6 }, { 15.6, 6.4, 19.7 }, { 54.2, -7.4, 19 } } do kit:prop("lane_tie", opp(q[1]) * CF(q[2], q[3], -2.1) * A(0, 0, r(-12, 12)), nil, 1.05) end
	-- gutters along the little roofs of the bays, where the eye is
	for _, q in { { -83, -3.2, 10.5 }, { -66.6, 2.4, 7.4 }, { -22.4, 3.2, 9.6 }, { -2.6, -6.4, 7.6 }, { -2.6, 7, 6.6 }, { 15.6, -2.6, 8 }, { 54.2, -3, 9.4 }, { 71.4, 2.6, 9.4 } } do
		kit:prop("lane_gutter", opp(q[1]) * CF(q[2], 8.62, -3.0) * A(0, 0, r(-0.7, 0.7)), nil, 0.98 * q[3] / 10)
	end
	-- bills
	for _, q in { { opp(-34.6) * CF(-3.2, 5.6, 9) * A(0, -90, 0), 1.1 }, { opp(23.3) * CF(0.35, 5.6, 2.4) * A(0, 90, 0), 1 }, { CF(45.15, 5.4, 3.2) * A(0, 90, 0), 1.25 }, { CF(-93.4, 5.4, -1.2), 1 } } do kit:prop("lane_bills", q[1], nil, q[2]) end
	for _, q in { { -73.4, 4.6 }, { -59.4, 5 }, { 7.6, 5.4 }, { 62.2, 4.8 } } do kit:prop("lane_crack", opp(q[1]) * CF(0, q[2], -0.12), nil, 1) end
end
