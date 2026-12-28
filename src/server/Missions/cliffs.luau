--!nonstrict
-- 6 THE LAST EMBER. The phoenix dies on the shingle, three times, and has to be carried up the cliff in somebody's hands.  find → carry (gusts: your back to the wind, hands closed; hands open or it chokes) → two lamp-keepers, one of them not → the nest: be a wall → reborn, or broken in half.  Owner: missions.
-- The ember: heat 0..1 (the bar) and air 0..1 (only the hands know). The alcoves (Shelter1-6) rekindle it and are where a fall puts you back. At 0 heat one spark is left: breathe on it (3 breaths a night, more after lost tries).
-- The lamp-keepers stand in Shelter2 and Shelter4, in either order. The honest one has one odd thing, the wrong one two that agree (one Mark). The flame knows. Let the honest one help → they walk on the windy side. Send the wrong one off → the ember flares, and a second plume.
-- Kept in flags.lastEmber = { n, met = "spotted"|"fooled"|"passed"|nil, breaths = used }, flags.allies.phoenix = "kind" | "wronged", flags.hushedTip = { sign, day } when spotted.
-- Cues: cl_begin{bird} cl_ember{actor,by} cl_gust{t,time,dir,k} cl_carry(me){on} cl_hands(me){air,e} cl_shelter{at} cl_dark{at} cl_steps{at,k} cl_nest{at} cl_reborn{at,t} cl_broken{at}      Inputs: cup {on}
local Kit = require("./_kit")
local Actor = Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = {
	wind = 0.2, idle = 0.0035, loose = 0.012, breath = 3.4, fresh = 1.7, choke = 0.1, rest = 0.11, -- the ember: per second, or seconds of air
	gap = 8.5, gapTop = 5.5, warn = 1.7, blow = 2.6, breaths = 3, spark = 14, hatch = 24, slow = 0.86, cup = 0.55,
}
Kit.Lines.text.cliffs = require("./_cliffs_words")
local COAT = { "#6b4b2e", "#4a5a52" }
local function keeperLook(k)
	return { groups = { body = "stout", outfit = "coat", cloak = "short", head = if k == 1 then "round" else "long", nose = "big", hair = "short", beard = "none", hat = "cap", extra = "scarf" }, colors = { skin = "#d0a283", outfit = COAT[k], cloak = "#3d4238", hat = "#4a3a2a", trim = "#c79a3c", eyes = "#3a4a52" } }
end
local MARKS = { cold = { "FrostBreath", "Gloves" }, quiet = { "StillChest", "WrongHands" }, absent = { "NoShadow", "LateBlink" } }

