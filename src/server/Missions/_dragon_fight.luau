--!nonstrict
-- Dragon hunt, night 3: the counter-wand, the dragon in the air, on foot, the climb, the quiet choice. Owner: dragon.
local Kit = require("./_kit")
local D = require("./_dragon_lines")
local Arena = require("./_dragon_arena")
local Study = require("./_dragon_study")
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local Fight = {}
local TUNE = { wings = 128, wingN = { 1, 1.3, 1.6, 1.9 }, plate = 600, chip = 0.35, body = 0.1, tired = 170, high = 40 }
Fight.TUNE = TUNE
-- handholds from the tip of the broken wing to the old wound, seen from the dragon
Fight.holds = { V3(-21, 3.5, 3), V3(-15, 8, 2), V3(-9, 13, 0), V3(-2.5, 17.6, 0), V3(1.8, 17, -5), V3(3.6, 15.6, -8.6) }

-- the hunt is over: how = "given" | "taken"
local function complete(M, hunt, how)
	local d, kind = M.data, hunt.type
	d.choosing = false
	hunt.met[kind] = how
	M:ally("dragon", if how == "given" then "kind" else "wronged")
	M:flag("dragonHunt", { stage = 1, met = hunt.met, last = kind })
	M.prize = { success = true, best = M:line("best_" .. how), materials = { [if how == "given" then `dragon_{kind}_given` else `dragon_{kind}`] = 1, emberwood = 2, ghostwood = 1 } }
	return M.prize
end
function Fight.finish(M, hunt, why)
	local d = M.data
	if d.choosing then -- nobody decided, so it did
		M:toast("given_alone", "good")
		return complete(M, hunt, "given")
	end
	hunt.lost += 1
	if d.F and d.F.frac then hunt.plate = math.max(0.4, math.min(hunt.plate, d.F.frac)) end
	d.save()
	return { success = false, materials = { stormpine = if d.F then 2 else 0, emberwood = 1 } }
end

local function prepare(M, hunt, F)
	local kind, K = hunt.type, F.K
	M:goal("prepare")
	task.wait(1.5)
	local choices = {}
	for _, id in M:shuffle({ "water", "root", "wool" }) do table.insert(choices, { id = id, text = M:line("remedy_" .. id) }) end
	local got = M:choice(nil, { speaker = "narrator", key = "remedy", choices = choices }, { timeout = 32 })
	F.remedy = got == K.remedy
	M:cue("dr_remedy", { id = got, right = F.remedy, at = M:marker("Cave").Position })
	M:sound(if F.remedy then "reveal_good" else "reveal_bad", nil)
	M:toast(if F.remedy then "remedy_right" else "remedy_wrong", if F.remedy then "good" else "bad")
	task.wait(2)
	local function answer(p)
		local w = Combat.wandOf(p)
		local aff = w and type(w.aff) == "table" and tonumber(w.aff[K.need]) or 0
		local a = Kit.clamp01(aff * 0.75) + (if F.remedy then 0.25 + (if hunt.learned.scale then 0.1 else 0) else 0)
		F.answer[p] = Kit.clamp01(a)
		if a > 0.7 then M:toast("good_wand", "good", { name = p.DisplayName or p.Name }) end
	end
	for _, p in M:players() do answer(p) end
	M:every(1, function() for _, p in M:players() do if not F.answer[p] then answer(p) end end end)
end

