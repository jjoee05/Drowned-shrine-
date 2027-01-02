--!nonstrict
-- What a wand fight feels like. Owner: missions. Server half and rules: server/Combat.luau.
-- Tap Cast: a light leaves at once; three in time (press as the ring closes) and the third is big. Keep holding: the heavy gathers; let go in the white flash for a perfect one. What both do: Shared/WandArts. Drawn by client/FightView. Ward: a ring of twelve runes, one goes out for every twelfth of your guard;
-- raised in the last quarter second (when the enemy's glint turns white) it throws the spell back. Bolts at a fallen friend help them up.
-- Combat.active (a fight may happen here) · Combat.suspend(on, key) (a mission game has the buttons) · Combat.fired / Combat.hit signals
-- Combat.reticle = {show, charge 0..1, hot 0..1 (aim near a foe), guard 0..1, warding, broken, hitT, critT, killT (os.clock), friend}   for the Hud to draw
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local ClientState = require("./ClientState")
local Camera = require("./Camera")
local Controls = require("./Controls")
local Settings = require("./Settings")
local Viewmodel = require("./Viewmodel")
local Renderer = require("./ActorRenderer")
local Me = require("./Feel/Me")
local Draw = require("./Missions/_draw")
local Arts = require(Shared.WandArts)
local Voice = require("./FightSounds")
local Kind = require("./KindView") -- what the fifty wands leave in the world (owner: wands)
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local WHITE, GOLD, RED = Color3.new(1, 1, 1), Color3.fromHex("#ffd58a"), Color3.fromHex("#ff7a4a")
local me = Players.LocalPlayer

local Combat: any = { active = false, fired = Signal.new(), hit = Signal.new(), parried = Signal.new(), stepped = Signal.new() }
Combat.reticle = { show = false, charge = 0, hot = 0, guard = 1, warding = false, broken = false, hitT = -9, critT = -9, killT = -9, friend = nil, beat = 0, beatT = -9, readyAt = 0, fullAt = nil }
local R = Combat.reticle
local RANGE, QUICK_HOLD, BIG = 170, 0.22, 0.35
local suspended = {}
local seq, nextCast, castAt, chargeFrom, queued = 0, 0, 0, nil, 0
local shots = {} -- my bolts in the air: {seq, origin, dir, speed, t, far, bolt, charge, hits}
local others = {} -- bolts of friends, enemies and returned ones: only pictures
local tells = {}
local wards = {} -- [Player] = ring
local foes = {} -- [Instance] = {id, r, y, zones, bar…}
local hum: any = nil
local shiver = 0 -- when the gathering wand trembles next

local function root(p)
	local c = (p or me).Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local Feel = require(Shared.WandFeel)
local function arts()
	local i = Me.info()
	return Arts.of(i and i.wandId and ClientState.data.wands[i.wandId] or nil)
end
local function stats() return arts().stats end
Combat.arts = arts
Combat.stats = stats
local function free()
	return Combat.active and next(suspended) == nil and Controls.context == "play" and not Camera.uiMode and Camera.mode == "play" and not Me.down() and root() ~= nil and not me:GetAttribute("NoWand") and not me:GetAttribute("Busy")
end
function Combat.suspend(on, key)
	suspended[key or "x"] = if on then true else nil
	if on then
		chargeFrom = nil
		Viewmodel.charge(nil)
	end
end

-- ── foes ────────────────────────────────────────────────────────────────────────────────────────────────────
local function addFoe(part)
	if foes[part] then return end
	local f = { part = part, zones = {} }
	local z = part:GetAttribute("Zones")
	if z then
		local ok, l = pcall(HttpService.JSONDecode, HttpService, z)
		if ok then f.zones = l end
	end
	foes[part] = f
end
local function centre(f)
	local e = Renderer.live[f.part]
	local cf = e and e.cf or f.part.CFrame
	return cf.Position + V3(0, f.part:GetAttribute("HitY") or 3, 0), cf, e
end
local function zoneAt(f, z, cf, e)
	local b = z.bone and e and e.rig and e.rig:boneCF(z.bone)
	return if b then b.Position else (cf * CFrame.new(z.x, z.y, z.z)).Position
end
-- nearest approach of a segment to a point → distance, fraction
local function near(a, b, p)
	local d = b - a
	local k = math.clamp((p - a):Dot(d) / math.max(d:Dot(d), 1e-5), 0, 1)
	return (p - (a + d * k)).Magnitude, k
end
-- what the player most likely means: smallest angle, counting a foe's size. → aim point, badness, foe
local function best(from, dir, limit)
	local bp, bs, bf = nil, limit, nil
	for part, f in foes do
		if part.Parent then
			local c, cf, e = centre(f)
			local list = { { c, part:GetAttribute("HitR") or 2 } }
			for _, z in f.zones do table.insert(list, { zoneAt(f, z, cf, e), z.r * 0.6 }) end
			for i, q in list do
				local v = q[1] - from
				local dist = v.Magnitude
				if dist > 2 and dist < 110 then
					local off = math.acos(math.clamp(v.Unit:Dot(dir), -1, 1)) - math.atan(q[2] * 0.7 / dist)
					if i > 1 then off -= 0.012 end -- a weak spot you nearly aim at is what you aimed at
					if off < bs then bp, bs, bf = q[1], off, f end
				end
			end
		end
	end
	local other = me:GetAttribute("Rival") and Players:GetPlayerByUserId(me:GetAttribute("Rival"))
	local r = other and root(other)
	if r then
		local v = r.Position + V3(0, 0.6, 0) - from
		local off = math.acos(math.clamp(v.Unit:Dot(dir), -1, 1)) - math.atan(1.3 / math.max(1, v.Magnitude))
		if v.Magnitude > 2 and off < bs then bp, bs, bf = r.Position + V3(0, 0.6, 0), off, { part = r, v = r.AssemblyLinearVelocity } end
	end
	return bp, bs, bf
end
local function assisted(from, dir)
	local okAim, aim = pcall(Settings.get, "aimAssist") -- Settings throws on a key it does not know, and it does not know this one yet (old PM, version 36)
	local amount = if okAim and aim ~= nil then (if type(aim) == "number" then aim elseif aim then 1 else 0) else 1
	local lim = (if Controls.device == "gamepad" then 0.075 elseif Controls.device == "touch" then 0.12 else 0.012) * amount
	if lim <= 0 then return dir end
	local p, off, f = best(from, dir, lim)
	if not p then return dir end
	local e = Renderer.live[f.part]
	-- lead a moving target a little, by how fast its picture really moves
	local v = f.v or Vector3.zero
	local eta = (p - from).Magnitude / stats().speed
	local want = (p + v * math.min(eta, 0.8) * (if e then 0.85 else 0) - from).Unit
	local k = if off < 0 then 0.75 else 0.75 + 0.25 * (1 - off / lim)
	return dir:Lerp(want, k).Unit
end

-- ── casting ─────────────────────────────────────────────────────────────────────────────────────────────────
local function send(origin, dir, charge, beat, perfect)
	seq += 1
	Net.send("Cast", { origin = origin, dir = dir, charge = charge, seq = seq, beat = beat, perfect = perfect })
	return seq
end
local function stabs(list) -- what the motors of the pad do, one after the other (Shared/WandFeel)
	for _, p in list do
		if p[4] > 0 then task.delay(p[4], Controls.rumble, p[1], p[2], p[3]) else Controls.rumble(p[1], p[2], p[3]) end
	end
end
-- AN ARC (WandArts: lob): how high to aim so that it comes down where one is looking. Too far: as far as it goes
local function loft(eye: Vector3, dir: Vector3, speed: number, g: number): Vector3
	local wall = Draw.ray(eye, dir * 90)
	local p, _, _ = best(eye, dir, 0.14)
	local to = p or (wall and wall.Position) or eye + dir * 60
	local v = to - eye
	local x, y = (v * FLAT).Magnitude, v.Y
	if x < 1 then return dir end
	local s2 = speed * speed
	local under = s2 * s2 - g * (g * x * x + 2 * y * s2)
	local a = if under > 0 then math.atan((s2 - math.sqrt(under)) / (g * x)) else math.rad(45)
	local flat = (v * FLAT).Unit
	return (flat * math.cos(a) + V3(0, math.sin(a), 0)).Unit
end
local strike: any = nil -- set below: what happens when a shot of mine reaches somebody
local function sweep(s)
	local look = s.dir * FLAT
	if look.Magnitude < 0.01 then return end
	local list = {}
	for part, f in foes do
		if part.Parent then
			local c = centre(f)
			local v = (c - s.from) * FLAT
			if v.Magnitude < s.how.fan.r + (part:GetAttribute("HitR") or 2) and (v.Magnitude < 3 or v.Unit:Dot(look.Unit) > s.how.fan.cos) then table.insert(list, { v.Magnitude, f, c }) end
		end
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	for i, q in list do if i <= s.sweep then strike(s, q[2], q[3], nil) end end
	local other = me:GetAttribute("Rival") and Players:GetPlayerByUserId(me:GetAttribute("Rival"))
	local r = other and root(other)
	if r then
		local v = (r.Position - s.from) * FLAT
		if v.Magnitude < s.how.fan.r + 1.5 and (v.Magnitude < 3 or v.Unit:Dot(look.Unit) > s.how.fan.cos) then strike(s, nil, r.Position, other) end
	end
end
-- MANY AT ONCE (WandArts: volley): spread like a hand, or two that start apart and meet
local function volley(mine, q, size)
	table.remove(shots)
	mine.bolt.stop()
	local cf = CFrame.lookAt(mine.from, mine.from + mine.dir)
	for i = 1, q.n do
		local o = table.clone(mine)
		o.hits = {}
		if q.cross then
			o.weave, o.cross = cf.RightVector * (if i == 1 then -q.apart else q.apart), q.cross
		else
			local a = if i == 1 then 0 else (i - 2) / (q.n - 1) * 2 * math.pi
			local off = if i == 1 then 0 else math.rad(q.wide)
			o.dir = (cf * CFrame.Angles(math.sin(a) * off * 0.6, math.cos(a) * off, 0)).LookVector
		end
		local wall = Draw.ray(o.from, o.dir * RANGE)
		o.wall, o.far, o.left = wall, if wall then wall.Distance else RANGE, 1
		o.bolt = Draw.bolt(mine.color, size * (if q.n > 3 then 0.8 else 1))
		table.insert(shots, o)
	end
end
local BEAT_PITCH = { 1, 1.12, 1.34 }
local function fire(charge, pressedAt, perfect)
	local art = arts()
	local st, heavy = art.stats, charge > 0
	local how = if heavy then art.heavy else art.light
	local now = os.clock()
	-- the rhythm: was the button pressed just as the wand was ready?
	local beat = 1
	if not heavy and pressedAt and R.beat < 3 and R.beat > 0 and Arts.inTime(pressedAt - castAt, st.rate) then beat = R.beat + 1 end
	R.beat, R.beatT = if heavy then 0 else beat, now
	local eye, look = Camera.ray()
	local dir = if how.fan or how.curl then look else assisted(eye, look) -- who bends round corners is aimed by hand
	local col = Draw.color(st.color)
	local ring = if me:GetAttribute("Rival") then Arts.RING else 1
	local speed = st.speed * how.speed * (1 + 0.25 * charge) * ring
	local g, rolls = (how.lob or 0) * ring * ring, false
	if g > 0 then dir = loft(eye, dir, speed, g) end
	local wall = Draw.ray(eye, dir * RANGE)
	local aimed = if how.under then select(3, best(eye, dir, 0.14)) else nil
	if how.under and not (aimed and aimed.part:GetAttribute("Thing")) then -- a lantern hangs: at that it flies. Else along the ground from my feet, as far as the first step
		local r = root()
		local flat = dir * FLAT
		if r and flat.Magnitude > 0.01 then
			eye, dir = r.Position - V3(0, 2.1, 0), flat.Unit
			wall = Draw.ray(eye, dir * RANGE)
			rolls = true
		end
	end
	if how.root then
		Controls.speed("root", 0.05)
		task.delay(how.root, Controls.speed, "root", nil)
	end
	local id = send(eye, dir, charge, beat, perfect)
	local tip = Viewmodel.tip and Viewmodel.tip() or eye + dir
	if (tip - eye).Magnitude > 6 or (tip - eye).Magnitude < 0.05 then tip = (CFrame.lookAt(eye, eye + dir) * CFrame.new(0.5, -0.4, -1.4)).Position end
	local size = (0.75 + charge * 1.5 + (if beat == 3 then 0.6 else 0)) * how.size
	table.insert(shots, { seq = id, from = eye, tip = tip, dir = dir, speed = speed, t = 0, g = g, rolls = rolls, bend = Arts.bend(how, dir, ring), how = how, far = if g > 0 or how.curl then RANGE else wall and wall.Distance or RANGE, wall = wall, bolt = Draw.bolt(col, size), charge = charge, color = col, element = art.element, hits = {}, beat = beat, perfect = perfect, left = if heavy then how.pierce + (if charge >= 0.95 then 1 else 0) elseif how.fan then how.pierce elseif beat == 3 then 2 else 1 })
	local mine = shots[#shots]
	if how.volley then volley(mine, how.volley, size) end
	if how.fan then -- no bolt: whoever stands in front of me feels it a moment later
		mine.bolt.stop()
		mine.bolt = Draw.bolt(col, 0.35) -- and a spark flies on, for what is further off
		mine.near = how.fan.r
		mine.left, mine.sweep = 1, how.pierce
		Kind.fan(eye, dir, how.fan.r, how.fan.cos, col, heavy)
		task.delay(0.1, sweep, mine)
	elseif how.sound then
		mine.bolt.stop()
		mine.bolt = { move = function() end, stop = function() end }
		Kind.sound(tip, dir, col, math.min(mine.far, 60), math.min(mine.far, 60) / speed, heavy)
	end
	nextCast, castAt = now + 1 / st.rate, now
	R.readyAt = nextCast
	local feel = Feel.cast(art.element, { charge = charge, beat = beat, perfect = perfect, rate = st.rate, grade = art.grade })
	Viewmodel.play(if heavy or beat == 3 then "castbig" else "cast", { speed = feel.arm })
	Viewmodel.glow(1 + charge + (beat - 1) * 0.3 + (if perfect then 1.2 else 0), if perfect then 0.32 else 0.18, col)
	Me.fx("artCast", CFrame.lookAt(tip, tip + dir), { color = st.color, element = art.element, power = if heavy then charge else 0 })
	Voice.cast(art.element, if heavy then charge else 0, BEAT_PITCH[beat], perfect)
	Camera.kick(feel.pitch, feel.yaw, feel.roll)
	if feel.back > 0 then Camera.push(Vector3.new(0, 0, math.min(12, feel.back * 20))) end
	Camera.punchFov(feel.fov)
	stabs(feel.pulses)
	Combat.fired:Fire(charge, beat, perfect)
	me:SetAttribute("WandOut", true)
end
local lastWard = 0
local function pressed(action)
	if action == "Cast" and free() then
		if os.clock() >= nextCast - 0.02 then
			fire(0, os.clock())
			chargeFrom = os.clock()
		else
			queued = os.clock() -- a touch early still counts
		end
	elseif action == "Ward" and free() then
		local planted = arts().ward.plant
		if R.broken or os.clock() - lastWard < (if planted then 0.65 else 0.12) then
			Me.sound("ward_dead")
			return
		end
		lastWard = os.clock()
		if planted then -- it goes into the ground and stands there: nothing to hold
			if R.guard < planted.cost * 0.6 then Me.sound("ward_dead") return end
			Net.send("Ward", true)
			chargeFrom = nil
			Viewmodel.charge(nil)
			Viewmodel.play("castbig")
			Camera.kick(-2, 0, 0)
			Controls.rumble(0.6, 0.2, 0.12)
			return
		end
		R.warding = true
		Net.send("Ward", true)
		chargeFrom = nil
		Viewmodel.charge(nil)
		Viewmodel.play("ward")
		Me.sound("ward_up")
		Controls.speed("ward", 0.6)
	elseif action == "Dodge" and Combat.active and not Me.down() then
		Net.send("MissionInput", "dodge", {})
	end
end
local function lowerWard()
	if not R.warding then return end
	R.warding = false
	Net.send("Ward", false)
	Viewmodel.stop("ward")
	Controls.speed("ward", nil)
end
local function released(action)
	if action == "Cast" then
		local st = stats()
		local held = chargeFrom and os.clock() - chargeFrom or 0
		chargeFrom, queued = nil, 0
		Viewmodel.charge(nil)
		Camera.setFov("charge", nil)
		Controls.speed("charge", nil)
		R.fullAt = nil
		if hum then hum:stop(0.12) hum = nil end
		if free() then
			local k = math.clamp((held - QUICK_HOLD) / st.charge, 0, 1)
			local over = held - QUICK_HOLD - st.charge
			if k >= BIG and os.clock() >= nextCast then
				if R.guard >= st.cost * 0.6 then fire(k, nil, over >= 0 and over <= st.perfect) else Me.sound("ward_dead", nil, { vol = 0.6 }) end
			end
		end
	elseif action == "Ward" then lowerWard() end
end
local function FXhas(n) local f = Me.module("FX") return f ~= nil and f.has ~= nil and f.has(n) end
local function impact(at, normal, color, charge, soft)
	Me.fx("castHit", CFrame.lookAt(at, at + normal), { color = "#" .. color:ToHex(), power = charge })
	Me.sound(if soft then "bolt_wood" else "bolt_hit", at, { pitch = 1.08 - charge * 0.25 })
end
-- a shot of mine has reached somebody: tell the server, and make it felt
function strike(s, hitF, hitAt, friend, hitZone)
	if friend then
		Net.send("MissionInput", "hit", { seq = s.seq, at = hitAt, friend = friend.UserId })
		if friend.UserId == me:GetAttribute("Rival") then
			local big = if s.perfect then 1 elseif s.charge > 0 then 0.55 + 0.25 * s.charge elseif s.beat == 3 then 0.5 else 0.16
			local feel = Feel.hit(s.element, big)
			local k = if s.charge > 0 then 0.35 + 0.65 * s.charge elseif s.beat == 3 then 0.3 else 0
			Me.fx("artHit", CFrame.lookAt(hitAt, hitAt - s.dir), { color = s.color, element = s.element, power = k, perfect = s.perfect })
			Voice.hit(s.element, hitAt, k, s.perfect)
			R.hitT = os.clock()
			Me.sound("hit_tick", nil, { vol = 0.6 })
			stabs(feel.pulses)
			if big > 0.4 then Camera.shake(feel.shake, feel.secs) end
		else impact(hitAt, -s.dir, s.color, s.charge, true) end
		return
	end
	local f = hitF
	s.hits[f.part] = true
	Net.send("MissionInput", "hit", { seq = s.seq, id = f.part:GetAttribute("EnemyId"), at = hitAt, zone = hitZone })
	local k = if s.charge > 0 then 0.35 + 0.65 * s.charge elseif s.beat == 3 then 0.3 else 0
	Me.fx("artHit", CFrame.lookAt(hitAt, hitAt - s.dir), { color = s.color, element = s.element, power = k, perfect = s.perfect })
	Voice.hit(s.element, hitAt, k, s.perfect)
	R.hitT = os.clock()
	if hitZone then R.critT = R.hitT end
	Me.sound(if hitZone then "hit_weak" else "hit_tick", nil, { vol = 0.6 })
	Combat.hit:Fire(f.part, hitZone, s.charge, s.beat, s.perfect)
	s.pierced = (s.pierced or 0) + 1
	-- weight: it stops for a hair, and so does your arm
	local big = if s.perfect then 1 elseif s.charge > 0 then 0.55 + 0.25 * s.charge elseif s.beat == 3 then 0.5 else 0.16
	local feel = Feel.hit(s.element, big)
	if Renderer.struck and not f.part:GetAttribute("Thing") then
		local body = f.part:GetAttribute("HitR") or 2
		Renderer.struck(f.part, 0.03 + 0.07 * big, (s.dir * FLAT) * math.min(1.1, 0.25 + 0.9 * big) * math.min(1, 2.2 / body) * feel.push)
	end
	stabs(feel.pulses)
	if big > 0.4 then
		Camera.shake(feel.shake, feel.secs)
		Camera.punchFov(feel.fov)
	end
end
local function stepShots(dt)
	for i = #shots, 1, -1 do
		local s = shots[i]
		local a = s.speed * s.t
		s.t += dt
		local b = math.min(s.speed * s.t, s.far)
		local p0, p1 = s.from + s.dir * a, s.from + s.dir * b
		if s.weave then -- two that swing out and meet
			p0, p1 = p0 + s.weave * math.sin(math.pi * a / s.cross), p1 + s.weave * math.sin(math.pi * b / s.cross)
		end
		if s.bend then
			local t0, t1 = a / s.speed, b / s.speed
			p0, p1 = p0 + s.bend * (t0 * t0 / 2), p1 + s.bend * (t1 * t1 / 2)
			local hit = (p1 - p0).Magnitude > 0.01 and Draw.ray(p0, p1 - p0) or nil
			if hit then p1, s.wall, s.far = hit.Position, hit, b end
		end
		local hitF, hitK, hitZone, hitAt = nil, 2, nil, nil
		for part, f in foes do
			if part.Parent and not s.hits[part] then
				local c, cf, e = centre(f)
				if s.near and ((c - s.from) * FLAT).Magnitude < s.near + (part:GetAttribute("HitR") or 2) then continue end -- the sweep has him already
				local r = (part:GetAttribute("HitR") or 2) + 0.35 + s.charge * 0.5
				for _, z in f.zones do
					local zp = zoneAt(f, z, cf, e)
					local d, k = near(p0, p1, zp)
					if d < z.r + 0.3 and k < hitK then hitF, hitK, hitZone, hitAt = f, k, z.name, p0:Lerp(p1, k) end
				end
				-- standing bodies are taller than wide
				local d1, k1 = near(p0, p1, c)
				local d2, k2 = near(p0, p1, c + V3(0, r * 0.8, 0))
				local d3, k3 = near(p0, p1, c - V3(0, r * 0.8, 0))
				if d2 < d1 then d1, k1 = d2, k2 end
				if d3 < d1 then d1, k1 = d3, k3 end
				if s.rolls then d1, k1 = near(p0, p1, V3(c.X, p0.Y, c.Z)) end -- it runs over his toes, however tall he is
				if d1 < r and k1 < hitK and not (hitZone and hitF == f) then hitF, hitK, hitZone, hitAt = f, k1, nil, p0:Lerp(p1, k1) end
			end
		end
		local friend = nil
		for _, p in Players:GetPlayers() do
			local foe = p.UserId == me:GetAttribute("Rival") -- the one I have a friendly duel with (server/HallDuel)
			local r = p ~= me and not (foe and s.near) and (foe or p:GetAttribute("Down")) and root(p)
			if r then
				local d, k = near(p0, p1, r.Position)
				if foe then
					local d2, k2 = near(p0, p1, r.Position + V3(0, 1.5, 0))
					if d2 < d then d, k = d2, k2 end
				end
				if d < (if foe then 1.9 + s.charge * 0.5 else 3.4) and k < hitK then friend, hitK, hitF, hitAt = p, k, nil, p0:Lerp(p1, k) end
			end
		end
		local k = math.clamp(b / 14, 0, 1)
		local shown = p1 + (s.tip - s.from) * (1 - k) ^ 2 -- leaves the wand, joins the line of sight
		s.bolt.move(shown, if s.bend and (p1 - p0).Magnitude > 0.01 then (p1 - p0).Unit else s.dir)
		local done = false
		if friend then
			strike(s, nil, hitAt, friend)
			done = true
		elseif hitF then
			strike(s, hitF, hitAt, nil, hitZone)
			done = s.pierced >= s.left
		elseif b >= s.far then
			if s.wall then
				impact(s.wall.Position, s.wall.Normal, s.color, s.charge, true)
				if s.how.pool or s.how.lob then Net.send("MissionInput", "hit", { seq = s.seq, at = s.wall.Position, land = true }) end -- what it spills, it spills here
			end
			done = true
		end
		if done then
			s.bolt.stop()
			table.remove(shots, i)
		end
	end
end
-- friends' and enemies' spells
local function stepOthers(now)
	for id, o in others do
		if o.to then -- thrown back
			local k = math.clamp((now - o.t0) / o.time, 0, 1)
			local e = o.to.Parent and o.to.Position + V3(0, o.to:GetAttribute("HitY") or 3, 0) or o.last
			o.last = e
			local p = o.from:Lerp(e, k) + V3(0, math.sin(k * math.pi) * 2, 0)
			o.bolt.move(p, e - o.from)
			if k >= 1 then
				impact(e, (o.from - e).Unit, o.color, 0.8, false)
				o.bolt.stop()
				others[id] = nil
			end
		else
			local age = now - o.t0
			local p = o.from + o.dir * o.speed * age - V3(0, o.drop * age * age / 2, 0)
			if o.bend then p += o.bend * (age * age / 2) end
			local struck = nil
			if o.rival and age > 0 then
				local c = o.rival.Character
				local r = c and c:FindFirstChild("HumanoidRootPart")
				if r then
					local was = o.was or o.from
					local u = math.clamp((r.Position - was):Dot(o.dir), 0, math.max(0, (p - was):Dot(o.dir)))
					local q = was + o.dir * u
					if (q - r.Position - V3(0, math.clamp(q.Y - r.Position.Y, -2.5, 2.5), 0)).Magnitude < 1.7 then struck = q end
				end
				o.was = p
			end
			if o.tip and not struck then p += (o.tip - o.from) * (1 - math.clamp(o.speed * math.max(age, 0) / 14, 0, 1)) ^ 2 end
			if struck then
				impact(struck, -o.dir, o.color, 0.6, false)
				o.bolt.stop()
				others[id] = nil
			elseif age > o.life then
				o.bolt.stop()
				others[id] = nil
			elseif age >= 0 then
				o.bolt.move(p, o.dir)
				if o.enemy and not o.near then -- you hear the one that is meant for you
					local r = root()
					if r and (r.Position - p).Magnitude < 9 then
						o.near = true
						Me.sound("bolt_pass", p)
					end
				end
			end
		end
	end
end

-- ── my ward and everybody else's: twelve runes in a ring ────────────────────────────────────────────────────
local RUNES = 12
local GLYPH = { { { -0.16, 0.2 }, { 0.14, 0.02 }, { -0.1, -0.2 } }, { { 0, 0.22 }, { 0, -0.22 }, { 0.16, 0.04 } }, { { -0.15, -0.2 }, { 0, 0.22 }, { 0.15, -0.2 } }, { { 0.13, 0.22 }, { -0.13, 0.05 }, { 0.13, -0.08 }, { -0.1, -0.22 } } }
local function ringOf(p)
	local w = wards[p]
	if w then return w end
	w = { k = 0, runes = {}, flash = 0, spin = math.random() * 6 }
	for i = 1, RUNES do
		local g = GLYPH[(i - 1) % #GLYPH + 1]
		local parts = {}
		for j = 1, #g - 1 do parts[j] = Draw.stroke(Vector3.zero, V3(0, 0.1, 0), 0.05, GOLD, {}) end
		w.runes[i] = { g = g, parts = parts, lit = 1 }
	end
	w.light = Instance.new("PointLight")
	w.light.Range, w.light.Brightness = 12, 0
	w.light.Parent = w.runes[1].parts[1]
	wards[p] = w
	return w
end
local function dropRing(p)
	local w = wards[p]
	wards[p] = nil
	if w then for _, r in w.runes do for _, s in r.parts do Draw.free(s) end end end
end
local function drawWard(p, w, dt, on, guard, col)
	w.k += ((if on then 1 else 0) - w.k) * math.min(1, dt * (if on then 22 else 12))
	w.flash = math.max(0, w.flash - dt * 3.5)
	w.spin += dt * (0.5 + w.flash * 7)
	if w.k < 0.02 and not on then
		dropRing(p)
		return
	end
	local cf
	if p == me then
		local eye, d = Camera.ray()
		cf = CFrame.lookAt(eye, eye + d) * CFrame.new(0, -0.15, -3.1)
	else
		local r = root(p)
		if not r then
			dropRing(p)
			return
		end
		cf = r.CFrame * CFrame.new(0, 0.6, -2.4)
	end
	local rad = (1.55 + 0.35 * w.flash) * (0.35 + 0.65 * w.k)
	local lit = math.ceil(guard * RUNES - 0.01)
	for i, r in w.runes do
		local a = w.spin + (i - 1) / RUNES * 2 * math.pi
		local here = cf * CFrame.new(math.cos(a) * rad, math.sin(a) * rad, 0) * CFrame.Angles(0, 0, a - math.pi / 2)
		r.lit += ((if i <= lit then 1 else 0) - r.lit) * math.min(1, dt * 10)
		for j, s in r.parts do
			local g1, g2 = r.g[j], r.g[j + 1]
			Draw.setStroke(s, (here * CFrame.new(g1[1] * 1.3, g1[2] * 1.3, 0)).Position, (here * CFrame.new(g2[1] * 1.3, g2[2] * 1.3, 0)).Position, 0.035 + 0.03 * w.flash)
			s.Color = col:Lerp(WHITE, 0.25 + 0.75 * w.flash)
			s.Transparency = 1 - w.k * (0.12 + 0.83 * r.lit)
		end
	end
	w.light.Color, w.light.Brightness = col, w.k * (0.7 + w.flash * 3)
end

-- ── warnings ────────────────────────────────────────────────────────────────────────────────────────────────
-- a glint on the attacker: gathers in its own colour, turns white when it is time to raise the ward
local function glint(d)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(4.5, 4.5)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 120
	bb.StudsOffsetWorldSpace = V3(0, (d.part:GetAttribute("HitY") or 3) + 1.6, 0)
	bb.Adornee = d.part
	local rays = {}
	for i = 1, 4 do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.BorderSizePixel = 0
		f.Rotation = (i - 1) * 45
		f.Parent = bb
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		rays[i] = f
	end
	bb.Parent = Draw.folder
	return { bb = bb, rays = rays, set = function(k, left)
		local hot = left < stats().parry + 0.03 and not d.noward -- white: now. Pale blue never turns white: step out of it
		local c = if hot then WHITE else Draw.color(d.color or "#ff9a5a")
		for i, f in rays do
			local long = i % 2 == 1
			local s = (if long then 0.9 else 0.42) * (0.25 + 0.75 * k) * (if hot then 1.25 else 1)
			f.Size = UDim2.fromScale(s, if hot then 0.05 else 0.03)
			f.BackgroundColor3 = c
			f.BackgroundTransparency = if hot then 0 else 0.55 - 0.4 * k
			f.Rotation = (i - 1) * 45 + k * 30
		end
	end, stop = function() bb:Destroy() end }
end
local Ui = nil
local function claw(at)
	if not Ui then
		local ok, u = pcall(function() return require("./Missions/_ui") end)
		Ui = ok and u or nil
	end
	if not Ui or not root() then return end
	local cf = Camera.cframe
	local v = cf:VectorToObjectSpace(at - cf.Position)
	local a = math.atan2(v.X, -v.Z)
	if math.abs(a) < 0.75 then return end
	local f = Ui.claw(a, nil)
	task.delay(0.15, function() for _, c in f:GetChildren() do if c:IsA("Frame") then TweenService:Create(c, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play() end end end)
	task.delay(0.9, function() f:Destroy() end)
end
local cues = {}
function cues.combat(d)
	Combat.active = d.on == true
	if Controls.fight then Controls.fight(Combat.active) end
	if not Combat.active then
		lowerWard()
		chargeFrom = nil
		Viewmodel.charge(nil)
		for id, t in tells do t.stop() tells[id] = nil end
		for id, o in others do o.bolt.stop() others[id] = nil end
	end
end
function cues.tell(d)
	local r = root()
	local list = {}
	if d.at and d.shape then table.insert(list, Draw.warn(d.shape, d)) end
	if d.part and d.part.Parent and (d.kind == "melee" or d.kind == "bolt" or not d.at) then table.insert(list, glint(d)) end
	local t = { t0 = d.t0, t1 = d.t1, list = list, part = d.part }
	function t.stop() for _, x in list do x.stop() end end
	table.insert(tells, t)
	local at = d.at or (d.part and d.part.Position)
	if at and r and (r.Position - at).Magnitude < 45 then
		claw(d.part and d.part.Position or at)
		Me.sound(if d.kind == "bolt" then "tell_bolt" else "tell_blow", at)
	end
end
function cues.slam(d)
	Me.fx("dust", CFrame.new(d.at), { size = (d.r or 4) / 3 })
	Me.sound("slam", d.at)
	local r = root()
	if r then
		local k = math.clamp(1 - (r.Position - d.at).Magnitude / 60, 0, 1)
		if k > 0 then Camera.shake(0.45 * k * k, 0.45) Controls.rumble(0.7 * k, 0.4 * k, 0.2) end
	end
end
function cues.bolt(d)
	seq += 1
	if d.sound then return Kind.sound(d.from + d.dir * 2, d.dir, Draw.color(d.color), 50, 50 / d.speed, (d.charge or 0) > 0) end
	-- it leaves the tip of the wand he is seen to hold, not his eyes (the server only knows his eyes), and it ends at the one he duels with
	local who = d.who and Players:GetPlayerByUserId(d.who)
	local rig = who and Renderer.rigOf(who)
	local grip = rig and rig.boneCF and rig:boneCF("GripR")
	local tip = grip and (grip * CFrame.new(0, 0, -2)).Position
	if tip and (tip - d.from).Magnitude > 9 then tip = nil end
	local rival = who and who:GetAttribute("Rival")
	others["f" .. seq] = { tip = tip, rival = rival and Players:GetPlayerByUserId(rival) or nil, from = d.from, dir = d.dir, speed = d.speed, t0 = workspace:GetServerTimeNow() - 0.05, life = if d.reach then d.reach / d.speed else 1.8, drop = 0, bend = d.bend, color = Draw.color(d.color), bolt = Draw.bolt(d.color, 0.7 + (d.charge or 0) * 1.4) }
end
function cues.ebolt(d)
	others[d.id] = { from = d.from, dir = d.dir, speed = d.speed, t0 = d.t0, life = d.life, drop = d.drop or 0, enemy = true, color = Draw.color(d.color), bolt = Draw.bolt(d.color, 0.7 + d.r * 0.45) }
end
function cues.eboltEnd(d)
	local o = others[d.id]
	if not o then return end
	others[d.id] = nil
	o.bolt.stop()
	if d.at and d.how ~= "fade" and d.how ~= "parry" then impact(d.at, -o.dir, o.color, 0.4, d.how == "wall") end
end
function cues.reflect(d)
	for part in foes do
		if part:GetAttribute("EnemyId") == d.id then
			seq += 1
			others["r" .. seq] = { from = d.from, to = part, t0 = workspace:GetServerTimeNow(), time = math.max(0.08, d.time), color = GOLD, bolt = Draw.bolt(GOLD, 1.5) }
		end
	end
end
function cues.parry(d)
	local p = Players:GetPlayerByUserId(d.who)
	if p and wards[p] then wards[p].flash = 1 end
	Me.fx("ringPulse", CFrame.new(d.at), { color = "#fff2cc" })
	Me.sound("parry", d.at)
	if p == me then
		Camera.shake(0.18, 0.25)
		Camera.punchFov(-3)
		Viewmodel.play("parry")
		Combat.parried:Fire()
		Controls.rumble(0.5, 1, 0.12)
	end
end
function cues.warded(d)
	if d.plant then return end -- client/KindView
	local p = Players:GetPlayerByUserId(d.who)
	if p and wards[p] then wards[p].flash = 0.45 end
	Me.fx("ward", CFrame.new(d.at), {})
	Me.sound("ward_hit", d.at)
	if p == me then
		Viewmodel.play("wardhit")
		Camera.kick(-1.2, 0, 1)
		Controls.rumble(0.45, 0.2, 0.12)
	end
end
function cues.wardBreak(d)
	local p = Players:GetPlayerByUserId(d.who)
	local r = p and root(p)
	if r then
		Me.fx("wardBreak", r.CFrame * CFrame.new(0, 1, -2.4), {})
		Me.sound("ward_break", r.Position)
	end
	if p == me then
		R.broken = true
		R.warding = false
		Viewmodel.stop("ward")
		Viewmodel.play("wardbreak")
		Controls.speed("ward", nil)
		Camera.shake(0.35, 0.4)
		Controls.rumble(0.9, 0.6, 0.25)
		task.delay(2.4, function() R.broken = false Me.sound("ward_ready") end)
	end
end
function cues.dodged()
	Combat.stepped:Fire()
	Me.sound("dodged")
	Camera.punchFov(4)
end
function cues.mend(d)
	if d.at then
		Me.fx("heal", CFrame.new(d.at), { amount = d.k })
		Me.sound("mend", d.at, { pitch = 0.8 + d.k * 0.4 })
	end
end
function cues.stun(d)
	for part in foes do
		if part:GetAttribute("EnemyId") == d.id then Me.fx("sparkle", part.CFrame + V3(0, (part:GetAttribute("HitY") or 3) + 2, 0), { time = d.time }) end
	end
end
-- no bars over heads (Jamie, 31 Dec): you read how they stand. What is told: a guard that rings, a guard that breaks, fire, frost and a mark on whoever wears them
function cues.dmg(d)
	if d.by == me.UserId and d.dead then
		R.killT = os.clock()
		Me.sound("foe_down", nil, { vol = 0.7 })
		Controls.rumble(0.35, 0.5, 0.16)
	end
	if d.kind == "burn" and d.at then Me.fx("castHit", CFrame.new(d.at), { color = "#ff8a3c", power = 0.05, small = true }) end
end
function cues.foeGuard(d)
	Me.fx("castHit", CFrame.new(d.at), { color = "#cfd6dc", power = 0.2 })
	Me.sound("hit_tick", d.at, { pitch = 0.6, vol = 0.9 })
	if d.by == me.UserId then R.hitT = -9 Controls.rumble(0, 0.5, 0.06) end
end
function cues.foeBreak(d)
	Me.fx("ringPulse", CFrame.new(d.at), { color = "#fff2cc" })
	Me.sound("ward_break", d.at)
	Camera.shake(0.2, 0.25)
end
function cues.art(d)
	if d.kind == "chain" then
		if FXhas("lightning") then Me.fx("lightning", CFrame.new(d.at), { to = d.to, from = d.at, color = d.color, small = true }) end
		Me.fx("castHit", CFrame.new(d.to), { color = d.color, power = 0.5 })
		Voice.hit(d.element, d.to, 0.2)
	else
		Me.fx("artHit", CFrame.new(d.at), { color = d.color, element = d.element, power = 0.7, r = d.r, perfect = d.perfect })
		if d.who ~= me.UserId then Voice.hit(d.element, d.at, 0.8, d.perfect) end
		local r = root()
		local k = if r then math.clamp(1 - (r.Position - d.at).Magnitude / 50, 0, 1) else 0
		if k > 0 then Camera.shake(0.3 * k, 0.3) Controls.rumble(0.6 * k, 0.4 * k, 0.16) end
	end
end
local fires = setmetatable({}, { __mode = "k" }) -- [part] = os.clock its fire is out
local worn = {} -- [part] = { t, … } fire, frost and marks shed a little of themselves now and then
local WEAR = { { "ChillUntil", "#9fd8ff", 0.4 }, { "MarkUntil", "#f0f3f5", 0.6 }, { "GuardUntil", "#cfd6dc", 0.5 } }
local function stepWorn(now, clock)
	for part in foes do
		local burn = part:GetAttribute("BurnUntil") -- it is on fire, and carries the fire about
		if burn and burn > now + 0.2 and clock > (fires[part] or 0) then
			fires[part] = clock + (burn - now)
			Me.fx("fire", part, { time = burn - now, size = math.clamp((part:GetAttribute("HitR") or 2) * 0.45, 0.5, 2.2) })
		end
		for i, w in WEAR do
			local till = part:GetAttribute(w[1])
			if till and till > now then
				local e = worn[part] or {}
				worn[part] = e
				if clock > (e[i] or 0) then
					e[i] = clock + w[3]
					local r = (part:GetAttribute("HitR") or 2) * 0.6
					Me.fx("castHit", CFrame.new(part.Position + V3((math.random() - 0.5) * r, (part:GetAttribute("HitY") or 3) + (math.random() - 0.5) * r * 2, (math.random() - 0.5) * r)), { color = w[2], power = 0.02, small = true })
				end
			end
		end
	end
	for part in worn do if not foes[part] then worn[part] = nil end end
end

-- the heavy, gathering at the tip of the wand: a small hot ball of what the core is made of, and it grows
local orb, orbT = nil, 0
local function gather(k, st, clock, full)
	local tip = k > 0 and Viewmodel.tip and Viewmodel.tip() or nil
	if not tip or (tip - Camera.cframe.Position).Magnitude > 8 then
		if orb then orb.stop() orb = nil end
		return
	end
	orb = orb or Draw.bolt(Draw.color(st.color), 0.5, { still = true })
	local hot = full and clock <= full + st.perfect
	local s = (0.05 + 0.13 * k) * (1 + 0.1 * math.sin(clock * 31)) * (if hot then 1.35 else 1)
	orb.p.Size = V3(s, s, s)
	orb.p.Color = Draw.color(st.color):Lerp(WHITE, if hot then 1 else 0.45 + 0.3 * k)
	if orb.g then orb.g.Size = UDim2.fromScale(0.3 + 1.1 * k + (if hot then 0.7 else 0), 0.3 + 1.1 * k + (if hot then 0.7 else 0)) end
	orb.l.Range, orb.l.Brightness = 4 + 9 * k, 0.6 + 2 * k + (if hot then 2 else 0)
	orb.e.Enabled, orb.t.Enabled = false, false
	orb.p.CFrame = CFrame.new(tip)
	if clock > orbT then
		orbT = clock + 0.08
		Me.fx("artGather", CFrame.new(tip), { element = arts().element, color = st.color, power = k, small = Controls.device == "touch" })
	end
end

-- ── every frame ─────────────────────────────────────────────────────────────────────────────────────────────
local function step(dt)
	local now, clock = workspace:GetServerTimeNow(), os.clock()
	for part, f in foes do -- how fast its picture moves, for leading
		local c = centre(f)
		if f.last then f.v = (f.v or Vector3.zero):Lerp((c - f.last) / math.max(dt, 1e-3), math.min(1, dt * 8)) end
		f.last = c
	end
	stepShots(dt)
	stepOthers(now)
	for i = #tells, 1, -1 do
		local t = tells[i]
		local gone = t.part and (not t.part.Parent or (t.part:GetAttribute("StunUntil") or 0) > now)
		if now >= t.t1 or gone then
			t.stop()
			table.remove(tells, i)
		else
			local k = math.clamp((now - t.t0) / math.max(0.05, t.t1 - t.t0), 0, 1)
			for _, x in t.list do x.set(k, t.t1 - now) end
		end
	end
	stepWorn(now, clock)
	-- wards
	local st = stats()
	local guard = me:GetAttribute("Guard")
	R.guard = if type(guard) == "number" then guard else 1
	if R.warding and not free() then lowerWard() end
	for _, p in Players:GetPlayers() do
		local on = if p == me then R.warding else p:GetAttribute("WardUp") ~= nil
		if on or wards[p] then drawWard(p, ringOf(p), dt, on, if p == me then R.guard else p:GetAttribute("Guard") or 1, if p == me then Draw.color(st.color) else GOLD) end
	end
	for p in wards do if not p.Parent then dropRing(p) end end
	-- gathering
	local can = free()
	R.show = Combat.active and can
	if chargeFrom and can and not R.warding then
		local k = math.clamp((clock - chargeFrom - QUICK_HOLD) / st.charge, 0, 1)
		if k > 0 then
			if not hum then
				local a = Me.module("Audio")
				hum = a and a.play("charge", nil, { loop = true, vol = 0.1 }) or { stop = function() end, set = function() end }
			end
			if hum.set then hum:set({ vol = 0.15 + k * 0.6, pitch = 0.8 + k * 0.7 }) end
			Viewmodel.charge(k)
			if clock >= shiver then -- it trembles in the hand, each in its own way
				shiver = clock + 0.1
				local h = Feel.hold(arts().element, k, clock)
				Camera.kick(h.pitch, h.yaw, h.roll)
				if Controls.device == "gamepad" then Controls.rumble(h.low, h.high, 0.14) end
			end
			Camera.setFov("charge", -5 * k)
			Controls.speed("charge", 0.72)
			if k >= 1 and R.charge < 1 then
				R.fullAt = clock
				local tip = Viewmodel.tip and Viewmodel.tip()
				if tip then Me.fx("artGather", CFrame.new(tip), { element = arts().element, color = st.color, power = 1, perfect = true }) end
				Me.sound("charge_full")
				Controls.rumble(0.2, 0.7, 0.1)
				Viewmodel.glow(1.6, 0.25, Draw.color(st.color))
			end
		end
		R.charge = k
	else
		if R.charge > 0 and chargeFrom == nil then Camera.setFov("charge", nil) end
		R.charge = 0
		if R.fullAt then R.fullAt = nil end
		Controls.speed("charge", nil)
		if hum then hum:stop(0.1) hum = nil end
	end
	gather(if R.guard >= st.cost * 0.6 then R.charge else 0, st, clock, R.fullAt)
	if queued > 0 and can and clock >= nextCast then
		if clock - queued < 0.22 then
			fire(0, queued)
			if Controls.isDown("Cast") then chargeFrom = clock end
		end
		queued = 0
	end
	if R.show then
		local eye, d = Camera.ray()
		local _, off = best(eye, d, 0.2)
		R.hot = math.clamp(1 - off / 0.09, 0, 1)
	else R.hot = 0 end
end
function Combat.init()
	Net.on("MissionCue", function(kind, d)
		local fn = cues[kind]
		if fn then fn(d or {}) end
	end)
	CollectionService:GetInstanceAddedSignal("Enemy"):Connect(function(p) task.defer(addFoe, p) end)
	CollectionService:GetInstanceRemovedSignal("Enemy"):Connect(function(p) foes[p] = nil end)
	for _, p in CollectionService:GetTagged("Enemy") do addFoe(p) end
end
function Combat.start()
	Controls.pressed:Connect(pressed)
	Controls.released:Connect(released)
	Controls.setAssist(function() return if R.show then R.hot else 0 end)
	Players.PlayerRemoving:Connect(dropRing)
	RunService:BindToRenderStep("Combat", Enum.RenderPriority.Camera.Value + 7, step)
end
return Combat
