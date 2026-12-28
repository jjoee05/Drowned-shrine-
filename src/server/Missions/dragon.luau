--!nonstrict
-- 7 THE DRAGON. Owner: night. One sentence: fight the dragon; when its chest burns bright, hit it there, and when it falls, pull out a heartstring. (talk/night.md)
-- One night, not three. It sleeps at the far end of the crater; wake it; it flies, and hangs in the air with its chest alight before every breath; bring it down, break the plate over its heart, then draw the string out with your wand.
-- Cast, ward and dodge are the ordinary ones (server/Combat); only the last beat uses the one-button night wand (Missions/_point). No ballistas, no stones, no camp, no choice box, no bars.
-- Three dragons, one after another: cinder (lanes of fire), tempest (lightning where you stand), pale (falls on you without a sound).
-- Cues: dr_type {type, color}(keep) · dr_plate {open, time, actor | half | gone} · dr_breath · dr_lane · dr_lanes_out · dr_strike · dr_wind {at, dir} · dr_heart {actor}(keep) · dr_pull {k, by} · dr_end {actor}
-- Kept in flags.dragonHunt = { stage = 1, met = {type = how}, last = type }, flags.dragonType.
local Http = game:GetService("HttpService")
local Kit = require("./_kit")
local Point = require("./_point")
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local TYPES = { "cinder", "tempest", "pale" }
local KIND = { cinder = { color = "#ff7a2a", breath = "dragon_breath" }, tempest = { color = "#9fb4ff", breath = "dragon_storm" }, pale = { color = "#cfe8d8", breath = "dragon_breath" } }
-- the photograph on its hide is the same; the light in it is not: soot, slate, bone
KIND.cinder.look = { scales = "#8a746c", scales2 = "#7d6a66", membrane = "#8a3a26" }
KIND.tempest.look = { scales = "#7f93b8", scales2 = "#6f83a8", membrane = "#4f6aa0", eye = "#cfe4ff" }
KIND.pale.look = { scales = "#efe8d6", scales2 = "#e6dcc8", membrane = "#cdb9a8", claw = "#8d8272", eye = "#f2f4ee" }
local TUNE = { air = 380, foot = 1500, chip = 0.3, body = 0.12, tired = 60, high = 36, lane = 3, pull = 11, near = 34 }
local WOUND = { name = "wound", off = V3(3.66, 12.9, -9.55), r = 3.8, mul = 2, bone = "Wound" }
local function segDist(p, a, b)
	local ab = b - a
	local k = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-4), 0, 1)
	return (p - (a + ab * k)).Magnitude
