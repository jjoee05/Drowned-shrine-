--!nonstrict
-- 3 THE BRIDGE TROLL. Owner: nights. One sentence: the troll throws things at you; catch them and throw them back. (talk/nights.md)
-- Hold the button: a whirlwind round you catches whatever comes, and it circles. Let go: it all flies back at him. Hold it too long and it lands on your head. The more you dare to gather, the harder it hits.
-- He isn't angry. Nobody has ever thrown one back. First rocks. Then whatever he has (another three things every night: barrels, jam, sheep, lanterns, wheels). Then he has nothing left, and starts on the bridge.
-- Then he comes over himself, and Margaret comes down on top of everybody. The bridge goes, with him on it. And he throws you home.
-- Cues: tr_begin {troll} (keep) · tr_throw {id, kind, m, from, to, t0, time, by} · tr_land {id, hit} · tr_whirl {by, on, time, cap} · tr_catch {id, by, neat} · tr_back {by, list = {{id, to, t0, time}}, n} · tr_drop {by, list}
--       tr_hit {id, n, by} · tr_jam (me) {} · tr_planks {n} · tr_leap {from, to, t0, time} · tr_margaret {t0, time, at} · tr_end {t0, order, by}(keep) · tr_gift {t0, time}
-- Inputs: whirl {on}
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require("./_kit")
local T = require(Shared.night_troll)
local NightWand = require(Shared.NightWand)
local WandMath = require(Shared.WandMath)
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = { need = { 5, 26, 32, 14 }, limit = { 40, 75, 65, 32 }, rest = 0.45, stun = 1.1, idle = 34 }

