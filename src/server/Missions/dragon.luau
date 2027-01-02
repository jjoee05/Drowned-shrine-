--!nonstrict
-- 7 THE DRAGON. Owner: nights. One sentence: hide from the fire, hit the burning chest, climb on when it falls, and hold on. (talk/nights.md)
-- Three parts, and each asks something else of you:
--   HIDE   it stands over the crater and sweeps it with fire from one side to the other. Behind a rock you live. The rocks do not: two sweeps and they burst. When the fire stops its chest burns: that is your turn.
--   SKY    it takes off, hangs on its wings in front of you with its chest alight, and comes for you: move, and shoot.
--   BACK   it falls. Climb on. It gets up again with you on it, through the clouds, and tries to throw you: it looks round first. Hold on then; between, draw the string out of its heart, a pull to every beat.
-- Then it is yours, a mile up, and you say what happens to it: let it keep its heart (kind), or cut it out (cruel). It puts you down either way.
-- Three dragons, one after another: cinder (lanes of fire), tempest (lightning where you stand), pale (falls on you without a sound).
-- Cues: dr_type {type, color}(keep) · dr_rocks {rocks}(keep) · dr_sweep {actor, from, a0, a1, t, time, type} · dr_hot {i, k} · dr_burst {i} · dr_plate {open, time, actor | half | gone} · dr_breath · dr_lane · dr_lanes_out · dr_strike
--   dr_wind {at, dir} · dr_down {actor, at}(keep) · dr_on {by} · dr_ride {actor, plan, order}(keep) · dr_pull {k, by, q} · dr_flung {by, i} · dr_held {by, i} · dr_calm {plan} · dr_home {plan, how} · dr_end {actor, how}
-- Inputs on its back: hold {on} · beat {t}
-- Kept in flags.dragonHunt = { stage = 1, met = {type = how}, last = type }, flags.dragonType.
local Http = game:GetService("HttpService")
local Kit = require("./_kit")
local Point = require("./_point")
local Ride = require(game:GetService("ReplicatedStorage").Shared.night_dragon)
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local TYPES = { "cinder", "tempest", "pale" }
local KIND = { cinder = { color = "#ff7a2a", breath = "dragon_breath" }, tempest = { color = "#9fb4ff", breath = "dragon_storm" }, pale = { color = "#cfe8d8", breath = "dragon_breath" } }
-- the photograph on its hide is the same; the light in it is not: soot, slate, bone
KIND.cinder.look = { scales = "#a8483a", scales2 = "#96402f", membrane = "#a53b22", belly = "#e2c48e", horn = "#8d8078" }
KIND.tempest.look = { scales = "#7f93b8", scales2 = "#6f83a8", membrane = "#4f6aa0", belly = "#c3cede", eye = "#cfe4ff" }
KIND.pale.look = { scales = "#efe8d6", scales2 = "#e6dcc8", membrane = "#cdb9a8", belly = "#f6eedb", claw = "#8d8272", eye = "#f2f4ee" }
local TUNE = { choke = 27, back = 60, air = 860, hide = 880, chip = 0.3, body = 0.12, tired = 60, high = 36, lane = 3, pull = 24, burn = 34 }
local WOUND = { name = "wound", off = V3(0, 10.6, -12.2), r = 3.8, mul = 2, bone = "Breast" }
local function segDist(p, a, b)
	local ab = b - a
	local k = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-4), 0, 1)
	return (p - (a + ab * k)).Magnitude
