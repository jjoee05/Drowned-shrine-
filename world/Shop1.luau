--!nocheck
-- Stage 1: a stool, a crate and a bag of twigs in front of a shop nobody has opened for fifteen years.
local P = require("./lib/shop_plan")
local S = require("./lib/shop_lib")
local F = require("./lib/shop_front")
return function(Kit)
	S.init(Kit)
	local kit = Kit.new("Shop1", 3)
	local V, CF, A, r, pick, C, NC = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick, S.C, S.NC
	F.tiny(kit, true) F.yard(kit, 15) F.west(kit, -15)
	kit:box(CF(-25, -0.55, 25), V(40, 1, 50), "Ground", "#4a4030")
	local CF0 = CF
	CF = function(x, y, z) return CF0(x - 3.5, y, z) end -- the pitch stands left of the old bay window
	-- the shop: a tiny handcart (art/models/shop_cart.mjs). Everything the players own fits on it
	local T = CF(0, 0, -6.6)
	kit:prop("cart_tiny", T) kit:prop("cart_awning", T) kit:prop("cart_cloth", T)
	kit:prop("cart_wheel_a", T * CF0(2.62, 1.2, 0) * A(20, 0, 0)) kit:prop("cart_wheel_b", T * CF0(-2.62, 1.2, 0) * A(-35, 180, 0))
	for _, s in { -1, 1 } do kit:wedge(T * CF0(s * 2.62, 0.14, -0.75), V(0.34, 0.28, 0.5), "Wood", "#7a5a3c", NC) end -- chocks: the lane slopes
	kit:solid(T * CF0(0, 1.3, 0), V(5.3, 2.6, 2.3)) kit:solid(T * CF0(0, 1, 2), V(3.2, 2, 2)) -- the shafts
	kit:text(T * CF0(-0.15, 7.45, -1.15) * A(0, 0, 2.4), V(3, 0.78, 0.09), "WANDS", { back = "#5b4029", color = "#f0dfb4", mat = "Wood", font = "Fondamento" })
	kit:text(T * CF0(0.75, 6.98, -1.36) * A(0, 0, -4), V(1.7, 0.34, 0.06), "mostly sticks", { back = "#9c7850", color = "#3a2618", mat = "Wood", font = "Kalam" })
	kit:prop("candle_cluster", T * CF0(1.95, 2.62, 0.5), nil, 0.62) kit:light(T * CF0(1.95, 3.7, 0.3), { color = "#ffa24d", brightness = 1.7, range = 8, shadow = true }) -- candles: about 1900 K, a small pool
	kit:prop("lantern_hang", T * CF0(-1.75, 6.95, -1.2), nil, 0.5) kit:light(T * CF0(-1.75, 5.6, -1.3), { color = "#ffb46b", brightness = 2.4, range = 13, shadow = true }) -- the cart lantern is the practical key light: about 2700 K, casts shadows
	kit:prop("coin_pile", T * CF0(-1.95, 2.62, 0.75), nil, 0.34) kit:prop("mug", T * CF0(1.35, 2.62, 0.85), nil, 0.85) kit:prop("wandbox_open", T * CF0(-0.6, 2.68, 0.45) * A(0, 78, 0), nil, 0.8)
	kit:prop("stool", CF(-0.2, 0, -2.2) * A(0, 40, 0)) kit:solid(CF(-0.2, 1, -2.2), V(1.8, 2, 1.8))
	-- basket of twigs, stock 5 and 6 stand in a bucket on a box
	kit:prop("crate", CF(4, 0, -7.1) * A(0, 14, 0), nil, 0.72) kit:prop("bucket", CF(4, 1.45, -7.1), nil, 0.8)
	kit:prop("barrel_wands", CF(-3.9, 0, -7) * A(0, 60, 0), nil, 0.8) kit:prop("real_sack", CF(-4.7, 0, -3), nil, 1) kit:prop("real_basket", CF(3.4, 0, -2.6), nil, 1.3)
	for i = 0, 6 do kit:cyl(CF(3.4 + r(-0.3, 0.3), 1, -2.6 + r(-0.2, 0.2)) * A(r(-20, 20), r(0, 180), 70 + r(-12, 12)), 0.09, r(1.6, 2.4), "Wood", pick({ "#7a5c40", "#5c4632" }), NC) end
	-- catalogue on an old lectern (a birdcage stand)
	kit:post(CF(-3.6, 1.1, -4.8), 0.22, 2.2, "Wood", C.walnut) kit:post(CF(-3.6, 0.1, -4.8), 1.4, 0.2, "Wood", C.walnut, NC) kit:prop("ledger", CF(-3.6, 2.2, -4.8) * A(10, 225, 0), nil, 0.8)
	-- crafting pitch: chopping block, knife, shavings, a bucket fire
	kit:prop("cart_stump", CF(-7, 0, -6.8)) kit:solid(CF(-7, 1.1, -6.8), V(2, 2.2, 2))
	kit:prop("axe", CF(-6.72, 2.12, -6.7) * A(0, 60, -28), nil, 0.6) for i = 0, 11 do kit:box(CF(-7 + r(-2, 2), 0.06, -6.6 + r(-1.6, 1.8)) * A(0, r(0, 180), 0), V(r(0.3, 0.6), 0.05, 0.12), "Wood", "#dcc08c", NC) end
	kit:prop("crate", CF(-10.6, 0, -7) * A(0, -10, 0)) kit:prop("jar_samples", CF(-11, 2, -7.1)) kit:prop("bottle_b", CF(-10.1, 2, -6.8)) kit:prop("rope_coil", CF(-9.6, 0, -8.4))
	kit:prop("barrel", CF(6.6, 0, -6.2), nil, 0.9) kit:prop("candle", CF(6.9, 2.6, -6.3)) kit:prop("map_scroll", CF(6.5, 2.6, -6.1) * A(0, 20, 0), nil, 0.5)
	-- brazier
	kit:cyl(CF(-9.6, 1.1, -2.6) * A(0, 0, 90), 1.7, 1.4, "CorrodedMetal", "#3f3733") kit:cyl(CF(-9.6, 1.8, -2.6) * A(0, 0, 90), 1.42, 0.1, "Basalt", "#141110", NC)
	-- a bed of coals, not an orange lid (Jamie's phone screenshot, 28 Dec: a flat glowing disc). Black lumps with embers between them; the middle ember is named
	-- "flame" so client/Flames takes the brazier's lamp: it breathes, gets its hot centre and its halo
	for i = 1, 22 do
		local a, d = r(0, 360), math.sqrt(kit.R()) * 0.58
		local s = r(0.2, 0.36)
		kit:ball(CF(-9.6 + math.cos(math.rad(a)) * d, 1.88 + r(0, 0.1), -2.6 + math.sin(math.rad(a)) * d) * A(r(0, 90), r(0, 90), 0), V(s, s * r(0.6, 0.9), s * r(0.8, 1.1)), "Basalt", pick({ "#17120f", "#1e1714", "#2a211c", "#120e0c" }), { collide = false, shadow = false })
	end
	for i = 1, 9 do
		local a, d = r(0, 360), math.sqrt(kit.R()) * 0.5
		local s = r(0.12, 0.2)
		kit:ball(CF(-9.6 + math.cos(math.rad(a)) * d, 1.86 + r(0, 0.05), -2.6 + math.sin(math.rad(a)) * d), V(s, s * 0.7, s), "Neon", pick({ "#ff6a14", "#ff8a24", "#e8480c", "#ffb04a" }), { collide = false, shadow = false, name = "ember" })
	end
	kit:ball(CF(-9.6, 1.9, -2.6), V(0.3, 0.18, 0.26), "Neon", "#ff7a1c", { collide = false, shadow = false, name = "flame" }) for i = 0, 2 do kit:post(CF(-9.6, 0.3, -2.6) * A(0, i * 120, 0) * CF0(0.6, 0, 0) * A(0, 0, 12), 0.14, 0.9, "Metal", C.iron, NC) end
	kit:light(CF(-9.6, 2.7, -2.6), { color = "#ff8a3a", brightness = 1, range = 15 })
	-- (the glass-disc puddles are gone: on a phone they drew as flat dark blue blobs, Jamie's screenshot 28 Dec 16:47. True mirrored puddles: bench, client/LaneMirror)
	kit:prop("lantern_hand", CF(-5.8, 0, -2.2)) kit:light(CF(-5.8, 1.4, -2.5), { brightness = 0.7, range = 12 })
	-- hand bell on an iron arm off the back pole
	S.beam(kit, CF(2.25, 5.75, -5.65).Position, CF(3.02, 5.8, -6.42).Position, 0.07, 0.07, "Metal", C.iron, NC) S.beam(kit, CF(2.27, 5.2, -5.67).Position, CF(2.75, 5.76, -6.15).Position, 0.05, 0.05, "Metal", C.iron, NC) kit:prop("counter_bell", CF(3, 4.8, -6.4), nil, 1.1)
	kit:prop("newspaper_stack", CF0(-8, 0.2, -1.6), nil, 0.7) kit:prop("cat_sit", CF(9.4, 0, -2.4) * A(0, 30, 0), nil, 0.56) kit:prop("broom", CF(12, 0, -1.4) * A(12, 0, 0))
	P.place(kit, "Shop1")
	require("./lib/lane_age")(kit.model, kit.R, Kit) -- bench, 28 Dec: the same weather as the street it stands in
	require("./lib/town").real(kit, Kit, { lane = false }) -- the houses wear real timber, plaster and tiles (ground chat's world/lib/town.luau; added by the old PM chat)
	return kit.model
end
