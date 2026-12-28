--!nonstrict
-- Server side of wand fights: validates casts and claimed hits, wards (block / parry), dodges, enemy bolts and telegraphed slams,
-- attack turns (so that nobody is mobbed), player-count scaling, mending downed friends. Owner: missions.
-- Combat.enemy(actorPart, {hp, radius=2, height=3 (centre above feet), zones={{name,off=Vector3 (local to feet),r,mul,bone?}}, stagger=hp to stagger, thing=true for bells and the like (no hp),
--   resist=0..1, onHit=fn(e,info), onDeath=fn(e,info), onStagger=fn(e)}) → e  | e:hurt(n, info) e:remove() e.hp e.max e.alive e.stunned() e:stun(seconds)
-- Combat.hurt(player, n, from, {noward,source,kind}) → "hit"|"ward"|"parry"|"dodge"|"none"   (missions never call Players.damage themselves)
-- Combat.bolt{from, dir|to, speed, dmg, r, color, owner, life, kind, drop, onHit} · Combat.slam{at, r, time, dmg, push, shape="ring"|"line"|"cone", dir, len, width, owner, kind, onHit}
-- Combat.tell(part|nil, {time, kind, at, r, dir, len, width, shape, color}) draws a warning only.  Combat.turn(player, enemy, seconds) → may this enemy attack now?
-- Combat.onCast:Connect(fn(player, origin, dir, charge)) · Combat.scale() → {hp, count, dmg, n} · Combat.setActive(bool)
-- Client → server besides Cast/Ward: MissionInput "hit" {seq,id,at,zone?|friend=userId}, "dodge" {}, "wand" {out=bool}
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local PlayerService = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local State = require("./State")

local Combat: any = {}
Combat.onCast = Signal.new()
Combat.onParry = Signal.new()
Combat.active = false
Combat.TUNE = {
	range = 170, -- studs a player bolt may travel
	maxHit = 34, -- one enemy blow never takes more (players have 100)
	mercy = 0.75, -- seconds without further damage after a hit
	parry = 0.27, -- seconds after raising the ward in which it is a parry (includes some network grace)
	dodge = 0.36, dodgeGap = 0.85,
	guardDrain = 5, guardBack = 17, guardWait = 1.0, breakTime = 2.4,
	chargeMul = 2.7, mend = 0.34,
	hp = { 1, 1.6, 2.15, 2.7 }, count = { 1, 1.5, 2, 2.5 }, dmg = { 0.85, 1, 1.05, 1.1 },
}
local T = Combat.TUNE
local DEFAULT: any = { dmg = 9, rate = 2.4, speed = 95, color = "#ffd58a", ward = 55, charge = 0.9 }
local enemies: { [number]: any } = {}
Combat.enemies = enemies
local bolts = {}
local shooters: { [any]: any } = {}
local nextId = 0
local allowed: any = nil -- the current mission's player list function
local lazyPlayers: any = nil
local function P()
	if lazyPlayers == nil then
		local ok, m = pcall(function() return require("./Players") end)
		lazyPlayers = if ok then m else false
		if not ok then warn("[Combat] Players module: " .. tostring(m)) end
	end
	return lazyPlayers
