--!nocheck
-- THE CARVING BENCH. Where a wand is first cut from a blank. A corner of the workshop built four times life size and far from every other map, like world/Inspect.luau,
-- so that a camera can go a hand's width from the chisel. Owner: bench. The turner works at -Z; +X is the viewer's LEFT. Attribute Scale on the model = S.
--
-- IT GROWS. Everything a player buys is its own group and joins on to what is there. Show a group by giving its parts their Transparency back (see HIDING below):
--   Start   always there: the room, a shaving horse, a stump with a candle, a whittling knife, half a twig. The key light starts at the candle.
--   Bench   the heavy bench with its vice and the first tool rack, a split log with holes
--   Lathe   the pole lathe, strapped to the bench; its shavings; the chisel in use
--   Rack    the carved rack over the bench. The tools move from the log to it (attributes Block and Rack on each tool)
--   Lamp    the post socketed into the lathe's bed and the tin-shaded lamp. The key light moves to it
-- LIGHTS  one warm (KeyLight, group Key), one cool (group Fill, the moon through the window). Put the KeyLight part at marker KeyCandle (Start only), KeyBench (once there is a bench,
--   when group Candle also moves from its attribute Stump to Bench) or KeyLamp (lamp bought), and set the light's Brightness and Range from that marker's attributes.
-- HIDING  parts that start hidden have Transparency 1 and the attribute Shown = what it should be when seen.
--
-- MARKERS  BenchCam (the whole thing), BenchBlank (close on the wood), BenchTool (over the chisel; attribute Travel = Vector3 the camera moves by as CarveSim x goes 0 to 1),
--   BenchTreadle (the foot), BenchHorse (the humble start), BenchRack, BenchTop. Each has the attribute Fov.
-- MOVING GROUPS  each has the attribute Pivot (CFrame, world space). Move it with  part.CFrame = Pivot * motion * Pivot:Inverse() * restCFrame  for every part in it.
--   Blank       turns: Angles(a, 0, 0). The foot pushes: a goes negative (the near side comes down on to the chisel). The pole pulls: it turns back and nothing is cut.
--   Treadle     Angles(rad(-d), 0, 0), d = 0 (up, as built) to attribute Down (on the floor).
--   Pole        six groups Pole1..Pole6. It bends: acc = CFrame.identity; for i = 1, 6: acc *= Pivot_i * Angles(rad(-b), 0, 0) * Pivot_i:Inverse(); part.CFrame = acc * rest. b = 0 as built, attribute Bend at full pull.
--   CordUp / CordDown   one part each, stretched between two points: from the pole's tip (attribute Tip on group Pole, carry it along with Pole6) to the wood (attribute Wood), and from the wood to the
--               treadle (attribute Tie on group Treadle, carry it along). Size.Y = the distance, CFrame = the middle, up vector along the cord. CordWrap stays still: the wood turns inside it.
--   Rest        slides in to the work along its Pivot's look vector, 0 to 0.12 * S; take it off for sanding.
--   Tool        the chisel in use. Pivot = its cutting edge touching the wood at CarveSim x = 0, edge = 1. Move it in WORLD axes by  Vector3.new(-x * L, 0, 0) + In * (1 - edge) * R ; attributes L, R and In on the group. Tilt it
--               a few degrees about the Pivot with the stick. To use another one, take any Tool_<id> to the same Pivot. Attributes Block and Rack = where it lives.
--   PoppetR     slides along X to let the blank out (attribute Out). Wedge1, Wedge2: knock along their Pivot's look vector, 0 to 0.25 * S.
--   ViceJaw, ViceScrew  slide together along Z, the screw also turns: Angles(0, 0, a), 0.1 * S per turn.
--   HorseArm    Angles(0, 0, rad(a)), 0 (biting, as built) to attribute Open.
--   Lamp        swings from its hook: Angles(x, 0, z), a few degrees when a knot kicks. Carry KeyLight along.
-- THE WOOD  group Blank holds one group for each stage: Square, Round, Rough, Finished (swap by hiding) and Live, which can show anything CarveSim does:
--   Live has 64 slices, u = (i - 0.5) / 64. Raw_i shows while u > sim.x, Cut_i afterwards. Cut_i: Size = Vector3.new(size.X, k * size.Y, k * size.Z), k = the edge left there. Colour them with the wood's colour and a darker one.
--   Chalk_i and Chalk2_i are the line: they do NOT turn; put them at Axis * CFrame.new(rest X, +-sim:line(u) * R, -R * 1.04). Fade them with sim:lineAlpha(u). isPaper(u): show Paper_i in place of Raw_i.
--   Bending wood (sway), a crack or a bolt: offset slice i by a sine along the wand. Knots and cracks: clone Knot and Crack from group Spawn on to slice floor(k.x * 64) + 1; they turn with the blank.
-- SWAPPING  server/Meshes.luau replaces every part by its real mesh when the map loads (same name, size, place, attributes): look parts up after that, not before.
-- group Spawn (hidden): one of each shaving, chip, dust, knot and crack and slip (gouge, chatter) to clone; attribute Origin = where its own middle is.
-- PLAYED BY  src/shared/BenchRig.luau (moves everything from a CarveSim) and src/client/UI/BenchCarve.luau (the CARVE step). The chisel there cuts on TOP of the wood, as the 2D game shows it.
-- OUT (world/Stump): only the stump, and round it not a room but the verge beside the cart. For the morning's log while there is no shop yet (Shared/WorkPlace.stump).
return function(Kit, NAME, OUT)
	local kit = Kit.new(NAME or "Bench", 31)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local env = require("@lune/process").env -- switches for looking at the work, never used by the game's own build: STEP=1..5, STAGE=Square|Round|Rough|Finished, CARVE="oak,0.6", TREAD=0..1
	local step = tonumber(env.STEP) or 5
	local S = 4
	local O = V(-7500, 60, 4000)
	local function p(x, y, z) return O + V(x, y, z) * S end
	local function at(x, y, z, rx, ry, rz) return CF(p(x, y, z)) * A(rx or 0, ry or 0, rz or 0) end
	local function put(name, cf, lk, s) return kit:prop(name, cf, lk, S * (s or 1)) end
	local function mover(name, cf, props, lk)
		return kit:group(name, function(g)
			kit:attr(g, "Pivot", cf)
			for _, n in props do put(n, cf, lk) end
		end)
	end
	local function hide(g)
		for _, d in g:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Shown") == nil then
				d:SetAttribute("Shown", d.Transparency)
				d.Transparency = 1
			end
		end
	end
	local function upgrade(n, name, fn)
		local g = kit:group(name, fn)
		kit:attr(g, "Step", n)
		if n > step then hide(g) end
		return g
	end
	kit:attr(kit.model, "Scale", S)
	local tread = tonumber(env.TREAD) or 0
	local R0, LW = 0.2, 3.2 -- stock radius and wand length, in studs before scaling
	local axis = V(0, 4.1, -1.3)
	-- START ------------------------------------------------------------------------------------------------------------
	upgrade(1, "Start", function()
		if OUT then
			local r = kit.r
			kit:box(at(7.6, -0.62, -2), V(90, 1, 90) * S, "LeafyGrass", "#6a7050", { collide = false, shadow = false, skin = "moss" })
			for i, q in { { 7.6, -4.9, "floor_leaf_a" }, { -3, -2, "floor_moss_b" }, { 8, 7, "floor_leaf_b" }, { 19, -3, "floor_moss_a" }, { -4, 10, "floor_moss_c" }, { 19, 9, "floor_leaf_a" } } do put(q[3], at(q[1], i == 1 and 0.02 or -0.05, q[2], 0, i * 70, 0)) end
			put("cart_wheel_a", at(3.2, 1.25, -1.0, 0, 62, 0) * A(20, 0, -9)) -- a wheel leant on the crate, the crate, the pile, and the wood behind
			put("real_crate", at(2.2, 0, 0.3, 0, 30, 0)) put("real_sack", at(4.9, 0, 0.9, 0, 120, 0)) put("real_rope", at(5.2, 0, -2.2, 0, 10, 0), nil, 0.9)
			for i = 0, 8 do local row = i < 5 and 0 or 1 put("real_billet", at(7.6 + r(-0.1, 0.1), row * 0.57, -0.9 + (i - row * 5) * 0.72 + row * 0.36, r(-4, 4), r(-7, 7), r(-3, 3)), nil, r(0.92, 1.05)) end
			for _, q in { { -6, 9, "birch_real_a", 1 }, { 2.5, 15, "oak_real_a", 0.9 }, { -14, 18, "birch_real_b", 1 }, { 13, 21, "pine_real_a", 1 }, { -18, 4, "pine_mid", 1 }, { -12, 32, "oak_mid", 1 }, { 6, 34, "pine_mid", 1.1 }, { -28, 20, "pine_mid", 1 }, { 24, 30, "oak_mid", 1 } } do put(q[3], at(q[1], -0.1, q[2], 0, q[1] * 31, 0), nil, q[4]) end
			for i, q in { { 0, 5 }, { 4, 7.5 }, { -4, 4 }, { 9, 6.5 }, { -7, 7 }, { 12, 3.5 }, { -2, 10 }, { 7, 11 } } do put(({ "fern_real", "bracken_real_a", "grass_real", "bush_real_a" })[i % 4 + 1], at(q[1], 0, q[2], 0, i * 77, 0), nil, r(0.7, 1)) end
		else
			put("bench_floor", at(0, 0, 0))
			put("bench_wall", at(0, 0, 2.6))
			put("bench_wall_side", at(9.6, 0, 2.6))
			put("bench_wall_side", at(9.6, 0, -6.35))
			put("bench_wall_side", at(-9.3, 0, -6.4, 0, 180, 0))
			put("bench_window", at(-5.75, 4.95, 2.6))
			put("bench_beam", at(0, 9.6, 0.5))
			kit:box(at(0, 11.1, -3), V(20, 0.3, 13) * S, "WoodPlanks", "#1a120c", { shadow = false, collide = false }) -- so that no sky shows over the beam
		end
		local horse = at(6.75, 0, -2.95, 0, 158, 0)
		if not OUT then
			put("bench_horse", horse)
			local arm = horse * CF(1.0 * S, 1.98 * S, 0)
			kit:attr(mover("HorseArm", arm * A(0, 0, -7), { "bench_horse_arm" }), "Open", 16)
			mover("Twig", horse * CF(1.55 * S, 2.42 * S, 0) * A(0, 0, 2), { "bench_twig" })
		end
		local stump = at(7.6, 0, -4.9, 0, 40, 0)
		put("bench_stump", stump)
		-- the candle follows the work: on the stump at first, on the bench once there is one
		local onStump, onBench = stump * CF(-0.3 * S, 1.33 * S, 0.22 * S), at(3.35, 2.94, 0.55)
		local cg = mover("Candle", step == 1 and onStump or onBench, { "bench_candle" })
		kit:attr(cg, "Stump", onStump)
		kit:attr(cg, "Bench", onBench)
		mover("Knife", stump * CF(0.22 * S, 1.36 * S, -0.2 * S) * A(0, 150, 0), { "bench_knife" })
		for i, q in { { 5.2, -5.0, 30 }, { 5.9, -5.4, 200 }, { 4.7, -4.4, 80 }, { 6.6, -4.7, 140 }, { 5.6, -4.3, 300 } } do put(i % 2 == 0 and "bench_chip_c" or "bench_chip_a", at(q[1], 0.01, q[2], 0, q[3], 0)) end
		put("bench_shaving_a", at(5.35, 0.0, -4.6, 0, 60, 0))
	end)
	-- the morning job at the stump: a log, an axe, and what comes out. Hidden until Shared/SplitRig shows it
	local sp = at(7.6, 1.335, -4.9, 0, 90, 0)
	hide(kit:group("Split", function(g)
		kit:attr(g, "Pivot", sp)
		for n, m in { LogA = "bench_log_a", LogB = "bench_log_b", Axe = "bench_axe", Riven1 = "bench_riven", Riven2 = "bench_riven", Riven3 = "bench_riven" } do
			local q = put(m, sp)
			q.Name = n
			kit:attr(q, "Origin", sp)
		end
	end))
	-- BENCH ------------------------------------------------------------------------------------------------------------
	upgrade(2, "Bench", function()
		put("bench_top", at(0, 0, 0))
		put("bench_vice", at(-4.3, 2.75, -0.35))
		mover("ViceJaw", at(-4.3, 2.75, -0.86), { "bench_vice_jaw" })
		mover("ViceScrew", at(-4.3, 2.7, -1.1), { "bench_vice_screw" })
		put("bench_toolblock", at(0.1, 2.98, 1.95, 0, 1.5, 0))
		put("bench_mallet", at(-2.35, 3.3, 1.0, 90, 0, 0) * A(0, 0, -62))
		put("bench_oilstone", at(-3.75, 2.99, 1.2, 0, 14, 0))
		put("bench_strop", at(-1.15, 2.97, 0.75, 0, 171, 0))
		put("bench_wax", at(2.6, 2.98, 1.4, 0, 200, 0))
		put("bench_rag", at(4.1, 2.99, 0.95, 0, 24, 0))
		put("bench_rule", at(1.3, 2.97, 0.62, 0, 4, 0))
		put("bench_chalk", at(-0.05, 2.97, 0.45, 0, 70, 0))
		put("bench_dust", at(-2.8, 2.965, 0.2, 0, 10, 0))
	end)
	-- LATHE ------------------------------------------------------------------------------------------------------------
	local bed = V(0, 2.95, -1.3)
	local toolPivot, inUse
	upgrade(3, "Lathe", function()
		put("bench_bed", at(bed.X, bed.Y, bed.Z))
		put("bench_poppet_l", at(2.6, bed.Y, bed.Z))
		kit:attr(mover("PoppetR", at(-2.52, bed.Y, bed.Z), { "bench_poppet_r" }), "Out", V(-0.35 * S, 0, 0))
		mover("Wedge1", at(2.6, bed.Y - 0.72, bed.Z), { "bench_wedge" })
		mover("Wedge2", at(-2.52, bed.Y - 0.72, bed.Z), { "bench_wedge" })
		mover("Rest", at(0, 3.875, -1.94, 0, 180, 0), { "bench_rest" })
		-- the treadle: hinge under the bench, board out in front
		local up, down = 16, 2
		local hinge = at(0, 0.2, 0.35)
		put("bench_treadle_foot", at(0, 0, 0.35))
		local td = hinge * A(up - (up - down) * tread, 0, 0)
		local tr = mover("Treadle", td, { "bench_treadle" })
		kit:attr(tr, "Down", up - down)
		local tie = (td * CF(1.62 * S, 0.1 * S, -1.6 * S)).Position
		kit:attr(tr, "Tie", tie)
		-- the pole: six lengths, bent by its own weight; swung so that its tip stands over the cord
		local N, len, sag = 6, 5.3 / 6 * S, 1.2 + 1.6 * tread
		local butt = p(-2.75, 8.0, 2.25)
		local target = p(1.8, 8.75 - 0.42 * tread, -1.54)
		local chain, acc = {}, CF(0, 0, 0)
		for i = 1, N do
			acc = acc * A(-sag, 0, 0)
			chain[i] = acc
			acc = acc * CF(0, 0, -len)
		end
		local reach = acc.Position
		local base = CF(butt) * look(V(0, 0, 0), target - butt) * look(V(0, 0, 0), reach):Inverse()
		local tip
		local pg = kit:group("Pole", function()
			for i = 1, N do mover("Pole" .. i, base * chain[i], { "bench_pole_" .. i }) end
			tip = (base * chain[N] * CF(0, -0.07 * S, -len + 0.2 * S)).Position
		end)
		kit:attr(pg, "Tip", tip)
		kit:attr(pg, "Bend", 1.27)
		put("bench_pole_butt", CF(butt) * CF(0, 0.02 * S, 0.25 * S))
		local mid = (base * chain[4] * CF(0, 0, -0.1 * S)).Position
		-- the loop is drawn out to reach the hook in the beam
		local hook = p(-0.66, 9.12, 0.03)
		local rise = hook - mid
		local sl = put("bench_sling", CF(mid))
		for _, q in sl:GetChildren() do
			local k = (rise.Magnitude + 0.19 * S) / q.Size.Y
			q.Size = V(q.Size.X, q.Size.Y * k, q.Size.Z)
			q.CFrame = Kit.roblox.CFrame.fromMatrix(mid + rise.Unit * (q.Size.Y / 2 - 0.19 * S), V(1, 0, 0), rise.Unit, V(1, 0, 0):Cross(rise.Unit))
		end
		-- cords
		local front = V(0, 0, -0.236)
		local wood1, wood2 = O + (axis + front + V(1.82, 0, 0)) * S, O + (axis + front + V(1.62, 0, 0)) * S
		local function cord(name, prop, a, b)
			kit:group(name, function(g)
				kit:attr(g, "Wood", name == "CordUp" and b or a)
				local d = (a - b).Magnitude
				local side = V(1, 0, 0)
				local upv = (a - b).Unit
				local z = side:Cross(upv).Unit
				local cf = Kit.roblox.CFrame.fromMatrix(a, upv:Cross(z), upv, z)
				local m = kit:prop(prop, cf, nil, S)
				for _, part in m:GetChildren() do
					part.Size = V(part.Size.X, d, part.Size.Z)
					part.CFrame = cf * CF(0, -d / 2, 0)
				end
			end)
		end
		cord("CordUp", "bench_cord_up", tip, wood1)
		cord("CordDown", "bench_cord_down", wood2, tie)
		put("bench_cord_wrap", at(1.72, axis.Y, axis.Z))
		-- the wood
		local ax = at(axis.X, axis.Y, axis.Z)
		local show = env.CARVE and "Live" or env.STAGE or "Rough"
		local bl = kit:group("Blank", function(g)
			kit:attr(g, "Pivot", ax)
			kit:attr(g, "R", R0 * S)
			kit:attr(g, "L", LW * S)
			local id = env.CARVE and string.match(env.CARVE, "%a+")
			local own = id and { colors = { wood = require("../src/shared/Items").materials[id].color } } or nil
			put("bench_blank_spool", ax, own)
			put("bench_blank_tail", ax, own)
			for _, n in { "Square", "Round", "Rough", "Finished" } do
				local s = kit:group(n, function() put("bench_blank_" .. string.lower(n), ax) end)
				if n ~= show then hide(s) end
			end
		end)
		-- the live wood. With CARVE="oak,0.6" the real game rules are run here with a steady hand, so that a picture shows what a player would see
		local sim, edges, wood = nil, {}, nil
		if env.CARVE then
			local id, prog = string.match(env.CARVE, "(%a+),([%d%.]+)")
			local Carve = require("../src/client/UI/CarveSim")
			local Items = require("../src/shared/Items")
			sim = Carve.new({ wood = id, tier = Items.materials[id].tier, seed = 7 })
			wood = Items.materials[id].color
			local hand = 0
			while sim.x < tonumber(prog) and not sim.done do
				hand += 0.016
				sim:step(0.016, { target = sim:line(math.min(sim.x, 1)) + 0.02 * math.sin(hand * 7) })
				edges[math.clamp(math.floor(sim.x * 64) + 1, 1, 64)] = sim.edge
			end
			for i = 2, 64 do edges[i] = edges[i] or (i / 64 < sim.x and edges[i - 1]) or nil end
		end
		local function tint(hex, k) local c = Kit.hex(hex) return Kit.roblox.Color3.new(c.R * k, c.G * k, c.B * k) end
		kit.cur = bl
		local live = kit:group("Live", function()
			for i = 1, 64 do
				local u = (i - 0.5) / 64
				local cf = ax * CF((1.4 - u * LW) * S, 0, 0) 
				for _, k in { "Raw", "Cut", "Paper" } do
					local m = put(string.format("bench_cell_%s_%02d", string.lower(k), (i - 1) % 16 + 1), cf)
					m.Name = k .. "_" .. i
					local on = sim and ((k == "Cut") == (edges[i] ~= nil)) and (k == "Cut" or (k == "Paper") == sim:isPaper(u))
					for _, q in m:GetChildren() do
						if sim and k ~= "Paper" then q.Color = tint(wood, k == "Cut" and 1.08 or 0.6) end
						if k == "Cut" and edges[i] then q.Size = V(q.Size.X, q.Size.Y * edges[i], q.Size.Z * edges[i]) end
					end
					if not on then hide(m) end
				end
				local y = sim and sim:line(u) or 1
				for s, n in { "Chalk_", "Chalk2_" } do
					local st = put("bench_chalk_stroke", ax * CF((1.4 - u * LW) * S, (s == 1 and y or -y) * R0 * S, -R0 * 1.06 * S))
					local c = st:FindFirstChildWhichIsA("BasePart") or kit:box(ax * CF((1.4 - u * LW) * S, (s == 1 and y or -y) * R0 * S, -R0 * 1.06 * S), V(0.2, 0.06, 0.01), "SmoothPlastic", "#e6e0d0", { collide = false, shadow = false }) -- models not rebuilt yet: a plain bar
					c.Size = V(0.05 * S, 0.016 * S, math.max(c.Size.Z, 0.002))
					c.Name = n .. i
					c.CastShadow = false
					if not sim or edges[i] then
						c:SetAttribute("Shown", 0)
						c.Transparency = 1
					else c.Transparency = 1 - sim:lineAlpha(u) * 0.95 end
				end
			end
			if sim then
				for _, k in sim.knots do if k.x > sim.x then put("bench_knot", ax * CF((1.4 - k.x * LW) * S, 0, 0) * A(-60, 0, 0), { colors = { raw = "#" .. tint(wood, 0.5):ToHex() } }) end end
			end
		end)
		kit.cur = bl.Parent
		-- chisel at work. Its edge is on the wood where the cut has got to
		local d = V(-0.16, -0.3, -1).Unit
		local inn = V(0, -math.sin(math.rad(38)), math.cos(math.rad(38))) -- it meets the wood on the near side, 38 degrees above the axis
		local zed = (V(0, 1, 0) - d * d.Y).Unit
		toolPivot = Kit.roblox.CFrame.fromMatrix(O + (axis + V(1.4, 0, 0) - inn * R0) * S, d:Cross(zed), d, zed)
		local prog, cut = 0.55, 0.66
		if sim then prog, cut = sim.x, sim.edge end
		inUse = kit:group("Tool", function(g)
			kit:attr(g, "Pivot", toolPivot)
			kit:attr(g, "L", LW * S)
			kit:attr(g, "R", R0 * S)
			kit:attr(g, "In", inn)
			kit:attr(g, "Id", "thumbnail")
			local now = CF((V(-prog * LW, 0, 0) + inn * ((1 - cut) * R0)) * S) * toolPivot
			kit:attr(g, "Now", now) -- where it stands as built, half way along the wand
			put("bench_tool_thumbnail", now, nil, 0.84)
			kit:attr(g, "ToolScale", 0.84)
		end)
		-- shavings
		put("bench_drift", at(-0.5, 0, -1.35, 0, 0, 0))
		put("bench_shaving_c", at(-0.35, 3.0, -1.72, 0, 20, 0))
		put("bench_shaving_a", at(-1.0, 2.97, -0.9, 0, 200, 0))
		put("bench_shaving_b", at(0.7, 2.97, -1.65, 0, 95, 0))
		put("bench_shaving_a", at(-1.9, 0.01, -4.0, 0, 70, 0))
		put("bench_shaving_b", at(1.9, 0.01, -3.9, 0, 10, 0))
		for i = 1, 16 do put(i % 3 == 0 and "bench_chip_c" or i % 3 == 1 and "bench_chip_a" or "bench_chip_b", at(kit.r(-1.9, 1.3), 2.965, i % 2 == 0 and kit.r(-1.76, -1.55) or kit.r(-1.05, -0.85), 0, kit.r(0, 360), 0)) end
		for i = 1, 14 do put(i % 2 == 0 and "bench_chip_c" or "bench_chip_a", at(kit.r(-3.2, 3), 0.01, kit.r(-4.6, -2.7), 0, kit.r(0, 360), 0)) end
	end)
	-- TOOLS: they come with the lathe, live in the log, and move up when the rack is bought -------------------------------
	local rack = at(0.1, 5.7, 2.5)
	upgrade(4, "Rack", function()
		put("bench_rack", rack)
		put("bench_callipers", rack * CF(1.75 * S, -1.05 * S, -0.3 * S) * A(0, 0, 4), nil, 0.86)
		put("bench_dividers", rack * CF(-1.6 * S, -1.05 * S, -0.3 * S) * A(0, 0, -5), nil, 0.8)
	end)
	upgrade(3, "Tools", function()
		for i, id in { "gouge", "thumbnail", "skew", "flat", "parting", "hook", "scraper", "beader" } do
			do
				local x = (4.5 - i) * 0.5
				local inRack = rack * CF(x * S, -1.24 * S, -0.45 * S) * A(kit.r(-3, 1), kit.r(-12, 12), kit.r(-2, 2))
				local inBlock = at(0.1, 2.98, 1.95, 0, 1.5, 0) * CF(x * S, 0.06 * S, 0) * A(kit.r(-7, 2), kit.r(-20, 20), kit.r(-6, 6))
				local cf = step >= 4 and inRack or inBlock
				local g = id == "thumbnail" and inUse or mover("Tool_" .. id, cf, { "bench_tool_" .. id }) -- the fingernail gouge is the one in use: group Tool
				kit:attr(g, "Rack", inRack)
				kit:attr(g, "Block", inBlock)
			end
		end
	end)
	-- LAMP ------------------------------------------------------------------------------------------------------------
	local post = V(3.62, 2.4, -1.3)
	local turn = 14
	local lampHook = CF(O + post * S) * A(0, turn, 0) * CF(0, 7.6 * S - 2.4 * S, -2.1 * S)
	upgrade(5, "LampStand", function()
		put("bench_lamp_post", CF(O + V(post.X, 0, post.Z) * S) * A(0, turn, 0))
		mover("Lamp", lampHook, { "bench_lamp" })
	end)
	-- LIGHT -----------------------------------------------------------------------------------------------------------
	local flame = lampHook.Position + V(-1.35, -1.3, -0.5) * S
	local lampB, lampR, candB, candR = 3.8, 60, 3.2, 50
	local kl, kc = kit:marker("KeyLamp", CF(flame)), kit:marker("KeyCandle", at(6.6, 3.2, -5.6))
	local kb = kit:marker("KeyBench", at(2.0, 6.0, -3.4)) -- the candle on the bench; a little high and forward so that the wood is lit and not only the wax
	kit:attr(kit:attr(kb, "Brightness", 2.5), "Range", 52)
	kit:attr(kit:attr(kl, "Brightness", lampB), "Range", lampR)
	kit:attr(kit:attr(kc, "Brightness", candB), "Range", candR)
	local lit = step >= 5
	kit:group("Key", function() kit:light(lit and CF(flame) or step >= 2 and kb.CFrame or kc.CFrame, { name = "KeyLight", color = "#ffc27a", brightness = lit and lampB or step >= 2 and 2.5 or candB, range = lit and lampR or step >= 2 and 52 or candR, shadow = true }) end)
	kit:group("Fill", function() kit:light(at(-5.2, 6.9, -4.6), { color = "#b4c2f0", brightness = 3.0, range = 60 }) end)
	-- SPAWN -----------------------------------------------------------------------------------------------------------
	hide(kit:group("Spawn", function()
		for i, n in { "shaving_a", "shaving_b", "shaving_c", "chip_a", "chip_b", "chip_c", "dust", "knot", "crack", "gouge", "chatter" } do kit:attr(put("bench_" .. n, at(-6 + i, 0.5, -6)), "Origin", at(-6 + i, 0.5, -6)) end
	end))
	-- CAMERAS ---------------------------------------------------------------------------------------------------------
	local function cam(name, from, to, fov) return kit:attr(kit:marker(name, look(from, to)), "Fov", fov) end
	cam("BenchCam", p(0.9, 6.0, -16.5), p(0.75, 4.55, 0), 34)
	cam("BenchBlank", p(-0.4, 5.6, -5.6), p(-0.15, 4.05, -1.3), 38)
	kit:attr(cam("BenchTool", p(1.9, 5.15, -3.1), p(1.35, 4.05, -1.45), 40), "Travel", V(-LW * S, 0, 0))
	cam("BenchTreadle", p(-2.6, 3.4, -7.2), p(0.4, 0.9, -2.2), 42)
	cam("BenchHorse", p(3.6, 4.5, -10.8), p(6.5, 1.8, -3.4), 38)
	cam("BenchRack", p(0.2, 6.6, -5.2), p(0.1, 5.7, 2.4), 40)
	cam("BenchTop", p(-1.6, 6.4, -4.4), p(-1.3, 3.0, 0.9), 42)
	if OUT then for _, g in kit.model:GetChildren() do if (g:GetAttribute("Step") or 0) > 1 or g.Name == "Blank" or g.Name == "Tool" or g.Name == "Fill" then g:Destroy() end end end -- nothing of the shop's own bench
	return kit.model
end