end
local function reward(M)
	local d = M.data
	if d.string then
		local how = if (d.downs or 0) == 0 then "given" else "taken"
		return { success = true, best = M:line("best_" .. how), materials = { [if how == "given" then `dragon_{d.type}_given` else `dragon_{d.type}`] = 1, emberwood = 2, ghostwood = 1 } }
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
			if M.ctx.net then pcall(M.ctx.net.fire, p, "Toast", { text = (if w then w.name else "Gran's old stick") .. ". " .. NightWand.words("dragon", w, prof(p)), tone = "info", icon = "wand" }) end
		end
	end)
	M:on("dodge", function() end)
	local function scaleDmg(n) return n * (1 - easy * 0.1) end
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
			if hang(3.6 + easy * 0.6) then break end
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
			if turnTo(at, 1.7, 33) then return end
			cf = a.CFrame
			if p and p.Parent and M:root(p) then at = M:feet(p) end
			dist = ((at - cf.Position) * FLAT).Magnitude
			a:SetAttribute("Aim", at + V3(0, 2, 0))
			if dist < 43 and n % 2 == 0 then
				Combat.slam({ owner = e, at = M:ground(at), r = 6.5, time = 1.1, dmg = scaleDmg(22), push = 26, kind = "bite", color = K.color })
				if pause(0.5) then return end
				Actor.anim(a, "bite")
				if pause(1.3) then return end
			else -- it draws breath: the chest burns before the fire does
				local from = M:ground((cf * CFrame.new(0, 3, -24)).Position)
				local dir = Kit.unit((at - from) * FLAT, cf.LookVector)
				Actor.anim(a, "breathe")
				F.more = 0
				expose(1.6)
				M:cue("dr_breath", { actor = a, type = kind, t = workspace:GetServerTimeNow() + 1.25, time = 2.3, dir = dir })
				M:sound(K.breath, from)
				if kind == "pale" then
					Combat.slam({ owner = e, at = from, dir = dir, r = 52, cos = 0.86, shape = "cone", time = 1.4, dmg = scaleDmg(17), push = 40, kind = "scream", color = K.color })
				else
					Combat.slam({ owner = e, at = from, dir = dir, len = 74, width = 11, shape = "line", time = 1.35, dmg = scaleDmg(20), kind = "fire", color = K.color, after = function()
						if e.alive and F.phase == "foot" then lane(from, dir, 74, 10, if kind == "cinder" then 9 else 2.2) end
					end })
				end
				if pause(3.6) then return end
			end
		end
		Actor.anim(a, "idle") -- winded
		F.more = 0
		expose(3 + easy * 0.4)
		pause(2.6)
	end
	local function foot()
		F.up, F.phase = nil, "foot"
		M:goal("foot")
		F.frac = F.frac or 1
		local e = chest(TUNE.foot * Combat.scale().hp, 22)
		e.hp = e.max * F.frac
		a:SetAttribute("HpK", F.frac)
		if kind == "tempest" then
			M:spawn(function()
				while F.phase == "foot" do
					task.wait(M:rand(8, 11))
					if F.phase == "foot" then bolt() end
				end
			end)
		end
		e:stun(4)
		expose(4) -- it has just fallen out of the sky
		local n, w = 0, 0
		while w < 4 and e.alive do w += task.wait(0.1) end
		if e.alive then
			Actor.anim(a, "rise")
			task.wait(1.6)
		end
		while e.alive and not F.up do
			n += 1
			attack(n)
			F.frac = e.hp / e.max
			if e.alive and F.frac < 0.5 and not F.half then
				F.half = true
				M:cue("dr_plate", { half = true, actor = a })
				M:toast("half", "good")
				M:sound("crack", a.Position + V3(0, 12, 0))
				if d.flights < 2 then F.up = true end -- once more into the air, and this time it means it
			end
		end
		if F.up and e.alive then
			e:remove()
			F.phase, F.exposed = "up", 0
			breather(20)
			roar(3)
			return false
		end
		return true
	end
	air(1)
	if not foot() then
		air(0.6)
		foot()
	end

	-- ───────────── the heart ─────────────
	F.phase = "heart"
	Combat.setActive(false)
	M:cue("dr_lanes_out", { all = true })
	table.clear(lanes)
	a:SetAttribute("Look", Http:JSONEncode({ groups = { type = kind, wound = "open" }, colors = K.look }))
	a:SetAttribute("Wound", "open")
	a:SetAttribute("Glow", 1)
	a:SetAttribute("Mood", "calm")
	Actor.anim(a, "grounded")
	M:cue("dr_plate", { gone = true, actor = a })
	M:sound("dragon_hurt", a.Position + V3(0, 15, 0))
	M:cue("shake", { k = 0.8, time = 1.2 })
	M:toast("open", "good")
	task.wait(1.2)
	M:goal("heart")
	d.pull = 0
	local P = Point.new(M, { reach = TUNE.near, hit = function(p, _, pr)
		if d.string then return nil end
		d.pull = math.min(1, d.pull + (0.6 + pr.force + (if pr.trick == "deep" then 0.4 else 0)) / TUNE.pull / math.max(1, pr.rate / 2) / (1 + 0.35 * (M:count() - 1)) * (1 + 0.2 * easy))
		d.by = p
		M:cue("dr_pull", { k = d.pull, by = p.UserId })
		return { k = d.pull }
	end })
	d.P = P
	local chestAt = a.CFrame * CFrame.new(WOUND.off * V3(1, 0.75, 1))
	P.put("heart", { at = chestAt.Position, r = 3.4, kind = "heart", reach = TUNE.near })
	M:keep("dr_heart", { actor = a, at = chestAt.Position })
	local jerk, quiet = 0, 0
	while d.pull < 1 do
		quiet += task.wait(0.1)
		if d.pull > 0.36 * (jerk + 1) and jerk < 2 then -- it isn't as finished as it looks
			jerk += 1
			Actor.anim(a, "hurt")
			M:sound("dragon_growl", a.Position + V3(0, 12, 0))
			M:cue("shake", { k = 0.5, time = 0.7 })
			local at = M:ground(chestAt.Position * FLAT + V3(0, a.Position.Y + 4, 0))
			Combat.setActive(true, M.ctx.players)
			Combat.slam({ at = at, r = 15, time = 1.2, dmg = scaleDmg(12), push = 44, kind = "stomp", color = K.color })
			M:spawn(function()
				task.wait(1.5)
				Combat.setActive(false)
				if not d.string then M:anim(a, "grounded") end
			end)
		end
		if quiet > 90 then break end
	end
	d.string = true
	P.drop("heart")
	M:keep("dr_heart", nil)
	local prize = reward(M)
	M.prize = prize
	local how = if (d.downs or 0) == 0 then "given" else "taken"
	met[kind] = how
	M:flag("dragonHunt", { stage = 1, met = met, last = kind })
	M:ally("dragon", "kind")
	M:cue("dr_end", { actor = a })
	M:sound("phoenix_sing", a.Position, { pitch = 0.6, vol = 0.6 })
	M:goal("done")
	if d.by and d.by.Parent then M:award(d.by, M:line("award_string")) end
	if how == "given" and M:up()[1] then M:award(M:pick(M:up()), M:line("award_stood")) end
	task.wait(1.5)
	Actor.anim(a, "rise")
	a:SetAttribute("LookAt", d.by and d.by.Parent and M:pos(d.by) or mid)
	M:toast(how, "good")
	task.wait(2)
	Actor.anim(a, "spared")
	task.wait(4.5)
	Actor.anim(a, "takeoff")
	M:sound("dragon_wing", a.Position)
	task.wait(0.8)
	local up = 0
	M:every(0.05, function(dt)
		up += dt
		if up > 0.9 then M:anim(a, "fly") end
		local dir = a.CFrame.LookVector * FLAT
		local at = a.Position + Kit.unit(dir) * dt * math.min(34, up * 14) + V3(0, dt * math.min(16, up * 9), 0)
		Actor.move(a, CFrame.lookAt(at, at + Kit.unit(dir) + V3(0, 0.12, 0)), 30)
		return up < 9
	end)
	task.wait(3)
	P.dawn(a.Position, "home")
	return prize
end
Kit.Lines.text.dragon = {
	goals = {
		sleep = "It's asleep. It won't be for long",
		air = "When its chest burns, hit it there. Then get out from under the fire",
		foot = "It's down! Wait for the light in its chest, and hit it there",
		heart = "The plate's gone. Get close, and draw a heartstring out",
		done = "Stand still. It's looking at you",
	},
	there = "THERE. In the light.",
	tired = "Nine hundred years old, and it has been flying in circles. It comes down for a sit.",
	falls = "It's coming DOWN!",
	half = "The plate has cracked across!",
	open = "The plate drops off and rings on the stone like a dropped tray.",
	given = "It gets up. It looks at each of you, slowly, and puts its head down. You could swear it was a bow.",
	taken = "It gets up. It looks at who fell, and who got up again. It nods, and it does not forgive the hour.",
	home = "It goes over the town at breakfast time, quite low. Nobody finishes their egg.",
	best_given = "Nobody fell", best_taken = "Got up again, and won",
	award_string = "Has Held A Dragon's Heartstring", award_stood = "Still Standing",
}
return Kit.mission({ id = "dragon", area = "Area_mountain", minutes = 10, play = play, finish = reward })
