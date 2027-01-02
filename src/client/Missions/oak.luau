--!nonstrict
-- The Falling Oak, the part you see and feel. Owner: nights. This file is the cutting and the fall; then Missions/night_ride takes over. Rules and truth: server/Missions/oak; the sums: shared/OakCut (the same on both
-- sides, so your own press is answered on the frame the spell lands and the server only confirms it).
--   cutting   the block you hit jumps, loosens, and flies out as solid wood. The hole is really there. Amber light in the grain = hit here and the whole slab goes
--   the crown leans out over the drop, late and heavy, on a spring; every blow shivers it. That is the only meter there is
--   the fall  one table of angles from the server; bark lets go, the ground jumps, and so do you
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Oak = require(Shared.OakCut)
local WandMath = require(Shared.WandMath)
local ClientState = require("../ClientState")
local Me = require("../Feel/Me")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local AMBER = Color3.fromHex("#ffb04a")
local SPEED = 190 -- studs a second: a spell you see go, never one you wait for
return function(C)
	local Draw = C.Draw
	local st, foot, lx, lz = Oak.new(), nil, 0, 0
	local parts, home, top, topHome = {}, {}, {}, {} -- [name] = part, its place; the pieces that lean and fall
	local tree = nil -- "stand" | "crack" | "fall" | "down"
	local loose = {} -- [name] = {k = how far out it sits, v}
	local mine = {} -- my own bites, so that the server's word for them is not played twice

	-- ── the dot in the middle. Amber on something your wand can touch ──
	local dot, dotStroke
	do
		local ok, stage = pcall(function() return C.Ui.stage() end)
		if ok and stage then
			dot = Instance.new("Frame")
			dot.Name, dot.AnchorPoint, dot.Position, dot.Size = "Aim", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(9, 9)
			dot.BackgroundColor3, dot.BackgroundTransparency, dot.BorderSizePixel, dot.ZIndex = Color3.fromHex("#f3e9d2"), 0.35, 0, 3
			local c = Instance.new("UICorner")
			c.CornerRadius, c.Parent = UDim.new(0.5, 0), dot
			dotStroke = Instance.new("UIStroke")
			dotStroke.Color, dotStroke.Transparency, dotStroke.Thickness = Color3.new(0, 0, 0), 0.6, 1.5
			dotStroke.Parent = dot
			dot.Parent = stage
			C:keep(dot)
		end
	end
	local dotK = 0
	local function aimDot(on, dt)
		if not dot then return end
		dotK += ((if on then 1 else 0) - dotK) * math.min(1, dt * 16)
		dot.Size = UDim2.fromOffset(9 + 7 * dotK, 9 + 7 * dotK)
		dot.BackgroundColor3 = Color3.fromHex("#f3e9d2"):Lerp(AMBER, dotK)
	end

	-- ── my wand ──
	local seenWand, prof = nil, nil
	local function wand()
		local i = Me.info()
		local w = i and i.wandId and ClientState.data.wands and ClientState.data.wands[i.wandId] or nil
		if not prof or w ~= seenWand then
			local ok, c = pcall(function() return w and WandMath.combat(w) end)
			seenWand, prof = w, Oak.wand(w, ok and c or nil)
		end
		return prof
	end

	-- ── the tree's own parts ──
	local function gather()
		local map = workspace:FindFirstChild(C.area or "Area_oak")
		local g = map and map:FindFirstChild("Prop_night_oak", true)
		if not g then return false end
		for _, p in g:GetChildren() do
			if p:IsA("BasePart") and not parts[p.Name] then
				parts[p.Name], home[p.Name] = p, p.CFrame
				if Oak.TOP[p.Name] then
					table.insert(top, p)
					table.insert(topHome, p.CFrame)
				end
			end
		end
		return next(parts) ~= nil
	end
	local function show(name, down)
		local p = parts[name]
		local t = p and Oak.shows(name, st, down == true)
		if t and p.Transparency ~= t then p.Transparency = t end
	end
	local function showAll(down) for name in parts do show(name, down) end end
	local function showRound(id)
		show(Oak.name(id)) show(Oak.name(id, true))
		for _, j in Oak.round(id) do show(Oak.name(j)) end
		show("heart") show("stump_end") show("top_end")
	end
	local function outward(id) local s = Oak.cell(id) local x, z = Oak.dir(s) return V3(x, 0, z) end
	local function middle(id) local x, y, z, fx, fz = Oak.centre(id) return foot + V3(x, y, z), foot + V3(fx, y, fz) end

	-- ── solid wood in the air ──
	local flying = {}
	local MAXFLY = if C.small then 10 else 24
	local function fling(id, hard, dirPush)
		local _, k = Oak.cell(id)
		local src, bark = parts[Oak.name(id)], if k == 1 then parts[Oak.name(id, true)] else nil
		if not src then return end
		if #flying >= MAXFLY then
			for _, q in flying[1].l do q.p:Destroy() end
			table.remove(flying, 1)
		end
		local at = home[src.Name]
		local f = { cf = at, l = {}, t = 0, rest = false }
		for _, s in { src, bark } do
			local ok, p = pcall(function() return s:Clone() end)
			if ok and p then
				p.Transparency, p.CastShadow, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = 0, true, true, false, false, false
				for _, tag in { "MeshSwap" } do pcall(function() p:RemoveTag(tag) end) end
				p.CFrame = home[s.Name]
				p.Parent = C.folder
				table.insert(f.l, { p = p, rel = at:ToObjectSpace(home[s.Name]) })
			end
		end
		local out = outward(id)
		local side = V3(-out.Z, 0, out.X)
		f.v = out * (11 + 9 * hard + math.random() * 5) + side * ((math.random() - 0.5) * 9) + V3(0, 7 + math.random() * 7 + 4 * hard, 0) + (dirPush or Vector3.zero)
		f.w = side * -(3 + math.random() * 5) + V3((math.random() - 0.5) * 4, (math.random() - 0.5) * 5, (math.random() - 0.5) * 4)
		f.floor = (Draw.ground(at.Position + out * 9, 4, 30)).Y + 0.5
		table.insert(flying, f)
	end
	C:frame(function(dt)
		dt = math.min(dt, 0.05)
		for i = #flying, 1, -1 do
			local f = flying[i]
			f.t += dt
			if not f.rest then
				f.v -= V3(0, 52 * dt, 0)
				local at = f.cf.Position + f.v * dt
				local turn = f.w.Magnitude * dt
				local rot = if turn > 1e-4 then CFrame.fromAxisAngle(f.w.Unit, turn) * f.cf.Rotation else f.cf.Rotation
				if at.Y < f.floor and f.v.Y < 0 then
					at = V3(at.X, f.floor, at.Z)
					local fall = -f.v.Y
					if fall > 7 then
						C:sound("bolt_wood", at, { pitch = 0.62 + math.random() * 0.15, vol = math.min(0.8, fall / 26) })
						C:fx("dust", CF(at), { small = true, size = 0.5 })
					end
					f.v = V3(f.v.X * 0.45, fall * 0.24, f.v.Z * 0.45)
					f.w *= 0.4
					if fall < 4 then f.rest = true end
				end
				f.cf = CF(at) * rot
				for _, q in f.l do q.p.CFrame = f.cf * q.rel end
			elseif f.t > 14 then -- it sinks into the leaves
				f.cf -= V3(0, dt * 0.5, 0)
				for _, q in f.l do q.p.CFrame = f.cf * q.rel end
				if f.t > 17 then
					for _, q in f.l do q.p:Destroy() end
					table.remove(flying, i)
				end
			end
		end
	end)
	C:keep(function() for _, f in flying do for _, q in f.l do q.p:Destroy() end end end)

	-- ── the light in the grain ──
	local seam = { id = nil, k = 0, strokes = {} }
	local seamLamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = AMBER, 9, 0, false
	lamp.Parent = seamLamp
	-- until the first blow: a ring round it, the same as round the wood on the bench (client/UI/Lesson): this is the thing that is meant
	local mark = Instance.new("BillboardGui")
	mark.Name, mark.LightInfluence, mark.AlwaysOnTop, mark.MaxDistance, mark.Size, mark.Enabled = "Mark", 0, true, 140, UDim2.new(1.7, 16, 1.7, 16), false
	local hoop, edge, round = Instance.new("Frame"), Instance.new("UIStroke"), Instance.new("UICorner")
	hoop.AnchorPoint, hoop.Position, hoop.Size, hoop.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8), 1
	edge.Color, edge.Thickness, round.CornerRadius = Color3.fromHex("#ffe2a8"), 3.5, UDim.new(0.5, 0)
	edge.Parent, round.Parent, hoop.Parent = hoop, hoop, mark
	mark.Parent = seamLamp
	local tint = {}
	local function clearSeam()
		for p, c in tint do p.Color = c end
		table.clear(tint)
		for _, s in seam.strokes do Draw.free(s.p) end
		seam.strokes, seam.id, seam.k = {}, nil, 0
		lamp.Brightness = 0
	end
	local function setSeam(id)
		if id == seam.id then return end
		clearSeam()
		if not id or not foot or st.gone[id] then return end
		seam.id = id
		local mid, face = middle(id)
		local out = outward(id)
		local side = V3(-out.Z, 0, out.X)
		-- which face can be seen? the outer one, unless something stands in front of it
		local s, k, h = Oak.cell(id)
		local open, at = out, face
		if k > 1 and not st.gone[Oak.id(s, k - 1, h)] then
			for _, q in { { s + 1, h, side }, { s - 1, h, -side }, { s, h + 1, V3(0, 1, 0) }, { s, h - 1, V3(0, -1, 0) } } do
				if q[2] >= 1 and q[2] <= Oak.H and st.gone[Oak.id(q[1], k, q[2])] then
					open = q[3]
					at = mid + open * 0.75
					break
				end
			end
		end
		at += open * (if k == 1 then -0.25 else 0.12)
		local a, b = open:Cross(if math.abs(open.Y) > 0.5 then out else Vector3.yAxis).Unit, if math.abs(open.Y) > 0.5 then out else Vector3.yAxis
		for line = 1, 3 do -- cracks that run with the grain
			local x = (line - 2) * 0.55 + (math.random() - 0.5) * 0.2
			local p0 = at + a * x - b * (0.62 - math.random() * 0.15)
			for j = 1, 4 do
				local p1 = p0 + b * (0.27 + math.random() * 0.1) + a * ((math.random() - 0.5) * 0.3)
				table.insert(seam.strokes, { p = Draw.stroke(p0, p1, 0.05 + 0.05 * math.sin(j / 5 * math.pi), AMBER, { trans = 1 }), off = line * 0.7 + j * 0.35 })
				p0 = p1
			end
		end
		seamLamp.CFrame = CF(at + open * 0.8)
		for _, n in { Oak.name(id), Oak.name(id, true) } do if parts[n] then tint[parts[n]] = parts[n].Color end end
		C:sound("grain_read", at, { vol = 0.35, pitch = 1.1 })
	end
	C:keep(clearSeam)
	C:frame(function(dt, t)
		mark.Enabled = seam.id ~= nil and not C.firstCut and not C.late
		if mark.Enabled then
			local k = 0.72 + 0.16 * math.sin(t * 4.2)
			hoop.Size, edge.Transparency = UDim2.fromScale(k, k), 0.1 + 0.3 * (0.5 + 0.5 * math.sin(t * 4.2))
		end
		if not seam.id then return end
		seam.k = math.min(1, seam.k + dt * 3)
		local beat = 0.75 + 0.25 * math.sin(t * 5.2)
		lamp.Range = if C.firstCut then 9 else 20 -- the first one is seen from where you arrive
		lamp.Brightness = seam.k * (1.5 + 0.9 * beat) * (if C.firstCut then 1 else 1.8)
		for p, c in tint do p.Color = c:Lerp(AMBER, seam.k * 0.4 * beat) end
		for _, s in seam.strokes do s.p.Transparency = 1 - seam.k * (0.55 + 0.45 * math.sin(t * 5.2 - s.off)) end
	end)

	-- ── the crown on its spring ──
	local lean = { a = 0, v = 0, dir = nil, want = 0, last = 99, cr = nil }
	local fall = nil
	local cfs = {}
	local function place(m)
		for i, h in topHome do cfs[i] = m * h end
		if #top > 0 then workspace:BulkMoveTo(top, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	end
	local function tilt(dir, angle, pivot) return CF(pivot) * CFrame.fromAxisAngle(Vector3.yAxis:Cross(dir), angle) * CF(-pivot) end
	local function measure()
		local f = Oak.state(st)
		local x, z = Oak.fallDir(st, lx, lz)
		lean.want = math.rad(0.7 + 4.8 * math.min(1, f / Oak.FALL) ^ 1.7)
		lean.goal = V3(x, 0, z)
		lean.dir = lean.dir or lean.goal
		return f
	end
	local function shiver(k) lean.v += math.rad(k) end

	-- ── what a blow looks like, whoever struck it ──
	local function struck(d, own)
		local at, face = middle(d.id)
		local out = outward(d.id)
		local near = own or (C:eye() - at).Magnitude < 40
		C:fx("castHit", CFrame.lookAt(face, face + out), { color = d.color or "#ffd58a", power = if d.seam then 0.8 else 0.15 })
		C:sound("bolt_wood", face, { pitch = 0.95 + math.random() * 0.15 })
		C:sound("chop", face, { pitch = 0.95 + 0.4 * (1 - math.clamp(st.hp[d.id] / st.full, 0, 1)), vol = 0.75 })
		if near then C:fx("woodchips", CFrame.lookAt(face, face + out + V3(0, 0.3, 0)), { small = #d.pop == 0 }) end
		if own then
			C:shake(0.05 + 0.05 * math.min(3, #d.pop), 0.14)
			C:rumble(0.18 + 0.2 * math.min(2, #d.pop), 0.35, 0.08)
		end
		shiver(0.25)
		loose[d.id] = loose[d.id] or { k = 0 }
		loose[d.id].kick = 1
		for i, id in d.pop do
			fling(id, if d.seam then 1 else 0.3)
			loose[id] = nil
			showRound(id)
			if i == 1 then
				C:sound("wood_crack", at, { pitch = 1.05 + math.random() * 0.2, vol = 0.8 })
				C:fx("dust", CF(face), { small = true, size = 0.8 })
				shiver(1.1)
			end
		end
		if d.seam then
			C:sound("crack", at, { pitch = 0.8, vol = 1 })
			C:fx("embers", CF(face), { size = 0.6, time = 0.4 })
			C:shake(0.22, 0.3)
			if own then C:rumble(0.7, 0.6, 0.18) end
			shiver(2.4)
		end
		if #d.pop > 0 and measure() > Oak.FALL * 0.6 then C:sound("creak", foot + V3(0, 14, 0), { pitch = 0.6 + math.random() * 0.15, vol = 0.9 }) end
	end
	C:on("oak", function(d)
		foot, lx, lz = d.foot, d.lx, d.lz
		st = Oak.new()
		st.full = d.full
		for i = 1, Oak.N do st.hp[i] = d.full end
		tree = tree or "stand"
		local calm = 0
		C:every(0.5, function() -- the map may still be arriving, a few pieces at a time: look until nothing new has come for three seconds
			local n = #top
			if not gather() then return nil end
			showAll(tree == "down")
			measure()
			calm = if #top == n then calm + 1 else 0
			return if parts.trunk and calm >= 6 then false else nil
		end)
	end)
	C:on("oak_bite", function(d)
		if d.by == (C.uid or 0) and mine[d.seq] then
			mine[d.seq] = nil
			return
		end
		struck(d, false)
	end)
	C:on("oak_cut", function(d) -- the truth. Usually what is on the screen already
		local was = table.clone(st.gone)
		Oak.unpack(st, d.s)
		for i = 1, Oak.N do if (was[i] == true) ~= (st.gone[i] == true) then showRound(i) end end
		st.seam = {}
		if d.seam then st.seam[d.seam] = true end
		setSeam(d.seam)
		measure()
	end)

	-- ── point and press ──
	local seq, nextAt, down, bolts = math.random(1, 9e5), 0, false, {}
	local function aimTree()
		if not foot or tree ~= "stand" then return nil end
		local o, l = C:eye()
		local q = o - foot
		local id, dist, x, y, z = Oak.aim(st, q.X, q.Y, q.Z, l.X, l.Y, l.Z, 48)
		if not dist then return nil end
		return id, foot + V3(x, y, z)
	end
	local function throw(id, at)
		local p = wand()
		seq += 1
		local my = seq
		nextAt = os.clock() + 1 / p.rate
		C:gesture("cast", math.max(1, p.rate / 1.9))
		C:sound("cast", nil, { pitch = 0.95 + math.random() * 0.12, vol = 0.7 })
		local eye, look = C:eye()
		local tip = C.tip and C:tip() or (CFrame.lookAt(eye, eye + look) * CF(0.5, -0.4, -1.4)).Position
		C:fx("cast", CFrame.lookAt(tip, at), { color = p.color, power = 0.1 })
		local b = Draw.bolt(Draw.color(p.color), 0.7)
		local far = (at - tip).Magnitude
		bolts[my] = { b = b, from = tip, to = at, t = 0, time = math.max(0.03, far / SPEED), id = id }
	end
	C:frame(function(dt)
		for my, q in bolts do
			q.t += dt
			local k = math.min(1, q.t / q.time)
			q.b.move(q.from:Lerp(q.to, k), q.to - q.from)
			if k >= 1 then
				bolts[my] = nil
				q.b.stop()
				if tree == "stand" and q.id then
					local id = q.id
					if st.gone[id] or not Oak.exposed(st, id) then id = (aimTree()) end -- a friend was quicker
					local out = id and Oak.bite(st, id, wand(), my)
					if out then
						mine[my] = true
						C:send("bite", { id = id, seq = my })
						struck({ id = out.id, pop = out.pop, seam = out.seam, color = wand().color }, true)
						if out.seam then clearSeam() end
						if C.firstCut == nil then
							C.firstCut = true
							C:hint(nil)
						end
					end
				else C:fx("castHit", CFrame.lookAt(q.to, q.from), { color = wand().color, power = 0.1 }) end
			end
		end
	end)
	C:keep(function() for _, q in bolts do q.b.stop() end end)

	local function press()
		if tree == "stand" then
			if os.clock() < nextAt then return end
			local id, at = aimTree()
			if at then throw(id, at) end
		end
	end
	local release = C:grab({ "Cast" }, function(_, d)
		down = d
		if d then press() end
	end)
	C:keep(release)
	-- one thing at a time, in the order it is done: walk up to it; and only where the wand reaches, the button (2 Jan: the button was named sixty paces off, where it does nothing)
	local told, toldAt = nil, C:now() + 1.2
	C:frame(function(_, t)
		if C.firstCut or tree ~= "stand" or not foot or C.late or t < toldAt then return end
		local r = C:me()
		if not r then return end
		local far = ((r.Position - foot) * V3(1, 0, 1)).Magnitude
		local say = if far > (if told == "near" then 47 else 41) then "far" else "near"
		if say == told then return end
		told, toldAt = say, t + 0.5
		if say == "far" then C:hint("Move", "Walk up to the oak") else C:hint("Cast", "Hold: aim at the light") end
	end)
	C:frame(function(dt)
		if down and tree == "stand" and os.clock() >= nextAt then press() end
		local on = false
		if tree == "stand" then on = (aimTree()) ~= nil end
		aimDot(on, dt)
	end)

	-- loosened blocks: out a little further with every blow, and a jump when they are hit
	C:frame(function(dt)
		for id, l in loose do
			if st.gone[id] or tree ~= "stand" then loose[id] = nil else
				l.k += ((1 - math.clamp(st.hp[id] / st.full, 0, 1)) * 0.34 - l.k) * math.min(1, dt * 20)
				l.kick = math.max(0, (l.kick or 0) - dt * 7)
				local off = outward(id) * (l.k + 0.1 * l.kick)
				for _, n in { Oak.name(id), Oak.name(id, true) } do if parts[n] then parts[n].CFrame = home[n] + off end end
			end
		end
	end)

	-- ── leaning, going, gone ──
	C:on("oak_crack", function(d)
		tree = "crack"
		clearSeam()
		C:hint(nil)
		lean.dir = lean.dir or d.dir
		lean.goal, lean.cr = d.dir, d
		C:sound("wood_crack", foot + V3(0, 6, 0), { pitch = 0.7 })
		C:shake(0.35, 0.8)
		C:rumble(0.6, 0.4, 0.5)
		for i, at in { 0.5, 1.0, 1.35, 1.65, 1.9, 2.1, 2.3 } do -- faster and faster
			C:after(at, function()
				C:sound("crack", foot + V3(0, 6, 0), { pitch = 0.7 + i * 0.05, vol = 0.5 + i * 0.07 })
				C:shake(0.08 + i * 0.03, 0.2)
				C:rumble(0.2 + i * 0.05, 0.3, 0.1)
				if i % 2 == 0 then
					local _, face = middle(Oak.id(i * 2, 1, 2))
					C:fx("woodchips", CF(face), { small = true })
				end
			end)
		end
	end)
	local function land()
		tree = "down"
		showAll(true)
		local d = fall
		local at = d.foot + d.dir * 34
		local r = C:me()
		local dist = r and (r.Position - at).Magnitude or 60
		local k = math.clamp(1.15 - dist / 110, 0.25, 1)
		C:shake(1 * k, 1.5)
		C:rumble(1, 1, 0.55)
		C:sound("slam", at, { vol = 1 })
		for i = 1, 6 do
			local q = Draw.ground(d.foot + d.dir * (8 + i * 9), 12, 50)
			C:fx("dust", CF(q), { size = 4 })
			C:after(i * 0.05, function() C:fx("leafburst", CF(q + V3(0, 2, 0)), { size = 3 }) end)
		end
	end
	local function finalPlace(d)
		local m = tilt(d.dir, d.angles[#d.angles], d.hinge)
		for i in top do cfs[i] = m * topHome[i] end
		if #top > 0 then workspace:BulkMoveTo(top, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	end
	C:on("oak_fall", function(d)
		fall = d
		if tree == "down" then return end
		tree = "fall"
		if C.late or C:now() > d.t0 + d.hit + 3 then -- it fell before you came
			C:every(0.5, function()
				if not gather() then return nil end
				tree = "down"
				showAll(true)
				return false
			end)
			fall = nil
			return
		end
		C:hint(nil)
	end)
	local tick2, creakT = 0, 0
	C:frame(function(dt, t)
		if not foot or #top == 0 then return end
		if fall and tree == "fall" or fall and fall.settling then
			local d = fall
			local s = math.max(0, (t - d.t0) / d.step)
			local i = math.floor(s)
			local a0 = if i < 1 then d.from else d.angles[math.min(i, #d.angles)]
			local a1 = d.angles[math.clamp(i + 1, 1, #d.angles)]
			local a = a0 + (a1 - a0) * (s - i)
			if not d.snapped and a > math.rad(14) then -- the last of it tears
				d.snapped = true
				for id = 1, Oak.N do
					local _, k, h = Oak.cell(id)
					if h > 1 and not st.gone[id] and math.random() < (if k == 1 then 0.12 else 0.05) then fling(id, 0.4, -d.dir * 6) end
				end
				for name, p in parts do if string.match(name, "^[bc]_.*_[23]$") then p.Transparency = 1 end end
				if parts.heart then parts.heart.Transparency = 1 end
				if parts.splinters then parts.splinters.Transparency = 0 end
				C:sound("tree_split", foot + V3(0, 6, 0), { vol = 1 })
				C:fx("dust", CF(foot + V3(0, 6, 0)), { size = 2 })
			end
			if a > math.rad(40) and not d.wind then
				d.wind = true
				C:sound("wind_gust", d.foot + d.dir * 30, { vol = 1, pitch = 0.8 })
				C:fx("leafburst", CF(d.foot + d.dir * 30 + V3(0, 26, 0)), { size = 5 })
			end
			place(tilt(d.dir, a, d.hinge))
			if t >= d.t0 + d.hit and tree == "fall" then
				d.settling = true
				land()
			end
			if i >= #d.angles then
				d.settling = false
				finalPlace(d)
				fall = nil
			end
			return
		end
		if tree ~= "stand" and tree ~= "crack" or not lean.goal then return end
		-- heavy: a slow spring that is always late, and a breath of wind
		dt = math.min(dt, 0.05)
		if lean.cr then
			local k = math.clamp((t - lean.cr.t0) / lean.cr.time, 0, 1)
			lean.want = math.rad(5.5) + math.rad(1.5) * k * k
		end
		lean.v += ((lean.want - lean.a) * 9 - lean.v * 1.3) * dt
		lean.a = math.clamp(lean.a + lean.v * dt, 0, math.rad(8))
		lean.dir = lean.dir:Lerp(lean.goal, math.min(1, dt * (if lean.cr then 3 else 0.8)))
		if lean.dir.Magnitude < 0.05 then lean.dir = lean.goal end
		local a = lean.a + math.rad(0.12) * math.sin(t * 0.9)
		tick2 += dt
		if tick2 > 1 / 45 and math.abs(a - lean.last) > 1e-5 then
			tick2, lean.last = 0, a
			local piv = foot + V3(0, Oak.PIVOT, 0) + lean.dir.Unit * 4.5
			place(tilt(lean.dir.Unit, a, piv))
		end
		-- it talks, more as it weakens
		creakT -= dt
		if creakT < 0 then
			local w = lean.want / math.rad(5.5)
			creakT = 9 - 6.5 * w + math.random() * 3
			if w > 0.3 then C:sound(if w > 0.7 then "tree_groan" else "creak_soft", foot + V3(0, 16, 0), { vol = 0.3 + 0.5 * w, pitch = 0.8 + math.random() * 0.2 }) end
			if w > 0.45 then C:fx("leafburst", CF(foot + V3(math.random(-12, 12), 24, math.random(-12, 12))), { small = true, size = 2 }) end
		end
	end)

	-- ── and then ──
	C:on("ride", function(d)
		if C.ride then
			C.ride.news(d)
			return
		end
		C.ride = require("./night_ride")(C, d, { wand = wand, hands = function() -- the ride wants the buttons and the middle of the screen
			release()
			down = false
			if dot then dot.Visible = false end
			tree = "gone"
		end })
	end)
end
