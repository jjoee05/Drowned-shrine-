--!nocheck
-- Stage 2: a painted market cart, a lathe on the pavement and a proper queue. The boarded-up shop watches.
local P = require("./lib/shop_plan")
local S = require("./lib/shop_lib")
local F = require("./lib/shop_front")
return function(Kit)
	S.init(Kit)
	local kit = Kit.new("Shop2", 5)
	local V, CF, A, r, pick, C, NC = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick, S.C, S.NC
	F.tiny(kit, true) F.yard(kit, 15) F.west(kit, -15)
	kit:box(CF(-25, -0.55, 25), V(40, 1, 50), "Ground", "#4a4030")
	-- STAGE 2 IS THE WAGON IN TOWN (talk/09_LADDER.md; old PM chat, 28 Dec). Its let-down flap is the counter: it lies where the market cart's top lay, so the stock and the customer keep their places
	local T = CF(-5.5, 0, -4.57)
	require("./lib/wagon_pitch")(kit, Kit, T, { shafts = false })
	-- (what lies on the counter and on the shelves comes with the wagon: world/lib/wagon_pitch. A second set hung in the air inside it until 30 Dec)
	-- lathe in front of the dead bay window, under its own awning
	kit:prop("cart_awning", CF(5.4, 0.6, -5.2) * A(0, 2, 0), nil, 1.12) for _, x in { -2.75, 2.75 } do for _, z in { -1.3, 1.3 } do kit:post(CF(5.4 + x, (z < 0 and 8.4 or 7.6) / 2, -5.2 + z), 0.16, z < 0 and 8.4 or 7.6, "Wood", "#8f7350", { collide = false }) end end -- the first cart's awning keeps the rain off the lathe
	kit:prop("lathe", CF(5.4, 0, -4.7)) kit:solid(CF(5.4, 1.9, -4.7), V(6.4, 3.8, 2.4))
	kit:prop("barrel_wands", CF(10.4, 0, -4.2)) kit:solid(CF(10.4, 1.4, -4.2), V(1.7, 2.8, 1.7)) kit:prop("lantern_hand", CF(2.7, 3.4, -4.3), nil, 0.7) kit:light(CF(4.4, 6.4, -5.6), { brightness = 0.9, range = 14 })
	for i = 0, 15 do kit:box(CF(5.4 + r(-3.4, 3.4), 0.06, -5.6 + r(-1.6, 1.4)) * A(0, r(0, 180), 0), V(r(0.3, 0.7), 0.05, 0.12), "Wood", "#dcc08c", NC) end
	-- workbench at the yard wall: cores and binding
	kit:prop("workbench", CF(14.8, 0, -2.3) * A(0, 0, 0)) kit:solid(CF(14.8, 1.7, -2.3), V(8, 3.4, 2.9))
	kit:prop("potion_rack", CF(16.4, 3.42, -1.4)) kit:prop("jar_samples", CF(12, 3.42, -1.7)) kit:prop("jar_samples", CF(12.8, 3.42, -1.4), { colors = { glass = "#c9a24a" } }) kit:prop("book_open", CF(14.2, 3.42, -2.7), nil, 1) kit:prop("candle", CF(13.4, 3.42, -1.6)) kit:prop("hourglass", CF(18, 3.42, -2), nil, 0.8)
	kit:light(CF(14, 5.6, -3), { brightness = 1, range = 14 }) S.wallLantern(kit, CF(12.2, 9.5, -0.3), { r = 14, b = 0.8 })
	kit:prop("tool_rack", CF(12.6, 6, -0.35), nil, 0.9) kit:prop("real_bucket", CF(19.8, 0, -2)) kit:prop("real_sack", CF(10.9, 0, -1.6), nil, 0.85)
	-- A-board, queue rope, spare wheel, supplies
	do local at = CF(14.2, 0, -10.6) * A(0, 72, 0) kit:prop("cart_board", at) -- at the end of the rope, facing those who come
		for _, s in { 0, 180 } do for i, w in { "QUEUE HERE", "no hexing", "in line" } do kit:text(at * A(0, s, 0) * CF(0, 0, -0.62) * A(-10.9, 0, 0) * CF(0, 2.85 - i * 0.55, -0.05), V(1.8, i == 1 and 0.33 or 0.4, 0.05), w, { back = "#25292a", color = "#e6dfcb", mat = "Slate", font = "Kalam" }) end end
	end
	for i = 0, 2 do local p = CF(3.4 + i * 4.4, 0, -11.3) kit:post(p * CF(0, 1.5, 0), 0.24, 3, "Metal", C.brass, { collide = false }) kit:post(p * CF(0, 0.1, 0), 0.9, 0.2, "Metal", C.brass, NC) kit:ball(p * CF(0, 3.1, 0), 0.4, "Metal", C.brass, NC) end
	for i = 0, 1 do for k = 0, 3 do local f = function(t) return CF(3.4 + (i + t) * 4.4, 2.75 - 1.6 * (t - t * t) * 2, -11.3).Position end S.beam(kit, f(k / 4), f((k + 1) / 4), 0.2, 0.2, "Fabric", C.velvet, NC) end end
	-- the first cart, retired to carrying stock
	local O = CF(-13.3, 0, -5.4) * A(0, 78, 0)
	kit:prop("cart_tiny", O) kit:prop("cart_wheel_a", O * CF(2.62, 1.2, 0)) kit:prop("cart_wheel_b", O * CF(-2.62, 1.2, 0) * A(-35, 180, 0)) kit:solid(O * CF(0, 1.3, 0), V(5.3, 2.6, 2.3))
	kit:prop("real_crate", O * CF(-1.2, 2.62, 0) * A(0, 12, 0), nil, 0.8) kit:prop("shop_boxrow_a", O * CF(0.9, 2.62, 0.2), nil, 0.62) kit:prop("real_sack", O * CF(1.6, 0, -1.9), nil, 0.8)
	kit:prop("real_barrel", CF(-14, 0, -2), nil, 0.9) kit:prop("umbrella_stand", CF(-10.9, 0, -1.3))
	kit:prop("newspaper_stack", CF(-8, 0.2, -1.6), nil, 0.7) kit:prop("cat_sit", T * CF(3.05, 3.62, -3.1) * A(0, 200, 0), nil, 0.56) kit:prop("real_stool", CF(1.9, 0, -9.4) * A(0, 20, 0))
	-- OUR SIGN OVER THE PAVEMENT (front, 2 Jan): from either end of the Lane nobody could tell which of all these lights was his. A post at the kerb, an arm towards the houses, the name readable from both sides, a lantern over the road
	do local K = CF(-15, 0, -10.9)
		kit:post(K * CF(0, 5.6, 0), 0.34, 11.2, "Wood", "#8f7350", { skin = "beam" }) kit:solid(K * CF(0, 3, 0), V(0.5, 6, 0.5)) kit:box(K * CF(0, 0.3, 0), V(0.9, 0.6, 0.9), "Wood", "#7d6446", { skin = "beam" })
		S.beam(kit, (K * CF(0, 10.5, -1.5)).Position, (K * CF(0, 10.5, 4.3)).Position, 0.24, 0.26, "Wood", "#8f7350", { collide = false, skin = "beam" }) S.beam(kit, (K * CF(0, 8.9, 0.1)).Position, (K * CF(0, 10.4, 1.5)).Position, 0.16, 0.18, "Wood", "#8f7350", { collide = false, skin = "beam" })
		for _, z in { 1.1, 3.7 } do kit:box(K * CF(0, 10.1, z), V(0.05, 0.7, 0.05), "Metal", "#2a2523", { collide = false, shadow = false }) end
		for _, q in { 90, -90 } do S.sign(kit, K * CF(0, 8.85, 2.4) * A(0, q, 0) * A(0, 0, q > 0 and -1 or 1) * CF(0, 0, -0.07), V(3.9, 1.75, 0.12), "The\nCrooked Wand", { back = "#7d5a48", color = "#e2cc92", mat = "Wood", font = "Fondamento" }) end
		kit:prop("real_lantern", K * CF(0, 9.3, -1.2) * A(0, 30, 0), nil, 1.15) kit:light(K * CF(0, 8.6, -0.6), { color = "#ffb46b", brightness = 2.6, range = 17 })
	end
	kit:prop("shop_bunting", CF(-3, 13.4, -4.6) * A(0, 4, 0), nil, 0.72)
	P.place(kit, "Shop2")
	require("./lib/town").real(kit, Kit, { lane = false }) -- the houses wear real timber, plaster and tiles (ground chat's world/lib/town.luau; added by the old PM chat)
	return kit.model
end
