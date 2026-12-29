--!nocheck
-- THE ROAD OF LANTERN LANE. Owner: bench (the mirror and the puddles' places); the stones themselves are the old PM chat's town ground (art/models/town_ground.mjs). The photographed setts stand up stone by stone on slabs; seven of the slabs have a hole, and the hole is a puddle. Under the lane there is nothing at all, so that
-- client/LaneMirror can hang the street upside down there: that is what makes real things stand in the water. Until it has, a dark bed ("PuddleBed") closes every hole. An unseen floor carries the feet.
local PUDDLES = { ["7,2"] = "a", ["8,1"] = "c", ["6,0"] = "b", ["9,2"] = "b", ["5,1"] = "a", ["10,0"] = "c", ["11,2"] = "a", ["4,2"] = "c" } -- column, row
return function(kit, S, Kit)
	local V, CF, A, r, pick = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick
	local function lay(name, cf, look) -- a piece of ground: it is looked at, never bumped into (the unseen floor carries the feet)
		local g = kit:prop(name, cf, look)
		for _, p in g:GetChildren() do if p:IsA("BasePart") then p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false end end
		return g
	end
	-- the ground, with the lane left out: x -100..100, z -36..1
	for _, q in { { -132.5, 20, 65, 190 }, { 132.5, 20, 65, 190 }, { 0, -55.5, 200, 39 }, { 0, 58, 200, 114 } } do kit:box(CF(q[1], -1.6, q[2]), V(q[3], 2, q[4]), "Ground", "#3f3529") end
	kit:solid(CF(0, -0.75, -17), V(200, 1.5, 34.2)) -- the whole lane from wall to wall: road, gutters, kerbs and pavements are all looked at, not stood on
	-- the stones and the pools are laid by world/lib/town.luau, T.lane (surfaces chat, 29 Dec); the names Water and PuddleBed are what client/LaneMirror looks for
end