local function reward(M)
	local d = M.data
	if d.way == "kind" then
		local two = d.met == "spotted" or d.setHeat >= 0.6 and d.breaths == 0
		return { success = true, materials = { phoenix = if two then 2 else 1, stormpine = 2, resin = 1 }, best = M:line(if d.met == "spotted" then "best_spotted" elseif d.breaths == 0 then "best_perfect" else "best_kind") }
	elseif d.way == "taken" then return { success = true, materials = { phoenix = 2, resin = 2 }, best = M:line("best_taken") } end
	return { success = false, materials = if (d.leg or 0) >= 8 then { stormpine = 2 } elseif (d.leg or 0) >= 4 then { stormpine = 1 } else {} }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local ally = M.flags.allies and M.flags.allies.phoenix
	local mem: any = { n = ((M.flags.lastEmber or {}).n or 0) + 1 }
	M:flag("lastEmber", mem)
	d.heat, d.air, d.leg, d.breaths, d.safe = 0.9, 1, 0, 0, 0
	local arrive = M:marker("Arrive1").Position
	local climbs, shelters = M:markers("Climb", 12), M:markers("Shelter", 6)
	local nest = M:marker("Nest")
	local function floor(v) -- the ledge under this point, never the beach far below it
		local g = M:ground(v, 4, 6)
		return if math.abs(g.Y - v.Y) < 6 then g else v
	end

	-- ── the ember, wherever it is ──
	local ember: any, carrier, take = nil, nil, nil
	local cups = {}
	M:on("cup", function(p, v) cups[p] = v.on == true or nil end)
	local function warm(v)
		d.heat = math.clamp(v, 0, 1)
		if ember then ember:SetAttribute("Heat", math.floor(d.heat * 50 + 0.5) / 50) end
	end
	local function tell() M:keep("cl_ember", ember and { actor = ember, by = carrier and carrier.UserId or 0 } or nil) end
	local function give(p) -- into somebody's hands; nil puts it on the ground where it is
		if carrier == p then return end
		if carrier and carrier.Parent then
			M:cueTo(carrier, "cl_carry", { on = false })
			carrier:SetAttribute("Ember", nil)
		end
		carrier, d.carrier = p, p
		if p then
			cups[p] = nil
			d.air = 1
			p:SetAttribute("Ember", true)
			M:cueTo(p, "cl_carry", { on = true })
		else Actor.move(ember, CFrame.new(floor(ember.Position)), 0) end
		tell()
	end
	-- ── wind ──
	local gust, nextGust, fixed = nil, 6, nil
	d.windOn = true
	local function blow(dir, k)
		local t = workspace:GetServerTimeNow() + TUNE.warn + easy * 0.2
		gust = { t = t, time = TUNE.blow, dir = dir, k = k }
		d.gust = gust
		M:keep("cl_gust", gust)
		M:sound("wind_gust", nil, { vol = 0.35 + 0.4 * k })
	end
	local function blowing()
		local t = workspace:GetServerTimeNow()
		return if gust and t >= gust.t and t < gust.t + gust.time then gust else nil
	end
	local function sheltered(v)
		for i, s in shelters do if ((s.Position - v) * FLAT).Magnitude < 6.5 and math.abs(s.Position.Y - v.Y) < 9 then return i end end
		return nil
	end
	local escort: any = nil
	-- how much of the wind gets at it: 0 none, 1 all
	local function exposed(g, at)
		local e = 1
		if carrier then
			local look = Kit.unit(M:look(carrier) * FLAT, -g.dir)
			e = 1 - math.clamp((look:Dot(g.dir) + 0.25) / 1.05, 0, 1) * 0.9
			if cups[carrier] then e *= 0.4 end
			if escort then e *= 0.35 end
		end
		for _, p in M:up() do
			if p ~= carrier then
				local v = (M:pos(p) - at) * FLAT
				if v.Magnitude < (if d.phase == "wall" then 13 else 7.5) and math.abs(M:pos(p).Y - at.Y) < 7 and v.Magnitude > 0.5 and v.Unit:Dot(-g.dir) > 0.6 then
					e *= if d.phase == "wall" then 0.1 else 0.25
					local s = M:sense(p)
					if not s.wall then
						s.wall = true
						M:award(p, M:line("award_wall"))
					end
					break
				end
			end
		end
		return e
	end
	-- ── one spark ──
	local sparkT, breathe = nil, nil
	local function spark()
		if d.lost then return end
		if d.breaths >= TUNE.breaths + easy then
			d.lost = true
			return
		end
		sparkT = TUNE.spark
		local back = M.goalKey
		M:anim(ember, "sputter")
		M:toast("spark", "bad")
		M:goal("spark")
		M:sound("heartbeat_loop", ember.Position, { vol = 0.7 })
		if take then take.enable(false) end
		breathe = M:prompt(ember, { action = "Breathe on it", object = "One spark", hold = 1.3, dist = 9 }, function()
			if not sparkT then return end
			sparkT = nil
			breathe.destroy()
			d.breaths += 1
			mem.breaths = d.breaths
			warm(0.45)
			d.air = 1
			M:anim(ember, "flare")
			M:sound("match_light", ember.Position)
			M:fx("embers", CFrame.new(ember.Position), {})
			M:toast(if d.breaths >= TUNE.breaths + easy then "breathed_last" else "breathed", "good")
			if take then take.enable(true) end
			M:goal(if back == "spark" then "carry" else back)
		end)
	end
	local lowSaid, smokeSaid, slowT, restSaid = false, -99, 0, {}
	local function goalFor() return if d.phase == "wall" then "wall" elseif not carrier then "drop" elseif d.leg >= #climbs then "top" else "carry" end
	local function tend(dt) -- everything that happens to an ember in a tenth of a second
		if not ember or d.lost then return end
		local now = workspace:GetServerTimeNow()
		if carrier and not (carrier.Parent and M:isUp(carrier) and M:root(carrier)) then
			give(nil)
			M:toast("dropped", "bad")
			M:goal("drop")
		end
		if carrier then
			local r = M:root(carrier)
			Actor.move(ember, CFrame.new(M:pos(carrier) + r.CFrame.LookVector * 1.3 + V3(0, 0.1, 0)), 0)
		end
		local at = ember.Position
		if sparkT then
			sparkT -= dt
			if sparkT <= 0 then
				breathe.destroy()
				sparkT = nil
				d.lost = true
			end
			return
		end
		if d.busy or d.talk or d.asking then return end -- the weather waits for good manners
		local g = blowing()
		local home = sheltered(at)
		local cup = carrier and cups[carrier]
		local e = 0
		if g then
			e = if home then 0 else exposed(g, at)
			ember:SetAttribute("Wind", g.dir * math.max(0.12, e) * g.k)
		else ember:SetAttribute("Wind", V3(0, 0, 0)) end
		d.e = e
		local h = d.heat - dt * (if carrier or d.phase == "wall" then TUNE.idle else TUNE.loose)
		h -= dt * e * (g and g.k or 0) * TUNE.wind * (1 - easy * 0.15)
		d.air = math.clamp(d.air + dt * (if cup then -1 / TUNE.breath else 1 / TUNE.fresh), 0, 1)
		if cup and d.air <= 0 then
			h -= dt * TUNE.choke
			if now - smokeSaid > 9 then
				smokeSaid = now
				M:toast("smoke", "bad")
			end
		end
		if home and d.phase ~= "wall" then
			h = math.max(h, math.min(1, d.heat + dt * TUNE.rest))
			if home > d.safe then d.safe = home end
			if not restSaid[home] then
				restSaid[home] = true
				M:cue("cl_shelter", { at = shelters[home].Position })
				if home == 1 then M:toast("shelter", "good") end
			end
		end
		warm(h)
		if d.heat < 0.3 and not lowSaid then
			lowSaid = true
			M:toast("low", "bad")
		elseif d.heat > 0.5 then lowSaid = false end
		if d.phase ~= "wall" then M:anim(ember, if d.heat < 0.12 then "sputter" elseif g and e > 0.3 then "gust" elseif cup then "shelter" else "idle") end
		if carrier then
			M:cueTo(carrier, "cl_hands", { air = d.air, e = e })
			slowT -= dt
			if slowT <= 0 then -- both hands full: no running
				slowT = 0.3
				M:cueTo(carrier, "slow", { k = if cup then TUNE.cup else TUNE.slow, time = 0.7 })
			end
		end
		M:bars({ { label = "The ember", value = d.heat, max = 1, color = if d.heat < 0.3 then "#c9564a" else "#ff8a3c" } })
		if d.heat <= 0 then spark() end
	end
	-- ── who fell, and who has got how far ──
	local lastY = {}
	local function safeSpot() return if d.safe > 0 then shelters[d.safe] else M:marker("Catch") end
	local function watchFalls(dt)
		for _, p in M:up() do
			local y = M:pos(p).Y
			local s = lastY[p] or { y = y, t = 0 }
			lastY[p] = s
			local v = (y - s.y) / math.max(dt, 0.02)
			s.y = y
			s.t = if v < -26 and v > -400 then s.t + dt else 0
			local behind = d.safe > 1 and p ~= carrier and y < shelters[d.safe - 1].Position.Y - 24
			if s.t > 0.55 or behind then
				behind = s.t <= 0.55
				s.t = 0
				local cf = safeSpot()
				M:warp(p, CFrame.new(floor(cf.Position)) * cf.Rotation)
				s.y = M:pos(p).Y
				if not behind then M:hurt(p, 12, cf.Position, { noward = true, sure = true }) end
				M:toast(if behind then "fetched" else "fell", if behind then "info" else "bad")
				if p == carrier then warm(math.max(0.05, d.heat - 0.2)) end
			end
		end
		if carrier then
			local at = M:feet(carrier)
			for i = d.leg + 1, #climbs do
				local c = climbs[i].Position
				if ((c - at) * FLAT).Magnitude < 11 and math.abs(c.Y - at.Y) < 7 then d.leg = i end
			end
		end
	end
	M:every(0.1, function(dt)
		if d.talk or d.busy then nextGust = math.max(nextGust, 2.5) end
		if d.windOn and not d.quiet then
			nextGust -= dt
			if nextGust <= 0 then
				local up = d.leg / #climbs
				nextGust = Kit.lerp(TUNE.gap, TUNE.gapTop, up) + M:rand(0, 2) + easy * 0.6
				local dir = fixed or M:pick({ V3(1, 0, 0), V3(-1, 0, 0), V3(0.6, 0, 0.8), V3(-0.6, 0, 0.8) })
				blow(dir, 0.65 + 0.35 * up)
				if not d.gustSaid then
					d.gustSaid = true
					M:toast("gust", "info")
				end
			end
			local g = blowing()
			if g and g ~= d.pushed then -- running in it is a mistake, standing never is
				for _, p in M:up() do
					if M:speed(p) > 11 and not sheltered(M:pos(p)) then
						d.pushed = g
						M:push(p, V3(g.dir.X, 0, 0) * 11 * g.k, 0.35)
					end
				end
			end
		end
		if ember then tend(dt) end
		watchFalls(dt)
	end)

	-- ── it dies ──
	d.phase = "find"
	M:goal("find")
	local bed = floor(arrive + V3(-14, 0, -9))
	local bird = M:actor("phoenix", Kit.face(bed, arrive - bed), { Look = { groups = { form = "dying" } }, Anim = "huddle", Heat = 0.5 }, nil, "phoenix")
	M:keep("cl_begin", { bird = bird })
	d.quiet = true
	local kneel = false
	local ask = M:prompt(bird, { action = "Kneel by it", object = "Something with one eye open", hold = 0.5, dist = 11, once = true }, function() kneel = true end)
	while not kneel do M:wait(0.1) end
	ask.destroy()
	local p0 = M:nearest(bed)
	if p0 then bird:SetAttribute("LookAt", M:pos(p0) + V3(0, 1, 0)) end
	if ally == "wronged" then
		Actor.move(bird, Kit.face(bed, bed - arrive), 0)
		M:anim(bird, "flicker")
		M:toast("die_wronged", "bad")
		M:wait(3.2)
	else
		for i = 1, 3 do
			if i == 2 then
				M:anim(bird, "hop")
				local t = 0
				while t < 1.4 do
					M:step(bird, bed + V3(-4, 0, 1), 2.8, 0.06)
					t += M:wait(0.06)
				end
			end
			M:anim(bird, "flicker")
			M:sound("phoenix_cry", bird.Position, { pitch = ({ 1, 1.15, 0.7 })[i], vol = 0.6 })
			M:toast("die" .. i, "info")
			M:wait(2.5)
			if i < 3 then
				M:anim(bird, "huddle")
				M:wait(0.7)
			end
		end
	end
	local at = bird.Position
	M:fx("soot", CFrame.new(at + V3(0, 1, 0)), {})
	M:fx("embers", CFrame.new(at + V3(0, 0.5, 0)), {})
	M:sound("ember_loop", at, { vol = 0.5 })
	bird:Destroy()
	ember = M:actor("phoenix_ember", CFrame.new(floor(at)), { Heat = 0.9 }, nil, "ember")
	d.ember = ember
	tell()
	M:toast("ember", "info")
	M:goal("take")
	take = M:prompt(ember, { action = "Take the ember", object = "It bites, a bit", hold = 0.4, dist = 9 }, function(p)
		if sparkT or d.lost or d.busy then return end
		if p == carrier then -- your own hands: put it down for a moment
			give(nil)
			M:goal("drop")
		else
			give(p)
			if not d.first then
				d.first = true
				d.quiet = false
				d.phase = "carry"
				M:toast("taken_up", "good")
				M:award(p, M:line("award_carry"))
			end
			M:goal(goalFor())
		end
	end)

	-- ── people who keep lamps ──
	local wrongAt = M:int(1, 2)
	d.wrongAt = wrongAt
	local sign = M:pick({ "cold", "quiet", "absent" })
	d.sign = sign
	local keepers = {}
	local function dismissEscort()
		if not escort then return end
		local a = escort
		escort = nil
		M:say("them", "honest_done", { actor = a, anim = "wave" })
		M:spawn(function()
			M:wait(4)
			M:fx("mist", a.CFrame, {})
			a:Destroy()
		end)
	end
	local function keeper(k)
		local s = shelters[if k == 1 then 2 else 4]
		local wrong = k == wrongAt
		local has
		if wrong then has = table.concat(MARKS[sign], ",") else
			local other = {}
			for m, l in MARKS do if m ~= sign then table.insert(other, l) end end
			table.sort(other, function(a, b) return a[1] < b[1] end)
			local l = M:pick(other)
			has = l[M:int(1, 2)]
		end
		local at = floor(s.Position)
		local a = M:actor("customer", CFrame.new(at) * s.Rotation, { Look = keeperLook(k), Tells = has, Mood = "kind" }, nil, "keeper")
		local K: any = { a = a, wrong = wrong, at = at }
		keepers[k] = K
		d.keeper = K
		M:goal("lamp")
		local busy, met = false, false
		local function close(how)
			K.done = how
			K.h.destroy()
			d.busy = false
			if how == "fooled" or how == "spotted" or (wrong and how == "passed") then
				d.met = how
				mem.met = how
				M:flag("lastEmber", table.clone(mem))
			end
			M:goal(goalFor())
		end
		K.h = M:prompt(a, { action = "Speak to the lamp-keeper", object = "There's a light up here", hold = 0.2, dist = 10 }, function(p)
			if busy or K.done then return end
			busy, d.talk = true, true
			if gust and workspace:GetServerTimeNow() < gust.t then
				gust = nil
				M:keep("cl_gust", nil)
				M:cue("cl_gust", {})
			end
			a:SetAttribute("LookAt", M:pos(p) + V3(0, 1.5, 0))
			if not met then
				met = true
				M:say("them", if k == 1 then "greet" else "greet_second", { actor = a, wait = 0.6 })
			end
			local cs = {}
			local here = ember and ((ember.Position - a.Position) * FLAT).Magnitude < 14 and math.abs(ember.Position.Y - a.Position.Y) < 8
			if here and not sparkT then
				if not K.held then table.insert(cs, { id = "hold", text = M:line("ask_hold") }) end
				table.insert(cs, { id = "give", text = M:line("ask_give") })
			end
			table.insert(cs, { id = "no", text = M:line("ask_no") })
			table.insert(cs, { id = "away", text = M:line("ask_away") })
			local c = M:choice(p, { speaker = "narrator", key = "menu", actor = a, choices = cs }, { timeout = 25, default = "no" })
			if c == "hold" then
				K.held = true
				d.busy = true
				for _ = 1, 25 do -- the flame, against no wind at all
					local v = Kit.unit((a.Position - ember.Position) * FLAT)
					ember:SetAttribute("Wind", v * (if wrong then -0.8 else 0.6))
					M:wait(0.1)
				end
				warm(d.heat - 0.08)
				d.busy = false
				M:toast(if wrong then "hold_wrong" else "hold_honest", "info")
				M:wait(1)
				M:toast("hold_seen", "info")
			elseif c == "give" and not sparkT then
				d.busy = true
				give(nil)
				Actor.move(ember, a.CFrame * CFrame.new(0, 3.2, -1.4), 0)
				M:anim(a, "take")
				M:wait(0.9)
				if wrong then
					M:toast("give_wrong", "bad")
					M:sound("forge_inhale", a.Position, { pitch = 0.7 })
					M:wait(2)
					M:cue("cl_dark", { at = a.Position, me = true })
					M:sound("hushed_reveal", a.Position)
					warm(0.1)
					a:Destroy()
					Actor.move(ember, CFrame.new(floor(K.at)), 0)
					for _, q in M:up() do if ((M:pos(q) - K.at) * FLAT).Magnitude < 14 then M:hurt(q, 10, K.at, { noward = true, sure = true }) end end
					M:wait(1.6)
					M:toast("give_wrong_after", "bad")
					close("fooled")
				else
					M:say("them", "give_honest", { actor = a, wait = 0.6 })
					warm(1)
					M:anim(ember, "flare")
					M:sound("heal", a.Position, { vol = 0.6 })
					M:toast("give_honest_after", "good")
					escort = a
					d.escort = true
					local till = math.min(#climbs, d.leg + 4)
					if p.Parent and M:isUp(p) then give(p) end
					close("helped")
					M:spawn(function() -- on the windy side, whichever side that is
						while escort == a and a.Parent and d.leg < till and not d.lost do
							local dt = M:wait(0.08)
							if carrier then
								local w = if gust then -gust.dir else V3(1, 0, 0)
								local to = floor(M:feet(carrier) + V3(w.X * 4.2, 0, 1))
								local v = (to - a.Position) * FLAT
								local go = v.Magnitude > 0.6
								local pos = a.Position:Lerp(to, math.min(1, dt * 3.2))
								Actor.move(a, Kit.face(pos, if go then v else -w), if go then 6 else 0)
								M:anim(a, if go then "walk" else "idle")
							end
						end
						if escort == a then dismissEscort() end
					end)
				end
			elseif c == "away" then
				if wrong then
					M:say("them", "away_wrong", { actor = a, anim = "bow", wait = 0.8 })
					local out = a.Position + V3(0, 0, 11)
					local t = 0
					M:anim(a, "idle")
					while t < 0.9 do -- backwards, facing you
						t += M:wait(0.05)
						Actor.move(a, CFrame.new(K.at:Lerp(out, math.min(1, t / 0.9))) * a.CFrame.Rotation, 0)
					end
					t = 0
					M:toast("away_wrong_after", "bad")
					while t < 1.6 do
						t += M:wait(0.05)
						Actor.move(a, CFrame.new(out - V3(0, 40 * t * t, 0)) * a.CFrame.Rotation, 0)
					end
					a:Destroy()
					M:award(p, M:line("award_lamp"))
					M:flag("hushedTip", { sign = sign, day = M.ctx.day })
					close("spotted")
					if not sparkT then
						warm(d.heat + 0.35)
						M:anim(ember, "flare")
						M:toast("flare", "good")
					end
				else
					M:say("them", "away_honest", { actor = a, anim = "shake" })
					close("offended")
				end
			else
				if wrong then M:toast("no_wrong", "info") else M:say("them", "no_honest", { actor = a }) end
				close("passed")
			end
			busy, d.talk = false, nil
		end)
	end
	-- ── footsteps ──
	local function stalker()
		local low = climbs[9].Position
		for i = math.max(1, d.safe - 2), math.max(1, d.safe - 1) do M:cue("cl_dark", { at = shelters[i].Position }) end
		M:toast("stalk1", "bad")
		M:wait(4)
		M:toast("stalk2", "bad")
		M:sound("sting_hushed", nil, { vol = 0.5 })
		for i = 1, 9 do
			local p = carrier or M:nearest(low)
			local at = if p then M:feet(p) + V3(0, -16 + i * 1.6, 0) else low
			M:sound("ladder_roll", at, { pitch = 0.8, vol = 0.3 + i * 0.05 })
			M:sound("knock_wood", at, { pitch = 0.8, vol = 0.4 + i * 0.06 })
			M:cue("cl_steps", { at = at, k = i / 9 })
			M:wait(1.25 - i * 0.06)
		end
		M:toast("stalk3", "bad")
		M:wait(2.6)
		local p = carrier or M:nearest(low)
		if not p then return end
		local v = Kit.unit(-(M:look(p)) * FLAT)
		local at = floor(M:feet(p) + V3(if v.X > 0 then 6 else -6, 0, 0))
		local sheep = M:actor("sheep", Kit.face(at, M:pos(p) - at), {}, nil, "sheep")
		M:sound("troll_voice", at, { pitch = 1.9, vol = 0.8 })
		M:toast("sheep", "good")
		M:wait(16)
		sheep:Destroy()
	end

	-- ── up ──
	local nestAt = nest.Position
	local topAsk, chosen = nil, nil
	while not d.way and not d.lost do
		M:wait(0.15)
		if d.phase == "carry" then
			for k, i in { 2, 4 } do
				if not keepers[k] then
					local _, dd = M:nearest(shelters[i].Position)
					if dd < 46 and d.leg >= (if k == 1 then 3 else 6) then keeper(k) end
				end
			end
			local K = d.keeper
			if K and not K.done and d.leg >= (if K == keepers[1] then 6 else 9) then -- walked straight past
				K.done = "passed"
				K.h.destroy()
				if K.wrong then
					d.met = "passed"
					mem.met = "passed"
				end
				M:goal(goalFor())
			end
			if d.leg >= 9 and not d.stalked and not d.busy then
				d.stalked = true
				M:spawn(stalker)
			end
			if d.leg >= #climbs and not topAsk then
				if escort then dismissEscort() end
				M:goal("top")
				M:cue("cl_nest", { at = nestAt })
				topAsk = M:prompt(CFrame.new(nestAt + V3(0, 2, 0)), { action = "Set the ember down", object = "The nest", hold = 0.6, dist = 11 }, function(p)
					if p ~= carrier or sparkT or d.asking then return end
					d.asking = true
					d.quiet = true
					local c = M:choice(p, { speaker = "narrator", key = "menu_top", choices = { { id = "set", text = M:line("top_set") }, { id = "crack", text = M:line("top_crack") } } }, { timeout = 30, default = "set" })
					d.asking = false
					if p == carrier and not sparkT and not d.lost then chosen = c end
					d.quiet = false
				end)
			end
			if chosen then break end
		end
	end
	if take then take.destroy() end
	if topAsk then topAsk.destroy() end
	local by = carrier

	-- ── the greedy way ──
	if chosen == "crack" then
		d.quiet, d.way = true, "taken"
		give(nil)
		M:ally("phoenix", "wronged")
		M.prize = reward(M)
		local e = ember
		ember = nil
		tell()
		M:bars({})
		Actor.move(e, CFrame.new(floor(nestAt)), 0)
		M:sound("crack", nestAt, { pitch = 0.7 })
		M:toast("crack", "bad")
		M:anim(e, "out")
		M:cue("cl_broken", { at = nestAt })
		M:wait(3)
		for i = #shelters, 1, -1 do
			M:cue("cl_dark", { at = shelters[i].Position })
			M:sound("candle", nil, { pitch = 0.6, vol = 0.5 })
			M:wait(0.35)
		end
		M:toast("crack_after", "bad")
		M:wait(3)
		blow(V3(0, 0, 1), 1)
		M:wait(TUNE.warn + 0.5)
		M:toast("crack_down", "bad")
		M:cue("shake", { k = 0.7, time = 1.2 })
		local catch = M:marker("Catch")
		d.quiet = true
		for i, p in M:up() do
			M:warp(p, CFrame.new(catch.Position + V3(i * 3 - 7, 0, 4)) * catch.Rotation)
			lastY[p] = nil
			M:hurt(p, 18, catch.Position, { noward = true, sure = true })
		end
		d.safe = 0
		M:goal("leave_taken")
		M:home(40)
		return M.prize
	end

	-- ── be a wall ──
	if not d.lost then
		d.phase = "wall"
		d.setHeat = d.heat
		give(nil)
		Actor.move(ember, CFrame.new(floor(nestAt) + V3(0, 0.4, 0)), 0)
		M:goal("wall")
		M:toast("set", "good")
		M:anim(ember, "idle")
		warm(math.max(d.heat, 0.55))
		if not d.stalked then d.stalked = true end
		local k, side, said = 0, M:int(0, 3), 0
		nextGust = 1e9
		local wait = 3.2
		while k < 1 and not d.lost do
			local dt = M:wait(0.1)
			wait -= dt
			if wait <= 0 then
				wait = TUNE.warn + TUNE.blow + 1.6 + easy * 0.4
				side += M:pick({ 1, 2, 3 })
				local a = side * math.pi / 2 + 0.4
				blow(V3(math.sin(a), 0, math.cos(a)), 1)
			end
			if not sparkT then k += dt / TUNE.hatch end
			d.k = k
			if k > 0.35 and said == 0 then
				said = 1
				M:toast("hatch1", "info")
			elseif k > 0.72 and said == 1 then
				said = 2
				M:toast("hatch2", "good")
			end
		end
	end
	if d.lost then
		if breathe then breathe.destroy() end
		M:keep("cl_gust", nil)
		d.quiet = true
		if carrier then give(nil) end
		M:bars({})
		if ember then
			M:anim(ember, "out")
			M:sound("sting_fail", ember.Position)
			ember = nil
			tell()
		end
		M:toast("out", "bad")
		M:wait(3)
		M.prize = reward(M)
		if d.leg > 0 then
			local catch = M:marker("Catch")
			d.safe = 0
			for i, p in M:up() do
				lastY[p] = nil
				M:warp(p, CFrame.new(catch.Position + V3(i * 3 - 7, 0, 4)) * catch.Rotation)
			end
		end
		M:goal("leave_lost")
		M:home(20)
		return M.prize
	end

	-- ── and up it goes ──
	d.quiet, d.way = true, "kind"
	M:keep("cl_gust", nil)
	M:ally("phoenix", "kind")
	mem.met = d.met
	M:flag("lastEmber", table.clone(mem))
	M.prize = reward(M)
	M:bars({})
	M:goal("clear")
	M:toast("clear", "bad")
	M:anim(ember, "hatch")
	M:sound("charge_loop", nestAt, { pitch = 0.6 })
	M:wait(4)
	local e = ember
	ember = nil
	tell()
	e:Destroy()
	local new = M:actor("phoenix", Kit.face(floor(nestAt) + V3(0, 0.4, 0), V3(0, 0, 1)), { Anim = "rebirth", Heat = 1 }, nil, "phoenix")
	d.bird = new
	M:goal("watch")
	M:cue("cl_reborn", { at = nestAt, t = workspace:GetServerTimeNow() + 2, actor = new })
	M:wait(2)
	M:sound("phoenix_rebirth", nestAt)
	for _, p in M:up() do
		local v = (M:pos(p) - nestAt) * FLAT
		if v.Magnitude < 10 then
			M:push(p, Kit.unit(v) * 24 + V3(0, 6, 0), 0.4)
			M:hurt(p, 14, nestAt, { noward = true, sure = true })
			M:toast("scorch", "bad")
		end
	end
	M:toast("reborn", "good")
	M:wait(3.4)
	local p = if by and by.Parent and M:isUp(by) then by else M:nearest(nestAt)
	if p then
		new:SetAttribute("LookAt", M:pos(p) + V3(0, 1, 0))
		Actor.move(new, Kit.face(new.Position, M:pos(p) - new.Position), 0)
	end
	M:anim(new, "give")
	M:wait(1.7)
	M:sound("phoenix_sing", nestAt, { vol = 0.8 })
	M:toast(if M.prize.materials.phoenix == 2 then "plume2" else "plume", "good")
	M:wait(2.6)
	M:anim(new, "takeoff")
	M:wait(1)
	local t, from = 0, new.Position
	while t < 2.2 do
		t += M:wait(0.06)
		local a = t * 1.5
		local to = nestAt + V3(math.sin(a) * 22, 6 + t * 7, math.cos(a) * 22)
		Actor.move(new, Kit.face(from:Lerp(to, math.min(1, t)), V3(math.cos(a), 0, -math.sin(a))), 18)
		M:anim(new, "fly")
	end
	M:toast("down", "good")
	local catch = M:marker("Catch")
	d.safe = 0
	for i, q in M:up() do
		lastY[q] = nil
		M:warp(q, CFrame.new(catch.Position + V3(i * 3 - 7, 0, 4)) * catch.Rotation)
	end
	M:goal("leave")
	M:spawn(function()
		local s = 0
		while new.Parent do
			s += M:wait(0.06)
			local a = s * 0.55
			Actor.move(new, Kit.face(catch.Position + V3(math.sin(a) * 34, 26 + 3 * math.sin(s * 0.7), 26 + math.cos(a) * 24), V3(math.cos(a), 0, -math.sin(a))), 20)
			M:anim(new, if math.sin(s * 0.4) > 0.3 then "glide" else "fly")
		end
	end)
	M:home(35)
	return M.prize
end
return Kit.mission({ id = "cliffs", area = "Area_cliffs", minutes = 8, combat = false, play = play, finish = reward })