end
local function now(): number return workspace:GetServerTimeNow() end
local function finite(v: any): boolean return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e6 end
Combat.finite = finite
local function rootOf(player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function isUp(player): boolean
	if not player.Parent or not rootOf(player) then return false end
	local pl = P()
	if pl and pl.isUp then return pl.isUp(player) == true end
	return true
end
Combat.isUp = isUp
local function shooter(player)
	local s = shooters[player]
	if not s then
		s = { shots = {}, next = 0, last = 0, ward = false, wardT = -9, lastRaise = -9, guard = 1, broken = -9, wardOff = -9, dodgeT = -9, mercy = -9, turns = {}, mend = 0, castT = -9 }
		shooters[player] = s
	end
	return s
end
Combat.shooter = shooter
function Combat.wandOf(player): any
	local pl = P()
	local ok, info = pcall(function() return pl and pl.info and pl.info(player) end)
	local id = ok and info and info.wandId
	return id and State.data.wands and State.data.wands[id] or nil
end
function Combat.stats(player): any
	local w = Combat.wandOf(player)
	if w then
		local ok, r = pcall(function() return require(Shared.WandMath).combat(w) end)
		if ok and type(r) == "table" then
			local out: any = {}
			for k, v in DEFAULT do out[k] = if type(r[k]) == type(v) then r[k] else v end
			out.color = r.color or DEFAULT.color
			out.dmg, out.rate = math.clamp(out.dmg, 4, 40), math.clamp(out.rate, 0.8, 6)
			out.speed, out.ward, out.charge = math.clamp(out.speed, 50, 220), math.clamp(out.ward, 20, 160), math.clamp(out.charge, 0.35, 2)
			return out
		end
	end
	return DEFAULT
end
function Combat.scale(): any
	local n = 0
	for _, p in Combat.players() do if p then n += 1 end end
	n = math.clamp(n, 1, 4)
	return { n = n, hp = T.hp[n], count = T.count[n], dmg = T.dmg[n] }
end
function Combat.players(): { any }
	local l = allowed and allowed() or PlayerService:GetPlayers()
	local r = {}
	for _, p in l do if rootOf(p) then table.insert(r, p) end end
	return r
end
function Combat.setActive(on: boolean, playersFn: any?)
	Combat.active = on
	allowed = if on then playersFn else nil
	for _, s in shooters do s.shots, s.turns, s.ward = {}, {}, false end
	if not on then
		for id, b in bolts do
			bolts[id] = nil
			Net.all("MissionCue", "eboltEnd", { id = id })
		end
	end
	Net.all("MissionCue", "combat", { on = on })
end
local function cue(kind, data) Net.all("MissionCue", kind, data) end
local function others(player, kind, data)
	for _, p in PlayerService:GetPlayers() do if p ~= player then Net.fire(p, "MissionCue", kind, data) end end
end
-- ───────────────────────── enemies
local Enemy: any = {}
Enemy.__index = Enemy
function Combat.enemy(part, o)
	nextId += 1
	local e = setmetatable({ id = nextId, part = part, hp = o.hp or 30, max = o.hp or 30, radius = o.radius or 2, height = o.height or 3, zones = o.zones or {}, o = o, alive = true, stunT = -9, poise = 0, thing = o.thing, lastPos = part.Position, vel = 0 }, Enemy)
	enemies[e.id] = e
	part:SetAttribute("EnemyId", e.id)
	part:SetAttribute("HitR", e.radius)
	part:SetAttribute("HitY", e.height)
	part:SetAttribute("Thing", o.thing == true or nil)
	part:SetAttribute("HpK", 1)
	if o.zones then
		local z = {}
		for i, v in o.zones do z[i] = { name = v.name, x = v.off.X, y = v.off.Y, z = v.off.Z, r = v.r, bone = v.bone } end
		part:SetAttribute("Zones", HttpService:JSONEncode(z))
	end
	CollectionService:AddTag(part, "Enemy")
	return e
end
function Enemy:center() return self.part.Position + Vector3.new(0, self.height, 0) end
function Enemy:stunned(): boolean return now() < self.stunT end
function Enemy:stun(sec)
	if not self.alive then return end
	self.stunT = now() + sec
	self.poise = 0
	self.part:SetAttribute("StunUntil", self.stunT)
	cue("stun", { id = self.id, time = sec })
	if self.o.onStagger then task.spawn(self.o.onStagger, self) end
end
function Enemy:hurt(n, info)
	if not self.alive then return 0 end
	info = info or {}
	if self.thing then
		if self.o.onHit then task.spawn(self.o.onHit, self, info) end
		return 0
	end
	n *= 1 - (self.o.resist or 0)
	if self:stunned() then n *= 1.35 end
	if self.filter then n = self.filter(self, n, info) or 0 end
	self.hp = math.max(0, self.hp - n)
	self.part:SetAttribute("HpK", self.hp / self.max)
	info.dmg = n
	cue("dmg", { id = self.id, k = self.hp / self.max, at = info.at or self:center(), n = math.round(n), by = info.by and info.by.UserId, zone = info.zone, crit = info.zone ~= nil or info.parry, dead = self.hp <= 0 })
	if self.hp <= 0 then
		self.alive = false
		if self.o.onHit then self.o.onHit(self, info) end
		if self.o.onDeath then task.spawn(self.o.onDeath, self, info) end
		self:remove()
		return n
	end
	self.poise += n * (info.charged and 1.8 or 1)
	if self.o.onHit then task.spawn(self.o.onHit, self, info) end
	if self.o.stagger and self.poise >= self.o.stagger and not self:stunned() then self:stun(self.o.stunTime or 1.3) end
	return n
end
function Enemy:remove()
	self.alive = false
	enemies[self.id] = nil
	if self.part.Parent then
		CollectionService:RemoveTag(self.part, "Enemy")
		self.part:SetAttribute("EnemyId", nil)
	end
end
function Combat.clear()
	for _, e in table.clone(enemies) do e:remove() end
	for id in table.clone(bolts) do bolts[id] = nil end
end
-- Only a few enemies may wind up against one player at a time; the rest circle.
function Combat.turn(player, e, seconds): boolean
	local s, t = shooter(player), now()
	local limit = if Combat.scale().n == 1 then 1 else 2
	local busy = 0
	for id, till in s.turns do
		if till < t or not enemies[id] then s.turns[id] = nil elseif id ~= e.id then busy += 1 end
	end
	if busy >= limit or t < s.mercy then return false end
	s.turns[e.id] = t + seconds
	return true
end
-- ───────────────────────── hurting players
local function facing(player): Vector3
	local s = shooter(player)
	if s.look and now() - s.lookT < 0.8 then return s.look end
	local r = rootOf(player)
	return r and r.CFrame.LookVector or Vector3.zAxis
end
Combat.facing = facing
function Combat.hurt(player, n, from, o): string
	o = o or {}
	if not isUp(player) then return "none" end
	local s, t, root = shooter(player), now(), rootOf(player)
	if t < s.dodgeT + T.dodge and not o.sure then
		if t - (s.dodgeCue or 0) > 0.3 then
			s.dodgeCue = t
			Net.fire(player, "MissionCue", "dodged", {})
		end
		return "dodge"
	end
	if t < s.mercy and not o.tick then return "none" end
	local src: any = o.source
	if s.ward and not o.noward and from then
		local d = (from - root.Position) * Vector3.new(1, 0, 1)
		local f = facing(player) * Vector3.new(1, 0, 1)
		local ahead = d.Magnitude < 1.5 or f.Magnitude < 0.01 or f.Unit:Dot(d.Unit) > -0.1
		if ahead then
			if t - s.wardT <= T.parry and not s.spam and not o.tick then
				s.guard = math.min(1, s.guard + 0.25)
				player:SetAttribute("Guard", s.guard)
				cue("parry", { who = player.UserId, at = root.Position + d.Unit * 2.5 + Vector3.new(0, 1.4, 0), id = src and src.id })
				if src and src.alive then
					if src.o.parryStun ~= 0 then src:stun(src.o.parryStun or 1.6) end
				end
				Combat.onParry:Fire(player, src, o)
				return "parry"
			end
			local st = Combat.stats(player)
			s.guard -= n / st.ward
			player:SetAttribute("Guard", math.max(0, s.guard))
			if s.guard > 0 then
				cue("warded", { who = player.UserId, at = root.Position + d.Unit * 2.5 + Vector3.new(0, 1.4, 0) })
				return "ward"
			end
			s.guard, s.ward, s.broken = 0, false, t
			player:SetAttribute("WardUp", nil)
			cue("wardBreak", { who = player.UserId })
			n *= 0.5
		end
	end
	n = math.min(T.maxHit, n * (if o.tick then 1 else Combat.scale().dmg))
	if not o.tick then s.mercy = t + T.mercy end
	local pl = P()
	if pl and pl.damage then pl.damage(player, n, from) end
	return "hit"
end
-- ───────────────────────── warnings, slams, bolts
function Combat.tell(part, o)
	o.part, o.t0 = part, now()
	o.t1 = o.t0 + o.time
	o.owner = nil
	cue("tell", o)
end
local FLAT = Vector3.new(1, 0, 1)
function Combat.inside(pos: Vector3, o): boolean
	local d = (pos - o.at) * FLAT
	if math.abs(pos.Y - o.at.Y) > (o.tall or 9) then return false end
	if o.shape == "line" then
		local dir = (o.dir * FLAT).Unit
		local a = d:Dot(dir)
		return a > -1 and a < o.len and (d - dir * a).Magnitude < o.width / 2 + 0.6
	elseif o.shape == "cone" then
		return d.Magnitude < o.r and (d.Magnitude < 2 or d.Unit:Dot((o.dir * FLAT).Unit) > (o.cos or 0.6))
	end
	return d.Magnitude < o.r + 0.5
end
function Combat.push(player, v: Vector3, time: number?) Net.fire(player, "MissionCue", "push", { v = v, time = time or 0.25 }) end
function Combat.slam(o)
	Combat.tell(o.owner and o.owner.part, { time = o.time, kind = o.kind or "slam", at = o.at, r = o.r, dir = o.dir, len = o.len, width = o.width, shape = o.shape or "ring", color = o.color, cos = o.cos })
	task.delay(o.time, function()
		if not Combat.active then return end
		if o.owner and (not o.owner.alive or (o.owner:stunned() and not o.always)) then return end
		cue("slam", { at = o.at, r = o.r, kind = o.kind or "slam", dir = o.dir, len = o.len, width = o.width, shape = o.shape or "ring", color = o.color })
		for _, p in Combat.players() do
			local r = rootOf(p) :: BasePart
			if isUp(p) and Combat.inside(r.Position - Vector3.new(0, 3, 0), o) then
				local res = if o.dmg and o.dmg > 0 then Combat.hurt(p, o.dmg, o.owner and o.owner.part.Position or o.at, { source = o.owner, noward = o.noward, kind = o.kind }) else "hit"
				if res == "hit" and o.push then
					local d = (r.Position - o.at) * FLAT
					Combat.push(p, (if o.dir and o.shape ~= "ring" then (o.dir * FLAT).Unit elseif d.Magnitude > 0.2 then d.Unit else Vector3.xAxis) * o.push + Vector3.new(0, o.push * 0.45, 0))
				end
				if o.onHit then o.onHit(p, res) end
			end
		end
		if o.after then o.after() end
	end)
end
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude
castParams.IgnoreWater = true
local function wallBetween(a: Vector3, b: Vector3): Vector3?
	local ig = { workspace:FindFirstChild("Actors") }
	for _, p in PlayerService:GetPlayers() do if p.Character then table.insert(ig, p.Character) end end
	castParams.FilterDescendantsInstances = ig
	local from, d = a, b - a
	for _ = 1, 4 do -- things you can walk through do not stop spells
		local hit = workspace:Raycast(from, d, castParams)
		if not hit then return nil end
		if hit.Instance.CanCollide and hit.Instance.Name ~= "NoBolt" then return hit.Position end
		table.insert(ig, hit.Instance)
		castParams.FilterDescendantsInstances = ig
	end
	return nil
end
Combat.wallBetween = wallBetween
function Combat.bolt(o)
	nextId += 1
	local dir = if o.to then o.to - o.from else o.dir
	if dir.Magnitude < 0.05 then dir = Vector3.xAxis end
	local b = { id = nextId, from = o.from, dir = dir.Unit, speed = o.speed or 38, dmg = o.dmg or 12, r = o.r or 1.3, owner = o.owner, life = o.life or 4, t0 = now(), pos = o.from, drop = o.drop or 0, o = o }
	bolts[b.id] = b
	cue("ebolt", { id = b.id, from = b.from, dir = b.dir, speed = b.speed, t0 = b.t0, color = o.color or "#b46bff", r = b.r, life = b.life, kind = o.kind or "bolt", drop = b.drop })
	return b
end
local function boltEnd(b, how, at)
	bolts[b.id] = nil
	cue("eboltEnd", { id = b.id, how = how, at = at })
	if b.o.onEnd then task.spawn(b.o.onEnd, at, how) end
end
local function segDist(p: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local k = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-4), 0, 1)
	return (p - (a + ab * k)).Magnitude
