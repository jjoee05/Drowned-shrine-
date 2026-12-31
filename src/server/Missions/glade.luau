--!nonstrict
-- 4 THE UNICORN. Owner: nights. One sentence: draw a road of light in the sky, and ride her along it to the moon. (talk/nights.md)
-- Hold the button: light pours out of your wand and makes a road under her feet. Let go: she leaps. Going down makes her quick, going up slows her; stars give your light back. Everybody has their own unicorn, and
-- anybody's road will carry anybody. Out of the glade, up through the clouds, three wonders of four (a whale, a storm, the northern lights, falling stars), and onto the moon, which is water; and home through it.
-- The road you drew stays in the sky. The rules of the sky are shared/night_sky; the rider's own machine flies, this file only keeps everybody together.
-- Cues: gl_begin {unis = {{a, by}}, seed}(keep) · gl_come {by} · gl_ride {t0, seed, cf, order, easy}(keep) · gl_at {by, s, x, y, vx, vy, v, h, L} · gl_moon {t0, ok = {uid...}, short}(keep) · gl_fell {by}
-- Inputs: draw {} · at {...} · done {n, all} · fell {n}
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require("./_kit")
local Sky = require(Shared.night_sky)
local V3, FLAT = Vector3.new, Kit.FLAT
local function reward(M)
	local d = M.data
	if not d.moon then return { success = false, materials = { moonwater = if d.rode then 1 else 0 } } end
	local good = (d.best or 0) >= 0.6 or (M.graded and M.graded.grade ~= "bronze") -- well ridden: she gives you two
	if d.how == "cruel" then return { success = true, materials = { unicorn_taken = 3, moonwater = 2 }, best = M:line("best_taken") } end
	return { success = true, materials = { unicorn_given = if good then 2 else 1, moonwater = 2 }, best = M:line(if (d.best or 0) >= 0.85 then "best_sky" elseif good then "best_two" else "best_one") }
