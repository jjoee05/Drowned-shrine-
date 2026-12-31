--!nonstrict
-- Enemy brains shared by the missions. Owner: missions.
-- Foes.spawn(M, kind, cf, o) → foe {a = actor, e = enemy handle, kind, dead}   kinds: wight, sprout, hushed, duelist, silencer, trapper
--   o: hp, dmg, speed (multipliers), look, noTarget = fn(player) → true to ignore, leash = {pos, r}, onDeath(foe, info), onHit(foe, info), wandColor, group (shared list), rise = false
-- Foes.count(list) alive · Foes.waitClear(M, list, timeout) → true if all were beaten · Foes.wave(M, spots, plan, o) → list   (plan = {{kind, n for one player}, ...}, scaled for more)
-- How they fight (31 Dec): they do not stand in a queue: who has no turn yet goes round you, and does not wait for ever. Blows come in strings of one to three, and now and then one is held back a moment: read the
--   arm, not the clock. The same attack three times running and they have it: the guard goes up, and the answer comes at once. At half their strength they change: quicker, longer strings. Leaps and nets cannot be warded: step.
-- foe.hold = true freezes a brain (for scenes). Add a row to Foes.kinds to make a new enemy; rows are data only.
local Kit = require("./_kit")
local Combat, Actor = Kit.Combat, Kit.Actor
local Items = require(game:GetService("ReplicatedStorage").Shared.Items)
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local Foes = {}
local HUSHED_LOOK = { person = "thief", groups = { body = "tall", outfit = "robe", cloak = "hood", head = "long", nose = "long", hair = "none", beard = "none", hat = "hood", extra = "none" }, colors = { skin = "#b9bcc0", outfit = "#3a3942", cloak = "#2a2831", hat = "#2a2831", trim = "#7a4b9c", eyes = "#c9b8dc" } }
local TRAPPER_LOOK = { person = "thief", groups = { body = "stout", outfit = "coat", cloak = "short", head = "square", nose = "big", hair = "short", beard = "short", hat = "cap", extra = "satchel" }, colors = { skin = "#c79a7c", outfit = "#4c4030", cloak = "#39402f", hat = "#33291d", trim = "#6b4527", eyes = "#2a1a10" } }
Foes.HUSHED_LOOK, Foes.TRAPPER_LOOK = HUSHED_LOOK, TRAPPER_LOOK
-- canonical action → state name in that model's Anim module
local HUMAN = { idle = "idle", walk = "walk", run = "run", wind = "draw", strike = "flick", cast = "cast", hurt = "hurt", stun = "nervous", die = "down", rise = "idle" }
local WIGHT = { idle = "idle", walk = "walk", run = "run", wind = "windup", strike = "attack", cast = "windup", hurt = "hurt", stun = "stunned", die = "die", rise = "rise" }
Foes.HUMAN, Foes.WIGHT = HUMAN, WIGHT
Foes.kinds = {
	wight = { model = "bark_wight", anim = WIGHT, hp = 92, speed = 8.5, reach = 4.6, dmg = 14, wind = 0.8, rest = 1.1, leap = true, radius = 1.9, height = 2.7, stagger = 44, string = 3, wits = true },
	sprout = { model = "bark_wight", anim = WIGHT, hp = 26, speed = 11, reach = 3, dmg = 7, wind = 0.6, rest = 0.9, radius = 1.4, height = 1.4, stagger = 8, half = false, scale = 0.55 },
	hushed = { model = "customer", anim = HUMAN, hp = 95, speed = 8, cast = true, near = 13, far = 30, dmg = 12, wind = 0.75, rest = 1.7, bolt = 40, radius = 1.6, height = 3, stagger = 40, look = HUSHED_LOOK, blink = true, wits = true },
	duelist = { model = "customer", anim = HUMAN, hp = 165, speed = 9.5, cast = true, near = 9, far = 22, dmg = 11, wind = 0.6, rest = 1.6, bolt = 46, volley = 3, radius = 1.6, height = 3, stagger = 62, look = HUSHED_LOOK, blink = true, wits = true },
	silencer = { model = "customer", anim = HUMAN, hp = 105, speed = 6.5, cast = true, near = 6, far = 14, dmg = 8, wind = 1.0, rest = 2.4, bolt = 30, radius = 1.8, height = 3, stagger = 20, look = HUSHED_LOOK },
	trapper = { model = "customer", anim = HUMAN, hp = 90, speed = 9, reach = 4.2, dmg = 12, wind = 0.75, rest = 1.2, net = true, radius = 1.6, height = 3, stagger = 40, string = 2, wits = true, look = TRAPPER_LOOK },
}
local function separate(foe)
	local push, p = Vector3.zero, foe.a.Position
	for _, o in foe.group do
		if o ~= foe and not o.dead then
			local d = (p - o.a.Position) * FLAT
			local room = 2.6 + foe.K.radius + o.K.radius -- each has to be seen whole
			if d.Magnitude < room and d.Magnitude > 0.01 then push += d.Unit * (room - d.Magnitude) * 1.6 end
		end
	end
	return push