end
local function stepBolts(t)
	for _, b in table.clone(bolts) do
		local age = t - b.t0
		local nextPos = b.from + b.dir * (b.speed * age) - Vector3.new(0, b.drop * age * age / 2, 0)
		local done = false
		for _, p in Combat.players() do
			if isUp(p) and not done then
				local c = (rootOf(p) :: BasePart).Position
				local dist = math.min(segDist(c + Vector3.new(0, 1.2, 0), b.pos, nextPos), segDist(c - Vector3.new(0, 1.2, 0), b.pos, nextPos))
				if dist < b.r + 1.25 then
					local res = Combat.hurt(p, b.dmg, b.pos - b.dir * 6, { source = b.owner, kind = b.o.kind, bolt = true })
					if res ~= "dodge" and res ~= "none" then
						done = true
						boltEnd(b, res, c)
						if b.o.onHit then task.spawn(b.o.onHit, p, res) end
						if res == "parry" and b.owner and b.owner.alive then -- straight back where it came from
							local e = b.owner
							local fly = (e:center() - c).Magnitude / (b.speed * 1.8)
							cue("reflect", { from = c + Vector3.new(0, 1.4, 0), id = e.id, time = fly, color = b.o.color })
							task.delay(fly, function() e:hurt(b.dmg * 1.6, { by = p, parry = true, at = e:center() }) end)
						end
					end
				end
			end
		end
		if not done then
			local wall = (age > 0.12 and not b.o.ghost) and wallBetween(b.pos, nextPos)
			if wall then boltEnd(b, "wall", wall) elseif age > b.life then boltEnd(b, "fade", nextPos) else b.pos = nextPos end
		end
	end
