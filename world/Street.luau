--!nocheck
-- BLOCKOUT (Lantern Lane). Markers are final (lib/shop_plan.luau); art follows.
local P = require("./lib/shop_plan")
return function(Kit)
	local kit = Kit.new("Street")
	local V, CF = Kit.V, Kit.CF
	local function b(x, y, z, w, h, d, m, c) return kit:box(CF(x, y, z), V(w, h, d), m, c) end
	b(0, -1, -17, 200, 2, 36, "Cobblestone", "#6d675f") b(0, -2, 48, 200, 2, 96, "Ground", "#4a3b2c")
	b(-73, 15, 5, 54, 30, 10, "Plaster", "#c9b183") b(73, 15, 5, 54, 30, 10, "Plaster", "#c9b183") b(0, 15, -44, 200, 30, 10, "Plaster", "#b9a074")
	b(100, 15, -17, 4, 30, 40, "Brick", "#6b4a3a") b(-100, 15, -17, 4, 30, 40, "Brick", "#6b4a3a")
	P.place(kit, "Street")
	return kit.model
end
