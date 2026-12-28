--!nocheck
-- THE BINDING FURNACE. Where the rune is branded into a wand: the iron comes out of it glowing. A wandmaker's bench furnace and its tools on a scorched stone hearth,
-- built four times life size and far from every other map, like world/Inspect.luau, so that a camera can go a hand's width from the coals. Owner: forge.
-- Lit by two lights only: the fire (warm, group Fire) and the sky from a high window (cool, group Fill).
-- Attribute Scale on the model = S.
-- MARKERS  ForgeCam (the whole bench), ForgeDoor (close on the door), ForgeIron (close on the mouth and the iron in it), ForgeBellows, ForgeRack (the rune irons),
--          ForgeBrand (the wand on WandRest with the fire behind it).
--          Each has the attribute Fov. WandRest: where the wand lies to be branded (grip at the marker, tip along its look vector, scale S).
-- MOVING GROUPS  every one has the attribute Pivot (CFrame, world space). Move it with  part.CFrame = Pivot * motion * Pivot:Inverse() * restCFrame  for every part in it.
--   Door     motion Angles(0, rad(a), 0). It is built open. Attribute Built = the angle it stands at now, so shut = +Built degrees. Its micaglow piece should fade in as it shuts.
--   Bellows  Pivot = the hinge. Pieces top, boss, trim_top: motion Angles(0, 0, Open * k), k 0 (full) to 0.8 (squeezed). Pieces pleat1..4: the same times (i - 0.5) / 4. The rest stay.
--   Damper   motion Angles(0, 0, rad(a)); it is built at ROAR; take 60 degrees off to reach SULK.
--   Irons    one model per rune, Iron_<id>, each with Pivot (its ring) and Hook (CFrame where it hangs). Iron_spark starts in the fire. FirePose on the group = Pivot for any iron in the coals.
--            To heat an iron: ForgeHeat.PIECES names its pieces from face to handle; Heat.iron(Heat.along(t, share)) gives colour and glow.
--   Coals    pieces glow0 (deep red) to glow3 (the heart), bed, bed_hot: breathe their Color out of step, all brighter when the bellows close.
--   Body     the furnace itself, pivot at its foot.
--   Melt     Dish, Bit_1..4, Pool, Blob: see src/shared/ForgeShow.luau, which moves everything here.
--   Tray     slides along its Pivot's look vector.
return function(Kit)
	local kit = Kit.new("Forge", 23)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local env = require("@lune/process").env -- build-time switch for looking at the work: DOOR=0 shuts the door
	local Heat = require("../src/shared/ForgeHeat")
	local S = 4
	local O = V(-5000, 60, 4000)
	local function p(x, y, z) return O + V(x, y, z) * S end
	local function at(x, y, z, rx, ry, rz) return CF(p(x, y, z)) * A(rx or 0, ry or 0, rz or 0) end
	local function mover(name, cf, props)
		return kit:group(name, function(g)
			kit:attr(g, "Pivot", cf)
			for _, n in props do kit:prop(n, cf, nil, S) end
		end)
	end
	kit:attr(kit.model, "Scale", S)
	kit:prop("forge_hearth", at(0, 0, 0), nil, S)
	kit:prop("forge_wall", at(0, -0.1, 2.0), nil, S)
	kit:prop("forge_shelf", at(-3.05, 3.15, 1.83), nil, S) -- the smith's shelf on the wall over the bellows, and a mark nobody mentions
	mover("Body", at(0, 0, 0), { "forge_body" }) -- turns about its foot on the hearth: rattle, lean, lurch. Whatever moves it must carry Door, Damper, Tray and Coals along
	-- things that move
	local built = tonumber(env.DOOR) or 112
	local door = mover("Door", at(0.72, 0.93, -1.12, 0, -built, 0), { "forge_door" })
	kit:attr(door, "Built", built)
	mover("Damper", at(0, 3.83, -0.32, 0, 0, 30), { "forge_damper" })
	mover("Tray", at(0, 0.37, -1.2), { "forge_tray" })
	mover("Coals", at(0, 0.93, 0), { "forge_coals" })
	-- the bellows point into the brass trumpet on the furnace's side and swing a little toward the camera
	local hinge = CF(p(-1.78, 0.62, -0.2)) * A(0, -14, 0) * CF(-0.62 * S, 0, 0)
	local bellows = mover("Bellows", hinge, { "forge_bellows" })
	kit:attr(bellows, "Open", 0.46)
	kit:prop("forge_cradle", hinge * CF(-1.05 * S, -0.62 * S, 0), nil, S * 1.13)
	-- rune irons on their rack, in the order of Items.runes, read left to right
	local rack = at(3.1, 0, 0.35, 0, 13, 0)
	kit:prop("forge_rack", rack, nil, S)
	-- lying with its face in the coals, handle out over the dip that a hundred years of irons have worn in the sill
	local fire = CF(p(0.15, 1.37, -0.55)) * A(-118, 0, 0) * A(0, 176, 0) * CF(0, 1.62 * S, 0)
	kit:group("Irons", function(g)
		kit:attr(g, "FirePose", fire)
		for i, id in { "mending", "spark", "needle", "clover", "leaf", "grin", "moon", "crown" } do
			local col, row = (i - 1) % 4, i > 4 and 1 or 0
			local hook = rack * CF((1.5 - col) * 0.5 * S, ((row == 0 and 4.15 or 2.15) - 0.045) * S, -0.27 * S) * A(kit.r(-2, 1), kit.r(-5, 5), kit.r(-2.5, 2.5))
			local cf = id == "spark" and fire or hook
			local iron = mover("Iron_" .. id, cf, { "forge_iron_" .. id })
			kit:attr(iron, "Hook", hook)
			if id == "spark" then
				for _, pc in Heat.PIECES do
					local d = iron:FindFirstChild(pc[1], true)
					if d then
						local r, g, b, glow = Heat.iron(Heat.along(1, pc[2]))
						d.Color = Kit.hex(Heat.hexOf(r, g, b))
						if glow > 0.3 then d.Material = Kit.Enum.Material.Neon end
					end
				end
			end
		end
	end)
	-- the melting dish and what goes in it. On the hearth until the show begins; InFire = where the dish stands among the coals
	local dish = at(-0.62, 0.01, -2.1, 0, 205, 0)
	kit:group("Melt", function(g)
		kit:attr(g, "Pivot", dish)
		kit:attr(g, "InFire", CF(p(-0.2, 1.1, -0.6)) * A(0, 205, 0))
		kit:group("Dish", function() kit:prop("forge_dish", dish, nil, S) end)
		for i, q in { { -0.07, 0.125, 0.03, 0, 0, 0 }, { 0.06, 0.12, 0.06, 80, 30, 0 }, { 0.02, 0.135, -0.075, 200, 0, 15 }, { 0.015, 0.165, 0.02, 14, 0, -10 } } do
			local rest = dish * CF(q[1] * S, q[2] * S, q[3] * S) * A(q[4], q[5], q[6])
			mover("Bit_" .. i, rest, { "forge_bit_" .. i })
		end
		-- made only for the show: built out of sight, unseen until ForgeRig wants them
		for _, n in { "Pool", "Blob" } do
			local m = mover(n, dish, { "forge_" .. string.lower(n) })
			for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Transparency = 1 end end
		end
	end)
	-- things that lie about
	kit:prop("forge_bucket", at(2.35, 0, -2.95, 0, 35, 0), nil, S)
	kit:prop("forge_crucible", at(-1.55, 0, -2.35, 0, 20, 0), nil, S)
	kit:prop("forge_tongs", at(-2.75, 0, -2.75, 0, 12, 0), nil, S)
	kit:prop("forge_poker", CF(p(1.95, 0.02, -0.95)) * A(9, 0, 10), nil, S)
	-- light
	kit:group("Fire", function() kit:light(at(-0.35, 1.8, -2.9), { color = "#ff9d52", brightness = 2.9, range = 52, shadow = true }) end)
	kit:group("Fill", function() kit:light(at(2.4, 5.2, -5.6), { color = "#a3b7ff", brightness = 6, range = 64 }) end)
	kit:light(at(-4.05, 3.5, 1.3), { color = "#ffb765", brightness = 1.7, range = 15 }) -- the candle stub on the shelf
	-- where a camera stands
	local function cam(name, from, to, fov) kit:attr(kit:marker(name, look(from, to)), "Fov", fov) end
	cam("ForgeCam", p(0.35, 3.3, -11.4), p(0.05, 2.0, 0), 34)
	cam("ForgeDoor", p(-0.9, 1.75, -4.3), p(0.35, 1.35, -1.1), 34)
	cam("ForgeIron", p(-0.6, 2.75, -3.5), p(0.03, 1.2, -0.75), 34)
	cam("ForgeBellows", p(-2.9, 2.2, -5.0), p(-3.05, 0.75, -0.4), 40)
	cam("ForgeRack", p(2.5, 2.7, -7.0), p(3.1, 2.3, 0.3), 38)
	cam("ForgeBrand", p(0.4, 1.9, -6.0), p(0, 0.7, -2.0), 36)
	kit:marker("WandRest", look(p(1.0, 0.12, -2.95), p(-1.0, 0.08, -3.05)))
	return kit.model
end
