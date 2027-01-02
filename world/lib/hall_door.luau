--!nocheck
-- THE GUILD HALL'S DOOR, at the top of the Guildhall steps (owner: front; talk/11_GUILD_HALL.md). Models: art/models/hall_door.mjs. Moved by client/HallDoor, rules in Shared/HallDoor.
--   Door.build(kit, Kit, at)     at = middle of the doorway on the top step, -Z to the lane. The wall behind needs a hole 11 wide, 12 high, 9 deep (Door.WALL gives its boxes)
-- Built SHUT, chained and dark, as it has been for fifteen years. Groups: two tagged HallLeaf (attributes Hinge = the shut pose, Swing = degrees when open), one HallChain, one HallInside (hidden while shut).
-- Lights HallLight carry Full. Marker HallDoor = where one steps through.
local Door = {}
Door.SWING = 104
function Door.build(kit, Kit, at)
	local CF, A, V = Kit.CF, Kit.A, Kit.V
	local function quiet(g) for _, p in g:GetDescendants() do if p:IsA("BasePart") then p.CanCollide, p.CanTouch = false, false end end return g end
	quiet(kit:prop("hall_arch", at, { colors = { flame = "#3a3028" } }))
	for k, m in { a = 1, b = -1 } do -- the viewer's left is +X
		local hinge = at * CF(m * 3.79, 0.02, 0.55)
		local g = kit:group("HallLeaf_" .. k, function() quiet(kit:prop("hall_leaf_" .. k, hinge)) end)
		kit:tag("HallLeaf", g) kit:attr(g, "Hinge", hinge) kit:attr(g, "Swing", m * Door.SWING)
	end
	local c = kit:group("HallChain", function() quiet(kit:prop("hall_chain", at * CF(0, 0, 0.45))) end)
	kit:tag("HallChain", c)
	local function light(p, b, r, c2)
		local _, l = kit:light(at * CF(p.X, p.Y, p.Z), { color = c2 or "#ffb765", brightness = b, range = r, name = "HallLight" })
		l:SetAttribute("Full", b)
		l.Enabled = false
	end
	local i = kit:group("HallInside", function()
		quiet(kit:prop("hall_porch", at))
		light(V(0, 7.5, 4.6), 2.2, 20) -- the chandelier
		light(V(0, 4, -3), 1.6, 18) -- what falls down the steps
		light(V(0, 5, 7.7), 1.8, 9, "#ff9a48") -- the fire of the hall, behind the leaded doors
	end)
	kit:tag("HallInside", i)
	for _, s in { -1, 1 } do light(V(s * 6.55, 6.1, -1.6), 1.1, 14, "#ffc27a") end
	kit:marker("HallDoor", at * CF(0, 0, 3))
	for _, s in { -1, 1 } do kit:solid(at * CF(s * 1.9, 5, 0.6), V(3.8, 10, 0.5)) end
end
return Door
