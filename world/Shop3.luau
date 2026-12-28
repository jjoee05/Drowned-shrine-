--!nocheck
-- BLOCKOUT (tiny shop). Markers are final (lib/shop_plan.luau); art follows.
local P = require("./lib/shop_plan")
return function(Kit)
	local kit = Kit.new("Shop3")
	local V, CF = Kit.V, Kit.CF
	local function b(x, y, z, w, h, d, m, c) return kit:box(CF(x, y, z), V(w, h, d), m, c) end
	b(0, -0.5, 38/2, 14*2, 1, 38, "WoodPlanks", "#6b4a30") b(14+0.5, 13/2, 38/2, 1, 13, 38, "Plaster", "#c9b183") b(-14-0.5, 13/2, 38/2, 1, 13, 38, "Plaster", "#c9b183") b(0, 13/2, 38+0.5, 14*2, 13, 1, "Plaster", "#c9b183") b(0, 13+0.5, 38/2, 14*2, 1, 38, "WoodPlanks", "#5c4330")
	b((14+-8+3)/2, 13/2, 0.5, 14+8-3, 13, 1, "Plaster", "#c9b183") b((-14+-8-3)/2, 13/2, 0.5, 14+-8-3, 13, 1, "Plaster", "#c9b183") b(-8, 13-1, 0.5, 6, 2, 1, "Plaster", "#c9b183")
	b(2.5, 1.7, 14, 12, 3.4, 2.6, "Wood", "#80583a") kit:light(CF(0, 13-3, 38/2), { brightness = 1.4, range = 40 })
	P.place(kit, "Shop3")
	return kit.model
end