end
function Foes.spawn(M, kind, cf, o)
	o = o or {}
	local K = Foes.kinds[kind]
	local sc = Combat.scale()
	local day = string.sub(M.id or "", 1, 6) == "visit_" -- in the daytime, among the customers, they are a nuisance and not a battle
	local look = table.clone(o.look or K.look or {})
	if K.scale then look.scale = K.scale end
	local a = M:actor(K.model, cf, { Look = look, Mood = "angry", Foe = kind, WandColor = o.wandColor or "#b46bff" }, nil, kind)
	local wood = K.model == "bark_wight"
	if K.model == "customer" then -- a real body under a hood, and it stands as somebody stands who means it
		a:SetAttribute("Guard", true)
		if K.cast then a:SetAttribute("Holding", Items.wandModel({ pattern = "duel" })) end
	end
	-- moonlight on its edges, from behind and above: you read a dark thing by its outline. It jumps when an arm goes up
	local hook, edge = Instance.new("Attachment"), Instance.new("PointLight")
	hook.Name, hook.Position = "Edge", V3(0, (K.height or 3) * 1.9, 2.6)
	edge.Color, edge.Range, edge.Brightness, edge.Shadows = Color3.fromHex("#b9ccff"), 9, 1.3, false
	edge.Parent, hook.Parent = hook, a
	local function flare(k) -- 0 calm, 1 the arm is up, 2 now
		edge.Brightness = 1.3 + 2.2 * k
		a:SetAttribute("Flare", if k >= 2 then true else nil)
	end
	local foe = { a = a, kind = kind, K = K, dead = false, M = M, group = o.group or {} }
	table.insert(foe.group, foe)
	local function anim(n) M:anim(a, K.anim[n] or n) end
	local function play(n) Actor.anim(a, K.anim[n] or n) end
	foe.anim, foe.play = anim, play
	foe.e = Combat.enemy(a, {
		hp = K.hp * sc.hp * (o.hp or 1) * (if day then 0.4 else 1), radius = K.radius, height = K.height, stagger = K.stagger * sc.hp,
		onHit = function(e, info)
			if info and info.kind == "burn" then if o.onHit then o.onHit(foe, info) end return end
			local heavy = info and (info.kind == "heavy" or info.charged)
			if e.alive and info and info.by and M:root(info.by) then -- it goes back under a blow
				local v = Kit.unit((a.Position - M:pos(info.by)) * FLAT)
				local to = a.Position + v * (if heavy then 2.6 else 0.7) / math.max(1, K.radius)
				if not Combat.wallBetween(a.Position + V3(0, 2, 0), to + V3(0, 2, 0)) then Actor.move(a, a.CFrame.Rotation + M:ground(to), 0) end
			end
			if e.alive and (not foe.busy or heavy) then
				play("hurt")
				foe.flinch = os.clock() + (if heavy then 0.5 else 0.22)
			end
			if e.alive then
				local how = info and (info.kind or (if heavy then "heavy" else "light")) or "light"
				foe.same = if foe.how == how then (foe.same or 1) + 1 else 1
				foe.how = how
				if (info and info.same or foe.same) >= 3 and K.wits then foe.learnt = os.clock() end
				if not foe.half and e.hp < e.max * 0.5 and K.half ~= false then
					foe.half = true
					foe.turnAt = os.clock() + 0.15
				end
			end
			if o.onHit then o.onHit(foe, info) end
		end,
		onStagger = function() play("stun") end,
		onDeath = function(_, info)
			foe.dead = true
			play("die")
			M:fx(if wood then "leafburst" else "shadowBurst", CFrame.new(a.Position + V3(0, 2.5, 0)))
			M:sound(if wood then "wight_die" else "hushed_die", a.Position)
			if o.onDeath then task.spawn(o.onDeath, foe, info) end
			task.delay(1.6, function() a:Destroy() end)
		end,
	})
	local dmgMul, spMul = (o.dmg or 1) * (if day then 0.75 else 1), o.speed or 1
	local rest = os.clock() + M:rand(0.5, 1.4)
	local strafe = if M:rand() < 0.5 then 1 else -1
	local blinkT, netT = os.clock() + M:rand(3, 6), os.clock() + 4
	if o.rise ~= false then
		play("rise")
		foe.flinch = os.clock() + 0.9
	end
	local function pickTarget()
		local best, bd = nil, math.huge
		for _, p in M:up() do
			if not (o.noTarget and o.noTarget(p)) then
				local d = (M:feet(p) - a.Position).Magnitude * (if p == foe.target then 0.75 else 1)
				if d < bd then best, bd = p, d end
			end
		end
		foe.target = best
		return best, best and (M:feet(best) - a.Position).Magnitude or 1e9
	end
	local function off() return foe.dead or foe.e:stunned() end
	local stand = K.stand or K.reach and K.reach + 1.4 * K.radius -- how far off it fights
	local function pace() return if foe.e.pace then foe.e:pace() else 1 end
	local function blow(p, wind)
		play("wind")
		a:SetAttribute("LookAt", M:pos(p) + V3(0, 1.5, 0))
		Combat.tell(a, { time = wind, kind = "melee" })
		flare(1)
		local t = 0
		while t < wind do -- it goes on turning to you until the arm comes down
			t += task.wait(0.05)
			if off() then flare(0) return end
			if t > wind - 0.28 then flare(2) end
			if t > wind - 0.24 and M:root(p) then -- and it comes in with the blow: until then it stands where you can see all of it
				local v = (M:feet(p) - a.Position) * FLAT
				local go = math.min(v.Magnitude - (K.reach - 0.9), 1.5)
				if go > 0 and v.Magnitude < stand + 4 then Actor.move(a, a.CFrame + v.Unit * go, 14) end
			elseif t < wind * 0.7 and M:root(p) then Actor.move(a, CFrame.new(a.Position) * a.CFrame.Rotation:Lerp(Kit.face(Vector3.zero, M:feet(p) - a.Position, a.CFrame.LookVector), 0.16), 0) end
		end
		play("strike")
		flare(0)
		M:sound("whoosh", a.Position)
		local fwd = a.CFrame.LookVector * FLAT
		for _, q in M:up() do
			local d = M:feet(q) - a.Position
			local f = d * FLAT
			if f.Magnitude < K.reach + 1.4 and math.abs(d.Y) < 6 and (f.Magnitude < 2 or f.Unit:Dot(fwd.Unit) > 0.35) then
				if M:hurt(q, K.dmg * dmgMul, a.Position, { source = foe.e, kind = kind }) == "hit" then M:push(q, Kit.unit(f) * 18 + V3(0, 5, 0), 0.2) end
			end
		end
	end
	local function swing(p) -- a string of blows, and never quite the same beat twice
		local n = if K.string then M:int(1, if foe.half then K.string else math.max(1, K.string - 1)) else 1
		for i = 1, n do
			if off() or not M:isUp(p) then return end
			local wind = K.wind * (if i > 1 then 0.62 else 1) * (if foe.half then 0.88 else 1)
			if K.string and M:rand() < 0.28 then wind += 0.38 end -- held back
			blow(p, wind)
			if off() then return end
			local d = (M:feet(p) - a.Position) * FLAT
			if i < n then
				if d.Magnitude > K.reach + 5 then return end
				local t = 0
				while t < 0.22 do -- it steps in after you
					local dt = task.wait(0.05)
					t += dt
					if d.Magnitude > K.reach - 0.6 then M:step(a, M:feet(p), K.speed * 1.5 * pace(), dt) end
				end
			end
		end
	end
	local function leap(p) -- jumps to where you stood when it crouched: step aside
		play("wind")
		flare(1)
		task.delay(1.05, flare, 0)
		local from, to = a.Position, M:ground(M:feet(p))
		Combat.slam({ owner = foe.e, at = to, r = 4.2, time = 1.05, dmg = K.dmg * 1.25 * dmgMul, push = 22, kind = "leap", noward = true })
		task.wait(0.6)
		if off() then return end
		play("strike")
		local t = 0
		while t < 0.45 and not foe.dead do
			t += task.wait(0.05)
			local k = math.min(1, t / 0.45)
			Actor.move(a, Kit.face(from:Lerp(to, k) + V3(0, math.sin(k * math.pi) * 5, 0), to - from, a.CFrame.LookVector), 20)
		end
		M:fx("dust", CFrame.new(to))
	end
	local function castAt(p)
		play("wind")
		flare(1)
		task.delay(K.wind + 0.1, flare, 0)
		a:SetAttribute("Aim", M:pos(p))
		Combat.tell(a, { time = K.wind, kind = "bolt", color = a:GetAttribute("WandColor") })
		local t = 0
		while t < K.wind and not foe.dead do
			t += task.wait(0.06)
			if M:root(p) then
				a:SetAttribute("Aim", M:pos(p))
				Actor.move(a, Kit.face(a.Position, M:feet(p) - a.Position, a.CFrame.LookVector), 0)
			end
		end
		for i = 1, (K.volley or 1) + (if foe.half then 1 else 0) do
			if i > 1 and M:rand() < 0.3 then task.wait(0.25) end
			if off() or not M:root(p) then return end
			play("cast")
			local from = a.Position + a.CFrame.LookVector * 1.8 + V3(0, 3.9, 0)
			local lead = M:pos(p) + V3(0, 0.6, 0) + (M:root(p).AssemblyLinearVelocity * FLAT) * ((M:pos(p) - from).Magnitude / K.bolt) * 0.35
			M:sound("enemy_cast", from)
			Combat.bolt({ from = from, to = lead, speed = K.bolt, dmg = K.dmg * dmgMul, owner = foe.e, color = a:GetAttribute("WandColor"), life = 3 })
			if (K.volley or 1) > 1 or foe.half then task.wait(if foe.half then 0.26 else 0.32) end
		end
	end
	local function throwNet(p)
		play("wind")
		Combat.slam({ owner = foe.e, at = M:ground(M:feet(p)), r = 4.5, time = 1.1, dmg = 5 * dmgMul, kind = "net", noward = true, onHit = function(q, res)
			if res == "hit" then M:cueTo(q, "slow", { k = 0.35, time = 2.2, why = "net" }) end
		end })
		task.wait(0.5)
		if off() then return end
		play("strike")
		task.wait(0.6)
	end
	local function parryUp() -- it has seen that one before
		foe.learnt, foe.same = nil, 0
		if foe.e.guard then foe.e:guard(1.5) end
		anim("wind")
		M:sound("ward_up", a.Position, { pitch = 0.8, vol = 0.6 })
		task.wait(0.55)
		if off() then return end
		local p = foe.target
		if p and M:isUp(p) then if K.cast then castAt(p) elseif (M:feet(p) - a.Position).Magnitude < stand + 2.5 then swing(p) elseif K.leap then leap(p) end end
	end
	local function change() -- half gone: it is not playing any more
		play(if wood then "wind" else "stun")
		M:sound(if wood then "wight_die" else "hushed_reveal", a.Position, { pitch = 1.35, vol = 0.8 })
		M:fx(if wood then "leafburst" else "shadowBurst", CFrame.new(a.Position + V3(0, 3, 0)))
		task.wait(0.5)
		if off() then return end
		spMul *= 1.22
		local p = foe.target
		if K.leap and p and M:isUp(p) then leap(p) end
	end
	local slot, waited = M:rand(0, 6.28), 0
	local function think(dt)
		local t = os.clock()
		if foe.e:stunned() or foe.busy or foe.hold or (foe.flinch and t < foe.flinch) then return end
		local p, d = pickTarget()
		if not p then
			anim("idle")
			return
		end
		local away, feet = separate(foe), M:feet(p)
		a:SetAttribute("LookAt", feet + V3(0, 4.6, 0))
		local function act(fn)
			if not Combat.turn(p, foe.e, 1.6) then
				waited += 0.35
				if waited < 2.8 or Combat.shooter(p).mercy > workspace:GetServerTimeNow() then -- it waits a little. Not politely
					rest = t + 0.35
					return
				end
			end
			waited = 0
			foe.busy = true
			M:spawn(function()
				local ok, err = pcall(fn, p)
				if not ok then warn("[Foes] " .. tostring(err)) end
				foe.busy = false
				rest = os.clock() + K.rest * M:rand(0.8, 1.3) * (if foe.half then 0.6 else 1)
			end)
		end
		if foe.turnAt and t > foe.turnAt then
			foe.turnAt = nil
			foe.busy = true
			M:spawn(function() pcall(change) foe.busy = false end)
			return
		end
		if foe.learnt and t - foe.learnt < 1.2 then
			foe.busy = true
			M:spawn(function() pcall(parryUp) foe.busy = false rest = os.clock() + K.rest * 0.6 end)
			return
		end
		dt = math.min(dt, 0.2)
		local ready = t > rest
		if K.cast then
			local dir = Kit.unit((feet - a.Position) * FLAT)
			local side = V3(-dir.Z, 0, dir.X) * strafe
			if M:rand() < 0.008 then strafe = -strafe end
			local goal = if d > K.far then a.Position + dir * 6 elseif d < K.near then a.Position - dir * 6 + side * 3 else a.Position + side * 4
			if o.leash and ((goal - o.leash.pos) * FLAT).Magnitude > o.leash.r then goal = o.leash.pos end
			anim("walk")
			M:step(a, goal + away, K.speed * spMul * pace() * (if d > K.far then 1 else 0.6), dt, { look = feet })
			if K.blink and t > blinkT and d < K.near + 3 then
				blinkT = t + M:rand(6, 10)
				local to = M:ground(a.Position + side * 9 - dir * 5)
				if not Combat.wallBetween(a.Position + V3(0, 3, 0), to + V3(0, 3, 0)) then
					M:fx("shadowBurst", CFrame.new(a.Position + V3(0, 2.5, 0)))
					Actor.move(a, Kit.face(to, feet - to, a.CFrame.LookVector), 0)
					M:fx("shadowBurst", CFrame.new(to + V3(0, 2.5, 0)))
				end
			end
			if ready and d < K.far + 14 then
				if Combat.wallBetween(a.Position + V3(0, 4, 0), M:pos(p)) then rest = t + 0.4 else act(castAt) end
			end
		else
			local others = Foes.count(foe.group) > 1 and Combat.turnOf and Combat.turnOf(p) ~= foe.e.id
			if not ready and d < 15 and (others or t < rest) and K.wits then -- not its moment yet: it goes round you, just out of reach, looking for your back
				slot += dt * 0.7 * strafe
				if M:rand() < 0.006 then strafe = -strafe end
				local at = feet + V3(math.cos(slot), 0, math.sin(slot)) * (stand + 3.5)
				anim("walk")
				M:step(a, at + away * 0.6, K.speed * spMul * pace() * 0.62, dt, { look = feet })
			elseif d > stand then
				anim(if d > 14 then "run" else "walk")
				M:step(a, feet + away * 0.5, K.speed * spMul * pace() * (if d > 14 then 1.35 else 1), dt)
			else
				anim("idle")
				if d < stand - 1.2 then -- too near: it gives ground, and you see its arms again
					anim("walk")
					M:step(a, a.Position - Kit.unit((feet - a.Position) * FLAT) * 3 + away * 0.6, K.speed * 0.8, dt, { look = feet })
				else M:step(a, a.Position + away * 0.5, 4, dt, { look = feet }) end
			end
			if ready then
				if d < stand + 1 then act(swing)
				elseif K.leap and d > 9 and d < 19 and M:rand() < 0.03 then act(leap)
				elseif K.net and t > netT and d > 7 and d < 24 then
					netT = t + 7
					act(throwNet)
				end
			end
		end
	end
	M:every(0.06, function(dt)
		if foe.dead or not a.Parent then return false end
		think(dt)
		return true
	end)
	return foe
