--!nocheck
-- THE ROAD OF LANTERN LANE. Owner: bench. The photographed cobbles lie on thin slabs; seven of the slabs have a hole, and the hole is a puddle. Under the lane there is nothing at all, so that
-- client/LaneMirror can hang the street upside down there: that is what makes real things stand in the water. Until it has, a dark bed ("PuddleBed") closes every hole. An unseen floor carries the feet.
local PUDDLES = { ["7,2"] = "a", ["8,1"] = "c", ["6,0"] = "b", ["9,2"] = "b", ["5,1"] = "a", ["10,0"] = "c", ["11,2"] = "a", ["4,2"] = "c" } -- column, row
return function(kit, S, Kit)
	local V, CF, A, r, pick = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick
	-- the ground, with the lane left out: x -100..100, z -36..1
	for _, q in { { -132.5, 20, 65, 190 }, { 132.5, 20, 65, 190 }, { 0, -55.5, 200, 39 }, { 0, 58, 200, 114 } } do kit:box(CF(q[1], -1.6, q[2]), V(q[3], 2, q[4]), "Ground", "#3f3529") end
	kit:solid(CF(0, -0.75, -20.3), V(200, 1.5, 21.6))
	for i = 0, 15 do
		for j = 0, 2 do
			local x, z = -94 + i * 12.5, -26 + j * 5.65
			local hole = PUDDLES[i .. "," .. j]
			local tone = pick({ "#6b645b", "#645d55", "#70695f", "#5f5a53" })
			if hole then
				kit:prop("lane_shore_" .. hole, CF(x, 0, z) * A(0, (i + j) % 2 * 180, 0), { colors = {} })
				kit:box(CF(x, -0.32, z), V(12.4, 0.06, 5.6), "Slate", "#1a1e26", { collide = false, shadow = false, name = "PuddleBed" })
				kit:box(CF(x, -0.07, z), V(12.3, 0.03, 5.5), "Glass", "#10151c", { collide = false, shadow = false, trans = 0.82, refl = 0, name = "Water" })
			else kit:box(CF(x, -0.09, z), V(12.5, 0.18, 5.65), "Cobblestone", tone, { vary = 0.03, collide = false, refl = 0.05 }) end
		end
	end
end