end
local function num(v, a, b) return if type(v) == "number" and v == v then math.clamp(v, a, b) else 0 end
local function play(M)
	local d = M.data
	local pool = M:marker("Pool").Position
	local arrive = M:marker("Arrive1").Position
	local to = Kit.unit((pool - arrive) * FLAT)
	local side = V3(-to.Z, 0, to.X)
	local seed = M:int(1, 1e8)
	local unis, list = {}, {}
	for i, p in M:players() do
		local at = M:ground(arrive + to * (27 + (i % 2) * 5) + side * ((i - 1) * 8 - (M:count() - 1) * 4) + V3(0, 6, 0))
		local a = M:actor("unicorn", Kit.face(at, arrive - at), { Anim = if i == 1 then "graze" else "idle", Trust = 0.3 }, nil, "unicorn" .. i)
		unis[p] = a
		list[i] = { a = a, by = p.UserId }
	end
	d.unis, d.seed, d.state = unis, seed, {}
	M:keep("gl_begin", { unis = list, seed = seed })
	M:goal("draw")
	-- ── she comes to your light ──
	local called, up = {}, {}
	M:on("draw", function(p)
		if unis[p] and not called[p] then
			called[p] = os.clock()
			M:anim(unis[p], "idle")
			unis[p]:SetAttribute("Trust", 1)
			M:sound("unicorn_snort", unis[p].Position)
			M:cue("gl_come", { by = p.UserId })
		end
	end)
	local t0 = os.clock()
	while true do
		local dt = task.wait(0.05)
		local ready, n = 0, 0
		for p, a in unis do
			if not table.find(M:players(), p) then continue end
			n += 1
			if not called[p] and os.clock() - t0 > (if next(called) then 9 else 22) then called[p] = os.clock() end -- she comes anyway: she is curious
			a:SetAttribute("LookAt", M:pos(p) + V3(0, 1.5, 0))
			if called[p] and not up[p] and os.clock() - called[p] > 0.7 then
				local far = ((M:feet(p) - a.Position) * FLAT).Magnitude
				local pace = math.min(12, 2.5 + 9 * (os.clock() - called[p] - 0.7), 2.5 + 1.3 * math.max(0, far - 6)) -- she sets off, and she slows before she is there
				M:anim(a, if pace < 5 then "approach" else "walk")
				if M:step(a, M:feet(p), pace, dt, { turn = 4 }) < 6.8 or os.clock() - called[p] > 6.5 then
					up[p] = os.clock()
					M:anim(a, "bow")
				end
			end
			if up[p] and os.clock() - up[p] > 0.9 then ready += 1 end
		end
		if n == 0 or ready >= n then break end
	end
	-- ── up ──
	local order = {}
	for _, p in M:players() do
		if unis[p] then
			table.insert(order, p.UserId)
			M:hold(p, true)
			d.state[p] = { s = -900, n = 0 }
		end
	end
	d.rode, d.order = true, order
	local easy = (M.ctx.mercy or 0) > 0
	local start = Kit.face(M:ground(arrive + to * 4 + V3(0, 6, 0)), to)
	local run = Sky.loop(CFrame.lookAt(V3(pool.X, pool.Y, pool.Z), V3(pool.X, pool.Y, pool.Z) + to))
	for i, p in run do run[i] = V3(p.X, math.max(pool.Y + 0.25, M:ground(p + V3(0, 9, 0), 6, 30).Y), p.Z) end
	d.lay = Sky.course(seed, start, { easy = easy, red = M.red, water = pool.Y + 0.25, run = run })
	local r0 = workspace:GetServerTimeNow() + 0.15
	d.t0 = os.clock()
	M:keep("gl_ride", { t0 = r0, seed = seed, cf = start, order = order, easy = easy, red = M.red, water = pool.Y + 0.25, run = run })
	M:sound("unicorn_neigh", arrive)
	M:goal("ride")
	local all = #d.lay.stars
	M:on("at", function(p, v)
		local st = d.state[p]
		if not st or st.out then return end
		st.s = num(v.s, -900, Sky.TOTAL)
		local q = { by = p.UserId, s = st.s, x = num(v.x, -60, 60), y = num(v.y, -90, 90), vx = num(v.vx, -90, 90), vy = num(v.vy, -90, 90), v = num(v.v, 0, 120), h = v.h == true, L = num(v.L, 0, 1) }
		for _, o in M:players() do if o ~= p then M:cueTo(o, "gl_at", q) end end
	end)
	M:on("done", function(p, v)
		local st = d.state[p]
		if not st or st.out or os.clock() - d.t0 < 38 then return end
		st.out, st.ok = os.clock(), true
		st.n = num(v.n, 0, all)
		st.rings, st.fine, st.caught, st.best = num(v.rings, 0, #d.lay.rings), num(v.fine, 0, #d.lay.rings), num(v.caught, 0, 99), num(v.best, 0, #d.lay.rings)
		d.best = math.max(d.best or 0, st.n / all)
		if st.n / all >= (d.bestBy and d.bestN or 0) then d.bestBy, d.bestN = p, st.n / all end
	end)
	M:on("fell", function(p)
		local st = d.state[p]
		if not st or st.out then return end
		local others = false
		for q, s in d.state do if q ~= p and not s.out and table.find(M:players(), q) then others = true end end
		if others then M:cueTo(p, "gl_caught", {}) -- a friend's light is enough for two
		else st.out = os.clock() end
	end)
	local first = nil
	while true do
		task.wait(0.1)
		local n, out = 0, 0
		for p, st in d.state do
			if table.find(M:players(), p) then
				n += 1
				if st.out then
					out += 1
					if st.ok then first = first or os.clock() end
				end
			end
		end
		if out >= n or (first and os.clock() - first > 14) or os.clock() - d.t0 > 190 then break end
	end
	local ok = {}
	for p, st in d.state do if st.ok or first then d.moon = true table.insert(ok, p.UserId) end end
	-- ── the moon, and home through it ──
	M.prize = reward(M)
	M:goal("moon")
	local t = workspace:GetServerTimeNow() + 0.05
	M:keep("gl_moon", { t0 = t, order = order, ok = ok, short = not d.moon })
	local long = if d.moon then 23 else 11
	task.wait(long - 3)
	for i, p in M:players() do -- where the picture ends is where they stand
		M:warp(p, Kit.face(M:ground(pool - to * 47 + side * ((i - 1) * 10 - (M:count() - 1) * 5) + V3(0, 6, 0)), to))
		M:hold(p, true)
	end
	if d.moon then
		local n, rings, fine, caught, row, of = 0, 0, 0, 0, 0, #d.lay.rings
		for _, st in d.state do
			if st.ok then
				n += 1
				rings += st.rings
				fine += st.fine
				caught += st.caught
				row = math.max(row, st.best)
			end
		end
		n = math.max(n, 1)
		M:grade({
			{ text = "Rings", k = rings / n / of * 1.1, w = 2, n = `{math.floor(rings / n + 0.5)} of {of}`, tip = "Every line of stars ends in a ring: follow the stars" },
			{ text = "Through the very middle", k = fine / n / of * 1.6, n = tostring(math.floor(fine / n + 0.5)), tip = "Aim for the light in the middle of a ring: it throws her forward" },
			{ text = "In a row", k = row / 9, n = tostring(row), tip = "Rings one after another are worth more" },
			{ text = "Ahead of the dark", k = 1 - caught / n / 4, n = if caught == 0 then "never caught" else `caught {caught}`, tip = "Let go to dive, hold to catch her: a dive makes her quick" },
		})
	end
	if d.moon and d.bestBy and d.bestBy.Parent then M:award(d.bestBy, M:line("award_sky")) end
	task.wait(3)
	for _, p in M:players() do M:hold(p, false) end
	M:toast(if not d.moon then "wet" elseif (d.best or 0) >= 0.6 then "given_two" else "given", if d.moon then "good" else "info")
	M:goal("leave")
	if d.moon then -- she has come out of the water after you, and she stands
		local who = if d.bestBy and d.bestBy.Parent then d.bestBy else M:up()[1]
		local at = who and M:ground(M:pos(who) + to * 11 + V3(0, 6, 0))
		if at then
			local her = M:actor("unicorn", Kit.face(at + to * 12, -to), { Anim = "approach", Trust = 1 }, nil, "unicornLast")
			local k = 0
			M:every(0.05, function(dt)
				if k >= 1 or d.how then return false end
				k = math.min(1, k + dt / 2.6)
				Kit.Actor.move(her, Kit.face(at + to * 12 * (1 - k), -to), 4.6)
				if k >= 1 then M:anim(her, "idle") end
				return true
			end)
			task.wait(3)
			her:SetAttribute("LookAt", M:pos(who) + V3(0, 1.5, 0))
			local c = M:ask(who, "unicorn")
			M.prize = reward(M)
			if c == "cruel" then
				Kit.Actor.anim(her, "startle")
				her:SetAttribute("Trust", 0)
				her:SetAttribute("Glow", 0.1)
				M:sound("unicorn_leap", at)
				task.wait(0.5)
				M:anim(her, "bolt")
				local v = 0
				M:every(0.05, function(dt)
					v += dt * 26
					Kit.Actor.move(her, Kit.face(at + (to + side * 0.7).Unit * v, to + side * 0.7), 26)
					return v < 130
				end)
				M:toast("taken", "info")
				task.wait(3.4)
			else
				Kit.Actor.anim(her, "bow")
				M:sound("unicorn_chime", at)
				M:toast("bows", "good")
				task.wait(3.2)
			end
		end
	end
	task.wait(4)
	return reward(M)
end
Kit.Lines.text.glade = {
	goals = { draw = "Hold: she comes to light", ride = "Through the rings! Hold: road. Let go: dive", moon = "...", leave = "..." },
	given = "There's a hair across your palm. It's still warm.",
	given_two = "Two hairs across your palm. She must like you.",
	ask = "She stands and lets you comb it out. A hair or two comes away by itself, and they're the best there are. There's also a knife in your bag, and a whole mane.",
	ask_kind = "Take only what she gives", ask_cruel = "Cut her mane (3 hairs, taken)",
	bows = "One knee, and her horn to the ground. You don't tell anybody about that part.",
	taken = "She's gone before the knife is back in the bag. The hair in your hand pulls towards the trees.",
	best_taken = "Came home with the mane",
	wet = "You came down in the pool. So did she. She thinks it was your fault.",
	best_sky = "Swept the sky clean", best_two = "Rode to the moon", best_one = "Rode to the moon, just about",
	award_sky = "Most Of The Stars",
}
return Kit.mission({ id = "glade", area = "Area_glade", minutes = 6, combat = false, play = play, finish = reward })
