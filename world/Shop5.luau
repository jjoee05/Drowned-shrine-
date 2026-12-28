--!nocheck
-- BLOCKOUT (two floors). Markers are final (lib/shop_plan.luau); art follows.
local P = require("./lib/shop_plan")
return function(Kit)
	local kit = Kit.new("Shop5")
	local V, CF = Kit.V, Kit.CF
	local function b(x, y, z, w, h, d, m, c) return kit:box(CF(x, y, z), V(w, h, d), m, c) end
	b(0, -0.5, 62/2, 30*2, 1, 62, "WoodPlanks", "#6b4a30") b(30+0.5, 30/2, 62/2, 1, 30, 62, "Plaster", "#c9b183") b(-30-0.5, 30/2, 62/2, 1, 30, 62, "Plaster", "#c9b183") b(0, 30/2, 62+0.5, 30*2, 30, 1, "Plaster", "#c9b183") b(0, 30+0.5, 62/2, 30*2, 1, 62, "WoodPlanks", "#5c4330")
	b((30+-8+3)/2, 30/2, 0.5, 30+8-3, 30, 1, "Plaster", "#c9b183") b((-30+-8-3)/2, 30/2, 0.5, 30+-8-3, 30, 1, "Plaster", "#c9b183") b(-8, 30-1, 0.5, 6, 2, 1, "Plaster", "#c9b183")
	b(3, 1.7, 26.6, 12, 3.4, 2.6, "Wood", "#80583a") kit:light(CF(0, 30-3, 62/2), { brightness = 1.4, range = 40 })
	P.place(kit, "Shop5")
	return kit.model
end