end
local function reward(M)
	local d = M.data
	if d.string then
		local kind = d.how ~= "cruel"
		return { success = true, best = M:line(if not kind then "best_cruel" elseif (d.flung or 0) == 0 then "best_held" else "best_given"), materials = { [if kind then `dragon_{d.type}_given` else `dragon_{d.type}`] = 1, emberwood = if kind then 2 else 4, ghostwood = 1 } }
	end
	return { success = false, materials = { emberwood = if d.fell then 2 else 1, stormpine = if d.fell then 1 else 0 } }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local old = type(M.flags.dragonHunt) == "table" and M.flags.dragonHunt or {}
	local met = table.clone(old.met or {})
	local new = {}
	for _, k in TYPES do if not met[k] then table.insert(new, k) end end
	local kind = old.type or M:pick(if #new > 0 then new else TYPES) -- the one that beat you is still there tomorrow
	if not KIND[kind] then kind = "cinder" end
	local K = KIND[kind]
	d.type, d.K = kind, K
	M:flag("dragonHunt", { stage = 1, met = met, type = kind })
	M:flag("dragonType", kind)
	M:keep("dr_type", { type = kind, color = K.color })
	local mid, lair = M:marker("Arena").Position, M:marker("Lair")
	-- out of the cave, with the crater in front of you
	local cave, seen = M:marker("Cave"), {}
	local function bring(p, i)
		seen[p] = true
		M:warp(p, Kit.face(M:ground((cave * CFrame.new(((i - 1) % 4 - 1.5) * 3, 3, 0)).Position), cave.LookVector))
	end
	for i, p in M:players() do bring(p, i) end
	M:every(1, function() for i, p in M:players() do if not seen[p] then bring(p, i) end end end)
	-- the rocks: all there is between you and it
	local rocks = {}
	for i = 1, 6 do
		local at = M:ground(M:marker("Rock" .. i).Position + V3(0, 14, 0), 20, 60)
		rocks[i] = { at = V3(at.X, mid.Y, at.Z), r = 5.6, hot = 0, name = "HideRock" .. i }
	end
	for i = 1, 4 do
		local at = M:marker("Perch" .. i).Position
		table.insert(rocks, { at = V3(at.X, mid.Y, at.Z), r = 6.6, hot = -99 }) -- the four great ones stand
	end
	d.rocks = rocks
	local function tellRocks()
		local l = {}
		for i, k in rocks do l[i] = { at = k.at, r = k.r, out = k.out, hot = math.max(0, k.hot), name = k.name } end
		M:keep("dr_rocks", { rocks = l })
	end
	tellRocks()
	M:prompt(CFrame.new(M:ground((cave * CFrame.new(5, 3, 6)).Position) + V3(0, 2.5, 0)), { action = "Go back down", object = "The path to the lantern", hold = 1.2, dist = 8 }, function(p)
		M:warp(p, Kit.face(M:ground(M:marker("Exit").Position + V3(-4, 3, 0)), Vector3.zAxis))
	end)
	local a = M:actor("dragon", lair, { Look = { groups = { type = kind, wound = "plate" }, colors = K.look }, Anim = "sleep" }, nil, "dragon")
	local F: any = { phase = "sleep", exposed = 0 }
	d.a, d.F = a, F
	local function say(p) -- what this wand does to a dragon
		return p and M.ctx.wandOf and M.ctx.wandOf(p) or nil
	end
	local NightWand = require(game:GetService("ReplicatedStorage").Shared.NightWand)
	local WandMath = require(game:GetService("ReplicatedStorage").Shared.WandMath)
	local profs = {}
	local function prof(p)
		local w = say(p)
		if not profs[p] or profs[p].w ~= w then profs[p] = { w = w, p = NightWand.of(w, w and WandMath.combat(w) or nil) } end
		return profs[p].p
	end
	M:spawn(function()
		task.wait(1.4)
		for _, p in M:players() do
			local w = say(p)
			if M.ctx.net then pcall(M.ctx.net.fire, p, "Toast", { text = (if w then w.name else "The old stick from under the seat") .. ". " .. NightWand.words("dragon", w, prof(p)), tone = "info", icon = "wand" }) end
		end
	end)
	local function scaleDmg(n) return n * 1.3 * (1 - easy * (if easy > 0 then 0.18 else 0.1)) end -- three clean blows and you are down; every night it beats you it is a little kinder
	M:every(0.3, function() -- who has been laid out
		for _, p in M:players() do
			local up = M:isUp(p)
			if not up and not (d.laid or {})[p] then d.downs = (d.downs or 0) + 1 end
			d.laid = d.laid or {}
			d.laid[p] = not up or nil
		end
	end)
	local function breather(n) -- everybody still standing gets their breath back between two parts of the fight
		local ok, pl = pcall(function() return require("../Players") end)
		for _, p in M:up() do
			if ok and pl.heal then pl.heal(p, n + easy * 6) end
			M:fx("heal", CFrame.new(M:feet(p)), { small = true })
		end
	end

	-- ── fire on the ground ──
	local lanes, nextLane = {}, 0
	local function lane(from, dir, len, width, sec)
		dir = Kit.unit(dir * FLAT)
		nextLane += 1
		lanes[nextLane] = { a = from, b = from + dir * len, w = width, till = os.clock() + sec }
		M:cue("dr_lane", { id = nextLane, from = from, dir = dir, len = len, width = width, time = sec, type = kind })
	end
	M:every(0.4, function()
		for id, l in lanes do
			if os.clock() > l.till then lanes[id] = nil continue end
			for _, p in M:up() do
				local f = M:feet(p)
				if math.abs(f.Y - l.a.Y) < 6 and segDist(f * FLAT, l.a * FLAT, l.b * FLAT) < l.w / 2 then M:hurt(p, TUNE.lane, nil, { tick = true, noward = true }) end
			end
		end
	end)
	local function bolt(p) -- lightning, where you stand
		p = p or M:pick(#M:up() > 0 and M:up() or { false })
		if not p then return end
		local at = M:ground(M:feet(p))
		M:cue("dr_strike", { at = at, t = workspace:GetServerTimeNow() + 1.35 })
		Combat.slam({ at = at, r = 5.5, time = 1.35, dmg = scaleDmg(17), push = 14, kind = "strike", color = K.color, after = function() M:sound("thunder", at) end })
	end

	-- ── the light in its chest ──
	local function expose(sec)
		F.exposed = math.max(F.exposed, os.clock() + sec)
		a:SetAttribute("Glow", 1)
		M:cue("dr_plate", { open = true, time = F.exposed - os.clock(), actor = a })
	end
	local function lit() return os.clock() < F.exposed end
	M:every(0.2, function()
		if not lit() and a:GetAttribute("Glow") and F.phase ~= "heart" then a:SetAttribute("Glow", nil) end
		return
	end)
	local function filter(e, n, info) -- how much of a hit goes in
		local pr = info.by and prof(info.by)
		local t = pr and pr.trick
		local k = if info.zone == "wound" then (if lit() or e:stunned() then 1 else (if t == "light" then TUNE.chip * 2 else TUNE.chip)) else TUNE.body * (if t == "light" then 2 else 1)
		if t == "deep" and info.zone == "wound" then k *= 1.3 end
		if info.by and info.zone == "wound" and not info.sent and lit() then -- hit after hit after hit in the light: it opens wider. A second without one and it closes
			local c = (F.chain or {})[info.by]
			F.chain = F.chain or {}
			local now = os.clock()
			c = if c and now - c.t < 1.3 then { n = c.n + (if info.charged then 2 else 1), t = now } else { n = 1, t = now }
			F.chain[info.by] = c
			d.chain = math.max(d.chain or 0, c.n)
			k *= 1 + math.min(0.75, 0.07 * (c.n - 1))
			M:cueTo(info.by, "dr_chain", { n = c.n })
		end
		if t == "burn" then k *= if kind == "cinder" then 0.85 else 1.25 end
		if t == "jump" and M:rand() < 0.3 then k *= 1.6 end
		if t == "shake" and lit() and info.zone == "wound" and (F.more or 0) < 2.5 then -- it rattles the plate: it stays open a little longer
			F.more = (F.more or 0) + 0.25
			F.exposed += 0.25
		end
		return n * k * (1 + 0.15 * easy) * (1 + math.max(0, os.clock() - F.t0 - 100) / 90) -- it gets tired; nobody is stuck here for ever
	end
	local function chest(hp, slack)
		F.t0 = os.clock()
		F.e = Combat.enemy(a, { hp = hp, radius = 10, height = 13, parryStun = 0, slack = slack, zones = { WOUND }, onHit = function(_, info)
			if info and info.zone == "wound" and F.fill and F.e.alive then -- it is filling itself with fire, and you are in the way of it
				F.fill.got += (info.charge or 0) * 14 + 7
				M:cue("dr_fill", { k = math.min(1, F.fill.got / F.fill.need), by = info.by and info.by.UserId })
			end
			if info and info.zone == "wound" and lit() then
				d.chest = (d.chest or 0) + 1
				if not F.praised then
					F.praised = true
					M:toast("there", "good")
				end
			end
		end })
		F.e.filter = filter
		return F.e
	end
	local lastT = nil
	local function pick()
		local best, bs = nil, -1
		for _, p in M:up() do
			local s = M:rand(0.3, 1) + (if p == lastT then -0.45 else 0) + Kit.clamp01(1 - ((M:pos(p) - a.Position) * FLAT).Magnitude / 90) * 0.5 + (if kind == "pale" then M:noise(p) else 0)
			if s > bs then best, bs = p, s end
		end
		lastT = best
		return best and M:feet(best), best
	end
	local function roar(sec)
		Actor.anim(a, "roar")
		M:sound("dragon_roar", a.Position + V3(0, 20, 0))
		M:cue("shake", { k = 0.5, time = 1.6 })
		task.wait(sec or 3)
	end

	-- ───────────── asleep ─────────────
	M:goal("sleep")
	M:cue("look", { at = lair.Position + V3(0, 14, 0), time = 1.8 })
	local woke = false
	M:onCast(function() woke = true end)
	local t = 0
	while t < 26 and not woke do
		t += task.wait(0.1)
		if #M:up() == 0 then t -= 0.1 end
		for _, p in M:up() do if ((M:pos(p) - lair.Position) * FLAT).Magnitude < 88 then woke = true end end
		if math.floor(t / 3.2) ~= F.snore then
			F.snore = math.floor(t / 3.2)
			M:sound("dragon_growl", lair.Position, { pitch = 0.55, vol = 0.7 })
		end
	end
	for i, p in M:up() do if ((M:pos(p) - mid) * FLAT).Magnitude > 92 then M:warp(p, Kit.face(M:ground(mid + V3(i * 5 - 12, 5, 62)), -Vector3.zAxis)) end end -- nobody misses this
	a:SetAttribute("Mood", "angry")
	a:SetAttribute("LookAt", mid + V3(0, 4, 40))
	Actor.anim(a, "wake")
	M:sound("dragon_growl", a.Position)
	task.wait(3.2)
	roar(3.2)

	-- ───────────── in the air ─────────────
	local vel = Vector3.zero
	local function fly(at, speed, sec, o): any -- true when it was brought down
		o = o or {}
		local t0 = 0
		while t0 < sec do
			local dt = task.wait(0.05)
			t0 += dt
			if not F.e.alive then return true end
			local goal = if type(at) == "function" then at() else at
			local v = goal - a.Position
			vel = vel:Lerp(Kit.unit(v) * math.min(speed, v.Magnitude * 1.6), math.min(1, dt * (o.grip or 1.7)))
			local pos = a.Position + vel * dt
			local face = if o.look then o.look - pos else vel
			local dir = Kit.unit(a.CFrame.LookVector:Lerp(Kit.unit(face * V3(1, if o.look then 0 else 0.6, 1), a.CFrame.LookVector), math.min(1, dt * (o.turn or 2.6))), Vector3.zAxis)
			Actor.move(a, CFrame.lookAt(pos, pos + dir), vel.Magnitude)
			if not o.look then M:anim(a, if vel.Y < -9 then "dive" elseif vel.Y > 3 or vel.Magnitude < 20 then "fly" else "glide") end
			if o.near and v.Magnitude < o.near then break end
		end
		return not F.e.alive
	end
	local round = M:rand(0, 6.28)
	local function circle(sec)
		local dir = if M:rand() < 0.5 then 1 else -1
		return fly(function()
			local v = (a.Position - mid) * FLAT
			round = math.atan2(v.Z, v.X) + dir * 0.75
			return mid + V3(math.cos(round) * 48, TUNE.high, math.sin(round) * 48)
		end, 40, sec, { grip = 1.4 })
	end
	-- it hangs on its wings in front of everybody and draws breath, and its chest lights up. This is the moment
	local function hang(sec)
		local at = pick() or mid
		local v = Kit.unit((a.Position - at) * FLAT)
		if fly(at + v * 38 + V3(0, 15, 0), 38, 3, { near = 6 }) then return true end
		M:anim(a, "hover")
		F.more = 0
		expose(sec + 0.6)
		M:sound("dragon_growl", a.Position, { pitch = 1.3 })
		return fly(a.Position, 8, sec, { look = at })
	end
	-- it spits: slow, bright, one at a time. A ward at the last moment sends one back into its chest. Three, then four, then five and quicker
	local function spit()
		F.volley = math.min(3, (F.volley or 0) + 1)
		local n, gap = 2 + F.volley, ({ 1.15, 0.95, 0.78 })[F.volley]
		for i = 1, n do
			local _, p = pick()
			if not p then return fly(a.Position, 8, 1) end
			local to = M:pos(p) + V3(0, 0.6, 0)
			M:anim(a, "hover")
			local from = (a.CFrame * CFrame.new(0, 21, -31)).Position
			M:cue("dr_spit", { actor = a, i = i, n = n, by = p.UserId, t = workspace:GetServerTimeNow() + 0.42 })
			if fly(a.Position, 8, 0.42, { look = to }) then return true end
			to = if p.Parent then M:pos(p) + V3(0, 0.4, 0) else to
			M:sound(K.breath, from, { pitch = 1.7, vol = 0.6 })
			d.spat = (d.spat or 0) + 1
			local e = F.e
			Combat.bolt({ from = from, to = to, speed = 34 + 3 * F.volley, dmg = scaleDmg(16), r = 1.7, color = K.color, kind = "fireball", life = 5, onHit = function(q, res)
				if res ~= "parry" then return end
				d.back = (d.back or 0) + 1
				local t = (e:center() - M:pos(q)).Magnitude / 95
				M:cue("dr_back", { from = M:pos(q) + V3(0, 1.4, 0), actor = a, time = t, by = q.UserId, n = d.back })
				task.wait(t)
				if e.alive then
					F.exposed = math.max(F.exposed, os.clock() + 1.2)
					e:hurt(TUNE.back * (1 + 0.15 * easy) / filter(e, 1, { zone = "wound", sent = true }), { by = q, zone = "wound", sent = true, at = (a.CFrame * CFrame.new(WOUND.off)).Position })
					Actor.anim(a, "hurt")
				end
			end })
			if fly(a.Position, 8, gap * M:rand(0.85, 1.15), { look = to }) then return true end
		end
		return fly(a.Position, 8, 1.1, { look = pick() or mid })
	end
	local function raid()
		local at, p = pick()
		at = M:ground(at or mid)
		if kind == "tempest" then
			for i = 1, if M:count() > 2 then 4 else 3 do
				bolt(if i == 1 then p else nil)
				if circle(1.1) then return true end
			end
			return false
		elseif kind == "pale" then
			M:sound("dragon_growl", a.Position)
			Combat.slam({ owner = F.e, at = at, r = 9, time = 1.9, dmg = scaleDmg(21), push = 30, kind = "swoop", color = K.color })
			if fly(at + V3(0, 14, 0), 70, 1.0, { grip = 3 }) or fly(at + V3(0, 3, 0), 70, 0.9, { grip = 4 }) then return true end
			M:fx("dust", CFrame.new(at), { size = 4 })
			M:cue("dr_wind", { at = at })
			vel = Kit.unit(vel * FLAT) * 30 + V3(0, 26, 0)
			return fly(a.Position + Kit.unit(vel * FLAT) * 30 + V3(0, 40, 0), 42, 1.4)
		end
		local dir = Kit.unit((at - a.Position) * FLAT, a.CFrame.LookVector) -- a ruler of fire, straight through somebody
		local from = M:ground(at - dir * 44)
		if fly(from - dir * 34 + V3(0, 26, 0), 46, 3.2, { near = 10, grip = 2.4 }) then return true end
		dir = Kit.unit((at - from) * FLAT)
		Combat.slam({ owner = F.e, at = from, dir = dir, len = 92, width = 11, shape = "line", time = 1.7, dmg = scaleDmg(20), noward = true, kind = "fire", color = K.color, after = function()
			if F.e.alive then lane(from, dir, 92, 9, 8) end
		end })
		M:cue("dr_breath", { actor = a, type = kind, t = workspace:GetServerTimeNow() + 1.2, time = 2.1, dir = dir, air = true })
		M:sound(K.breath, a.Position)
		return fly(from + dir * 110 + V3(0, 24, 0), 52, 3, { grip = 2.6 })
	end
	local function air(share)
		d.flights = (d.flights or 0) + 1
		F.phase = "air"
		M:goal("air")
		a:SetAttribute("Flying", true)
		chest(TUNE.air * Combat.scale().hp * share, 26)
		Actor.anim(a, "takeoff")
		M:sound("dragon_wing", a.Position)
		task.wait(0.8)
		vel = a.CFrame.LookVector * 8 + V3(0, 20, 0)
		M:every(0.95, function()
			if F.phase ~= "air" then return false end
			M:sound("dragon_wing", a.Position, { vol = 0.7 })
			return
		end)
		fly(a.Position + a.CFrame.LookVector * 30 + V3(0, 34, 0), 30, 1.6)
		local t0 = os.clock()
		while F.e.alive and os.clock() - t0 < TUNE.tired do
			if hang(1.6 + easy * 0.6) then break end
			if spit() then break end
			if raid() then break end
			if circle(M:rand(1.4, 2.2)) then break end
		end
		if F.e.alive then
			F.e:remove()
			M:toast("tired", "info")
		else M:toast("falls", "good") end
		F.phase, F.exposed = "fall", 0
		local v = (a.Position - mid) * FLAT -- down it comes, turning over, on to the middle
		local to = M:ground(mid + (if v.Magnitude > 16 then v.Unit * 16 else v) + V3(0, 6, 0))
		local from = a.CFrame
		local look = Kit.unit((mid - to) * FLAT + from.LookVector * FLAT * 6)
		Combat.slam({ at = to, r = 17, time = 1.7, dmg = 18, push = 40, kind = "fall", color = K.color })
		Actor.anim(a, "fall")
		M:sound("dragon_hurt", a.Position)
		local k = 0
		while k < 1 do
			k = math.min(1, k + task.wait(0.04) / 1.7)
			local pos = from.Position:Lerp(to, k) * FLAT + V3(0, from.Position.Y + (to.Y - from.Position.Y) * k * k, 0)
			Actor.move(a, CFrame.lookAt(pos, pos + Kit.unit((from.LookVector * FLAT):Lerp(look, k), look)), 30)
		end
		a:SetAttribute("Flying", nil)
		Actor.move(a, Kit.face(to, look), 0)
		Actor.anim(a, "grounded")
		d.fell = true
		breather(25)
		M:cue("shake", { k = 1, time = 1.4 })
		M:sound("slam", to, { pitch = 0.5 })
		for i = 1, 5 do M:fx("dust", CFrame.new(to + V3(math.cos(i * 1.26) * 12, 0, math.sin(i * 1.26) * 12)), { size = 4 }) end
	end

	-- ───────────── on foot ─────────────
	local function pause(sec)
		local t0 = 0
		while t0 < sec do
			t0 += task.wait(0.05)
			if not F.e.alive or F.up then return true end
		end
		return false
	end
	local function turnTo(at, sec, want)
		local t0 = 0
		while t0 < sec do
			local dt = task.wait(0.05)
			t0 += dt
			if not F.e.alive or F.up then return true end
			local v = (at - a.Position) * FLAT
			local dist = v.Magnitude
			local cur = a.CFrame.LookVector * FLAT
			local ang = math.atan2(cur:Cross(v).Y, cur:Dot(v))
			local step = math.clamp(ang, -1.25 * dt, 1.25 * dt)
			local dir = CFrame.fromAxisAngle(Vector3.yAxis, step) * cur
			local go = if want and math.abs(ang) < 0.7 then math.clamp((dist - want) * 0.8, -5, 8) else 0
			local pos = a.Position + Kit.unit(dir * FLAT) * go * dt
			local off = (pos - mid) * FLAT
			if off.Magnitude > 27 then pos = V3(mid.X, pos.Y, mid.Z) + off.Unit * 27 end
			local gy = M:ground(pos + V3(0, 4, 0)).Y
			pos = V3(pos.X, pos.Y + (gy - pos.Y) * math.min(1, dt * 6), pos.Z)
			M:anim(a, if math.abs(go) > 1 or math.abs(ang) > 0.3 then "stalk" else "idle")
			Actor.move(a, CFrame.lookAt(pos, pos + dir), math.max(math.abs(go), math.abs(step / dt) * 5))
			if math.abs(ang) < 0.12 and (not want or math.abs(dist - want) < 5) then break end
		end
		return false
	end
	-- the fire: it looks at one side of you, fills itself (you hear it, and its chest shows it), and wipes the crater clean from there to the other side
	local function sweep()
		local e = F.e
		local at = pick() or mid
		if turnTo(at, 1.5, nil) then return end
		local cf = a.CFrame
		local mouth = (cf * CFrame.new(0, 0, -30)).Position
		mouth = V3(mouth.X, mid.Y, mouth.Z)
		local v = Kit.unit((at - mouth) * FLAT, cf.LookVector * FLAT)
		local a1 = math.atan2(v.X, v.Z)
		local side = if M:rand() < 0.5 then 1 else -1
		local wide = math.rad(if F.half then 62 else 52)
		local s = { t = workspace:GetServerTimeNow() + 2.05, time = if F.half then 2.1 else 2.55, a0 = a1 - side * wide, a1 = a1 + side * wide }
		local function aim(t) return mouth + Ride.sweep(s, t) * 40 + V3(0, 1.5, 0) end
		a:SetAttribute("LookAt", aim(s.t))
		a:SetAttribute("Glow", 1)
		M:sound("dragon_growl", a.Position, { pitch = 1.25 })
		M:cue("dr_sweep", { actor = a, from = mouth, a0 = s.a0, a1 = s.a1, t = s.t, time = s.time, type = kind })
		d.sweeps = (d.sweeps or 0) + 1
		F.sweep = { s = s, from = mouth }
		F.fill = { got = 0, need = (if F.half then TUNE.choke * 1.45 else TUNE.choke) * (1 + 0.45 * (math.max(1, #M:up()) - 1)) * (1 - 0.12 * easy) }
		local function choked() return F.fill and F.fill.got >= F.fill.need end
		local function wait2(sec)
			local t0 = 0
			while t0 < sec do
				if pause(0.05) then return true end
				t0 += 0.05
				if choked() then return true end
			end
			return false
		end
		local function choke() -- and it goes off in its own mouth
			F.fill, F.sweep = nil, nil
			d.choked = (d.choked or 0) + 1
			M:cue("dr_choke", { actor = a, n = d.choked })
			M:sound("wand_explode", (a.CFrame * CFrame.new(0, 20, -30)).Position)
			M:sound("dragon_hurt", a.Position)
			Actor.anim(a, "hurt")
			M:toast("choke", "good")
			F.chokedNow = true
			expose(5.6 + easy * 0.5)
			e:hurt(40, { zone = "wound", sent = true, at = (a.CFrame * CFrame.new(WOUND.off)).Position })
		end
		if wait2(0.85) then if choked() and e.alive then choke() end F.fill, F.sweep = nil, nil return end
		a:SetAttribute("Aim", aim(s.t))
		Actor.anim(a, "breathe") -- it burns 1.2 s after this
		if wait2(1.2) then if choked() and e.alive then choke() end F.fill, F.sweep = nil, nil return end
		F.fill = nil
		local hurt, crossed = {}, {}
		for pass = 1, if F.half then 2 else 1 do
		if pass == 2 then -- angry now: and back again, before you have put your head out
			hurt = {}
			s = { t = workspace:GetServerTimeNow() + 1.3, time = 1.7, a0 = s.a1, a1 = s.a0 }
			F.sweep = { s = s, from = mouth }
			M:cue("dr_sweep", { actor = a, from = mouth, a0 = s.a0, a1 = s.a1, t = s.t, time = s.time, type = kind, again = true })
			Actor.anim(a, "idle")
			if pause(0.1) then break end
			Actor.anim(a, "breathe")
			if pause(1.2) then break end
		end
		M:sound(K.breath, mouth)
		while true do
			local t = workspace:GetServerTimeNow()
			if t > s.t + s.time then break end
			local dir = Ride.sweep(s, t)
			a:SetAttribute("Aim", aim(t))
			for i, k in rocks do
				local w = (k.at - mouth) * FLAT
				if not k.out and w:Dot(dir) > 0 and w.Unit:Dot(dir) > Ride.BEAM then crossed[i] = true end
			end
			for _, p in M:up() do
				local f = M:feet(p)
				local w = (f - mouth) * FLAT
				if not hurt[p] and w.Magnitude < Ride.REACH and w.Magnitude > 3 and w.Unit:Dot(dir) > Ride.BEAM and f.Y < mid.Y + 16 then
					if Ride.covered(mouth, f, rocks) then
						if not (F.hid or {})[p] then
							F.hid = F.hid or {}
							F.hid[p] = true
							d.hid = (d.hid or 0) + 1
						end
					else
						hurt[p] = true
						if M:hurt(p, scaleDmg(TUNE.burn), mouth, { noward = true }) == "dodge" then -- straight through it, and out on the other side
							d.through = (d.through or 0) + 1
							M:cueTo(p, "dr_through", {})
						else M:push(p, dir * 26 + V3(0, 14, 0), 0.4) end
					end
				end
			end
			if pause(0.05) then break end
		end
		if not e.alive then break end
		end
		F.hid, F.sweep = nil, nil
		for i in crossed do
			local k = rocks[i]
			k.hot += 1
			if k.hot >= 2 then
				k.out = true
				M:show(k.name, false)
				M:cue("dr_burst", { i = i })
				M:sound("crack", k.at, { pitch = 0.7 })
			elseif k.hot > 0 then M:cue("dr_hot", { i = i, k = k.hot }) end
		end
		tellRocks()
		if e.alive and kind == "cinder" and d.sweeps % 2 == 0 then -- and some of the ground goes on burning
			local dir = Ride.sweep(s, s.t + s.time * M:rand(0.3, 0.7))
			lane(mouth + dir * 12, dir, 62, 8, 7)
		end
		pause(0.35)
	end
	local function attack(n)
		local at, p = pick()
		if not at then
			pause(1)
			return
		end
		a:SetAttribute("LookAt", at + V3(0, 3, 0))
		local cf = a.CFrame
		local rel = cf:PointToObjectSpace(at)
		local dist, ahead = (rel * FLAT).Magnitude, -rel.Z
		local e = F.e
		if dist < 14 then -- somebody is underneath
			M:sound("dragon_growl", a.Position)
			Combat.slam({ owner = e, at = M:ground(a.Position), r = 14, time = 1.25, dmg = scaleDmg(19), push = 34, kind = "stomp", color = K.color })
			if pause(0.5) then return end
			Actor.anim(a, "takeoff") -- heaves up on its hind legs, and comes down
			if pause(0.72) then return end
			Actor.anim(a, "idle")
			M:cue("shake", { k = 0.6, time = 0.7 })
			M:sound("dragon_step", a.Position)
		elseif ahead < -4 and dist < 44 then
			Combat.slam({ owner = e, at = M:ground(a.Position), r = 42, dir = -cf.LookVector, cos = 0.25, shape = "cone", time = 1.1, dmg = scaleDmg(19), push = 36, kind = "tail", color = K.color })
			a:SetAttribute("Side", if rel.X > 0 then 1 else -1)
			if pause(0.15) then return end
			Actor.anim(a, "tailswipe")
			M:sound("dragon_wing", a.Position, { pitch = 0.8 })
			if pause(1.75) then return end
		else
			if turnTo(at, 0.9, nil) then return end
			cf = a.CFrame
			if p and p.Parent and M:root(p) then at = M:feet(p) end
			dist = ((at - cf.Position) * FLAT).Magnitude
			a:SetAttribute("Aim", at + V3(0, 2, 0))
			if dist < 30 and n % 3 == 0 then
				Combat.slam({ owner = e, at = M:ground(at), r = 6.5, time = 1.1, dmg = scaleDmg(22), push = 26, kind = "bite", color = K.color })
				if pause(0.5) then return end
				Actor.anim(a, "bite")
				if pause(1.3) then return end
			else sweep() if not e.alive then return end end
		end
		if F.chokedNow then
			F.chokedNow = nil
			pause(0.8)
			F.more = 0
			a:SetAttribute("Aim", nil)
			pause(4.6)
			return
		end
		Actor.anim(a, "idle") -- winded
		F.more = 0
		a:SetAttribute("Aim", nil)
		expose(3.7 + easy * 0.5)
		M:sound("dragon_growl", a.Position, { pitch = 0.8, vol = 0.8 })
		pause(3.4)
	end
	-- ───────────── HIDE ─────────────
	local function hide()
		F.phase = "foot"
		M:goal("hide")
		local e = chest(TUNE.hide * Combat.scale().hp, 22)
		if kind == "tempest" then
			M:spawn(function()
				while F.phase == "foot" do
					task.wait(M:rand(8, 11))
					if F.phase == "foot" and not F.sweep then bolt() end
				end
			end)
		end
		local n = 0
		while e.alive do
			n += 1
			attack(n)
			if e.alive and e.hp / e.max < 0.5 and not F.half then
				F.half = true
				M:cue("dr_plate", { half = true, actor = a })
				M:toast("half", "good")
				M:sound("crack", a.Position + V3(0, 12, 0))
				Actor.anim(a, "hurt")
				pause(0.8)
			end
		end
		F.phase, F.exposed = "up", 0
		M:cue("dr_lanes_out", { all = true })
		table.clear(lanes)
		breather(25)
		M:toast("angry", "info")
		roar(3)
	end
	hide()
	air(1)

	-- ───────────── ITS BACK ─────────────
	F.phase = "down"
	Combat.setActive(false)
	M:cue("dr_lanes_out", { all = true })
	table.clear(lanes)
	a:SetAttribute("Look", Http:JSONEncode({ groups = { type = kind, wound = "open" }, colors = K.look }))
	a:SetAttribute("Wound", "open")
	a:SetAttribute("Glow", 1)
	M:cue("dr_plate", { gone = true, actor = a })
	M:toast("open", "good")
	M:goal("climb")
	M:keep("dr_down", { actor = a, at = a.Position })
	local on, order = {}, {}
	local function board(p)
		if on[p] or #order >= 4 then return end
		on[p] = true
		table.insert(order, p.UserId)
		M:hold(p, true)
		M:cue("dr_on", { by = p.UserId })
		M:sound("dragon_step", a.Position)
	end
	M:prompt(a.CFrame * CFrame.new(-7, 4, -2), { action = "Climb on", object = "The dragon's back", hold = 0.35, dist = 16 }, function(p) if F.phase == "down" then board(p) end end)
	M:prompt(a.CFrame * CFrame.new(7, 4, -2), { action = "Climb on", object = "The dragon's back", hold = 0.35, dist = 16 }, function(p) if F.phase == "down" then board(p) end end)
	local waited, since = 0, nil
	while true do
		local dt = task.wait(0.1)
		waited += dt
		local up, n = M:up(), 0
		for _, p in up do
			if ((M:pos(p) - a.Position) * FLAT).Magnitude < 11 then board(p) end -- near enough to touch is near enough
			if on[p] then n += 1 end
		end
		if n > 0 then since = since or waited end
		if #up == 0 then waited -= dt end
		if (n > 0 and n >= #up) or (since and waited - since > 7) or (waited > 20 and #up > 0) then break end
	end
	for _, p in M:up() do board(p) end -- nobody is left behind
	F.phase = "ride"
	M:keep("dr_down", nil)
	Actor.anim(a, "rise")
	M:sound("dragon_growl", a.Position, { pitch = 1.1 })
	task.wait(1.5)
	-- up, with you on it
	local plan: any = { seed = M:int(1, 1e6), t0 = workspace:GetServerTimeNow() + 0.1, from = a.CFrame, mid = V3(mid.X, a.Position.Y, mid.Z) }
	d.plan = plan
	a:SetAttribute("Flying", true)
	a:SetAttribute("LookAt", nil)
	Actor.anim(a, "takeoff")
	M:keep("dr_ride", { actor = a, plan = plan, order = order })
	M:goal("ride")
	local function clock() return workspace:GetServerTimeNow() - plan.t0 end
	local holding, tugged = {}, {}
	d.pull, d.holding = 0, holding
	M:on("hold", function(p, v) if on[p] then holding[p] = if type(v) == "table" and v.on == true then clock() else nil end end)
	local need = TUNE.pull * (1 + 0.4 * (math.max(1, #order) - 1)) / (1 + 0.2 * easy)
	local runs = {}
	M:on("burn", function(p, v) -- the fire along its spine got you: his own machine saw it
		if not on[p] or d.string or type(v) ~= "table" or type(v.i) ~= "number" then return end
		d.burnt = d.burnt or {}
		local key = p.UserId .. "," .. math.floor(v.i)
		if d.burnt[key] then return end
		d.burnt[key] = true
		d.burns = (d.burns or 0) + 1
		runs[p] = 0
		d.pull = math.max(0, d.pull - 0.07)
		M:cue("dr_pull", { k = d.pull, by = 0, q = 0 })
	end)
	M:on("beat", function(p, v)
		if not on[p] or d.string or type(v) ~= "table" or type(v.t) ~= "number" or v.t ~= v.t then return end
		if math.abs(v.t - clock()) > 0.7 then return end
		local best, bd = nil, 9
		for i, b in Ride.beats(plan) do if math.abs(b - v.t) < bd then best, bd = i, math.abs(b - v.t) end end
		tugged[p] = tugged[p] or {}
		if not best or tugged[p][best] or bd > Ride.BEAT * 0.5 then return end
		tugged[p][best] = true
		if plan.last then -- the great one: all or nothing, and it comes again
			if best and math.abs(plan.last - v.t) < 0.27 + 0.05 * easy then d.torn = p end
			M:cue("dr_pull", { k = d.pull, by = p.UserId, q = if d.torn then 1 else 0.2, last = true })
			return
		end
		local q = if bd < 0.12 then 1 elseif bd < 0.22 then 0.6 else 0
		d.beats = (d.beats or 0) + 1
		d.good = (d.good or 0) + (if q == 1 then 1 elseif q > 0 then 0.6 else 0)
		runs[p] = if q == 1 then (runs[p] or 0) + 1 elseif q > 0 then runs[p] or 0 else 0
		d.run = math.max(d.run or 0, runs[p])
		d.pull = math.clamp(d.pull + (if q > 0 then q * (1 + math.min(1, runs[p] * 0.1)) * (0.8 + 0.4 * prof(p).force) else -0.4) / need, 0, 0.999)
		d.by = p
		M:cue("dr_pull", { k = d.pull, by = p.UserId, q = q, run = runs[p] })
	end)
	M:every(0.2, function() -- the server's own dragon goes along behind, for whoever asks where it is
		if F.phase ~= "ride" and F.phase ~= "home" then return false end
		Actor.move(a, Ride.at(plan, clock()), 30)
		return
	end)
	M:spawn(function() -- how it flies
		while F.phase == "ride" or F.phase == "home" do
			local t = clock()
			local name = if t < 1.5 then "takeoff" elseif t < 10 then "fly" else "glide"
			for _, q in Ride.rolls(plan) do
				if t > q.t - Ride.TELL and t < q.t then name = "fly" elseif t >= q.t and t < q.t + q.time then name = if q.kind == "dive" and t < q.t + q.time * 0.55 then "dive" else "glide" end
			end
			if plan.home and t > plan.home + 6.5 then name = "fly" end
			if plan.home and t > plan.home + 8.4 then name = "land" end
			M:anim(a, name)
			if name == "fly" and t - (F.flap or 0) > 1 then
				F.flap = t
				M:sound("dragon_wing", a.Position, { vol = 0.6 })
			end
			task.wait(0.1)
		end
	end)
	local done = {}
	while true do
		task.wait(0.05)
		local t = clock()
		for i, q in Ride.rolls(plan) do
			if not done[i] and t > q.t + 0.3 then -- did you see it coming
				done[i] = true
				for _, p in M:players() do
					if not on[p] then continue end
					local h = holding[p]
					if h and h < q.t - Ride.TELL - 0.5 then h = nil end -- hands that have been clenched since last time are tired
					if h then
						local fine = h > q.t - 0.5 -- at the last moment: its own strength does the pulling
						if fine then
							d.fine = (d.fine or 0) + 1
							d.pull = math.min(0.999, d.pull + 0.07)
							M:cue("dr_pull", { k = d.pull, by = 0, q = 0 })
						end
						d.held = (d.held or 0) + 1
						M:cue("dr_held", { by = p.UserId, i = i, fine = fine })
					else
						d.flung = (d.flung or 0) + 1
						d.pull = math.max(0, d.pull - 0.14)
						M:cue("dr_flung", { by = p.UserId, i = i })
						M:cue("dr_pull", { k = d.pull, by = 0, q = 0 })
					end
				end
			end
		end
		local n = 0
		for _, p in M:players() do if on[p] then n += 1 end end
		if n == 0 or d.torn then break end
		if (d.pull >= 0.99 or t > 60) and not plan.last or (plan.last and t > plan.last + 0.5) then -- one more, with everything you have
			local busy = false
			for _, q in Ride.rolls(plan) do if t > q.t - Ride.TELL - Ride.LAST and t < q.t + q.time + 0.3 then busy = true end end
			d.lasts = (d.lasts or 0) + (if plan.last then 1 else 0)
			if d.lasts >= 5 then break end
			if not busy or plan.last then
				plan = table.clone(plan)
				plan.last = t + Ride.LAST
				d.plan = plan
				M:keep("dr_ride", { actor = a, plan = plan, order = order })
				if d.lasts == 0 then M:goal("last") end
			end
		end
	end
	-- it has stopped fighting
	d.string = true
	plan = table.clone(plan)
	plan.calm, plan.last = clock(), nil
	M:cue("dr_torn", { by = d.torn and d.torn.UserId, actor = a })
	d.plan = plan
	a:SetAttribute("Mood", "calm")
	M:keep("dr_ride", { actor = a, plan = plan, order = order })
	M:cue("dr_calm", { plan = plan })
	M:sound("phoenix_sing", a.Position, { pitch = 0.6, vol = 0.6 })
	M:goal("choose")
	while true do -- not in the middle of a roll
		local busy = false
		for _, q in Ride.rolls(plan) do if clock() < q.t + q.time + 0.8 and clock() > q.t - Ride.TELL then busy = true end end
		if not busy then break end
		task.wait(0.1)
	end
	task.wait(1.8)
	d.by = d.torn or d.by
	local who = if d.by and d.by.Parent and on[d.by] then d.by else M:up()[1]
	local c = who and M:choice(who, { speaker = "narrator", key = "ask", auto = 24, choices = { { id = "kind", text = M:line("ask_kind") }, { id = "cruel", text = M:line("ask_cruel") } } }, { timeout = 25, default = "kind" }) or "kind"
	d.how = c
	local prize = reward(M)
	M.prize = prize
	met[kind] = if c == "kind" then "given" else "taken"
	M:flag("dragonHunt", { stage = 1, met = met, last = kind })
	M:ally("dragon", if c == "cruel" then "wronged" else "kind")
	M:toast(if c == "kind" then "given" else "taken", if c == "kind" then "good" else "info")
	if c == "cruel" then M:sound("dragon_hurt", a.Position) else M:sound("dragon_roar", a.Position, { pitch = 1.1 }) end
	plan = table.clone(plan)
	plan.home = clock() + 0.6
	plan.land = Kit.face(M:ground(mid + V3(0, 6, 18)), Vector3.zAxis)
	d.plan = plan
	F.phase = "home"
	M:keep("dr_ride", { actor = a, plan = plan, order = order })
	M:cue("dr_home", { plan = plan, how = c })
	M:goal("home")
	task.wait(10.4)
	M:keep("dr_ride", nil)
	F.phase = "done"
	a:SetAttribute("Flying", nil)
	Actor.move(a, plan.land, 0)
	for i, p in M:players() do
		if on[p] then
			M:warp(p, Kit.face(M:ground((plan.land * CFrame.new(((i - 1) % 4 - 1.5) * 6, 6, -44)).Position), -plan.land.LookVector))
			M:hold(p, false)
		end
	end
	M:cue("dr_end", { actor = a, how = c })
	M:goal("done")
	local stops = (d.choked or 0) + (d.through or 0)
	M:grade({
		{ text = "Stopped its fire, or went through it", k = stops / 3, n = tostring(stops), tip = "Shoot its chest while it breathes IN, and the fire goes off in its mouth" },
		{ text = "Fireballs sent back", k = (d.back or 0) / math.max(3, (d.spat or 0) * 0.6), n = `{d.back or 0} of {d.spat or 0}`, tip = "Raise your ward just before a fireball lands: it goes back" },
		{ text = "In time with its heart", k = (d.good or 0) / math.max(8, d.beats or 0) * 1.15 - (d.burns or 0) * 0.05, n = `best run {d.run or 0}`, tip = "On its back: tap when the ring closes, and lean out of the fire's way" },
		{ text = "Never thrown", k = 1 - (d.flung or 0) / math.max(1, #order) / 3, n = if (d.flung or 0) == 0 then "not once" else `thrown {d.flung}`, tip = "Hold on when it looks round. The later, the better" },
	})
	if d.by and d.by.Parent then M:award(d.by, M:line("award_string")) end
	if (d.flung or 0) == 0 and M:up()[1] then M:award(M:pick(M:up()), M:line("award_stood")) end
	a:SetAttribute("LookAt", who and who.Parent and M:pos(who) or mid)
	if c == "kind" then
		Actor.anim(a, "idle")
		task.wait(1.6)
		M:toast("bow", "good")
		Actor.anim(a, "spared")
		task.wait(5)
	else
		a:SetAttribute("Glow", nil)
		Actor.anim(a, "hurt")
		task.wait(1)
		M:toast("dark", "info")
		M:anim(a, "listen")
		task.wait(4)
	end
	Actor.anim(a, "takeoff")
	M:sound("dragon_wing", a.Position)
	task.wait(0.8)
	local up = 0
	local lift = if c == "kind" then 1 else 0.6 -- it goes heavily, the other way
	M:every(0.05, function(dt)
		up += dt
		if up > 0.9 then M:anim(a, "fly") end
		local dir = a.CFrame.LookVector * FLAT
		local at = a.Position + Kit.unit(dir) * dt * math.min(34, up * 14) * lift + V3(0, dt * math.min(16, up * 9) * lift, 0)
		Actor.move(a, CFrame.lookAt(at, at + Kit.unit(dir) + V3(0, 0.12, 0)), 30)
		return up < 9
	end)
	task.wait(3)
	local P = Point.new(M, { reach = 1, hit = function() return nil end })
	P.dawn(a.Position, if c == "kind" then "home" else "gone")
	return prize
end
Kit.Lines.text.dragon = {
	goals = {
		sleep = "It's asleep. It won't be for long",
		hide = "It breathes IN: shoot its chest to choke it, or get behind a rock",
		air = "Fireballs: WARD at the last moment to send them back",
		climb = "It's down. Climb on!",
		ride = "Tap with its heart. Lean out of the fire. It looks round: HOLD",
		last = "One more. Wait for it...",
		choose = "It has stopped fighting",
		home = "Hold on to something",
		done = "Stand still. It's looking at you",
	},
	there = "THERE. In the light.",
	choke = "It swallowed that. It wishes it hadn't.",
	angry = "That was the polite part. It's getting up.",
	tired = "Nine hundred years old, and it has been flying in circles. It comes down for a sit.",
	falls = "It's coming DOWN!",
	half = "The plate has cracked across!",
	open = "The plate drops off and rings on the stone like a dropped tray. It isn't getting up. Yet.",
	ask = "The heartstring is out, warm, wound twice round your wrist. The other end is still in the dragon. It's looking at you.",
	ask_kind = "Cut it short. It can keep the rest. (It will remember)",
	ask_cruel = "Pull. All of it. (More to sell. It will remember that too)",
	given = "It breathes in. The light goes back where it lives.",
	taken = "It comes away all at once. The light in the dragon goes out like a lamp in a window.",
	bow = "It looks at each of you, slowly, and puts its head down. You could swear it was a bow.",
	dark = "It looks at your hand, and then at you. Then it doesn't look at you any more.",
	home = "It goes over the town at breakfast time, quite low. Nobody finishes their egg.",
	gone = "It goes away over the ridge, low, on foot some of the way.",
	best_given = "Rode the dragon, and let it go", best_held = "Never once let go", best_cruel = "Took all of it",
	award_string = "Has Held A Dragon's Heartstring", award_stood = "Never Let Go",
}
return Kit.mission({ id = "dragon", area = "Area_mountain", minutes = 12, again = 2, play = play, finish = reward })
