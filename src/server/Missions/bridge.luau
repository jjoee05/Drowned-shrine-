--!nonstrict
-- 3 THE BRIDGE TROLL. Owner: night. One sentence: the troll throws rocks at you; catch them with your wand and throw them back. (talk/night.md)
-- He isn't angry. Nobody has ever thrown one back. Three goes: one rock at a time; two at a time, and quicker; then the big one. Then he gives you a whisker.
-- One button: point at a rock in the air (or lying about), press, it hangs from your wand. Press again at him: it goes back. No bars, no riddles, no jam, no sneaking.
-- Cues: br_rock {id, actor, from, to, t0, time, up, r, big} · br_land {id, at, big} · br_back {id, from, to, t0, time, up, trick} · br_hit {k, at, big, again, trick} · br_heavy {id, left} · br_sit      and pt_* (Missions/_point)
local Kit = require("./_kit")
local Point = require("./_point")
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = {
	fly = { 2.7, 2.15, 4.2 }, hp = { 4.2, 8.4, 1 }, gap = { 4.6, 3.9, 6.5 }, stay = 26, hurt = { 9, 11, 22 }, r = { 5, 5, 9 },
	catch = 62, throw = 135, heavy = 3.4, tired = 55, bored = 110,
}
local function at(from, to, up, k) return from:Lerp(to, k) + V3(0, 4 * up * k * (1 - k), 0) end
local function reward(M)
	local d = M.data
	if not d.friend then return { success = false, materials = { willow = if (d.hits or 0) > 0 then 1 else 0 } } end
	local two = (d.caught or 0) >= 4
	return { success = true, materials = { whisker_given = if two then 2 else 1, willow = 3 }, best = M:line(if two then "best_two" else "best_one") }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local near, far = M:marker("BridgeA").Position, M:marker("BridgeB").Position
	local over = Kit.unit((far - near) * FLAT)
	local side = V3(-over.Z, 0, over.X)
	local home = M:ground(far + over * 9 + V3(0, 6, 0))
	local troll = M:actor("troll", Kit.face(home, near - home), { Anim = "sit", Mood = "sad", Hold = "none" }, nil, "grumbold")
	d.round, d.caught, d.hits, d.down, d.troll = 0, 0, 0, 0, troll
	local rocks, count = {}, 0
	d.rocks = rocks
	local function chest() return troll.Position + V3(0, 13, 0) - over * 3 end
	local function say(key, o)
		o = o or {}
		M:say("grumbold", key, { actor = troll, anim = o.anim or false, mood = o.mood, auto = o.auto or 2.6 })
	end
	local P
	local function sync() -- he can only be pointed at by somebody with a rock
		local on = false
		for _, r in rocks do if r.state == "held" then on = true end end
		P.set("troll", { on = on and not d.friend })
	end
	local function gone(r)
		P.drop(r.id)
		rocks[r.id] = nil
		r.a:Destroy()
		sync()
	end
	-- it goes back: how hard is the wand's business
	local function throw(p, pr)
		local id = P.held(p)[1]
		local r = id and rocks[id]
		if not r then return nil end
		P.by[id] = nil
		r.state = "back"
		local from, to = r.a.Position, chest() + V3(M:rand(-2, 2), M:rand(-3, 6), 0)
		local dist = (to - from).Magnitude
		local time = math.clamp(dist / (70 + 45 * pr.force), 0.7, 1.7)
		local t0 = workspace:GetServerTimeNow()
		M:cue("br_back", { id = id, from = from, to = to, t0 = t0, time = time, up = 9, trick = pr.trick })
		M:sound("whoosh", from, { pitch = 0.7 })
		sync()
		M:spawn(function()
			task.wait(time)
			if not rocks[id] then return end
			local k = 1 + 0.55 * pr.force + (if r.fresh then 0.5 else 0) + (if pr.neat then 0.15 else 0) + (if pr.trick == "deep" then 0.5 else 0) + (if pr.trick == "burn" then 0.4 else 0)
			local again = pr.trick == "shake" or pr.trick == "jump"
			d.hits += 1
			d.score = (d.score or 0) + k + (if again then 0.6 else 0) + (if r.big then 9 else 0)
			d.by = p
			M:cue("br_hit", { k = k, at = to, big = r.big, again = again, trick = pr.trick })
			M:sound("hit_stone", to, { pitch = if r.big then 0.5 else 0.8, vol = 1 })
			M:fx("dust", CFrame.new(to), { size = if r.big then 3 else 1.6 })
			troll:SetAttribute("Mood", "happy")
			M:anim(troll, if r.big then "fall" elseif d.hits % 3 == 0 then "ouch" else "hurt")
			M:sound("troll_voice", to, { pitch = 1 + 0.1 * (d.hits % 3) })
			if d.hits == 1 then say("first", { mood = "flat" }) end
			gone(r)
		end)
		return { throw = id }
	end
	P = Point.new(M, { reach = TUNE.catch, hang = 5.5, hit = function(p, t, pr)
		if t.kind == "gift" then
			if P.by[t.id] then return nil end
			d.gifts = (d.gifts or 0) + 1
			return P.lift(p, t.id) and { gift = true } or nil
		end
		if t.kind == "troll" then return throw(p, pr) end
		local r = rocks[t.id]
		if not r or r.state == "held" or r.state == "back" or #P.held(p) >= pr.lift then return nil end
		if r.heavy and r.heavy > 0 then -- the big one takes some holding: every press slows it. Friends help
			r.heavy -= 0.8 + 1.5 * pr.force + (if pr.trick == "light" then 1 else 0) + 0.25 * easy
			if r.heavy > 0 then
				M:cue("br_heavy", { id = t.id, left = r.heavy / TUNE.heavy })
				return { heavy = r.heavy }
			end
		end
		r.fresh = r.state == "air"
		if r.fresh then d.caught += 1 end
		r.state = "held"
		r.heldT = os.clock()
		P.lift(p, t.id)
		sync()
		return { caught = r.fresh, big = r.big }
	end })
	d.P = P
	P.onLost = function(_, id)
		local r = rocks[id]
		local cf = P.free(id)
		if r then
			r.state, r.till = "ground", os.clock() + TUNE.stay
			P.set(id, { on = true })
			sync()
		end
		return cf
	end
	P.put("troll", { actor = troll, up = 13, r = 8, kind = "troll", on = false, reach = TUNE.throw })
	P.spares(CFrame.new(M:ground(M:marker("Exit").Position + V3(-3, 3, 0)) + V3(0, 3, 0)))
	-- he throws
	local function lob(p, big)
		local n = d.round
		M:anim(troll, "idle")
		local v = M:feet(p) - troll.Position
		Kit.Actor.move(troll, Kit.face(troll.Position, v), 0)
		troll:SetAttribute("LookAt", M:pos(p))
		troll:SetAttribute("Aim", M:pos(p))
		Kit.Actor.anim(troll, "throw")
		task.wait(0.95)
		if d.friend or not (p.Parent and M:root(p)) then return end
		count += 1
		local id = "r" .. count
		local from = troll.Position + V3(0, 17, 0) - over * 4 + side * -5
		local sense = M:sense(p)
		local lead = if n >= 2 and sense.v > 4 and M:root(p) then M:root(p).CFrame.LookVector * FLAT * math.min(8, sense.v * 0.6) else Vector3.zero
		local to = M:feet(p) + lead + V3(M:rand(-2, 2), 0, M:rand(-2, 2))
		if (to - near):Dot(-over) < 2 then to += -over * (2 - (to - near):Dot(-over)) end -- never on the planks
		to = M:ground(to + V3(0, 4, 0))
		local scale = if big then 1.05 else M:rand(0.36, 0.44)
		local a = M:actor(if big then "boulder_real_a" else (if count % 2 == 0 then "boulder_real_b" else "boulder_real_c"), CFrame.new(from), { Look = { scale = scale } }, nil, id)
		local time = TUNE.fly[n] * (1 + 0.12 * easy) + (if big then 0 else M:rand(-0.15, 0.15))
		local r = { id = id, a = a, from = from, to = to, t0 = workspace:GetServerTimeNow(), time = time, up = if big then 16 else 11, state = "air", big = big, r = if big then 5 else 2, heavy = if big then TUNE.heavy * (1 + 0.3 * (M:count() - 1)) else nil }
		rocks[id] = r
		P.put(id, { actor = a, r = r.r, up = if big then 2 else 0.6, kind = "rock", on = true, reach = TUNE.catch })
		M:cue("br_rock", { id = id, actor = a, from = from, to = to, t0 = r.t0, time = time, up = r.up, r = TUNE.r[n], big = big })
		M:sound("whoosh", from, { pitch = if big then 0.45 else 0.8 })
	end
	M:every(0.05, function()
		local now = workspace:GetServerTimeNow()
		for id, r in table.clone(rocks) do
			if r.state == "air" then
				local slow = if r.heavy then 1 + 0.5 * (1 - math.max(0, r.heavy) / TUNE.heavy) else 1
				local k = math.min(1, (now - r.t0) / (r.time * slow))
				Kit.Actor.move(r.a, CFrame.new(at(r.from, r.to, r.up, k)), 0)
				if k >= 1 then
					r.state, r.till = "ground", os.clock() + TUNE.stay
					Kit.Actor.move(r.a, CFrame.new(r.to), 0)
					local n = if r.big then 3 else math.min(2, d.round)
					M:cue("br_land", { id = id, at = r.to, big = r.big })
					M:sound("slam", r.to, { vol = if r.big then 1 else 0.7, pitch = if r.big then 0.7 else 1.1 })
					M:fx("dust", CFrame.new(r.to), { size = if r.big then 4 else 1.8 })
					for _, p in M:up() do
						local v = (M:feet(p) - r.to) * FLAT
						if v.Magnitude < TUNE.r[n] and math.abs(M:feet(p).Y - r.to.Y) < 6 then
							M:hurt(p, TUNE.hurt[n] * (1 - 0.15 * easy), r.to, { sure = true })
							M:push(p, Kit.unit(v, -over) * 30 + V3(0, 16, 0), 0.4)
							d.down += 1
						end
					end
				end
			elseif r.state == "ground" and os.clock() > r.till and not r.big then gone(r)
			elseif r.state == "held" and os.clock() - r.heldT > 25 then P.onLost(nil, id) end
		end
		-- the long way down
		for _, p in M:players() do
			local y = M:feet(p).Y - near.Y
			if y < -46 then
				local catch = M:marker("Catch")
				M:warp(p, Kit.face(catch.Position, over))
				M:hurt(p, 10, nil, { sure = true, noward = true })
				M:toast("wet", "info")
			elseif not d.friend and (M:feet(p) - troll.Position).Magnitude < 34 then -- no cheating
				M:push(p, -over * 60 + V3(0, 20, 0), 0.6)
				M:sound("troll_voice", troll.Position)
				if os.clock() - (d.cheatT or -9) > 6 then
					d.cheatT = os.clock()
					say("cheat")
				end
			end
		end
	end)

	-- ── he's sat there. He has a rock ──
	M:goal("look")
	M:waitFor(function() local _, dist = M:nearest(near) return dist < 40 end, 12)
	M:sound("troll_voice", troll.Position)
	M:cue("look", { at = troll.Position + V3(0, 14, 0), time = 1.4 })
	Kit.Actor.anim(troll, "startled")
	say("hello", { mood = "flat" })
	task.wait(1.3)
	local turn, dry = 0, 0
	for n = 1, 3 do
		d.round, d.score = n, 0
		M:goal(if n == 1 then "catch" elseif n == 2 then "two" else "big")
		if n == 3 then
			Kit.Actor.anim(troll, "roar")
			M:sound("troll_roar", troll.Position)
			M:cue("shake", { k = 0.3, time = 1.6 })
			say("big", { mood = "happy" })
			task.wait(2.6)
		end
		local t0 = os.clock()
		while d.score < TUNE.hp[n] * (1 + 0.45 * (M:count() - 1)) * (1 - 0.1 * easy) do
			local ups = M:up()
			if #ups == 0 then task.wait(0.5) continue end
			local lying, big = 0, false
			for _, r in rocks do if r.state ~= "back" then lying += 1 big = big or r.big end end
			if n == 3 and big then task.wait(0.2) -- there's only the one
			elseif lying >= 3 + #ups then task.wait(0.3)
			else
				turn += 1
				local hitsBefore = d.hits
				lob(ups[turn % #ups + 1], n == 3)
				if n == 2 or #ups > 2 then
					task.wait(0.35)
					ups = M:up()
					if #ups > 0 and d.score < TUNE.hp[n] then lob(ups[(turn + 1) % #ups + 1], false) end
				end
				local w = 0
				while w < TUNE.gap[n] + easy * 0.4 and d.score < TUNE.hp[n] * (1 + 0.45 * (#ups - 1)) do w += task.wait(0.1) end
				if d.hits == hitsBefore then dry += w + 1 else dry = 0 end
				if dry > 14 and n == 1 and d.hits == 0 and not d.told then
					d.told = true
					M:goal("back")
				end
			end
			if d.hits == 0 and os.clock() - t0 > TUNE.bored then -- nobody wants to play
				Kit.Actor.anim(troll, "sad")
				say("bored", { mood = "sad" })
				M:goal("leave")
				task.wait(4)
				M.prize = reward(M)
				return M.prize
			end
			if os.clock() - t0 > TUNE.tired * (if n == 3 then 1.4 else 1) and d.hits > 0 then break end -- a bad arm is still an arm
		end
		task.wait(0.5)
		if n < 3 then
			Kit.Actor.anim(troll, if n == 1 then "laugh" else "happy")
			M:sound("troll_laugh", troll.Position)
			say("round" .. n, { mood = "happy" })
			for _, r in table.clone(rocks) do if r.state == "ground" then r.till = os.clock() + 6 end end
			task.wait(2.6)
		end
	end
	-- ── down he goes, and he has never been happier ──
	d.friend = true
	for _, r in table.clone(rocks) do gone(r) end
	M.prize = reward(M)
	M:ally("troll", "kind")
	Kit.Actor.anim(troll, "fall")
	task.wait(0.5)
	Kit.Actor.anim(troll, "sit")
	M:cue("br_sit", { at = troll.Position })
	M:cue("shake", { k = 0.8, time = 1.2 })
	M:sound("slam", troll.Position, { pitch = 0.5 })
	for i = -1, 1 do M:fx("dust", CFrame.new(troll.Position + side * i * 7), { size = 4 }) end
	task.wait(1.2)
	Kit.Actor.anim(troll, "laugh")
	M:sound("troll_laugh", troll.Position, { pitch = 0.9 })
	say("nobody", { mood = "happy" })
	task.wait(3)
	Kit.Actor.anim(troll, "offer")
	say("gift", { mood = "happy" })
	M:goal("gift")
	local hand = troll.Position + V3(0, 7.5, 0) - over * 9
	local gifts = { { "core_whisker", 3 }, { "branch_real", 0.9 }, { "branch_real", 0.75 } }
	for i, g in gifts do
		local cf = CFrame.new(hand + side * (i - 2) * 3) * CFrame.Angles(0, i, 0)
		local a = M:actor(g[1], cf, { Look = { scale = g[2] } }, nil, "gift" .. i)
		P.put("g" .. i, { actor = a, r = 2.5, kind = "gift", on = true, reach = TUNE.throw })
	end
	local t0 = os.clock()
	while (d.gifts or 0) < #gifts and os.clock() - t0 < 30 do
		task.wait(0.1)
		for _, p in M:up() do -- two at most hang from a wand; the rest wait by the lantern
			for i, id in P.held(p) do if i > 1 then P.fly(id, CFrame.new(M:ground(M:marker("Exit").Position + V3(-2 + i * 2, 3, -3)) + V3(0, 0.6, 0)), 1.4, 10) end end
		end
	end
	M.prize = reward(M)
	if d.down == 0 and M:up()[1] then M:award(M:up()[1], M:line("award_dry")) end
	if d.by and d.by.Parent then M:award(d.by, M:line("award_big")) end
	Kit.Actor.anim(troll, "wave")
	say("bye", { mood = "happy", auto = 4 })
	task.wait(3.5)
	P.dawn(troll.Position + V3(0, 12, 0), "home")
	return M.prize
end
Kit.Lines.text.bridge = {
	goals = {
		look = "There's somebody on the far side of the bridge",
		catch = "Catch the rocks with your wand. Throw them back at him",
		back = "Point at a rock and press. Then point at the troll and press",
		two = "Two at a time now. Catch, and throw back",
		big = "THE BIG ONE. Keep pressing till it hangs still. Then give it back",
		gift = "He's holding something out. Take it",
		leave = "Back to the lantern",
	},
	hello = "THERE'S SOMEBODY. SOMEBODY'S COME. WHAT DO I DO. I'LL THROW A ROCK.",
	first = "IT CAME BACK.",
	cheat = "NO. YOU STAND OVER THERE. THAT'S HOW IT WORKS.",
	round1 = "IT CAME BACK! THEY NEVER COME BACK! AGAIN!",
	round2 = "I'VE GOT ONE I'VE BEEN SAVING. IT'S FOR BEST.",
	big = "THIS ONE'S CALLED MARGARET.",
	nobody = "NINETY YEARS. NOBODY EVER THREW IT BACK.",
	gift = "THIS IS FOR YOU. IT'S OUT OF MY FACE.",
	bye = "SAME TIME TOMORROW? OR WHENEVER. I'M HERE.",
	bored = "OH. NO, THAT'S FINE. I'LL GET THE ROCKS IN.",
	wet = "The river gives you back.",
	home = "He waves till you can't see him. Then you can hear him waving.",
	best_two = "Caught four rocks out of the air", best_one = "Threw them all back",
	award_dry = "Never Once Flattened", award_big = "Knocked Down A Troll, Politely",
}
return Kit.mission({ id = "bridge", area = "Area_bridge", minutes = 6, combat = false, play = play, finish = reward })
