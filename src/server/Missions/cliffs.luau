--!nonstrict
-- 6 THE LAST EMBER. Owner: nights. One sentence: carry the dying ember up the cliff, light every beacon on the way, and don't let the wind put it out.
-- Every beacon you light throws you up to the next ledge on its own hot air. At the top it goes dark in the nest, the storm knocks you off the cliff, and what you saved comes down after you.
-- Then: leave it its fire, or bottle it. (the fall and the flight: shared/night_ember)
-- One button: the ember floats after your wand; press at a cold beacon and the fire jumps across, and the ember is fed. When a gust comes, turn to face it and press: it breaks on your wand.
-- How big the flame is, is how much is left. Let it die to a spark and it goes home to the last beacon you lit: nothing is ever lost but a bit of cliff. No bar, no hands to open and close, no stranger with a lantern.
-- Cues: cl_ember {actor}(keep) · cl_heat {k} · cl_beacons {list}(keep) · cl_lit {i, at, from} · cl_gust {id, t, time, dir, k}(keep) · cl_broke {id, by, dir, left} · cl_hit {k} · cl_spark {on} · cl_reborn {at, t} · cl_all {t} · cl_up {from, to, t0, time, by} · cl_storm {t, dir} · cl_fall {plan, order}(keep) · cl_bird {actor, plan, order}(keep) · cl_cry {i} · cl_set {at} · cl_dark {i}      and pt_* (Missions/_point)
local Kit = require("./_kit")
local Point = require("./_point")
local Ride = require(game:GetService("ReplicatedStorage").Shared.night_ember)
local Actor = Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = { life = 36, gust = 0.42, gap = 7.5, gapTop = 5, warn = 1.9, blow = 1.4, spark = 7, reach = 30, bored = 130 }
local function reward(M)
	local d = M.data
	if d.how == "cruel" then return { success = true, materials = { phoenix = 3, stormpine = 2, resin = 1 }, best = M:line("best_cruel") } end
	if d.born then return { success = true, materials = { phoenix = if d.lost == 0 then 2 else 1, stormpine = 2, resin = 1 }, best = M:line(if d.lost == 0 then "best_perfect" else "best_kind") } end
	local n = d.lit or 0
	return { success = false, materials = { stormpine = if n >= 4 then 2 elseif n >= 2 then 1 else 0 } }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local shelters = M:markers("Shelter", 6)
	local nest, catch = M:marker("Nest").Position, M:marker("Catch")
	d.lit, d.lost, d.heat = 0, 0, 0.75
	local function floor(v) -- the ledge under this point, never the beach far below it
		local g = M:ground(v, 4, 6)
		return if math.abs(g.Y - v.Y) < 6 then g else v
	end
	local home = floor(M:marker("Arrive1").Position:Lerp(catch.Position, 0.6) + V3(0, 1, 0))
	local ember = M:actor("phoenix_ember", CFrame.new(home + V3(0, 0.2, 0)), { Anim = "sputter", Heat = d.heat }, nil, "ember")
	d.ember = ember
	M:keep("cl_ember", { actor = ember })
	-- ── fires: one at the bottom that is nearly out, six up the cliff that have been cold for a hundred years ──
	local fires = {}
	for i, cf in shelters do
		local at = floor(cf.Position)
		fires[i] = { i = i, at = at, lit = false }
		M:actor("real_firepit", CFrame.new(at) * CFrame.Angles(0, i * 1.3, 0), { Look = { scale = 1.05 } }, nil, "beacon" .. i)
	end
	d.fires = fires
	local function tellFires()
		local l = {}
		for i, f in fires do l[i] = { at = f.at, lit = f.lit } end
		M:keep("cl_beacons", { list = l })
	end
	tellFires()
	local P
	local function carrier() return P.by.ember end
	local function warm(v)
		d.heat = math.clamp(v, 0, 1)
		d.low = math.min(d.low or 1, d.heat)
		ember:SetAttribute("Heat", math.floor(d.heat * 50 + 0.5) / 50)
	end
	local function safe() -- the last fire that burns
		for i = #fires, 1, -1 do if fires[i].lit then return fires[i].at, i end end
		return home, 0
	end
	local function goalFor()
		if not carrier() then return "take" end
		return if d.lit >= #fires then "nest" elseif d.lit == 0 then "first" else "carry"
	end
	local function goHome() -- the ember, back to the last fire by itself
		local at = safe()
		d.sparkT = nil
		P.fly("ember", CFrame.new(at + V3(0, 1.3, 0)), 1.1, 9)
		P.set("ember", { on = true })
		warm(0.8)
		M:anim(ember, "idle")
		M:cue("cl_spark", { on = false })
		M:goal("take")
	end
	-- ── wind ──
	local gust, nextGust, gustN = nil, 11, 0
	local DIRS = { V3(1, 0, 0), V3(-1, 0, 0), V3(0.7, 0, 0.71), V3(-0.7, 0, 0.71) }
	local function sheltered(v)
		for _, f in fires do if ((f.at - v) * FLAT).Magnitude < 8 and math.abs(f.at.Y - v.Y) < 9 then return true end end
		return (v - home).Magnitude < 9
	end
	local function against(p, pr) -- a press into the wind
		local g = gust
		if not g or g.done or g.k <= 0 then return end
		local look = Kit.unit(M:look(p) * FLAT)
		if look:Dot(-g.dir) < 0.5 then return end
		local c = carrier()
		if c and c ~= p and (M:pos(c) - M:pos(p)).Magnitude > (if pr.wide > 0 then 34 else 17) then return end
		g.k -= if pr.trick == "shake" then 2 else 0.55 + 0.65 * pr.force + (if pr.neat then 0.15 else 0) + 0.1 * easy
		M:cue("cl_broke", { id = g.id, by = p.UserId, dir = g.dir, left = math.max(0, g.k), color = pr.color })
		M:sound("ward_hit", M:pos(p), { pitch = 0.8 })
		d.broke = (d.broke or 0) + 1
		if g.k <= 0 then g.by = p end
	end
	P = Point.new(M, { reach = TUNE.reach, hang = 4, hit = function(p, t, pr)
		if t.kind == "plume" then
			if P.by[t.id] then return nil end
			d.took = (d.took or 0) + 1
			return P.lift(p, t.id) and { gift = true } or nil
		elseif t.kind == "ember" then
			if carrier() or not P.lift(p, "ember") then return nil end
			d.started = true
			M:anim(ember, "shelter")
			d.sparkT = nil
			M:goal(goalFor())
			return { took = true }
		elseif t.kind == "fire" then
			local f = fires[t.fire]
			if not f or carrier() ~= p then return nil end
			local new = not f.lit
			if new then
				f.lit = true
				d.lit = 0
				for _, q in fires do if q.lit then d.lit += 1 end end
				d.by = p
			end
			d.sparkT = nil
			warm(1)
			Actor.anim(ember, "flare")
			M:cue("cl_spark", { on = false })
			if new then
				M:cue("cl_lit", { i = t.fire, at = f.at, from = ember.Position, n = d.lit })
				M:sound("match_light", f.at)
				M:sound("cast_fire", f.at, { vol = 0.8 })
				tellFires()
				M:goal(goalFor())
				if d.lit == #fires then M:toast("all", "good") end
				M:spawn(function() -- a new fire breathes in, and out
					task.wait(0.9)
					local top = floor(M:marker("Lift" .. t.fire).Position)
					local n = 0
					for _, q in M:up() do
						if (M:pos(q) - f.at).Magnitude < 17 then
							n += 1
							local from, to = M:feet(q), top + V3(0, 0, (n - 1) * 1.6)
							local time = 1.75
							M:hold(q, true)
							M:cue("cl_up", { from = from, to = to, t0 = workspace:GetServerTimeNow(), time = time, by = q.UserId })
							M:spawn(function()
								task.wait(time)
								if q.Parent then
									M:warp(q, CFrame.new(to) * catch.Rotation)
									M:hold(q, false)
								end
							end)
						end
					end
					d.lifts = (d.lifts or 0) + n
					M:sound("wind_gust", f.at, { pitch = 0.6, vol = 1 })
				end)
			end
			return { fed = true, new = new }
		elseif t.kind == "nest" then
			if carrier() ~= p then return nil end
			d.nested = p
			return { nest = true }
		end
		return nil
	end, press = function(p, pr) against(p, pr) end })
	d.P = P
	P.onLost = function(_, id) if id == "ember" then goHome() else P.free(id) end end
	P.put("ember", { actor = ember, up = 0.6, r = 1.4, kind = "ember" })
	for i, f in fires do P.put("f" .. i, { at = f.at, up = 1, r = 2.6, kind = "fire", fire = i, reach = TUNE.reach }) end
	P.put("nest", { at = nest, up = 1.5, r = 7, kind = "nest", reach = 44 })
	P.spares(CFrame.new(M:ground(M:marker("Exit").Position + V3(-3, 3, 0)) + V3(0, 3, 0)))
	M:goal("take")
	M:sound("phoenix_cry", home, { pitch = 0.8, vol = 0.6 })

	-- ── the climb ──
	local lastY = {}
	M:every(0.1, function(dt)
		if d.flying then return end
		for _, p in M:up() do -- who fell
			local y = M:pos(p).Y
			local s = lastY[p] or { y = y, t = 0 }
			lastY[p] = s
			local v = (y - s.y) / math.max(dt, 0.02)
			s.y = y
			s.t = if v < -26 and v > -400 then s.t + dt else 0
			local at, i = safe()
			local behind = not d.born and i > 1 and p ~= carrier() and y < at.Y - 60 -- left a long way below: fetched
			if s.t > 0.55 or behind then
				local fell = s.t > 0.55
				s.t = 0
				M:warp(p, CFrame.new(at + V3(0, 0.2, 0)) * catch.Rotation)
				s.y = M:pos(p).Y
				if fell then
					M:hurt(p, 12, at, { noward = true, sure = true })
					M:toast("fell", "bad")
					if p == carrier() then warm(math.max(0.15, d.heat - 0.25)) end
				end
			end
		end
	end)
	local t0 = os.clock()
	while not d.nested do
		local dt = task.wait(0.1)
		local now = workspace:GetServerTimeNow()
		local p = carrier()
		if not d.started and os.clock() - t0 > TUNE.bored then
			M:anim(ember, "out")
			M:goal("leave")
			task.wait(3)
			M.prize = reward(M)
			return M.prize
		end
		if p then
			local pr = P.wand(p)
			local snug = sheltered(M:pos(p))
			local rate = 1 / (TUNE.life * (1 + 0.35 * d.lost)) * (if pr.trick == "burn" then 0.45 elseif pr.trick == "deep" then 0.7 else 1) * (1 - 0.15 * easy) * (if snug then 0.3 else 1)
			if not d.sparkT then
				warm(d.heat - rate * dt)
				if d.heat <= 0.02 then
					d.sparkT = os.clock() + TUNE.spark + 2 * easy
					d.sparks = (d.sparks or 0) + 1
					M:anim(ember, "sputter")
					M:sound("phoenix_cry", ember.Position, { pitch = 1.3, vol = 0.8 })
					M:goal("spark")
					M:cue("cl_spark", { on = true, time = TUNE.spark })
				elseif ember:GetAttribute("Anim") ~= "flare" then M:anim(ember, if gust and not gust.done and now > gust.t then "gust" else "idle") end
			elseif os.clock() > d.sparkT then -- that was that. It goes back by itself
				d.lost += 1
				M:toast("out", "bad")
				goHome()
			end
			-- the next gust
			if not gust then
				nextGust -= if snug then dt * 0.3 else dt
				if nextGust <= 0 then
					gustN += 1
					local up = d.lit / #fires
					local dir = Kit.unit(M:pick(DIRS))
					gust = { id = gustN, t = now + TUNE.warn + 0.25 * easy, dir = dir, k = 0.8 + 0.5 * up }
					M:keep("cl_gust", { id = gustN, t = gust.t, time = TUNE.blow, dir = dir, k = gust.k })
					M:sound("wind_gust", M:pos(p) - dir * 30, { vol = 0.5 })
				end
			elseif not gust.done and now > gust.t then
				gust.done = true
				gust.till = now + TUNE.blow
				if gust.k > 0 and not snug then
					local take = TUNE.gust / (1 + 0.25 * d.lost) * math.min(1.2, gust.k) * (1.25 - 0.6 * pr.steady) * (if pr.trick == "light" then 0.6 elseif pr.trick == "deep" then 0.75 else 1) * (1 - 0.12 * easy)
					if not d.sparkT then warm(d.heat - take) end
					d.blown = (d.blown or 0) + 1
					M:cue("cl_hit", { k = gust.k, dir = gust.dir })
					if d.blown == 1 then M:toast("wind", "info") end
				elseif gust.by and not d.first then
					d.first = true
					M:toast("broke", "good")
				end
			elseif gust.done and now > gust.till then
				gust = nil
				M:keep("cl_gust", nil)
				nextGust = Kit.lerp(TUNE.gap, TUNE.gapTop, d.lit / #fires) + M:rand(-1, 1.5) + easy * 0.7
			end
		elseif gust then
			gust = nil
			M:keep("cl_gust", nil)
			nextGust = 6
		end
	end

	-- ── the nest ──
	M:keep("cl_gust", nil)
	local who = d.nested
	local cup = floor(nest + V3(0, 1, 0)) + V3(0, 0.6, 0)
	P.fly("ember", CFrame.new(cup), 1, 5)
	P.set("ember", { on = false })
	P.set("nest", { on = false })
	d.flying = true
	M:goal("back")
	task.wait(1.1)
	M:anim(ember, "out") -- it goes out. That's all. Nothing happens
	M:sound("phoenix_cry", cup, { pitch = 1.4, vol = 0.5 })
	task.wait(1.9)
	M:toast("dark", "info")
	task.wait(0.8)
	-- the wind you have been breaking all night comes back for you, from behind the hill, and it is much too big
	local tStorm = workspace:GetServerTimeNow() + 1.7
	M:cue("cl_storm", { t = tStorm, dir = V3(0, 0, 1) })
	M:sound("wind_gust", cup - V3(0, 0, 40), { vol = 1, pitch = 0.55 })
	task.wait(1.7)
	local order = {}
	for _, q in M:up() do
		if #order < 4 then
			table.insert(order, q.UserId)
			M:hold(q, true)
		end
	end
	local land = Kit.face(M:ground(home + V3(0, 6, 8)), V3(0, 0, -1))
	local list_ = {}
	for i, f in fires do list_[i] = f.at end
	local plan = { t0 = workspace:GetServerTimeNow(), top = V3(cup.X + (if cup.X > 16 then 0 else 8), cup.Y + 2, cup.Z + 20), fires = list_, land = land }
	local function clock() return workspace:GetServerTimeNow() - plan.t0 end
	local function sent() return { t0 = plan.t0, top = plan.top, fires = plan.fires, land = plan.land } end
	local total = Ride.total(plan)
	d.plan, d.fell = plan, true
	M:keep("cl_fall", { plan = sent(), order = order })
	M:goal("fall")
	task.wait(math.max(0, Ride.WAKE - clock()))
	M:cue("cl_reborn", { at = cup, t = workspace:GetServerTimeNow() })
	M:sound("phoenix_rebirth", cup)
	P.drop("ember")
	ember:Destroy()
	M:keep("cl_ember", nil)
	local bird = M:actor("phoenix", Ride.bird(plan, Ride.WAKE), { Look = { scale = Ride.SIZE, groups = { form = "reborn" } }, Anim = "glide", Heat = 1 }, nil, "phoenix")
	M:keep("cl_bird", { actor = bird, plan = sent(), order = order })
	d.born, d.how = true, "kind"
	M.prize = reward(M)
	d.cries = 0
	local off = M:on("cry", function(p)
		if d.how2 or os.clock() - (d.cryT or 0) < 0.5 or not table.find(order, p.UserId) then return end
		d.cryT = os.clock()
		d.cries += 1
		M:sound("phoenix_cry", bird.Position, { vol = 1, pitch = 0.9 + 0.1 * (d.cries % 3) })
		local i, dd = Ride.near(plan, bird.Position)
		M:cue("cl_cry", { i = if dd < 60 then i else nil })
	end)
	while clock() < total do
		task.wait(0.1)
		local t = clock()
		if t > Ride.CATCH and M.live ~= false and d.fell == true then
			d.fell = "caught"
			M:goal("fly")
			M:sound("phoenix_cry", bird.Position, { vol = 1 })
		end
		local cf = Ride.bird(plan, math.min(t, total))
		M:anim(bird, if t < Ride.CATCH then "glide" elseif t > total - 1.2 then "land" elseif cf.LookVector.Y > 0.05 or t < Ride.CATCH + 2 then "fly" else "glide")
		Actor.move(bird, cf, 40)
		if #M:up() == 0 then break end
	end
	if type(off) == "function" then off() end
	d.how2 = true
	M:keep("cl_fall", nil)
	M:keep("cl_bird", nil)
	Actor.move(bird, land, 0)
	M:anim(bird, "offer")
	local n = 0
	for _, q in M:players() do
		if table.find(order, q.UserId) then
			n += 1
			M:warp(q, Kit.face(M:ground((land * CFrame.new((n - 2.5) * 3.4 + 1.7, 5, -13)).Position), -land.LookVector))
			M:hold(q, false)
		end
	end
	M:cue("cl_set", { at = land.Position })
	if not (who and who.Parent and M:isUp(who)) then who = M:up()[1] end
	if not who then return M.prize end
	bird:SetAttribute("LookAt", M:pos(who) + V3(0, 1.5, 0))
	M:goal("ask")
	M:grade({
		{ text = "Kept the ember alight", k = 1 - d.lost / 3, w = 2, n = if d.lost == 0 then "never lost it" else `lost it {d.lost}`, tip = "Turn your back to a gust, or stand behind a rock, before it comes" },
		{ text = "Ghosts of the wind broken", k = (d.broke or 0) / 6, n = tostring(d.broke or 0), tip = "Strike the wind when it has a face" },
		{ text = "Quick up the cliff", k = 1 - (os.clock() - M.t0 - 200) / 200, n = `{math.floor((os.clock() - M.t0) / 60)}:{string.format("%02d", math.floor((os.clock() - M.t0) % 60))}`, tip = "Go between gusts, all of the way to the next fire" },
	})
	task.wait(1.8)
	Actor.anim(bird, "bow")
	task.wait(2)
	M:anim(bird, "offer") -- and there it stands, the whole fire of it open to you, while you make up your mind
	local c = M:choice(who, { speaker = "narrator", key = "ask", auto = 24, choices = { { id = "kind", text = M:line("ask_kind") }, { id = "cruel", text = M:line("ask_cruel") } } }, { timeout = 25, default = "kind" }) or "kind"
	d.how = c
	M:ally("phoenix", if c == "cruel" then "wronged" else "kind")
	M.prize = reward(M)
	if not (who.Parent and M:isUp(who)) then who = M:up()[1] or who end
	if c == "cruel" then -- all of it, in a jar. And the fires go with it, from the top
		M:goal("done")
		M:sound("phoenix_cry", bird.Position, { pitch = 0.7 })
		for h = 1, 8 do
			bird:SetAttribute("Heat", 1 - h / 8)
			task.wait(0.12)
		end
		local at = bird.Position + V3(0, 3.4, 0)
		bird:Destroy()
		local jar = M:actor("phoenix_ember", CFrame.new(at), { Anim = "shelter", Heat = 1, Look = { scale = 1.6 } }, nil, "core")
		P.put("core", { actor = jar, r = 1.8, kind = "plume", reach = 60, on = false })
		if who.Parent then P.lift(who, "core") end
		for i = #fires, 1, -1 do
			task.wait(0.55)
			fires[i].lit = false
			M:cue("cl_dark", { i = i })
			M:sound("wind_gust", fires[i].at, { vol = 0.5, pitch = 1.3 })
		end
		tellFires()
		M:toast("jar", "info")
		task.wait(2.6)
		P.dawn(at + V3(0, 3, 0), "dark_home")
		return M.prize
	end
	M:cue("cl_all", { t = workspace:GetServerTimeNow() })
	M:toast("born", "good")
	Actor.anim(bird, "takeoff")
	M:sound("phoenix_cry", bird.Position, { vol = 1 })
	local up, mid = 0, land.Position + V3(0, 0, 20)
	M:every(0.05, function(dt) -- up, and round over the whole beach
		up += dt
		if up < 0.35 then return end
		if up > 1.1 then M:anim(bird, "fly") end
		local a = -math.pi / 2 + up * 0.8
		local r = math.min(30, 20 + up * 3)
		local at = mid + V3(math.cos(a) * r, math.min(34, (up - 0.35) * 9), math.sin(a) * r)
		local ahead = V3(-math.sin(a), 0.1, math.cos(a))
		Actor.move(bird, CFrame.lookAt(at, at + ahead), 14)
	end)
	task.wait(2.2)
	n = if d.lost == 0 then 2 else 1
	M:goal("plume")
	for i = 1, n do -- and something comes down, turning over
		local from = bird.Position
		local at = M:ground(M:pos(who) + V3(i * 3 - 4, 6, 4), 6, 30) + V3(0, 3.4, 0)
		local a = M:actor("core_plume", CFrame.new(from), { Look = { scale = 2 } }, nil, "plume" .. i)
		P.put("p" .. i, { actor = a, r = 1.8, kind = "plume", reach = 60, on = false })
		task.wait(0.1)
		P.fly("p" .. i, CFrame.new(at) * CFrame.Angles(0.6, i * 2, 0.3), 2.6, 4)
		M:spawn(function()
			task.wait(1.6)
			P.set("p" .. i, { on = true })
		end)
	end
	M:sound("phoenix_sing", bird.Position, { vol = 0.9 })
	M:waitFor(function() return (d.took or 0) >= n end, 14)
	if d.lost == 0 and who.Parent then M:award(who, M:line("award_never")) end
	if (d.broke or 0) >= 6 and M:up()[1] then M:award(M:pick(M:up()), M:line("award_wind")) end
	task.wait(2.5)
	P.dawn(mid + V3(0, 14, 0), if d.lost == 0 then "home_two" else "home")
	return M.prize
end
Kit.Lines.text.cliffs = {
	goals = {
		take = "Something is nearly out. Pick it up with your wand",
		first = "Take it up the cliff. Light the cold beacons with it",
		carry = "On to the next beacon. When the wind comes, face it and press",
		spark = "ONE SPARK LEFT. Get it to a fire!",
		nest = "All lit. Put it in the nest at the top",
		back = "Wait for it",
		fall = "Ah",
		fly = "Press, and it sings",
		ask = "It has you, and it has set you down",
		done = "Back to the lantern",
		plume = "It's dropped something for you",
		leave = "Back to the lantern",
	},
	wind = "Turn into the wind and press. Your wand will break it.",
	broke = "It breaks on your wand like a wave.",
	out = "It goes out. Far below, the last fire you lit coughs, and there it is again.",
	fell = "The last fire you lit is still burning. That's where you wake up.",
	all = "Every beacon on the cliff. Ships will be very confused.",
	dark = "It goes out. That's all. You were too late.",
	ask = "It bends its head to you. It is all fire, and there's a jar in your bag. A jar of that would light a shop for a year.",
	ask_kind = "Let it go", ask_cruel = "Bottle it (3 plumes, no bird)",
	jar = "It doesn't fight. It fits in the jar quite easily. The beacons go out, top to bottom.",
	dark_home = "One warm jar. Seven cold fires.",
	born = "You carried it up. It carried you down. That's fair.",
	home = "Seven fires on the cliff, and one in the sky.",
	home_two = "Seven fires on the cliff, one in the sky, and two feathers too warm to pocket.",
	best_perfect = "It never went out", best_kind = "Lit every beacon on the cliff", best_cruel = "Bottled the last one",
	award_never = "Kept It In", award_wind = "Broke The Wind (Not Like That)",
}
return Kit.mission({ id = "cliffs", area = "Area_cliffs", minutes = 8, combat = false, play = play, finish = reward })