function Fight.play(M, hunt)
	local d, kind, K = M.data, hunt.type, M.data.K
	local mid = M:marker("Arena").Position
	local lair = M:marker("Lair")
	local F: any = { type = kind, K = K, phase = "camp", answer = {}, exposed = 0, frac = nil }
	d.shots = {}
	Study.camp(M)
	local a = M:actor("dragon", lair, { Look = { groups = { type = kind, wound = "plate" } }, Anim = "idle", Mood = "angry" }, nil, "dragon")
	F.a = a
	prepare(M, hunt, F)

	-- ── into the crater ──
	M:goal("arena")
	local t = 0
	while t < 50 do
		t += task.wait(0.2)
		local far = 0
		for _, p in M:up() do if ((M:pos(p) - mid) * FLAT).Magnitude > 72 then far += 1 end end
		if far == 0 and #M:up() > 0 then break end
	end
	for i, p in M:up() do if ((M:pos(p) - mid) * FLAT).Magnitude > 78 then M:warp(p, Kit.face(M:ground(mid + V3(i * 4 - 10, 5, 60)), -Vector3.zAxis)) end end
	d.F = F
	function F.sit(sec) F.sitReq = math.max(F.sitReq or 0, sec) end
	local A = Arena.new(M, F)
	F.A = A
	d.arena = A
	local function roar(sec)
		Actor.anim(a, "roar")
		M:sound("dragon_roar", a.Position + V3(0, 20, 0))
		M:cue("shake", { k = 0.45, time = 1.6 })
		task.wait(sec or 3)
	end
	M:cue("look", { at = lair.Position + V3(0, 18, 0), time = 1.6 })
	M:toast("greets", "bad")
	roar(3.4)

	-- one target: the pale one goes to a sound, the others to a person
	local lastT = nil
	local function pick()
		if kind == "pale" then
			local at = A.loudest(4.5)
			return at, nil
		end
		local best, bs = nil, -1
		for _, p in M:up() do
			local dist = ((M:pos(p) - a.Position) * FLAT).Magnitude
			local s = M:rand(0.3, 1) + (if p == lastT then -0.45 else 0) + Kit.clamp01(1 - dist / 90) * 0.5 + (if A.man(p) then 0.2 else 0)
			if s > bs then best, bs = p, s end
		end
		lastT = best
		return best and M:feet(best), best
	end
	local function breath(n) -- everybody still standing gets their breath back between two parts of the fight
		local ok, pl = pcall(function() return require("../Players") end)
		for _, p in M:up() do
			if ok and pl.heal then pl.heal(p, n + d.mercy * 5) end
			M:fx("heal", CFrame.new(M:feet(p)), { small = true })
		end
	end
	local function scaleDmg(n) return n * (1 - d.mercy * 0.08) end

	-- ───────────── in the air ─────────────
	local vel = Vector3.zero
	-- flies towards `at` for up to `sec`; true when it was brought down
	local fly
	function fly(at, speed, sec, o): any
		o = o or {}
		local t0 = 0
		while t0 < sec do
			local dt = task.wait(0.05)
			t0 += dt
			if not F.e.alive then return true end
			if F.stung and not o.stung then -- a bolt in the wing: away, and up
				F.stung = nil
				A.soon = nil
				vel += Kit.unit((a.Position - mid) * FLAT) * 26 + V3(0, 20, 0)
				task.wait(0.35)
				fly(a.Position + Kit.unit((a.Position - mid) * FLAT, Vector3.xAxis) * 20 + V3(0, 26, 0), 44, 1.6, { stung = true })
				return not F.e.alive, true
			end
			local goal = if type(at) == "function" then at() else at
			local v = goal - a.Position
			local want = Kit.unit(v) * math.min(speed, v.Magnitude * 1.6)
			vel = vel:Lerp(want, math.min(1, dt * (o.grip or 1.7)))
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
			return mid + V3(math.cos(round) * 50, TUNE.high, math.sin(round) * 50)
		end, 40, sec, { grip = 1.4 })
	end
	local function hang(sec) -- the pause in which a ballista has it: hanging on its wings in front of everybody
		local v = Kit.unit((a.Position - mid) * FLAT)
		if fly(mid + v * 30 + V3(0, 23, 0), 34, 3, { near = 6 }) then return true end
		M:anim(a, "hover")
		return fly(mid + v * 30 + V3(0, 22, 0), 10, sec, { look = mid })
	end
	local function raid()
		local at, p = pick()
		if kind == "pale" and not at then -- nothing to go on: comes low, and listens
			if hang(1) then return true end
			return fly(a.Position, 6, 4, { look = mid })
		end
		at = M:ground(at or mid)
		if kind == "tempest" then
			if M:rand() < 0.35 then
				M:spawn(A.gust)
				return circle(3.6)
			end
			for i = 1, if M:count() > 2 then 4 else 3 do
				A.strike(if i == 1 then p else nil)
				if circle(1.1) then return true end
			end
			return false
		elseif kind == "pale" then
			M:sound("dragon_growl", a.Position)
			Combat.slam({ owner = F.e, at = at, r = 9, time = 1.9, dmg = scaleDmg(22), push = 30, kind = "swoop", color = K.color })
			if fly(at + V3(0, 14, 0), 70, 1.0, { grip = 3 }) or fly(at + V3(0, 3, 0), 70, 0.9, { grip = 4 }) then return true end
			M:fx("dust", CFrame.new(at), { size = 4 })
			M:cue("shake", { k = 0.35, time = 0.6 })
			vel = Kit.unit(vel * FLAT) * 30 + V3(0, 26, 0)
			return fly(a.Position + Kit.unit(vel * FLAT) * 30 + V3(0, 40, 0), 42, 1.4)
		end
		-- cinder: a ruler of fire, straight through somebody
		local dir = Kit.unit((at - a.Position) * FLAT, a.CFrame.LookVector)
		local from = M:ground(at - dir * 44)
		if fly(from - dir * 34 + V3(0, 26, 0), 46, 3.2, { near = 10, grip = 2.4 }) then return true end
		dir = Kit.unit((at - from) * FLAT)
		Combat.slam({ owner = F.e, at = from, dir = dir, len = 92, width = 11, shape = "line", time = 1.7, dmg = scaleDmg(21), noward = true, kind = "fire", color = K.color, after = function()
			if F.e.alive then A.lane(from, dir, 92, 9, 9) end
		end })
		M:cue("dr_breath", { actor = a, type = kind, t = workspace:GetServerTimeNow() + 1.2, time = 2.1, dir = dir, air = true })
		M:sound(K.breath, a.Position)
		return fly(from + dir * 110 + V3(0, 24, 0), 52, 3, { grip = 2.6 })
	end
	local function air(share)
		d.flights = (d.flights or 0) + 1
		F.phase = "air"
		M:goal("air_" .. kind)
		a:SetAttribute("Flying", true)
		F.e = Combat.enemy(a, { hp = TUNE.wings * TUNE.wingN[Combat.scale().n] * share, radius = 11, height = 14, parryStun = 0, slack = 26, onHit = function(e, info)
			if e.alive and info.bolt then
				Actor.anim(a, "hurt")
				F.stung = true
			end
		end })
		F.e.filter = function(_, n, info)
			if info.bolt then return n end
			return n * 0.16 * (0.8 + 0.6 * (info.by and F.answer[info.by] or 0))
		end
		Actor.anim(a, "takeoff")
		M:sound("dragon_wing", a.Position)
		M:toast(kind .. "_takeoff", "bad")
		task.wait(0.8)
		vel = a.CFrame.LookVector * 8 + V3(0, 20, 0)
		A.openBallistas(true)
		fly(a.Position + a.CFrame.LookVector * 30 + V3(0, 44, 0), 30, 2)
		local t0 = os.clock()
		local flap = M:every(0.95, function()
			if F.phase ~= "air" then return false end
			M:sound("dragon_wing", a.Position, { vol = 0.7 })
			M:bars({ { label = "In the air", value = F.e.hp, max = F.e.max, color = K.color } })
			return
		end)
		while F.e.alive and os.clock() - t0 < TUNE.tired do
			if circle(M:rand(2.2, 3.6)) or raid() then break end
			if hang(4 + d.mercy * 0.5) then break end
		end
		if F.e.alive then
			F.e:remove()
			M:toast("tired", "info")
		else M:toast("falls", "good") end
		if F.lastShot and F.lastShot.Parent and not d.shotAward then
			d.shotAward = true
			M:award(F.lastShot, M:line("award_shot"))
		end
		F.phase = "fall"
		A.openBallistas(false)
		-- down it comes, turning over, on to the middle
		local v = (a.Position - mid) * FLAT
		local to = M:ground(mid + (if v.Magnitude > 16 then v.Unit * 16 else v) + V3(0, 6, 0))
		local from = a.CFrame
		local look = Kit.unit((mid - to) * FLAT + from.LookVector * FLAT * 6)
		Combat.slam({ at = to, r = 17, time = 1.7, dmg = 20, push = 40, kind = "fall", color = K.color })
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
		breath(25)
		M:cue("shake", { k = 1, time = 1.4 })
		M:sound("dragon_step", to, { pitch = 0.7 })
		for i = 1, 5 do M:fx("dust", CFrame.new(to + V3(math.cos(i * 1.26) * 12, 0, math.sin(i * 1.26) * 12)), { size = 4 }) end
	end

	-- ───────────── on foot ─────────────
	local function expose(sec)
		F.exposed = math.max(F.exposed, os.clock() + sec)
		a:SetAttribute("Glow", 1)
		M:cue("dr_plate", { open = true, time = sec, actor = a })
		if not d.toldOpen then
			d.toldOpen = true
			M:toast("exposed", "good")
		end
	end
	local conn = Combat.onParry:Connect(function(_, src) if F.phase == "foot" and src == F.e then expose(2.4) end end)
	table.insert(M._conns, conn)
	local function broken() return not F.e.alive or F.up end
	-- waits; true when something knocked it flat or the plate went
	local function pause(sec)
		local t0 = 0
		while t0 < sec do
			t0 += task.wait(0.05)
			if broken() or F.sitReq then return true end
		end
		return false
	end
	local function turnTo(at, sec, want)
		local t0 = 0
		while t0 < sec do
			local dt = task.wait(0.05)
			t0 += dt
			if broken() or F.sitReq then return true end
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
		if not at then -- the pale one has lost everybody
			M:anim(a, "listen")
			if pause(1.4) then return end
			expose(2)
			pause(2)
			return
		end
		a:SetAttribute("LookAt", at + V3(0, 3, 0))
		local cf = a.CFrame
		local rel = cf:PointToObjectSpace(at)
		local dist, ahead = (rel * FLAT).Magnitude, -rel.Z
		local e, now = F.e, workspace:GetServerTimeNow()
		if dist < 14 then -- somebody is underneath
			M:sound("dragon_growl", a.Position)
			Combat.slam({ owner = e, at = M:ground(a.Position), r = 14, time = 1.25, dmg = scaleDmg(20), push = 34, kind = "stomp", color = K.color })
			if pause(0.5) then return end
			Actor.anim(a, "takeoff") -- heaves up on its hind legs, and comes down
			if pause(0.72) then return end
			Actor.anim(a, "idle")
			M:cue("shake", { k = 0.6, time = 0.7 })
			M:sound("dragon_step", a.Position)
		elseif ahead < -4 and dist < 44 then
			local side = if rel.X > 0 then 1 else -1
			Combat.slam({ owner = e, at = M:ground(a.Position), r = 42, dir = -cf.LookVector, cos = 0.25, shape = "cone", time = 1.1, dmg = scaleDmg(20), push = 36, kind = "tail", color = K.color })
			a:SetAttribute("Side", side)
			if pause(0.15) then return end
			Actor.anim(a, "tailswipe")
			M:sound("dragon_wing", a.Position, { pitch = 0.8 })
			if pause(1.75) then return end
		else
			local rock = kind == "pale" and A.rockNear(at, 10)
			if turnTo(rock or at, if rock then 3 else 1.7, 33) then return end
			cf = a.CFrame
			if p and p.Parent and M:root(p) then at = M:feet(p) end
			rel = cf:PointToObjectSpace(at)
			dist = (rel * FLAT).Magnitude
			a:SetAttribute("Aim", at + V3(0, 2, 0))
			if rock then -- she lunges at the noise, and the noise is a rock
				local dir = Kit.unit((rock - a.Position) * FLAT, cf.LookVector)
				Combat.slam({ owner = e, at = M:ground(a.Position + dir * 16), dir = dir, len = 34, width = 12, shape = "line", time = 1.3, dmg = scaleDmg(24), push = 34, kind = "bite", color = K.color })
				if pause(0.75) then return end
				Actor.anim(a, "bite")
				if pause(0.6) then return end
				M:cue("shake", { k = 0.7, time = 0.8 })
				M:fx("dust", CFrame.new(rock + V3(0, 4, 0)), { size = 3 })
				M:sound("hit_stone", rock, { pitch = 0.6 })
				M:toast("rocked", "good")
				A.deaf()
				F.sit(6)
				return
			elseif dist < 43 and (n % 2 == 0 or kind == "pale" and M:rand() < 0.6) then
				local spot = M:ground(at)
				Combat.slam({ owner = e, at = spot, r = 6.5, time = 1.1, dmg = scaleDmg(23), push = 26, kind = "bite", color = K.color })
				if pause(0.5) then return end
				Actor.anim(a, "bite")
				if pause(1.3) then return end
			else
				local from = M:ground((cf * CFrame.new(0, 3, -24)).Position)
				local dir = Kit.unit((at - from) * FLAT, cf.LookVector)
				Actor.anim(a, "breathe")
				M:cue("dr_breath", { actor = a, type = kind, t = now + 1.25, time = 2.3, dir = dir })
				M:sound(K.breath, from)
				if kind == "pale" then -- a scream you can lean on
					Combat.slam({ owner = e, at = from, dir = dir, r = 52, cos = 0.86, shape = "cone", time = 1.4, dmg = scaleDmg(18), push = 40, kind = "scream", color = K.color })
				else
					Combat.slam({ owner = e, at = from, dir = dir, len = 74, width = 11, shape = "line", time = 1.35, dmg = scaleDmg(21), kind = "fire", color = K.color, after = function()
						if e.alive and F.phase == "foot" then A.lane(from, dir, 74, 10, if kind == "cinder" then 11 else 2.2) end
					end })
				end
				if pause(3.6) then return end
			end
		end
		Actor.anim(a, "idle")
		expose(2.7 + d.mercy * 0.4)
		pause(2.3)
	end
	local function foot()
		F.up = nil
		F.phase = "foot"
		M:goal("foot_" .. kind)
		local max = TUNE.plate * Combat.scale().hp
		F.frac = F.frac or hunt.plate
		F.e = Combat.enemy(a, { hp = max, radius = 9, height = 12, parryStun = 0, slack = 22, zones = { { name = "wound", off = V3(3.66, 12.9, -9.55), r = 3.4, mul = 2, bone = "Wound" }, { name = "head", off = V3(0, 25, -30), r = 3.4, mul = 1, bone = "Head" } },
			onHit = function(e)
				F.frac = e.hp / e.max
				if F.frac < 0.5 and not F.half then
					F.half = true
					F.up = d.flights < 2 -- one more time into the air, and this time it means it
					M:toast("plate_half", "good")
					M:sound("crack", a.Position + V3(0, 12, 0))
				end
			end })
		F.e.hp = max * F.frac
		a:SetAttribute("HpK", F.frac)
		F.half = F.frac < 0.5
		local t0 = os.clock()
		F.e.filter = function(e, n, info)
			local ans = info.by and F.answer[info.by] or 0
			local soft = 1 + math.max(0, os.clock() - t0 - 80) / 60 + d.mercy * 0.15 -- it gets tired; nobody is stuck here for ever
			if info.zone ~= "wound" then return n * TUNE.body end
			return n * (if e:stunned() or os.clock() < F.exposed then 1 else TUNE.chip) * (0.75 + 0.8 * ans) * soft
		end
		M:every(0.3, function()
			if F.phase ~= "foot" then return false end
			M:bars({ { label = "The plate over the wound", value = F.e.hp, max = F.e.max, color = K.color } })
			if os.clock() > F.exposed and a:GetAttribute("Glow") then a:SetAttribute("Glow", nil) end
			return
		end)
		if kind == "tempest" then
			M:spawn(function()
				while F.phase == "foot" do
					local w = 0
					A.soon = nil
					local gap = M:rand(8, 11)
					while w < gap and not (A.soon and w > 2.5) do w += task.wait(0.2) end
					if F.phase == "foot" then A.strike() end
				end
			end)
		end
		F.sitReq = 6.5
		local n = 0
		while not broken() do
			if F.sitReq then
				local sec = F.sitReq
				F.sitReq = nil
				M:anim(a, "grounded")
				F.e:stun(sec)
				expose(sec)
				local s0 = 0
				while s0 < sec and not broken() do s0 += task.wait(0.1) end
				if broken() then break end
				F.sitReq = nil
				Actor.anim(a, "rise")
				task.wait(1.6)
				if n > 0 and n % 5 == 0 then roar(2.6) end
			else
				n += 1
				attack(n)
			end
		end
		if F.up and F.e.alive then
			F.e:remove()
			F.phase = "up"
			F.sitReq, F.exposed = nil, 0
			a:SetAttribute("Glow", nil)
			M:bars({})
			breath(15)
			roar(3)
			return false
		end
		F.phase = "broken"
		F.frac = 0
		hunt.plate = 0.4
		d.save()
		a:SetAttribute("Look", game:GetService("HttpService"):JSONEncode({ groups = { type = kind, wound = "open" } }))
		a:SetAttribute("Wound", "open")
		M:cue("dr_plate", { gone = true, actor = a })
		M:toast("plate_gone", "good")
		M:sound("dragon_hurt", a.Position + V3(0, 15, 0))
		M:cue("shake", { k = 0.7, time = 1 })
		Actor.anim(a, "grounded")
		M:bars({})
		M:cue("dr_lanes_out", { all = true })
		table.clear(A.lanes)
		return true
	end

	-- ───────────── on its back ─────────────
	local function climb()
		F.phase = "climb"
		M:goal("climb")
		a:SetAttribute("Glow", nil)
		local riders, holds = {}, Fight.holds
		F.riders = riders
		local buck = { t = -99, len = 1.15, n = 0, need = 0 }
		local function place(p, r)
			local o = holds[r.i] + V3(0, 0, (r.slot - 1) * 1.6)
			M:hold(p, true, a.CFrame * CFrame.new(o + V3(0, 3, 0)))
			M:cueTo(p, "dr_ride_me", { on = true, i = r.i, n = #holds, grip = r.grip, actor = a, off = o, strikes = d.strikes })
		end
		local function off(p, thrown)
			local r = riders[p]
			riders[p] = nil
			if not r then return end
			M:hold(p, false)
			M:cueTo(p, "dr_ride_me", { on = false })
			if p.Parent and M:root(p) then
				local at = M:ground((a.CFrame * CFrame.new(-27, 5, 4)).Position)
				M:warp(p, Kit.face(at, a.Position - at))
				if thrown then
					M:toast("thrown", "bad")
					M:hurt(p, 8, nil, { sure = true, noward = true })
					r.thrown = true
					d.thrown = d.thrown or {}
					d.thrown[p] = os.clock()
				end
			end
		end
		d.strikes = 0
		local tip = M:ground((a.CFrame * CFrame.new(-24, 5, 4)).Position)
		M:keep("dr_holds", { actor = a, list = holds })
		local h = M:prompt(CFrame.new(tip + V3(0, 3, 0)), { action = "Climb!", object = "The broken wing", hold = 0.2, dist = 12 }, function(p)
			if riders[p] or d.strikes >= 3 then return end
			local used = {}
			for _, r in riders do used[r.slot] = true end
			local slot = 1
			while used[slot] do slot += 1 end
			riders[p] = { i = 1, grip = 1, slot = slot, last = os.clock(), hold = false }
			if d.thrown and d.thrown[p] and not d.thrownAward then
				d.thrownAward = true
				M:award(p, M:line("award_thrown"))
			end
			M:goal("ride")
			M:anim(a, "climb")
			place(p, riders[p])
		end)
		M:on("grip", function(p, v) if riders[p] then riders[p].hold = v.on == true end end)
		M:on("letgo", function(p) if riders[p] then off(p) end end)
		M:on("climb", function(p)
			local r, t1 = riders[p], os.clock()
			if not r or r.hold or t1 - r.last < 0.6 or d.strikes >= 3 then return end
			r.last = t1
			if t1 > buck.t - 0.1 and t1 < buck.t + buck.len then return end
			if r.i < #holds then
				r.i += 1
				place(p, r)
				M:sound("creak", M:pos(p), { pitch = 1.3 })
				if r.i == #holds then M:toast("reached", "info") end
			elseif t1 - (d.struck or -9) > 0.75 then -- the wound: three strikes, each in the quiet
				if d.strikes == 2 and buck.n < buck.need then return end
				d.struck = t1
				d.strikes += 1
				M:cue("dr_strike_hit", { n = d.strikes, by = p.UserId, actor = a })
				M:sound("hit_magic", M:pos(p))
				M:sound("dragon_hurt", a.Position)
				if d.strikes == 2 then
					M:toast("last", "bad")
					buck.need = buck.n + 1 -- one last heave first
					buck.t = t1 + 1.2
					M:cue("dr_buck", { t = workspace:GetServerTimeNow() + 1.2, len = buck.len, last = true })
					buck.told = true
				end
			end
		end)
		M:onCast(function(p) if F.phase == "climb" and not riders[p] then d.distract = os.clock() end end)
		buck.t = os.clock() + 4
		local alone = 0
		while d.strikes < 3 do
			local dt = task.wait(0.05)
			local t1 = os.clock()
			local any = false
			for p, r in table.clone(riders) do
				if not p.Parent or not M:isUp(p) then
					M._held[p] = nil
					off(p)
					continue
				end
				any = true
				r.grip = math.clamp(r.grip + (if r.hold then -0.07 else 0.13 + d.mercy * 0.03) * dt, 0, 1)
			end
			alone = if any then 0 else alone + dt
			if not any then
				M:anim(a, "grounded")
				buck.t, buck.told = math.max(buck.t, t1 + 2.2), false
				if alone > 1 and M.goalKey ~= "climb" then M:goal("climb") end
			else
				M:anim(a, "climb")
				if not buck.told and t1 > buck.t - 1 then
					buck.told, buck.hit = true, {}
					M:cue("dr_buck", { t = workspace:GetServerTimeNow() + (buck.t - t1), len = buck.len })
					M:sound("dragon_growl", a.Position + V3(0, 15, 0))
				end
				if t1 > buck.t + 0.15 and t1 < buck.t + buck.len then
					buck.hit = buck.hit or {}
					for p, r in table.clone(riders) do
						if r.hold then r.grip = math.max(0, r.grip - 0.11 * dt) elseif not buck.hit[p] then
							buck.hit[p] = true
							r.grip = math.max(0, r.grip - 0.4 + d.mercy * 0.05)
							r.i = math.max(1, r.i - 1)
							M:cueTo(p, "shake", { k = 0.5, time = 0.6 })
							if r.grip > 0 then place(p, r) end
						end
						if r.grip <= 0 then off(p, true) end
					end
				elseif t1 >= buck.t + buck.len then
					local calm = d.distract and t1 - d.distract < 3 -- friends on the ground keep its mind off you
					buck.t = t1 + M:rand(2.5, 3.6) + (if calm then 1.3 else 0) + d.mercy * 0.3
					buck.told, buck.hit = false, {}
					buck.n += 1
				end
				local list = {}
				for p, r in riders do table.insert(list, { who = p.UserId, i = r.i, grip = r.grip }) end
				if t1 - (F.rideT or 0) > 0.2 then
					F.rideT = t1
					M:cue("dr_ride", { list = list })
				end
			end
		end
		h.destroy()
		M:keep("dr_holds", nil)
		M:cue("slow", { k = 0.5, time = 1.2 })
		task.wait(0.9)
		local k = 0
		for p in table.clone(riders) do
			riders[p] = nil
			M:hold(p, false)
			M:cueTo(p, "dr_ride_me", { on = false, done = true })
			local at = M:ground((a.CFrame * CFrame.new(13 + k * 3, 5, -15 - k)).Position)
			M:warp(p, Kit.face(at, (a.CFrame * CFrame.new(4, 0, -12)).Position - at))
			k += 1
		end
	end

	-- ───────────── the quiet ─────────────
	local function quiet()
		F.phase = "quiet"
		d.choosing = true
		Combat.setActive(false)
		a:SetAttribute("Mood", "calm")
		Actor.anim(a, "grounded")
		M:cue("dr_end", { step = "quiet", actor = a })
		M:toast("stopped", "info")
		M:goal("choose")
		task.wait(2.5)
		local how, asked = nil, false
		local h = M:prompt(CFrame.new(M:ground((a.CFrame * CFrame.new(9, 4, -13)).Position) + V3(0, 3, 0)), { action = "Lay a hand on it", object = "Where the plate was", hold = 0.8, dist = 14 }, function()
			if asked then return end
			asked = true
			how = M:choice(nil, { speaker = "narrator", key = "choose", choices = { { id = "accept", text = M:line("choose_accept") }, { id = "take", text = M:line("choose_take") } } }, { timeout = 45, default = "accept" })
		end)
		M:waitFor(function() return how end, 100)
		h.destroy()
		if how == "take" then
			M:goal("leave")
			local prize = complete(M, hunt, "taken")
			M:cue("dr_end", { step = "taken", actor = a })
			Actor.anim(a, "dying")
			M:sound("dragon_growl", a.Position, { pitch = 0.6 })
			M:toast("taken", "bad")
			task.wait(7)
			M:toast("taken_after", "info")
			task.wait(3)
			return prize
		elseif not how then
			M:toast("given_alone", "good")
		else
			M:goal("still")
			local t0, calm, told = 0, 0, false
			while calm < 4 and t0 < 30 do
				local dt = task.wait(0.1)
				t0 += dt
				local fidget = false
				for _, p in M:up() do if M:noise(p) > 0.14 and (M:pos(p) - a.Position).Magnitude < 60 then fidget = true end end
				calm = if fidget then 0 else calm + dt
				if fidget and t0 > 2.5 and not told then
					told = true
					M:toast("still_moved", "info")
				end
				M:cue("dr_still", { k = calm / 4 })
			end
			if not told and M:up()[1] then M:award(M:pick(M:up()), M:line("award_still")) end
			M:toast("given", "good")
		end
		local prize = complete(M, hunt, "given")
		M:cue("dr_end", { step = "given", actor = a })
		Actor.anim(a, "spared")
		M:sound("phoenix_sing", a.Position, { pitch = 0.6, vol = 0.6 })
		task.wait(3)
		M:fx("glowrune", CFrame.new((a.CFrame * CFrame.new(9, 4, -16)).Position), { color = K.color })
		task.wait(5)
		return prize
	end

	air(1)
	if not foot() then
		air(0.6)
		foot()
	end
	climb()
	return quiet()
end
return Fight
