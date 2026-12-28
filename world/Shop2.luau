--!nocheck
-- BLOCKOUT (market cart). Markers are final (lib/shop_plan.luau); art follows.
local P = require("./lib/shop_plan")
return function(Kit)
	local kit = Kit.new("Shop2")
	local V, CF = Kit.V, Kit.CF
	local function b(x, y, z, w, h, d, m, c) return kit:box(CF(x, y, z), V(w, h, d), m, c) end
	b(0, 12, 6, 30, 24, 12, "Plaster", "#b9a074") b(0, 1.8, -6.8, 10, 3.6, 2.4, "Wood", "#80583a")
	P.place(kit, "Shop2")
	return kit.model
end