end
-- ───────────────────────── player input
local function onCast(player, p)
	if type(p) ~= "table" or not finite(p.origin) or not finite(p.dir) or type(p.charge) ~= "number" then return end
	if not Combat.active or not isUp(player) or p.dir.Magnitude < 0.5 then return end
	if player:GetAttribute("NoWand") then return end
	local s, t, st, root = shooter(player), now(), Combat.stats(player), rootOf(player) :: BasePart
	if t < s.next - 0.12 then return end
	if (p.origin - root.Position).Magnitude > 11 then return end
	local charge = math.clamp(p.charge == p.charge and p.charge or 0, 0, 1)
	charge = math.min(charge, (t - s.last) / st.charge + 0.2)
	if charge < 0.35 then charge = 0 end
	s.next, s.last, s.castT = t + 1 / st.rate, t, t
	local dir = p.dir.Unit
	local seq = if type(p.seq) == "number" then p.seq else 0
	for k, sh in s.shots do if t - sh.t > 3.5 then s.shots[k] = nil end end
	s.shots[seq] = { t = t, origin = p.origin, dir = dir, charge = charge, dmg = st.dmg * (1 + (T.chargeMul - 1) * charge), speed = st.speed * (1 + 0.25 * charge), left = if charge >= 0.95 then 2 else 1, hit = {} }
	others(player, "bolt", { from = p.origin, dir = dir, speed = st.speed * (1 + 0.25 * charge), color = st.color, charge = charge, who = player.UserId })
	Combat.onCast:Fire(player, p.origin, dir, charge)
