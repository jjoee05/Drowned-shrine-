--!nocheck
-- THE WAGON, PITCHED (step 3 of the ladder on the forest road, and the next rung in Lantern Lane). Owner: old PM chat. Model: art/models/shop_wagon.mjs.
--   require("./lib/wagon_pitch")(kit, Kit, T, { shafts = false }?)     T = the ground under the wagon's middle, customers to -Z. Puts the wagon, its wheels, the goods on the counter, the shelves inside, lanterns, lights and signs.
local Shop = require("./shop_lib")
return function(kit, Kit, T, o)
	o = o or {} -- o.shafts = false: no shafts (in town)
	local V, CF, A, r, pick = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick
	local body = kit:prop("wagon_body", T) kit:prop("wagon_top", T)
	kit:solid(T * CF(0, 3.4, 0), V(13.2, 6.8, 4.4)) kit:solid(T * CF(0, 1.8, -2.85), V(9, 3.6, 1.5))
	if o.shafts == false then for _, p in body:GetChildren() do if p.Name == "shafts" then p:Destroy() end end else kit:solid(T * CF(10, 1, 0), V(7, 2, 2.8)) end
	for _, ex in { -1, 1 } do for _, ez in { -1, 1 } do
		kit:prop(if ex * ez > 0 then "cart_wheel_a" else "cart_wheel_b", T * CF(ex * 4.3, 1.74, ez * 2.62) * A(0, 90 * ez, 0) * A(ex * 31 + ez * 12, 0, 0), nil, 1.45)
	end end
	-- on the counter
	kit:prop("till", T * CF(-3.2, 3.62, -2.5) * A(0, 170, 0), nil, 0.8) require("./till_count").place(kit, T * CF(-3.2, 3.62, -2.5) * A(0, 170, 0), 0.8) kit:prop("scales", T * CF(-1.9, 3.62, -2.5) * A(0, 10, 0), nil, 0.8)
	kit:prop("wand_cushion", T * CF(0, 3.62, -3.0)) kit:prop("wandbox_open", T * CF(1.4, 3.62, -2.6) * A(0, 60, 0), { colors = { box = "#7a4a44" } }, 0.85)
	kit:prop("ledger", T * CF(4.0, 3.62, -3.0) * A(0, 195, 0), nil, 0.7) kit:prop("quill_ink", T * CF(0.6, 3.62, -2.4), nil, 0.9) kit:prop("coin_pile", T * CF(-2.4, 3.62, -3.1), nil, 0.5)
	kit:prop("shop_boxrow_b", T * CF(3.1, 3.62, -2.5), nil, 0.7) kit:prop("room_candles", T * CF(-4.05, 3.62, -3.05), nil, 0.8) --[[ 2 Jan: they stood at the end where WE stand, as large as the customer ]] kit:light(T * CF(-4.05, 4.7, -3.05), { color = "#ffa24d", brightness = 1.3, range = 8 })
	kit:prop("counter_bell", T * CF(2.4, 3.62, -3.2), nil, 1.1)
	-- inside, seen through the hatch: two shelves of boxed wands along the back wall, a lamp from the hoops
	for i, y in { 3.9, 5.0 } do
		kit:box(T * CF(0, y, 1.36), V(11.6, 0.12, 0.85), "Wood", "#c9b08f", { collide = false, skin = "beam" })
		for n, kk in { "a", "b", "a" } do kit:prop("shop_boxrow_" .. (if i == 1 then kk else (if kk == "a" then "b" else "a")), T * CF(-4.1 + (n - 1) * 4.1, y + 0.06, 1.24), nil, 0.9) end -- not deeper: at 1.62 their backs came out through the boards (31 Dec)
	end
	kit:prop("real_lantern", T * CF(1.4, 6.6, 0.5) * A(0, 40, 0)) kit:light(T * CF(1.4, 6.4, 0.2), { color = "#ffb46b", brightness = 2.2, range = 14, shadow = true })
	kit:light(T * CF(-3.4, 5.6, 0.2), { color = "#ffa860", brightness = 1.1, range = 10 })
	-- and behind, where we stand and work: a lamp on the boards
	kit:prop("real_lantern", T * CF(3.2, 4.5, 2.62) * A(0, 12, 0), nil, 0.9) kit:box(T * CF(3.2, 5.62, 2.4), V(0.09, 0.09, 0.62), "Metal", "#2a2523", { collide = false }) kit:light(T * CF(3.2, 4.9, 3.3), { color = "#ffb46b", brightness = 1.5, range = 11 })
	-- under the awning
	for _, x in { -3.4, 3.4 } do
		kit:prop("real_lantern", T * CF(x, 5.05, -3.8) * A(0, x * 20, 0))
		kit:light(T * CF(x, 5.5, -4.25), { color = "#ffb46b", brightness = if x < 0 then 2.2 else 1.5, range = 17 }) -- no shadow from these: the lantern's own cage would throw a black disc on the awning
	end
	Shop.sign(kit, T * CF(0, 7.62, -2.5) * A(-9, 0, 0) * A(0, 0, -0.8), V(6.6, 0.95, 0.12), "The Crooked Wand", { back = "#7d5a48", color = "#cdbb8c", mat = "Wood", font = "Fondamento" })
	Shop.sign(kit, T * CF(-5.5, 5.2, -2.18) * A(0, 0, 3), V(1.7, 0.36, 0.05), "wands, properly", { back = "#b8a27c", color = "#3a2618", mat = "Wood", font = "Kalam" })
end
