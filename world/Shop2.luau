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
	local T = CF(-5.5, 0, -7.4)
	kit:prop("market_cart", T) kit:solid(T * CF(0, 1.8, 0), V(10.3, 3.6, 3))
	for _, s in { -1, 1 } do for _, z in { -1.3, 1.3 } do kit:solid(T * CF(s * 4.75, 6, z), V(0.3, 5, 0.3)) end end
	-- the counter top, left to right as the shopkeeper sees it
	kit:prop("till", T * CF(-3.2, 3.62, 0.75) * A(0, 170, 0), nil, 0.8)
	kit:prop("scales", T * CF(-1.9, 3.62, 0.9) * A(0, 10, 0), nil, 0.8)
	kit:prop("wand_cushion", T * CF(0, 3.62, -0.55)) kit:prop("wandbox_open", T * CF(1.4, 3.62, 0.7) * A(0, 60, 0), nil, 0.85)
	kit:prop("ledger", T * CF(-4.1, 3.62, -0.6) * A(0, 195, 0), nil, 0.7) kit:prop("quill_ink", T * CF(0.6, 3.62, 1), nil, 0.9) kit:prop("coin_pile", T * CF(-2.4, 3.62, -0.9), nil, 0.5)
	kit:prop("shop_boxrow_b", T * CF(3.3, 3.62, 1.1), nil, 0.7) kit:prop("candle_cluster", T * CF(4.3, 3.62, -0.8), nil, 0.9)
	for i = 0, 7 do if i ~= 3 and i ~= 4 then kit:box(T * CF(-3.6 + i * 1.03, 3.68, -0.55), V(0.8, 0.1, 1.5), "Fabric", C.velvet, NC) end end
	-- shelf of boxes hung under the canopy at the back, high enough to see under
	kit:box(T * CF(0, 7.6, 1.45), V(9.2, 0.2, 1.4), "Wood", C.oak, { collide = false })
	for i, k in { "a", "b" } do kit:prop("shop_boxrow_" .. k, T * CF(-2.2 + (i - 1) * 4.3, 7.7, 1.45), nil, 1) end
	for _, x in { -3.6, 3.6 } do
		kit:prop("lantern_hang", T * CF(x, 8.5, -1.6), nil, 0.62)
		kit:light(T * CF(x, 6.9, -1.4), { brightness = 1.1, range = 17, shadow = x < 0 })
	end
	kit:prop("counter_bell", T * CF(4.6, 3.62, 0.1), nil, 1.1)
	kit:text(T * CF(0, 1.95, -1.62) * A(0, 0, -0.6), V(5.6, 1, 0.12), "The Crooked Wand", { back = "#27463a", color = "#f0cf7f" })
	kit:text(T * CF(0, 1.1, -1.6) * A(0, 0, 1), V(4.4, 0.6, 0.1), "Now With Wheels", { back = "#6a2826", color = C.wax })
	kit:box(T * CF(0, 0.05, 3.4), V(7, 0.06, 3), "Fabric", "#6e2a2c", NC) for _, s in { -1, 1 } do kit:box(T * CF(s * 3.1, 0.06, 3.4), V(0.25, 0.07, 2.9), "Fabric", "#c9a24a", NC) end
	-- lathe in front of the dead bay window, under its own awning
	kit:prop("lathe", CF(5.4, 0, -4.7)) kit:solid(CF(5.4, 1.9, -4.7), V(6.4, 3.8, 2.4))
	kit:prop("barrel_wands", CF(0.6, 0, -4)) kit:solid(CF(0.6, 1.4, -4), V(1.7, 2.8, 1.7)) kit:prop("lantern_hand", CF(2.7, 3.4, -4.3), nil, 0.7) kit:light(CF(4.4, 6.4, -5.6), { brightness = 0.9, range = 14 })
	for i = 0, 15 do kit:box(CF(5.4 + r(-3.4, 3.4), 0.06, -5.6 + r(-1.6, 1.4)) * A(0, r(0, 180), 0), V(r(0.3, 0.7), 0.05, 0.12), "Wood", "#dcc08c", NC) end
	-- workbench at the yard wall: cores and binding
	kit:prop("workbench", CF(14.8, 0, -2.3) * A(0, 0, 0)) kit:solid(CF(14.8, 1.7, -2.3), V(8, 3.4, 2.9))
	kit:prop("potion_rack", CF(16.4, 3.42, -1.4)) kit:prop("jar_samples", CF(12, 3.42, -1.7)) kit:prop("jar_samples", CF(12.8, 3.42, -1.4), { colors = { glass = "#c9a24a" } }) kit:prop("book_open", CF(14.2, 3.42, -2.7), nil, 1) kit:prop("candle", CF(13.4, 3.42, -1.6)) kit:prop("hourglass", CF(18, 3.42, -2), nil, 0.8)
	kit:light(CF(14, 5.6, -3), { brightness = 1, range = 14 }) S.wallLantern(kit, CF(12.2, 9.5, -0.3), { r = 14, b = 0.8 })
	kit:prop("tool_rack", CF(12.6, 6, -0.35), nil, 0.9) kit:prop("bucket", CF(19.8, 0, -2)) kit:prop("sack", CF(10.9, 0, -1.6), nil, 0.85)
	-- A-board, queue rope, spare wheel, supplies
	for _, s in { -1, 1 } do kit:text(CF(1.6, 1.7, -9.6) * A(0, 90 - 40, 0) * CF(0, 0, s * 0.55) * A(0, s > 0 and 180 or 0, 0) * A(14, 0, 0), V(2.3, 3.2, 0.14), "QUEUE HERE\nno hexing in line", { back = "#3a2a20", color = "#e6d6ae" }) end
	for i = 0, 2 do local p = CF(2.6 + i * 4.6, 0, -11.9 + 0.3 * i) kit:post(p * CF(0, 1.5, 0), 0.24, 3, "Metal", C.brass, { collide = false }) kit:post(p * CF(0, 0.1, 0), 0.9, 0.2, "Metal", C.brass, NC) kit:ball(p * CF(0, 3.1, 0), 0.4, "Metal", C.brass, NC) end
	for i = 0, 1 do for k = 0, 3 do local f = function(t) return CF(2.6 + (i + t) * 4.6, 2.75 - 1.6 * (t - t * t) * 2, -11.9 + 0.3 * (i + t)).Position end S.beam(kit, f(k / 4), f((k + 1) / 4), 0.2, 0.2, "Fabric", C.velvet, NC) end end
	kit:prop("crate", CF(-12.6, 0, -4) * A(0, 12, 0)) kit:prop("crate", CF(-12.4, 2, -4.1) * A(0, -14, 0), nil, 0.8) kit:prop("shop_boxrow_a", CF(-12.8, 0, -6.2) * A(0, 80, 0), nil, 0.8) kit:prop("barrel", CF(-14, 0, -2)) kit:prop("umbrella_stand", CF(-10.9, 0, -1.3))
	kit:prop("newspaper_stack", CF(-8, 0.2, -1.6), nil, 0.7) kit:prop("cat_sit", T * CF(-1.2, 7.7, 1.2) * A(0, 160, 0)) kit:prop("stool", CF(-3, 0, -3) * A(0, 20, 0))
	kit:prop("shop_bunting", CF(-3, 13.4, -4.6) * A(0, 4, 0), nil, 0.72)
	P.place(kit, "Shop2")
	return kit.model
end
