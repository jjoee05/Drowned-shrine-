--!nocheck
-- THE THREADING DESK. Where the core goes into the wand: the CORE step, built four times life size and far from every map, like world/Inspect.luau. Owner: craftsteps (away).
-- The carved wand stands tip down in a cork socket, held by a little vice; a brass cup sits over its pommel. First it is bored with the bit and brace, then the chosen
-- core is fed in head first through the cup, and a plug of wax shuts it in. Attribute Scale on the model = S.
-- MARKERS (each has attribute Fov): CoreCam (the whole desk), CoreBore (straight down on the cup), CoreTray (the cores laid out), CoreSide (close on cup and vice from the side).
--   WandStand = where the game puts the wand in progress: its grip at the marker, tip along the look vector (straight down), scale S.
--   CoreMouth = the mouth of the cup, looking down the bore. Attribute Depth = how far (studs) the bore runs from the mouth to the tip.
-- MOVING GROUPS (attribute Pivot = CFrame in world space; move with  part.CFrame = Pivot * motion * Pivot:Inverse() * restCFrame ):
--   Brace   the bit and brace, built 0.6 * S above the mouth. Boring: CFrame.new(0, 0, -d) * Angles(0, 0, turn), d from 0.6 * S (clear) down to attribute Reach. Hide it afterwards.
--   Core    the chosen core, built hanging head down just above the mouth. Feeding: CFrame.new(0, 0, -depth * Depth). It is one stand-in here (WAND_CORE picks it in the viewer);
--           the game builds the real one from the wand's core with Rig at the same Pivot. Sway it with Angles(x, y, 0) of a few degrees as CoreSim's head moves.
--   Jaw     the vice's screw side: slides along its Pivot's right vector by up to 0.12 * S to let the wand in and out.
--   DepthGlow  one small light on the wand's axis: slide it down with the core (same motion as Core) so the wood glows at the depth reached.
--   Tray    the six kinds of core in their troughs with labels: for looking at and choosing. Each is its own Prop_ group.
-- LIGHTS  KeyLight in group LampArm (the same swing-arm lamp as the maker's board; LampPivot with SwingOff), a cool fill, the candle.
return function(Kit)
	local kit = Kit.new("CoreBench", 23)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local S = 4
	local O = V(-2500, 60, 5200)
	local env = require("@lune/process").env
	local function at(x, y, z, ry, rx, rz) return CF(O + V(x, y, z) * S) * A(rx or 0, ry or 0, rz or 0) end
	local function fov(m, f) kit:attr(m, "Fov", f) return m end
	kit:attr(kit.model, "Scale", S)
	kit:prop("still_board", at(0, 0, 0, 90), nil, S)
	kit:box(at(0, -0.35, 0), V(70, 0.3, 70), "Slate", "#0d0b0a", { shadow = false })
	-- the wall behind: dark boards, so no sky shows
	for i = -4, 4 do kit:box(at(i * 1.9, 5, -3.9), V(1.86 * S, 12 * S, 0.3 * S), "WoodPlanks", "#2a1d16", { vary = 0.08, shadow = false }) end
	kit:box(at(0, 5, -4.2), V(90, 14 * S, 0.3), "Slate", "#0d0b0a", { shadow = false }) -- nothing of the sky between the boards, nor past them
	kit:box(at(-10, 5, 2), V(0.3, 14 * S, 60), "Slate", "#0d0b0a", { shadow = false })
	kit:box(at(10, 5, 2), V(0.3, 14 * S, 60), "Slate", "#0d0b0a", { shadow = false })
	-- two shelves of the trade behind the work, out of the light's reach but not out of the eye's
	for _, y in { 1.55, 3.45, 5.35 } do
		kit:box(at(0, y, -3.3), V(15 * S, 0.13 * S, 1.1 * S), "WoodPlanks", "#4a3322", { shadow = false })
		for _, x in { -5.2, -1.6, 2.2, 5.8 } do kit:box(at(x, y - 0.22, -3.62), V(0.12 * S, 0.34 * S, 0.42 * S), "Wood", "#3a281b", { shadow = false }) end
	end
	local ROW = {
		{ "book_stack", -4.4, 1, 1.3 }, { "wandbox_stack", -3.1, 1, 1.15 }, { "bottle_a", 0.75, 1, 1.15 }, { "bottle_c", 1.25, 1, 1.05 }, { "wandbox_stack", 2.3, 1, 1.05 }, { "book_stack", 3.75, 1, 1.2 }, { "bottle_b", 4.6, 1, 1.2 }, { "wandbox_stack", 5.6, 1, 1.1 },
		{ "wandbox_stack", -4.6, 2, 1.1 }, { "bottle_b", -3.4, 2, 1.25 }, { "book_stack", -2.45, 2, 1.25 }, { "still_orb", 0.85, 2, 0.72 }, { "bottle_a", 1.7, 2, 1.2 }, { "jar_samples", 2.6, 2, 1.15 }, { "wandbox_stack", 3.9, 2, 1.15 }, { "book_stack", 5.3, 2, 1.2 },
	}
	for _, r in ROW do kit:prop(r[1], at(r[2], (if r[3] == 1 then 1.55 else 3.45) + 0.065, -3.25 + kit.r(-0.08, 0.08), kit.r(-14, 14)), nil, r[4] * S) end
	kit:light(at(2.2, 3.1, -2.1), { name = "ShelfLight", color = "#ffb870", brightness = 1.1, range = 4.5 * S })
	kit:light(at(-3.6, 3.3, -2.2), { name = "ShelfLight2", color = "#ffb060", brightness = 0.7, range = 4 * S })
	kit:box(at(-0.2, 0.012, 0.1, 8), V(2.6 * S, 0.02, 1.9 * S), "Leather", "#3a2a22", { shadow = false, collide = false }) -- the work mat, cut and stained
	-- the stand and the wand in it. Tip in the socket (0.26 up), so the grip is 2.78 above that and the pommel 0.42 above the grip
	local base = V(-0.25, 0, -0.1)
	kit:prop("core_vice", at(base.X, 0, base.Z, 0), nil, S)
	local grip = base + V(0, 0.26 + 2.78, 0)
	local down = CF(O + grip * S) * A(-90, 0, 0)
	kit:marker("WandStand", down)
	local mouthY = grip.Y + 0.42 + 0.06
	local mouth = CF(O + V(base.X, mouthY, base.Z) * S) * A(-90, 0, 0)
	kit:attr(fov(kit:marker("CoreMouth", mouth), 30), "Depth", 3.0 * S)
	kit:prop("core_cup", at(base.X, mouthY, base.Z, 30), nil, S)
	if env.WAND then kit:group("Sample", function() kit:prop(env.WAND, down, nil, S) end) end
	kit:attr(kit:group("Brace", function() kit:prop("core_brace", at(base.X, mouthY + 0.6, base.Z, 40), nil, S) end), "Pivot", mouth)
	kit:attr(kit.model:FindFirstChild("Brace"), "Reach", -2.4 * S)
	local chosen = env.WAND_CORE or "core_feather"
	kit:attr(kit:group("Core", function() kit:prop(chosen, CF(O + V(base.X + 0.02, mouthY + 0.12, base.Z) * S) * A(-90, 0, 0) * A(0, 0, 25), nil, S) end), "Pivot", mouth)
	kit:attr(kit:group("DepthGlow", function() kit:light(CF(O + V(base.X, mouthY - 0.3, base.Z) * S), { name = "CoreLight", color = "#ffe2a8", brightness = 0, range = 1.6 * S }) end), "Pivot", mouth)
	-- the tray of cores, to the right, turned a little towards the maker
	local tray = at(1.95, 0.02, 0.55, -10)
	kit:group("Tray", function()
		kit:prop("core_tray", tray, nil, S)
		local names = { "core_feather", "core_whisker", "core_hair", "core_scale", "core_plume", "core_string" }
		for i, n in names do
			local x = (-1.25 + (i - 0.5) * 2.5 / 6) * S
			kit:prop(n, tray * CF(x, 0.05 * S, -0.95 * S) * A(0, kit.r(-3, 3), 0), nil, S * (n == "core_feather" and 0.86 or 0.95))
		end
	end)
	kit:prop("core_tools", at(-1.7, 0.02, 1.35, 25), nil, S)
	kit:prop("core_candle", at(-2.05, 0.02, -0.9, 0), nil, S * 1.2)
	kit:light(at(-2.05, 0.5, -0.9), { name = "CandleLight", color = "#ffb060", brightness = 0.9, range = 2.4 * S })
	-- the lamp: same one as the maker's board, foot at the back left, hood over the cup
	-- it stands on a crate so that the hood clears the top of the wand
	local foot = V(-2.3, 2.1, -1.7)
	kit:prop("crate", at(foot.X, 0, foot.Z, 12), nil, 1.005 * S)
	local pivot, aim = foot + V(0, 1.9, 0), V(base.X, 2.6, base.Z)
	local reach = Kit.look(O + pivot * S, O + V(aim.X, pivot.Y, aim.Z) * S)
	kit:prop("still_lamp_base", at(foot.X, foot.Y, foot.Z, 20), nil, S)
	kit:attr(kit:marker("LampPivot", reach), "SwingOff", 55)
	kit:group("LampArm", function()
		kit:prop("still_lamp_arm", reach, nil, S)
		local head = reach * CF(0, -0.06 * S, -1.22 * S)
		kit:light(CF(head.Position) * Kit.look(V(0, 0, 0), O + aim * S - head.Position) * CF(0, 0, -0.9), { name = "KeyLight", kind = "Spot", angle = 95, color = "#ffd2a0", brightness = 2.6, range = 70, shadow = true })
	end)
	kit:group("Fill", function()
		kit:light(at(3.6, 4.2, 3.4), { color = "#8fa8ff", brightness = 0.4, range = 60 })
		kit:light(at(0.8, 2.6, 3.6), { color = "#ffe6c8", brightness = 1.0, range = 44 })
		kit:light(at(2.4, 1.6, 1.8), { color = "#ffd9a8", brightness = 0.7, range = 16 })
	end)
	fov(kit:marker("CoreCam", look(O + V(1.3, 3.0, 6.4) * S, O + V(0.5, 1.85, 0) * S)), 42)
	fov(kit:marker("CoreBore", look(O + V(base.X + 0.02, mouthY + 2.4, base.Z + 0.5) * S, O + V(base.X, mouthY, base.Z) * S)), 30)
	fov(kit:marker("CoreTray", look(O + V(2.3, 2.6, 2.6) * S, O + V(2.15, 0.1, 0.3) * S)), 34)
	fov(kit:marker("CoreSide", look(O + V(1.4, 3.6, 2.2) * S, O + V(base.X, mouthY - 0.3, base.Z) * S)), 30)
	return kit.model
end
