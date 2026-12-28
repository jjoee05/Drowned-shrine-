--!nonstrict
-- 1 THE FALLING OAK. Owner: night. One sentence: fell the giant oak with your wand; it falls towards the side you cut, so run. Then float the wood to your cart. (talk/night.md)
-- One button all night. No bars, no marks, no fight. The sums (blocks, wands, which way it goes) are shared/OakCut, the same on both sides; here is the truth, client/Missions/oak is the feeling.
-- Cues: oak {foot, lx, lz, tough}(keep) · oak_cut {s, seam}(keep) · oak_bite {id, by, q, pop, seam} · oak_crack {dir, t0, time}(keep) · oak_fall {hinge, axis, dir, from, angles, step, t0, hit, twist}(keep)
--       oak_logs {list = {{actor, heart, from}}, t0}(keep) · oak_lift {i, by} · oak_load {i, slot, by, t0} · oak_drop {i} · oak_home
-- Inputs: bite {id, seq} · grab {i} · load {} · drop {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require("./_kit")
local Oak = require(Shared.OakCut)
local WandMath = require(Shared.WandMath)
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = { whole = 17, clip = 36, crack = 2.6, reach = 52, carry = 46, windAfter = 170, seamTime = 7, neatTime = 11 }

local function reward(M)
	local d = M.data
	local n, heart = 0, false
	for _, b in d.logs or {} do
		if b.slot then
			if b.heart then heart = true else n += 1 end
		end
	end
	local mats = { oak = n + (if heart then 2 else 0) }
	if n > 0 or heart then
		mats.resin = 1 + (if heart then 1 else 0)
		mats.feather = 1 + (if d.grade == "whole" then 1 else 0) -- the owl pays her fare
	end
	return { success = n > 0 or heart, materials = mats, best = d.grade and M:line("best_" .. d.grade) or nil }
end
local function profile(M, p)
	local w = M.ctx.wandOf and M.ctx.wandOf(p) or nil
	return Oak.wand(w, w and WandMath.combat(w) or nil), w
end
local function pieces(M) -- the oak's own parts by name (none in a map without it)
	local g = M:group("Prop_night_oak")
	local r = {}
	for _, p in g and g:GetChildren() or {} do if p:IsA("BasePart") then r[p.Name] = p end end
	return r
end
local function play(M)
	local d = M.data
	local foot = M:marker("Oak").Position
	local cart, bed = M:marker("Cart"), M:marker("Bed")
	local want = Kit.unit(((M:marker("LaneA").Position + M:marker("LaneB").Position) / 2 - foot) * FLAT)
	local easy = M.ctx.mercy or 0
	local st = Oak.new((1 + 0.5 * (M:count() - 1)) * (1 - 0.1 * easy))
	d.st, d.bites = st, 0
	-- it has always leaned a little, some way or other
	local la, ll = M:rand(0, 2 * math.pi), 2.6 - 0.6 * easy
	local lx, lz = math.cos(la) * ll, math.sin(la) * ll
	M:keep("oak", { foot = foot, lx = lx, lz = lz, full = st.full })
	M:goal("fell")
	M:sound("tree_groan", foot + V3(0, 20, 0), { vol = 0.7 })
	-- what is in your hand, and what it will do out here
	local function tell(p)
		local pr, w = profile(M, p)
		if M.ctx.net then pcall(M.ctx.net.fire, p, "Toast", { text = (if w then w.name else "Gran's old stick") .. ". " .. Oak.words(w, pr), tone = "info", icon = "wand" }) end
	end
	M:spawn(function()
		task.wait(1.2)
		for _, p in M:players() do tell(p) end
	end)
	if M.ctx.nextWand then
		M:prompt(cart * CFrame.new(1.4, 3, 0.6), { action = "Take another wand", object = "The spare ones", dist = 8 }, function(p)
			if M.ctx.nextWand(p) then tell(p) else M:toast("one_wand", "info") end
		end)
	end

	-- ── the owl. She lives in it ──
	local hollow = M:marker("Hollow")
	local owl = M:actor("owl", Kit.face(hollow.Position, cart.Position - hollow.Position), { Anim = "idle", LookAt = cart.Position + V3(0, 5, 0) }, nil, "owl")
	local function owlLeaves()
		if d.owl then return end
		d.owl = true
		M:spawn(function()
			M:sound("owl", owl.Position)
			M:anim(owl, "alarmed")
			task.wait(0.8)
			M:anim(owl, "takeoff")
			M:fx("feathers", owl.CFrame, { n = 8 })
			local rail = M:marker("OwlRail").Position
			local from, t0, time = owl.Position, os.clock(), math.max(2, (rail - owl.Position).Magnitude / 15)
			task.wait(0.5)
			M:anim(owl, "fly")
			M:every(0.05, function()
				local k = math.min(1, (os.clock() - t0 - 0.5) / time)
				local s = k * k * (3 - 2 * k)
				local at = from:Lerp(rail, s) + V3(0, math.sin(s * math.pi) * 5, 0)
				M.Actor.move(owl, Kit.face(at, if k > 0.95 then foot - at else rail - from))
				if k > 0.88 and not d.owlDown then
					d.owlDown = true
					M:anim(owl, "land")
				end
				return k < 1
			end)
		end)
	end

	-- ── cutting ──
	local lastHit, stand, seam, seamT = {}, want, nil, 0 -- stand = from the trunk to whoever cut last
	local function publish() M:keep("oak_cut", { s = Oak.pack(st), seam = seam }) end
	local function setSeam(id, time)
		if seam then st.seam[seam] = nil end
		seam = id
		if id then st.seam[id] = true end
		seamT = os.clock() + time
	end
	local function after(out, neat)
		if #out.pop > 0 then
			d.pops = (d.pops or 0) + #out.pop
			if d.pops >= 4 then owlLeaves() end
			if out.seam then d.seams = (d.seams or 0) + 1 end
			setSeam(nil, 0)
			M:spawn(function() -- a breath, then the light shows somewhere near
				task.wait(1.1)
				if d.cracked or seam then return end
				local id = Oak.nextSeam(st, stand.X, stand.Z, M:rand())
				if id then
					setSeam(id, if neat then TUNE.neatTime else TUNE.seamTime)
					publish()
				end
			end)
		end
		publish()
	end
	M:on("bite", function(p, v)
		local id, seq, t = v.id, v.seq, os.clock()
		if d.cracked or type(id) ~= "number" or id % 1 ~= 0 or id < 1 or id > Oak.N or type(seq) ~= "number" or seq ~= seq or math.abs(seq) > 1e6 then return end
		local pr = profile(M, p)
		if t - (lastHit[p] or -9) < 0.8 / pr.rate or ((M:pos(p) - foot) * FLAT).Magnitude > TUNE.reach or not M:isUp(p) then return end
		lastHit[p] = t
		local out = Oak.bite(st, id, pr, seq)
		if not out then
			M:cueTo(p, "oak_cut", { s = Oak.pack(st), seam = seam }) -- it saw something that is no longer there
			return
		end
		d.bites += 1
		d.by, stand = p, (M:pos(p) - foot) * FLAT
		M:cue("oak_bite", { id = out.id, by = p.UserId, seq = seq, pop = out.pop, seam = out.seam, color = pr.color })
		after(out, pr.neat)
	end)
	local waited = 0
	while true do
		local dt = task.wait(0.1)
		waited += dt
		if next(st.burn) then
			local out = { pop = {}, hurt = {} }
			Oak.smoulder(st, dt, out)
			if #out.pop > 0 then
				M:cue("oak_bite", { id = out.pop[1], by = 0, seq = 0, pop = out.pop, color = "#ff8a3c" })
				after(out)
			end
		end
		if seam and os.clock() > seamT then
			setSeam(Oak.nextSeam(st, stand.X, stand.Z, M:rand()), TUNE.seamTime)
			publish()
		end
		d.cut = Oak.state(st)
		if d.cut >= Oak.FALL then break end
		if waited > TUNE.windAfter then -- ninety years is long enough: the wind finishes it
			d.wind = d.bites == 0
			M:toast("wind", "info")
			break
		end
	end

	-- ── it goes ──
	d.cracked = true
	setSeam(nil, 0)
	publish()
	local dx, dz = Oak.fallDir(st, lx, lz)
	local dir = V3(dx, 0, dz)
	-- never on the cart: a push of the elbow to one side if it must
	local toCart = (cart.Position - foot) * FLAT
	local side = V3(-dir.Z, 0, dir.X)
	local off, ahead = toCart:Dot(side), toCart:Dot(dir)
	if ahead > 0 and math.abs(off) < 12 then
		local turn = (12 - math.abs(off)) / toCart.Magnitude * (if off >= 0 then -1 else 1)
		dir = (dir * math.cos(turn) + side * math.sin(turn)).Unit
		side = V3(-dir.Z, 0, dir.X)
		d.spared = true
	end
	M:goal("run")
	M:keep("oak_crack", { dir = dir, t0 = workspace:GetServerTimeNow(), time = TUNE.crack })
	M:sound("tree_split", foot + V3(0, 6, 0))
	M:sound("tree_groan", foot + V3(0, 20, 0), { vol = 1 })
	owlLeaves()
	task.wait(TUNE.crack)
	local solid = M:group("OakTrunk")
	for _, p in solid and solid:GetDescendants() or {} do if p:IsA("BasePart") then p.CanCollide = false end end
	local hinge = foot + V3(0, Oak.PIVOT, 0) + dir * 4.5
	local far = M:ground(foot + dir * 40 + V3(0, 12, 0), 20, 80)
	local stop = math.rad(90) + math.clamp(math.atan2(hinge.Y - far.Y - 3.6, 40), math.rad(-6), math.rad(9))
	local from = math.rad(7)
	local angles, hit = Oak.swing(from, stop)
	local axis = Vector3.yAxis:Cross(dir)
	local err = math.deg(math.acos(math.clamp(dir:Dot(want), -1, 1)))
	d.err, d.dir = err, dir
	d.grade = if err <= TUNE.whole then "whole" elseif err <= TUNE.clip then "clip" else "smash"
	-- the gash in the trunk opens up and towards the cart
	local cartSide = if toCart:Dot(side) >= 0 then 1 else -1
	local open = (-dir * math.cos(math.rad(62)) + side * cartSide * math.sin(math.rad(62)))
	local twist = math.atan2(-open.Z, open.X)
	local fall = { hinge = hinge, axis = axis, dir = dir, from = from, angles = angles, step = 0.1, t0 = workspace:GetServerTimeNow() + 0.1, hit = hit * 0.1, twist = twist, foot = foot, grade = d.grade }
	M:keep("oak_crack", nil)
	M:keep("oak_fall", fall)
	M:sound("tree_fall", hinge)
	task.wait(0.1 + hit * 0.1)
	for i = 1, 5 do M:fx("dust", CFrame.new(M:ground(foot + dir * (12 + i * 9), 20, 80)), { size = 3 }) end
	M:fx("leafburst", CFrame.new(far + V3(0, 4, 0)), { size = 4 })
	M:sound("tree_crash", far)
	for _, p in M:up() do
		local v = (M:pos(p) - foot) * FLAT
		local along = v:Dot(dir)
		local s = v - dir * along
		if along > 3 and along < 62 and s.Magnitude < (if along < 34 then 8 else 13) then
			d.under = p
			M:hurt(p, if along < 34 then 34 else 15, M:pos(p) - s, { noward = true, sure = true })
			M:push(p, Kit.unit(s, side) * 38 + V3(0, 18, 0), 0.4)
		end
	end
	if d.under then M:award(d.under, M:line("award_under")) end
	-- the truth, for whoever comes later: everything where it lies
	local mv = CFrame.new(hinge) * CFrame.fromAxisAngle(axis, angles[#angles]) * CFrame.new(-hinge)
	local turned = CFrame.new(foot) * CFrame.Angles(0, twist, 0) * CFrame.new(-foot)
	for name, p in pieces(M) do
		local t = Oak.shows(name, st, true)
		if t then p.Transparency = t end
		if Oak.TOP[name] then p.CFrame = mv * (if string.sub(name, 1, 5) == "burst" then turned else CFrame.identity) * p.CFrame end
	end
	if solid then
		solid:PivotTo(mv * solid:GetPivot())
		M:spawn(function()
			task.wait(1.4)
			for _, p in solid:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = true end end
		end)
	end
	M:toast("land_" .. d.grade, if d.grade == "smash" then "bad" else "good")

	-- ── what was in it: lengths of heartwood, thrown out on the side where the cart is ──
	local n = if d.grade == "whole" then 5 elseif d.grade == "clip" then 4 else 3
	local list = {}
	d.logs = {}
	for i = 1, n do
		local heart = d.grade == "whole" and i == 1
		local along = 15 + (i - 1) * (30 / n)
		local at = M:ground(foot + dir * along + side * cartSide * (10.5 + (i % 2) * 2.4) + V3(0, 8, 0), 12, 60)
		local cf = CFrame.new(at + V3(0, 0.05, 0)) * CFrame.Angles(0, M:rand(0, 6.28), 0)
		local a = M:actor(if heart then "night_billet_heart" else "night_billet", cf, nil, nil, "billet" .. i)
		d.logs[i] = { a = a, heart = heart, at = cf }
		list[i] = { actor = a, heart = heart, from = foot + dir * along + V3(0, 7, 0), to = cf }
	end
	M:keep("oak_logs", { list = list, t0 = workspace:GetServerTimeNow() })
	task.wait(1.1)
	M:goal("carry")
	local function held(p)
		local r = {}
		for i, b in d.logs do if b.by == p then table.insert(r, i) end end
		return r
	end
	local function drop(p)
		for _, i in held(p) do
			local b = d.logs[i]
			b.by = nil
			b.at = CFrame.new(M:ground(b.a.Position + V3(0, 2, 0), 4, 40) + V3(0, 0.05, 0)) * b.a.CFrame.Rotation
			local _, y = b.a.CFrame:ToOrientation()
			b.at = CFrame.new(b.at.Position) * CFrame.Angles(0, y, 0)
			M.Actor.move(b.a, b.at)
			M:cue("oak_drop", { i = i, by = p.UserId, to = b.at })
			M:sound("chop", b.at, { pitch = 0.6, vol = 0.5 })
		end
	end
	M:on("grab", function(p, v)
		local b = type(v.i) == "number" and d.logs[v.i]
		if not b or b.by or b.slot or not M:isUp(p) or (b.a.Position - M:pos(p)).Magnitude > TUNE.carry then return end
		local pr = profile(M, p)
		if #held(p) >= pr.lift then return end
		b.by = p
		M:cue("oak_lift", { i = v.i, by = p.UserId, n = #held(p), steady = pr.steady, color = pr.color })
	end)
	M:on("drop", drop)
	d.loaded = 0
	M:on("load", function(p)
		if ((M:pos(p) - cart.Position) * FLAT).Magnitude > TUNE.carry then return end
		for _, i in held(p) do
			local b = d.logs[i]
			b.by = nil
			d.loaded += 1
			b.slot = d.loaded
			local q = Oak.BED[b.slot]
			local to = bed * CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(math.rad(q[4]), 0, 0)
			M:cue("oak_load", { i = i, slot = b.slot, by = p.UserId, from = b.a.CFrame, to = to, t0 = workspace:GetServerTimeNow() })
			M.Actor.move(b.a, to)
			if b.heart then
				d.heartBy = p
				M:award(p, M:line("award_heart"))
			end
			M.prize = reward(M)
		end
	end)
	M:every(0.06, function(dt)
		for i, b in d.logs do
			local p = b.by
			if p then
				if not M:isUp(p) or not table.find(M:players(), p) then drop(p) else
					local look = Kit.unit(M:look(p) * FLAT)
					local mine = held(p)
					local k = table.find(mine, i) or 1
					local right = look:Cross(Vector3.yAxis)
					local to = M:pos(p) + look * 5.5 + right * (if #mine > 1 then (k - 1.5) * 1.9 else 0) + V3(0, 0.2 + k * 0.5, 0)
					local at = b.a.Position:Lerp(to, math.min(1, dt * 9))
					M.Actor.move(b.a, CFrame.lookAt(at, at + look))
				end
			end
		end
	end)
	M:waitFor(function() return d.loaded >= n end, 600) -- the lantern, or dawn, ends it sooner
	M:goal("home")
	M:cue("oak_home", {})
	task.wait(1)
	if M.ctx.net then pcall(M.ctx.net.all, "Cutscene", "OakHome", { at = bed.Position + V3(0, 1, 0), seconds = 5, text = M:line("home_" .. d.grade), dark = true }) end
	M:sound("owl", M:marker("OwlRail").Position)
	task.wait(5)
	M.prize = reward(M)
	return M.prize
end
Kit.Lines.text.oak = {
	goals = {
		fell = "Fell the oak between the lanterns. It falls towards your cut",
		run = "RUN",
		carry = "Point at the wood and lift it. Take it to the cart",
		home = "That's the lot",
	},
	one_wand = "That's the only one you brought.",
	wind = "The wind gets tired of waiting, and does it for you.",
	land_whole = "Between the lanterns, in one piece. An acorn rolls to your boot and stops.",
	land_clip = "It clips the rocks. The best of it goes to splinters.",
	land_smash = "Rock. The whole hill hears it. There's some good wood in the wreckage.",
	home_whole = "Three hundred years of tree, and it fits on a handcart. The best bits always do.",
	home_clip = "Most of a tree. Nobody at home will know about the rest.",
	home_smash = "Firewood, mostly. But three good lengths of it.",
	best_whole = "Dropped between the lanterns", best_clip = "Dropped nearly between the lanterns", best_smash = "Dropped on a rock",
	award_under = "Stood Under The Tree", award_heart = "Carried The Heart",
}
return Kit.mission({ id = "oak", area = "Area_oak", minutes = 6, play = play, finish = reward, combat = false })