end
local function onHitClaim(player, p)
	if type(p.seq) ~= "number" or not finite(p.at) then return end
	local s, t = shooter(player), now()
	local shot = s.shots[p.seq]
	if not shot or shot.left <= 0 or not isUp(player) then return end
	local along = (p.at - shot.origin):Dot(shot.dir)
	if along < -3 or along > T.range + 5 or (p.at - (shot.origin + shot.dir * along)).Magnitude > 4 + along * 0.045 then return end
	local eta = along / shot.speed
	if t - shot.t < eta - 0.4 or t - shot.t > eta + 1.2 then return end
	if type(p.friend) == "number" then
		local f = PlayerService:GetPlayerByUserId(p.friend)
		local fr = f and rootOf(f)
		if fr and f ~= player and (fr.Position - p.at).Magnitude < 9 then
			shot.left = 0
			Combat.mend(f, player, T.mend * (1 + shot.charge))
		end
		return
	end
	local e = type(p.id) == "number" and enemies[p.id]
	if not e or not e.alive or shot.hit[e.id] then return end
	local reach = e.radius * 1.35 + 4 + math.min(9, e.vel * 0.35)
	if (e:center() - p.at).Magnitude > reach + (e.o.slack or 0) then return end
	if along > 8 and not e.o.ghost and wallBetween(shot.origin, shot.origin + shot.dir * math.max(1, along - e.radius - 3)) then return end
	shot.left -= 1
	shot.hit[e.id] = true
	local mul, zone = 1, nil
	if type(p.zone) == "string" then
		for _, z in e.zones do if z.name == p.zone then mul, zone = z.mul or 1.8, z.name end end
	end
	e:hurt(shot.dmg * mul, { by = player, at = p.at, zone = zone, charge = shot.charge, charged = shot.charge > 0.6, dir = shot.dir })