end
function Foes.count(list)
	local n = 0
	for _, f in list do if not f.dead then n += 1 end end
	return n
end
function Foes.waitClear(M, list, timeout)
	local t = 0
	while Foes.count(list) > 0 and t < (timeout or 90) do t += task.wait(0.2) end
	local clean = Foes.count(list) == 0
	for _, f in list do -- whoever is left slinks away; nobody is ever stuck behind the last one
		if not f.dead then
			f.dead = true
			f.e:remove()
			M:fx(if f.K.model == "bark_wight" then "leafburst" else "shadowBurst", CFrame.new(f.a.Position + V3(0, 2, 0)))
			f.a:Destroy()
		end
	end
	return clean
end
function Foes.wave(M, spots, plan, o)
	o = o or {}
	o.group = o.group or {}
	local k, i = Combat.scale().count, M:int(0, #spots - 1)
	for _, e in plan do
		for _ = 1, if e[2] <= 0 then 0 else math.max(1, math.floor(e[2] * k + 0.5)) do
			i += 1
			local at = spots[(i - 1) % #spots + 1]
			Foes.spawn(M, e[1], Kit.face(M:ground(at.Position + V3(M:rand(-3, 3), 0, M:rand(-3, 3))), at.LookVector), o)
			task.wait(o.gap or 0.25)
		end
	end
	return o.group
end
return Foes