local function reward(M)
	local d = M.data
	if not d.friend then return { success = false, materials = { willow = if (d.hits or 0) > 0 then 1 else 0 } } end
	local good = (d.best or 0) >= 5 or (d.hurts or 0) <= 2
	if d.how == "cruel" then return { success = true, materials = { whisker = 4, willow = 3 }, best = M:line("best_pulled") } end
	return { success = true, materials = { whisker_given = if good then 2 else 1, willow = 3 }, best = M:line(if d.best and d.best >= 6 then "best_six" elseif good then "best_two" else "best_one") }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local near, far = M:marker("BridgeA").Position, M:marker("BridgeB").Position
	local over = Kit.unit((far - near) * FLAT)
	local side = V3(-over.Z, 0, over.X)
	local home = M:ground(far + over * 6 + V3(0, 6, 0))
	local troll = M:actor("troll", Kit.face(home, near - home), { Anim = "sit", Mood = "sad", Hold = "none" }, nil, "grumbold")
	d.troll, d.round, d.caught, d.hits, d.score, d.best, d.hurts = troll, 0, 0, 0, 0, 0, 0
	local function say(key, o)
		o = o or {}
		M:say("grumbold", key, { actor = troll, anim = false, mood = o.mood or "happy", auto = o.auto or 2.4 })
	end
	local function now() return workspace:GetServerTimeNow() end
	local function chest() return troll.Position + V3(0, 14, 0) + troll.CFrame.LookVector * 3 end
	M:keep("tr_begin", { troll = troll })

	-- ── the bridge, plank by plank ──
	local span = M:group("BridgeSpan")
	local planks, decks = {}, {}
	for _, x in span and span:GetChildren() or {} do
		if x.Name == "Prop_bridge_plank" then
			local p = x:FindFirstChildWhichIsA("BasePart")
			if p then table.insert(planks, { m = x, z = (p.Position - near):Dot(over) }) end
		elseif x:IsA("BasePart") and x.CanCollide then table.insert(decks, { p = x, z = (x.Position - near):Dot(over) }) end
	end
	table.sort(planks, function(a, b) return a.z > b.z end)
	table.sort(decks, function(a, b) return a.z > b.z end)
	local torn = 0
	local function tear(n) -- from his end
		for _ = 1, n do
			local q = planks[torn + 1]
			if not q or torn >= #planks * 0.42 then break end
			torn += 1
			for _, p in q.m:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 1 end end
			for _, k in decks do if k.z > q.z then k.p.CanCollide = false end end
		end
		d.torn = torn
		M:cue("tr_planks", { n = torn, z = planks[torn] and planks[torn].z })
	end

	-- ── what flies ──
	local things, count = {}, 0 -- [id] = {kind, from, to, t0, time, up, state = "air" | "whirl" | "back"}
	d.things = things
	local whirls = {} -- [player] = {t0, till, w, load, list}
	local restT, stunT = {}, {}
	d.whirls = whirls
	local function gone(id) things[id] = nil end
	local function throwAt(kind, p, o)
		o = o or {}
		local K = T.KIND[kind]
		count += 1
		local id = count
		local from = o.from or (troll.Position + V3(0, 17, 0) + troll.CFrame.LookVector * 5 + side * M:rand(-5, 5))
		local sense = M:sense(p)
		local lead = if d.round >= 2 and sense.v > 4 then M:root(p).CFrame.LookVector * FLAT * math.min(6, sense.v * 0.4) else Vector3.zero
		local to = o.to or (M:pos(p) + lead + V3(M:rand(-1.4, 1.4), 0, M:rand(-1.4, 1.4)) + (if d.tried then Vector3.zero else side * (if count % 2 == 0 then 6.5 else -6.5))) -- wide, till somebody has found the button
		local time = (o.time or M:rand(1.45, 1.75)) * (1 + 0.1 * easy)
		local t = { id = id, kind = kind, from = from, to = to, t0 = now(), time = time, up = o.up or K.up * M:rand(0.8, 1.25), state = "air", target = p }
		things[id] = t
		M:cue("tr_throw", { id = id, kind = kind, m = M:int(1, #K.models), from = from, to = to, t0 = t.t0, time = time, up = t.up, by = p.UserId })
		return t
	end
	local function hitTroll(t, power, p, w)
		d.hits += 1
		d.score += power
		M:cue("tr_hit", { id = t.id, kind = t.kind, n = d.hits, by = p.UserId, at = t.to, again = w and w.again })
		troll:SetAttribute("Mood", "happy")
		if os.clock() > (d.reactT or 0) and d.phase ~= "end" then
			d.reactT = os.clock() + 0.5
			M:anim(troll, if d.hits % 4 == 0 then "ouch" else "hurt")
			d.animTill = os.clock() + 0.7
		end
	end
	local function release(p, whirl, spill) -- off they go. Or down they come
		whirls[p] = nil
		restT[p] = os.clock() + (if spill then TUNE.stun else TUNE.rest)
		M:cue("tr_whirl", { by = p.UserId, on = false })
		if #whirl.list == 0 then return end
		if spill then
			stunT[p] = os.clock() + TUNE.stun
			local ids = {}
			for _, t in whirl.list do
				table.insert(ids, t.id)
				gone(t.id)
			end
			M:cue("tr_drop", { by = p.UserId, list = ids })
			M:hurt(p, 4 + 2 * math.min(4, #ids), nil, { sure = true, noward = true })
			d.spills = (d.spills or 0) + 1
			return
		end
		local n = #whirl.list
		d.best = math.max(d.best, n)
		local friends = 1
		for q in whirls do if (M:pos(q) - M:pos(p)).Magnitude < 14 then friends += 0.5 end end
		local list = {}
		for i, t in whirl.list do
			local to = chest() + side * M:rand(-3.4, 3.4) + V3(0, M:rand(-5, 6), 0)
			local dist = (to - M:pos(p)).Magnitude
			local delay_ = (i - 1) * 0.07
			local time = math.clamp(dist / 105, 0.3, 1)
			t.state, t.to = "back", to
			local power = whirl.w.power * T.KIND[t.kind].dmg * (1 + 0.22 * (n - 1)) * friends * (if t.neat then 1.5 else 1)
			table.insert(list, { id = t.id, to = to, t0 = now() + delay_, time = time })
			M:spawn(function()
				task.wait(delay_ + time)
				if things[t.id] then
					gone(t.id)
					hitTroll(t, power, p, whirl.w)
					if t.kind == "margaret" then d.margaret = p end
				end
			end)
		end
		M:cue("tr_back", { by = p.UserId, list = list, n = n })
	end
	M:on("whirl", function(p, v)
		local on = v.on == true
		local w = whirls[p]
		if on and not w then
			if os.clock() < (restT[p] or 0) or not M:isUp(p) or d.phase == "end" then
				M:cueTo(p, "tr_whirl", { by = p.UserId, on = false, no = true })
				return
			end
			local wd = M.ctx.wandOf and M.ctx.wandOf(p) or nil
			local pr = T.whirl(NightWand.of(wd, wd and WandMath.combat(wd) or nil))
			whirls[p] = { t0 = os.clock(), w = pr, load = 0, list = {} }
			d.tried = true
			M:cue("tr_whirl", { by = p.UserId, on = true, time = pr.time, cap = pr.cap, color = pr.color })
		elseif not on and w then release(p, w, false) end
	end)
	M:every(0.04, function()
		local t1, c = now(), os.clock()
		for p, w in table.clone(whirls) do
			if not M:isUp(p) or not table.find(M:players(), p) then release(p, w, true)
			elseif c - w.t0 > w.w.time + 0.12 then release(p, w, true) end -- greedy
		end
		for id, t in table.clone(things) do
			if t.state ~= "air" then continue end
			local K = T.KIND[t.kind]
			local k = (t1 - t.t0) / t.time
			local at = T.at(t.from, t.to, t.up, math.min(1, k))
			-- into somebody's whirlwind?
			local best, bd = nil, math.huge
			for p, w in whirls do
				local dist = (at - M:pos(p)).Magnitude
				if dist < w.w.reach + (if t.kind == "margaret" then 14 else 0) and dist < bd and (w.load + K.weight <= w.w.cap or t.kind == "margaret") then best, bd = p, dist end
			end
			if best and k > 0.5 then
				local w = whirls[best]
				w.load += K.weight
				t.state = "whirl"
				t.neat = c - w.t0 < 0.3 -- just in time: it goes back harder
				table.insert(w.list, t)
				d.caught += 1
				if t.kind == "margaret" then w.t0 = c - w.w.time + 1.1 end -- nobody holds her for long
				M:cue("tr_catch", { id = id, by = best.UserId, neat = t.neat, n = #w.list, kind = t.kind })
				continue
			end
			if k >= 1.09 then -- a blink longer than it takes: the word of a press is still on its way
				local hit = false
				for _, p in M:up() do
					local v = (M:pos(p) - t.to)
					if (v * FLAT).Magnitude < K.r and math.abs(v.Y) < 7 then
						hit = true
						d.hurts += 1
						if whirls[p] then release(p, whirls[p], true) end
						M:hurt(p, K.hurt * (if d.round == 1 then 0.4 else 0.75) * (1 - 0.15 * easy), t.from, { sure = true, noward = true })
						local away = Kit.unit((t.to - t.from) * FLAT)
						M:push(p, away * (if t.kind == "jar" then 10 else 30) + V3(0, if t.kind == "sheep" then 26 else 16, 0), 0.4)
						if t.kind == "jar" then M:cueTo(p, "tr_jam", {}) end
					end
				end
				M:cue("tr_land", { id = id, hit = hit, at = t.to, kind = t.kind })
				if t.kind == "margaret" then d.margaretDown = true end
				gone(id)
			end
		end
		-- the long way down: the river gives you back
		for _, p in M:players() do
			local y = M:feet(p).Y - near.Y
			if y < -44 and d.phase ~= "end" then
				M:warp(p, Kit.face(M:ground(near - over * 3 + V3(0, 5, 0)), over))
				M:hurt(p, 5, nil, { sure = true, noward = true })
				M:toast("wet", "info")
			elseif d.phase ~= "end" and not d.onBridge and ((M:feet(p) - near):Dot(over)) > 62 then
				M:push(p, -over * 60 + V3(0, 22, 0), 0.6) -- you stand over there. That's how it works
				M:sound("troll_voice", troll.Position)
			end
		end
	end)

	-- ── he has seen you ──
	M:goal("catch")
	task.wait(1.2)
	M:sound("troll_voice", troll.Position)
	Kit.Actor.anim(troll, "startled")
	M:cue("look", { at = troll.Position + V3(0, 15, 0), time = 0.7 })
	say("hello", { mood = "flat" })
	task.wait(1.5)
	local turn = 0
	local function pickPlayer()
		local ups = M:up()
		if #ups == 0 then return nil end
		turn += 1
		return ups[turn % #ups + 1]
	end
	local function face()
		local p = M:nearest(troll.Position)
		if p then
			Kit.Actor.move(troll, Kit.face(troll.Position, M:pos(p) - troll.Position), 0)
			troll:SetAttribute("LookAt", M:pos(p))
			troll:SetAttribute("Aim", M:pos(p))
		end
	end
	-- one swing of his arm, and what leaves it: list = kinds; gap = seconds between them
	local function swing(list, gap, o)
		face()
		if #list > 2 then M:anim(troll, "idle") end
		Kit.Actor.anim(troll, "throw")
		M:sound("troll_voice", troll.Position, { pitch = 0.9 + M:rand() * 0.3, vol = 0.7 })
		M:cue("tr_wind", { kinds = list, t0 = workspace:GetServerTimeNow() }) -- it is in his hand before it is in the air
		task.wait(0.95)
		local base = o and o.time or M:rand(1.45, 1.75)
		for i, kind in list do -- all out of one hand in one go; the higher ones come down later
			local p = pickPlayer()
			if not p or d.phase == "end" then return end
			local time = base + (i - 1) * (gap or 0.3)
			throwAt(kind, p, { time = time, up = (o and o.up or T.KIND[kind].up * M:rand(0.85, 1.2)) * (time / base) ^ 1.6 })
		end
		M:sound("whoosh", troll.Position + V3(0, 16, 0), { pitch = 0.75 })
		task.wait(0.35 + (#list - 1) * (gap or 0.3)) -- his arm comes round after it
	end
	local function round(n, volley)
		d.round, d.score = n, 0
		local need = TUNE.need[n] * (1 + 0.5 * (M:count() - 1)) * (1 - 0.12 * easy)
		local t0, i = os.clock(), 0
		while d.score < need and os.clock() - t0 < TUNE.limit[n] do
			if #M:up() == 0 then task.wait(0.3) continue end
			i += 1
			volley(i)
			local w = 0
			local rest = math.max(0.7, 1.7 - 0.12 * i) + 0.25 * easy
			while w < rest and d.score < need do w += task.wait(0.05) end
			if not d.tried and i % 4 == 0 then M:goal("catch") end
			if not d.tried and os.clock() - d.t0 > TUNE.idle then return false end
		end
		local t = 0
		while next(things) and t < 2.2 do t += task.wait(0.05) end
		return true
	end
	d.t0 = os.clock()
	-- 1 rocks
	if not round(1, function(i) swing(if i <= 2 then { "rock" } elseif i % 3 == 0 then { "rock", "rock", "rock" } else { "rock", "rock" }, 0.34) end) then
		Kit.Actor.anim(troll, "sad")
		say("bored", { mood = "sad" })
		task.wait(3.5)
		return reward(M)
	end
	M:sound("troll_laugh", troll.Position)
	Kit.Actor.anim(troll, "laugh")
	say("round1")
	task.wait(1.6)
	-- 2 whatever is lying about: three sorts, another three tomorrow
	local hand = M:shuffle({ "barrel", "jar", "sheep", "lantern", "wheel" })
	d.hand = { hand[1], hand[2], hand[3] }
	d.told = {}
	round(2, function(i)
		local kind = d.hand[(i - 1) % 3 + 1]
		if not d.told[kind] then
			d.told[kind] = true
			say("has_" .. kind, { auto = 1.8 })
		end
		local n = (if kind == "jar" then 5 elseif kind == "sheep" then 2 else 2) + (if i > 5 then 1 else 0)
		local l = {}
		for j = 1, n do l[j] = kind end
		if i > 3 and kind ~= "jar" then l[n] = "rock" end
		swing(l, if kind == "jar" then 0.14 else 0.36)
	end)
	-- 3 the bridge
	Kit.Actor.anim(troll, "think")
	say("empty", { mood = "sad" })
	task.wait(2.2)
	round(3, function(i)
		face()
		Kit.Actor.anim(troll, "slam")
		task.wait(0.95)
		M:cue("shake", { k = 0.35, time = 0.5 })
		M:sound("wood_crack", far, { vol = 1, pitch = 0.7 })
		tear(3)
		if i == 1 then say("bridge") end
		task.wait(0.35)
		local l = {}
		for j = 1, 4 + math.min(2, i // 2) do l[j] = "plank" end
		swing(l, 0.11)
	end)
	tear(4)
	-- 4 he is coming over
	Kit.Actor.anim(troll, "roar")
	M:sound("troll_roar", troll.Position)
	say("coming")
	task.wait(1)
	local top = troll.Position + V3(0, 20, 0)
	M:cue("tr_up", { from = top }) -- Margaret goes first. Straight up
	M:sound("whoosh", top, { pitch = 0.4 })
	task.wait(1.5)
	local spot = planks[math.min(#planks, torn + 5)]
	local land = near + over * (if spot then spot.z - 3 else 40)
	local board = spot and spot.m:FindFirstChildWhichIsA("BasePart")
	local landAt = if board then V3(land.X, board.Position.Y + 0.3, land.Z) else M:ground(land + V3(0, 6, 0), 4, 30) -- on the planks themselves
	local lt = now() + 0.4
	d.onBridge = true
	M:cue("tr_leap", { from = troll.Position, to = landAt, t0 = lt, time = 1.25 })
	Kit.Actor.anim(troll, "startled") -- down on his heels
	task.wait(0.4)
	Kit.Actor.anim(troll, "fall")
	task.wait(0.35)
	Kit.Actor.anim(troll, "slam") -- both fists over his head, and they and his feet arrive together
	task.wait(0.9)
	Kit.Actor.move(troll, Kit.face(landAt, near - landAt), 0)
	M:spawn(function()
		task.wait(1)
		if d.phase ~= "end" then Kit.Actor.anim(troll, "happy") end
	end)
	M:sound("slam", landAt, { pitch = 0.5, vol = 1 })
	M:cue("tr_boom", { at = landAt })
	for _, p in M:up() do if (M:pos(p) - near):Dot(over) > -2 then M:push(p, V3(0, 40, 0) - over * 8, 0.3) end end
	say("here")
	task.wait(1.4)
	round(4, function(i)
		face()
		tear(1)
		swing({ "plank", "plank", if i % 2 == 0 then "plank" else "rock" }, 0.16, { time = 0.95, up = 4 })
	end)
	-- and here she comes
	say("margaret", { mood = "flat" })
	Kit.Actor.anim(troll, "think")
	local time = 3.8 + 0.4 * easy
	local ups = M:up()
	local mid = Vector3.zero
	for _, p in ups do mid += M:pos(p) / #ups end
	if #ups == 0 then mid = near + over * 10 + V3(0, 3, 0) end
	count += 1
	local mid0 = V3(near.X, mid.Y, mid.Z)
	local along = math.clamp((mid0 - near):Dot(over), 4, 24)
	local at = M:ground(near + over * along + V3(0, 5, 0), 4, 20) + V3(0, 3, 0)
	local out = (over * 0.86 + V3(0, 0.47, 0) + side * 0.2) * 280 -- out of the moon, over his hat
	things[count] = { id = count, kind = "margaret", from = at + out, to = at, t0 = now(), time = time, up = 0, state = "air" }
	M:cue("tr_throw", { id = count, kind = "margaret", m = 1, from = at + out, to = at, t0 = now(), time = time, up = 0, by = 0 })
	M:goal("margaret")
	local id = count
	local t2 = 0
	while things[id] and t2 < time + 5 do t2 += task.wait(0.05) end

	-- ── the bridge goes, and he goes with it ──
	d.phase, d.friend = "end", true
	for q, w in table.clone(whirls) do release(q, w, false) end
	M.prize = reward(M)
	local order = {}
	for _, p in M:players() do
		table.insert(order, p.UserId)
		M:hold(p, true)
	end
	Kit.Actor.anim(troll, "fall")
	for _, k in decks do k.p.CanCollide = false end
	M:keep("tr_end", { t0 = now() + 0.1, order = order, by = d.margaret and d.margaret.UserId, caught = d.margaret ~= nil })
	M:sound("rope_snap", near, { vol = 1 })
	M:goal("end")
	task.wait(1.9)
	troll:SetAttribute("Mood", "happy")
	troll:SetAttribute("LookAt", V3(near.X, near.Y - 53, near.Z) + over * 29)
	task.wait(2.5)
	say("again", { auto = 2.6 })
	Kit.Actor.anim(troll, "laugh")
	task.wait(3.2)
	Kit.Actor.anim(troll, "offer")
	say("ready", { auto = 2 })
	task.wait(2.6)
	Kit.Actor.anim(troll, "throw")
	task.wait(5.4)
	Kit.Actor.move(troll, Kit.face(home, near - home), 0)
	troll:SetAttribute("LookAt", near)
	-- up on the bank again, in one piece
	for i, p in M:players() do
		M:hold(p, false)
		M:warp(p, Kit.face(M:ground(near - over * 9 + side * ((i - 1) * 3.4 - 4) + V3(0, 6, 0)), over))
	end
	M:keep("tr_end", nil)
	Kit.Actor.anim(troll, "wave")
	M:cue("tr_gift", { t0 = now() + 0.6, time = 2.6 })
	M.prize = reward(M)
	if d.hurts == 0 and M:up()[1] then M:award(M:up()[1], M:line("award_dry")) end
	if d.margaret and d.margaret.Parent then M:award(d.margaret, M:line("award_big")) end
	task.wait(3.6)
	say("bye", { auto = 3 })
	M:toast(if d.best >= 6 then "home_six" else "home", "good")
	M:grade({
		{ text = "Most sent back at once", k = d.best / 6, w = 1.5, n = tostring(d.best), tip = "Hold on while more comes: let go just before it falls on you" },
		{ text = "Stayed on your feet", k = 1 - d.hurts / (4 + 2 * M:count()), n = if d.hurts == 0 then "not hit once" else `hit {d.hurts}`, tip = "Raise the whirlwind when his arm goes back, not after" },
		{ text = "Straight back at him", k = d.hits / math.max(1, d.caught), n = `{d.hits} of {d.caught}`, tip = "Look at him when you let go" },
	})
	task.wait(2.6)
	-- he comes and stands where you can reach him
	local by = if d.margaret and d.margaret.Parent then d.margaret else M:up()[1]
	if by then
		Kit.Actor.anim(troll, "offer")
		troll:SetAttribute("LookAt", M:pos(by) + V3(0, 1.5, 0))
		local c = M:ask(by, "troll")
		M.prize = reward(M)
		if c == "cruel" then
			Kit.Actor.anim(troll, "ouch")
			troll:SetAttribute("Mood", "sad")
			M:sound("troll_voice", troll.Position + V3(0, 12, 0))
			M:cue("shake", { k = 0.3, time = 0.5 })
			task.wait(1.4)
			say("ow", { auto = 3, mood = "sad" })
			Kit.Actor.anim(troll, "sad")
			M:toast("pulled", "info")
			task.wait(4)
		else
			Kit.Actor.anim(troll, "happy")
			say("friend", { auto = 3 })
			task.wait(3.6)
		end
	end
	return reward(M)
end
Kit.Lines.text.bridge = {
	goals = { catch = "Hold to catch. Let go to throw it back", margaret = "That's Margaret, coming down. CATCH HER", ["end"] = "", leave = "" },
	hello = "SOMEBODY'S COME. WHAT DO I DO. I'LL THROW A ROCK.",
	round1 = "IT CAME BACK! THEY NEVER COME BACK!",
	has_barrel = "I'VE GOT BARRELS.", has_jar = "DO YOU LIKE JAM?", has_sheep = "THIS IS SUSAN. AND THIS IS SUSAN.", has_lantern = "THIS ONE'S A BIT ON FIRE.", has_wheel = "ROUND ONE. ROUND ONES ARE BEST.",
	empty = "I'VE RUN OUT OF THINGS. ...HANG ON.",
	bridge = "THERE'S ALL THIS BRIDGE.",
	coming = "I'M COMING OVER!",
	here = "HELLO!",
	margaret = "HAS ANYBODY SEEN MARGARET?",
	again = "AGAIN! AGAIN!",
	ready = "UP YOU GO. MIND THE MOON.",
	bye = "SAME TIME TOMORROW? BRING A BRIDGE.",
	ask = "He's put his whole face down where you can reach it, in case you wanted to say goodbye to it. There are eleven more whiskers on there.",
	ask_kind = "Pat his nose", ask_cruel = "Pull three more (4 whiskers, pulled)",
	friend = "I'VE GOT A FRIEND. MARGARET. MARGARET, I'VE GOT ONE.",
	ow = "OW. ...OH. WAS IT ONLY FOR THAT.",
	pulled = "Four whiskers. He's still holding his hand out.",
	best_pulled = "Threw it all back, and took the whiskers",
	bored = "OH. NO, THAT'S FINE. I'LL GET THE ROCKS IN.",
	wet = "The river gives you back.",
	home = "Tied to a pebble, and thrown very gently: a whisker.", home_six = "Tied to a pebble, and thrown very gently: a whisker. He's drawn a heart on the pebble.",
	best_six = "Six things in the air at once", best_two = "Threw it all back", best_one = "Threw some of it back",
	award_dry = "Never Once Flattened", award_big = "Caught Margaret",
}
return Kit.mission({ id = "bridge", area = "Area_bridge", minutes = 7, combat = false, play = play, finish = reward })