end
-- warm spells help a downed friend back up from a distance
function Combat.mend(friend, by, amount)
	if isUp(friend) or not friend.Parent then return end
	local s = shooter(friend)
	s.mend = (if now() - (s.mendT or -99) > 12 then 0 else s.mend) + amount
	s.mendT = now()
	local r = rootOf(friend)
	cue("mend", { who = friend.UserId, k = math.min(1, s.mend), at = r and r.Position })
	if s.mend >= 1 then
		s.mend = 0
		s.mercy = now() + 2
		local pl = P()
		if pl and pl.revive then pl.revive(friend, by) elseif pl and pl.heal then pl.heal(friend, 40) end
	end
end
local function onWard(player, on)
	if type(on) ~= "boolean" or not Combat.active then return end
	local s, t = shooter(player), now()
	if on then
		if s.ward or not isUp(player) or t < s.broken + T.breakTime or s.guard < 0.08 or player:GetAttribute("NoWand") then return end
		s.spam = t - s.lastRaise < 0.5 -- mashing the ward is a block, never a parry
		s.ward, s.wardT, s.lastRaise = true, t, t
	else
		if not s.ward then return end
		s.ward, s.wardOff = false, t
	end
	player:SetAttribute("WardUp", if s.ward then t else nil)
end
function Combat.warding(player): boolean return shooter(player).ward end
local function onMissionInput(player, kind, p)
	if type(kind) ~= "string" or type(p) ~= "table" then return end
	local s, t = shooter(player), now()
	if kind == "hit" then
		if Combat.active then onHitClaim(player, p) end
	elseif kind == "dodge" then
		if Combat.active and t - s.dodgeT > T.dodgeGap and isUp(player) then s.dodgeT = t end
	elseif kind == "look" then
		if finite(p.d) and p.d.Magnitude > 0.5 then
			s.look, s.lookT = p.d.Unit, t
			s.fov = if type(p.f) == "number" and p.f == p.f then math.clamp(p.f, 40, 125) else 80
		end
	elseif kind == "wand" then
		player:SetAttribute("WandOut", p.out == true or nil)
	end
end
local function tick(dt)
	local t = now()
	for _, e in enemies do
		local pos = e.part.Position
		e.vel += ((pos - e.lastPos).Magnitude / math.max(dt, 0.01) - e.vel) * 0.4
		e.lastPos = pos
	end
	stepBolts(t)
	for player, s in shooters do
		if s.ward then
			s.guard -= T.guardDrain / 100 * dt
			if s.guard <= 0 or not isUp(player) then
				s.guard, s.ward, s.broken = math.max(0, s.guard), false, t
				player:SetAttribute("WardUp", nil)
				if isUp(player) then cue("wardBreak", { who = player.UserId }) end
			end
		elseif s.guard < 1 and t - s.wardOff > T.guardWait then
			s.guard = math.min(1, s.guard + T.guardBack / 100 * dt)
		end
		local g = math.round(s.guard * 20) / 20
		if g ~= s.shown then
			s.shown = g
			player:SetAttribute("Guard", g)
		end
	end
end
local started = false
function Combat.init()
	if started then return end
	started = true
	Net.on("Cast", onCast)
	Net.on("Ward", onWard)
	Net.on("MissionInput", onMissionInput)
	PlayerService.PlayerRemoving:Connect(function(p) shooters[p] = nil end)
	task.spawn(function()
		while true do
			local dt = task.wait(1 / 20)
			if Combat.active or next(bolts) then
				local ok, err = pcall(tick, dt)
				if not ok then warn("[Combat] " .. tostring(err)) end
			end
		end
	end)
end
return Combat
