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
	-- the counter: a tea chest, a door laid across it, Gran's tablecloth
	local T = CF(0, 0, -6.6)
	kit:prop("crate", T * CF0(-1.5, 0, 0.1) * A(0, 8, 0), nil, 1.12) kit:prop("crate", T * CF0(1.5, 0, 0) * A(0, -5, 0), nil, 1.1)
	kit:box(T * CF0(0, 2.4, 0) * A(0, 0, 0.8), V(5.8, 0.24, 2.5), "WoodPlanks", "#8a6a48")
	kit:box(T * CF0(-0.2, 2.56, 0) * A(0, 0, 0.8), V(3.4, 0.07, 2.56), "Fabric", "#7c2b35", NC)
	kit:box(T * CF0(-0.2, 1.9, -1.3) * A(3, 0, 0.8), V(3.4, 1.4, 0.06), "Fabric", "#7c2b35", NC)
	for i = -2, 2 do kit:box(T * CF0(-0.2 + i * 0.68, 1.22, -1.35) * A(3, 0, 45), V(0.42, 0.42, 0.05), "Fabric", i % 2 == 0 and "#dcc48c" or "#7c2b35", NC) end
	kit:solid(T * CF0(0, 1.2, 0), V(5.8, 2.4, 2.4))
	kit:prop("candle_cluster", T * CF0(2.35, 2.55, 0.5), nil, 0.9) kit:light(T * CF0(2.35, 4.2, 0.2), { brightness = 1.1, range = 15, shadow = true })
	kit:prop("coin_pile", T * CF0(-2.3, 2.55, 0.7), nil, 0.4) kit:prop("mug", T * CF0(1.5, 2.55, 0.9)) kit:prop("wandbox_open", T * CF0(-0.9, 2.62, 0.55) * A(0, 70, 0), nil, 0.8)
	kit:text(T * CF0(-0.2, 0.9, -1.55) * A(4, 0, -2.5), V(3.7, 1.5, 0.12), "WANDS (mostly sticks)", { back = "#6b4a30", color = "#f0dfb4", mat = "WoodPlanks" })
	kit:prop("stool", CF(-0.2, 0, -2.2) * A(0, 40, 0)) kit:solid(CF(-0.2, 1, -2.2), V(1.8, 2, 1.8))
	-- umbrella over the counter, mended with a sock
	kit:post(CF(2.9, 4.6, -5.2) * A(0, 0, 3), 0.24, 9.2, "Wood", C.oak)
	for i = 0, 7 do local a = i * 45 kit:wedge(CF(2.65, 8.9, -5.2) * A(0, a, 0) * CF0(0, 0, -1.75) , V(2.9, 1.1, 3.5), "Fabric", i % 2 == 0 and "#33564a" or "#d9c594", { collide = false }) end
	-- basket of twigs, stock 5 and 6 stand in a bucket on a box
	kit:prop("crate", CF(4, 0, -7.1) * A(0, 14, 0), nil, 0.72) kit:prop("bucket", CF(4, 1.45, -7.1), nil, 0.8)
	kit:prop("barrel_wands", CF(-3.9, 0, -7) * A(0, 60, 0), nil, 0.8) kit:prop("sack", CF(-4.7, 0, -3), nil, 1) kit:prop("basket", CF(3.4, 0, -2.6))
	for i = 0, 6 do kit:cyl(CF(3.4 + r(-0.3, 0.3), 1, -2.6 + r(-0.2, 0.2)) * A(r(-20, 20), r(0, 180), 70 + r(-12, 12)), 0.09, r(1.6, 2.4), "Wood", pick({ "#7a5c40", "#5c4632" }), NC) end
	-- catalogue on an old lectern (a birdcage stand)
	kit:post(CF(-3.6, 1.1, -4.8), 0.22, 2.2, "Wood", C.walnut) kit:post(CF(-3.6, 0.1, -4.8), 1.4, 0.2, "Wood", C.walnut, NC) kit:prop("ledger", CF(-3.6, 2.2, -4.8) * A(10, 225, 0), nil, 0.8)
	-- crafting pitch: chopping block, knife, shavings, a bucket fire
	kit:cyl(CF(-7, 1.1, -6.8) * A(0, 0, 90), 2.6, 2.2, "Wood", "#8a6a48") kit:cyl(CF(-7, 2.22, -6.8) * A(0, 0, 90), 2.3, 0.06, "Wood", "#d9b98a", NC) for i = 1, 3 do kit:cyl(CF(-7, 2.24 + i * 0.012, -6.8) * A(0, 0, 90), 2 - i * 0.5, 0.05, "Wood", i % 2 == 0 and "#d9b98a" or "#b8925f", NC) end
	kit:prop("axe", CF(-6.4, 2.2, -6.6) * A(0, 60, -28), nil, 0.6) for i = 0, 11 do kit:box(CF(-7 + r(-2, 2), 0.06, -6.6 + r(-1.6, 1.8)) * A(0, r(0, 180), 0), V(r(0.3, 0.6), 0.05, 0.12), "Wood", "#dcc08c", NC) end
	kit:prop("crate", CF(-10.6, 0, -7) * A(0, -10, 0)) kit:prop("jar_samples", CF(-11, 2, -7.1)) kit:prop("bottle_b", CF(-10.1, 2, -6.8)) kit:prop("rope_coil", CF(-9.6, 0, -8.4))
	kit:prop("barrel", CF(6.6, 0, -6.2), nil, 0.9) kit:prop("candle", CF(6.9, 2.6, -6.3)) kit:prop("map_scroll", CF(6.5, 2.6, -6.1) * A(0, 20, 0), nil, 0.5)
	kit:box(CF(9.6, 2, -7.2) * A(-6, 0, 0), V(3.2, 4, 0.2), "WoodPlanks", "#9a7a52") for i = 0, 2 do kit:cyl(CF(9.6, 2.3, -7.32) * A(-6, 90, 0), 2.6 - i * 0.8, 0.06 + i * 0.03, "Wood", i % 2 == 0 and "#8a2f2c" or "#e6d6ae", NC) end -- flick target
	for _, s in { -1, 1 } do S.beam(kit, CF(9.6 + s * 1.5, 0, -6.4).Position, CF(9.6 + s * 1.4, 4, -7).Position, 0.2, 0.25, "Wood", C.walnut, NC) end
	-- brazier
	kit:cyl(CF(-9.6, 1.1, -2.6) * A(0, 0, 90), 1.7, 1.4, "CorrodedMetal", "#3f3733") kit:cyl(CF(-9.6, 1.85, -2.6) * A(0, 0, 90), 1.4, 0.12, "Neon", "#d2601e", NC) for i = 0, 2 do kit:post(CF(-9.6, 0.3, -2.6) * A(0, i * 120, 0) * CF0(0.6, 0, 0) * A(0, 0, 12), 0.14, 0.9, "Metal", C.iron, NC) end
	kit:light(CF(-9.6, 2.7, -2.6), { color = "#ff8a3a", brightness = 1, range = 15 })
	kit:prop("lantern_hand", CF(-5.8, 0, -2.2)) kit:light(CF(-5.8, 1.4, -2.5), { brightness = 0.7, range = 12 })
	-- hand bell on the umbrella pole
	kit:box(CF(2.75, 5.3, -5.8) * A(0, 0, 0), V(0.1, 0.1, 1.2), "Metal", C.iron, NC) kit:prop("counter_bell", CF(3, 4.8, -6.4), nil, 1.1)
	kit:prop("newspaper_stack", CF0(-8, 0.2, -1.6), nil, 0.7) kit:prop("cat_sit", CF(9.4, 0, -2.4) * A(0, 30, 0)) kit:prop("broom", CF(12, 0, -1.4) * A(12, 0, 0))
	P.place(kit, "Shop1")
	return kit.model
end
