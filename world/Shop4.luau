--!nocheck
-- BLOCKOUT (proper wandshop). Markers are final (lib/shop_plan.luau); art follows.
local P = require("./lib/shop_plan")
return function(Kit)
	local kit = Kit.new("Shop4")
	local V, CF = Kit.V, Kit.CF
	local function b(x, y, z, w, h, d, m, c) return kit:box(CF(x, y, z), V(w, h, d), m, c) end
	b(0, -0.5, 52/2, 23*2, 1, 52, "WoodPlanks", "#6b4a30") b(23+0.5, 15/2, 52/2, 1, 15, 52, "Plaster", "#c9b183") b(-23-0.5, 15/2, 52/2, 1, 15, 52, "Plaster", "#c9b183") b(0, 15/2, 52+0.5, 23*2, 15, 1, "Plaster", "#c9b183") b(0, 15+0.5, 52/2, 23*2, 1, 52, "WoodPlanks", "#5c4330")
	b((23+-8+3)/2, 15/2, 0.5, 23+8-3, 15, 1, "Plaster", "#c9b183") b((-23+-8-3)/2, 15/2, 0.5, 23+-8-3, 15, 1, "Plaster", "#c9b183") b(-8, 15-1, 0.5, 6, 2, 1, "Plaster", "#c9b183")
	b(3, 1.7, 20.6, 12, 3.4, 2.6, "Wood", "#80583a") kit:light(CF(0, 15-3, 52/2), { brightness = 1.4, range = 40 })
	P.place(kit, "Shop4")
	return kit.model
end
