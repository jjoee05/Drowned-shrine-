--!nocheck
-- BLOCKOUT (grand emporium). Markers are final (lib/shop_plan.luau); art follows.
local P = require("./lib/shop_plan")
return function(Kit)
	local kit = Kit.new("Shop6")
	local V, CF = Kit.V, Kit.CF
	local function b(x, y, z, w, h, d, m, c) return kit:box(CF(x, y, z), V(w, h, d), m, c) end
	b(0, -0.5, 94/2, 44*2, 1, 94, "WoodPlanks", "#6b4a30") b(44+0.5, 64/2, 94/2, 1, 64, 94, "Plaster", "#c9b183") b(-44-0.5, 64/2, 94/2, 1, 64, 94, "Plaster", "#c9b183") b(0, 64/2, 94+0.5, 44*2, 64, 1, "Plaster", "#c9b183") b(0, 64+0.5, 94/2, 44*2, 1, 94, "WoodPlanks", "#5c4330")
	b((44+0+3)/2, 64/2, 0.5, 44-0-3, 64, 1, "Plaster", "#c9b183") b((-44+0-3)/2, 64/2, 0.5, 44+0-3, 64, 1, "Plaster", "#c9b183") b(0, 64-1, 0.5, 6, 2, 1, "Plaster", "#c9b183")
	b(0, 1.7, 36, 12, 3.4, 2.6, "Wood", "#80583a") kit:light(CF(0, 64-3, 94/2), { brightness = 1.4, range = 40 })
	P.place(kit, "Shop6")
	return kit.model
end
