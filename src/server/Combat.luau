--!nonstrict
-- Server side of wand fights: validates casts and claimed hits, wards (block / parry), dodges, enemy bolts and telegraphed slams,
-- attack turns (so that nobody is mobbed), player-count scaling, mending downed friends. Owner: missions.
-- Combat.enemy(actorPart, {hp, radius=2, height=3 (centre above feet), zones={{name,off=Vector3 (local to feet),r,mul,bone?}}, stagger=hp to stagger, thing=true for bells and the like (no hp),
--   resist=0..1, onHit=fn(e,info), onDeath=fn(e,info), onStagger=fn(e)}) → e  | e:hurt(n, info) e:remove() e.hp e.max e.alive e.stunned() e:stun(seconds)
-- Combat.hurt(player, n, from, {noward,source,kind}) → "hit"|"ward"|"parry"|"dodge"|"none"   (missions never call Players.damage themselves)
-- Combat.bolt{from, dir|to, speed, dmg, r, color, owner, life, kind, drop, onHit} · Combat.slam{at, r, time, dmg, push, shape="ring"|"line"|"cone", dir, len, width, owner, kind, onHit}
-- Combat.tell(part|nil, {time, kind, at, r, dir, len, width, shape, color}) draws a warning only.  Combat.turn(player, enemy, seconds) → may this enemy attack now?
-- Combat.onCast:Connect(fn(player, origin, dir, charge)) · Combat.scale() → {hp, count, dmg, n} · Combat.setActive(bool)
-- 31 Dec (owner now: hands; Nights owns the foes): ONE FOCUS BAR (the guard: attribute "Guard" 0..1). A light barely touches it, a heavy spends it, a ward burns it, standing your ground refills it. Empty = no ward, no heavy.
--   onHit(e, info): info.kind "light"|"heavy"|"parry"|"burst"|"burn"|"chain", info.beat 1..3, info.perfect, info.same = how many of that kind in a row, info.charge
--   e:guard(seconds) a foe behind its guard: lights glance off (o.onGuard(e, info)), a heavy or a parry breaks it (o.onBreak(e, info)) and staggers. e:guarding() · e:pace() 0.35..1 = how fast it may walk (chilled)
-- Client → server besides Cast/Ward: MissionInput "hit" {seq,id,at,zone?|friend=userId}, "dodge" {}, "wand" {out=bool}
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local PlayerService = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local State = require("./State")
local Arts = require(Shared.WandArts) -- what each wand's light and heavy do

local Combat: any = {}
Combat.onCast = Signal.new()
Combat.onParry = Signal.new()
Combat.active = false
Combat.TUNE = {
	range = 170, -- studs a player bolt may travel
	clean = 34, -- what a clean blow takes at night, whatever the mission says: three and you are down. Every night starts again on the spot (Nights, 31 Dec)
	maxHit = 36, -- one enemy blow never takes more (players have 100)
	mercy = 0.75, -- seconds without further damage after a hit
	parry = 0.27, -- seconds after raising the ward in which it is a parry (includes some network grace)
	dodge = 0.36, dodgeGap = 0.85,
	guardDrain = 7, guardBack = 24, guardWait = 0.9, lightCost = 0.018, still = 1.35, -- still: standing your ground refills that much faster
	perfect = 1.4, breakTime = 2.4,
	chargeMul = 2.7, mend = 0.34,
	hp = { 1, 1.6, 2.15, 2.7 }, count = { 1, 1.5, 2, 2.5 }, dmg = { 0.85, 1, 1.05, 1.1 },
}
local T = Combat.TUNE
local enemies: { [number]: any } = {}
Combat.enemies = enemies
local FLAT = Vector3.new(1, 0, 1)
local bolts = {}
local pools: { any } = {} -- fire that lies on the ground (WandArts: pool): { at, r, dps, till, next, by }
local plants: { [any]: any } = {} -- [player] = a block that stands in the ground (WandArts: ward.plant): { at, look, r, hp, till, t }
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
function Combat.arts(player): any return Arts.of(Combat.wandOf(player)) end
function Combat.stats(player): any return Combat.arts(player).stats end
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
Combat.serial = 0 -- goes up with every fight that begins or ends: how somebody (server/StrawMan) knows that his is no longer the one
function Combat.setActive(on: boolean, playersFn: any?)
	Combat.serial += 1
	Combat.active = on
	allowed = if on then playersFn else nil
	for p, s in shooters do
		s.shots, s.turns, s.ward = {}, {}, false
		if not on then s.shown = nil if p.Parent then p:SetAttribute("Guard", nil) end end
	end
	if not on then
		for id, b in bolts do
			bolts[id] = nil
			Net.all("MissionCue", "eboltEnd", { id = id })
		end
		table.clear(pools)
		for p in plants do Combat.unplant(p) end
	end
	Net.all("MissionCue", "combat", { on = on })
end
-- what the others see of him: the arm that casts, the blow that lands (Anim of client/Anim; a body stands in guard as long as the attribute Guard is there, so that goes when the fight is over)
local posing: { [any]: number } = {}
local function pose(player, name: string, seconds: number)
	local was = player:GetAttribute("Anim")
	if was ~= "idle" and was ~= "cast" and was ~= "hurt" then return end -- he is down, or at work
	local n = (posing[player] or 0) + 1
	posing[player] = n
	player:SetAttribute("AnimT0", workspace:GetServerTimeNow())
	player:SetAttribute("Anim", name)
	task.delay(seconds, function()
		if posing[player] ~= n then return end
		if player.Parent and player:GetAttribute("Anim") == name then player:SetAttribute("Anim", "idle") end
	end)
end
-- A FRIENDLY DUEL (server/HallDuel): only those in the ring may fight, and only with each other. Everybody else in the place sees it and has no fight of his own.
--   Combat.arena(player, rival | nil, hit?)   hit(n, by, how) gets what a blow would have taken, instead of his health: nobody is ever knocked down
local arena: { [any]: any } = {}
function Combat.arena(player, rival, hit)
	arena[player] = if rival then { rival = rival, hit = hit } else nil
	shooters[player] = nil
	player:SetAttribute("WardUp", nil)
	if player:GetAttribute("SpeedMul") ~= 0 then player:SetAttribute("SpeedMul", nil) end
	player:SetAttribute("Guard", if rival then 1 else nil)
	player:SetAttribute("Rival", if rival then rival.UserId else nil)
	Combat.active = next(arena) ~= nil
	allowed = if Combat.active then function() local l = {} for p in arena do table.insert(l, p) end return l end else nil
	if player.Parent then Net.fire(player, "MissionCue", "combat", { on = rival ~= nil }) end
end
local function may(player): boolean return next(arena) == nil or arena[player] ~= nil end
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
function Enemy:guard(sec)
	if not self.alive or self:stunned() then return end
	self.guardT = now() + sec
	self.part:SetAttribute("GuardUntil", self.guardT)
end
function Enemy:guarding(): boolean return now() < (self.guardT or -9) end
function Enemy:lower()
	self.guardT = -9
	self.part:SetAttribute("GuardUntil", nil)
end
function Enemy:pace(): number return if now() < (self.chillT or -9) then self.chillK else 1 end
function Enemy:chill(k, sec)
	if self.thing then return end
	self.chillK, self.chillT = math.min(k, if now() < (self.chillT or -9) then self.chillK else 1), now() + sec
	self.part:SetAttribute("ChillUntil", self.chillT)
end
function Enemy:burn(dps, sec, by)
	if self.thing then return end
	self.fire = { dps = math.max(dps, if self.fire then self.fire.dps else 0), till = now() + sec, by = by, next = now() + 0.5 }
	self.part:SetAttribute("BurnUntil", self.fire.till)
end
function Enemy:mark(sec)
	self.markT = now() + sec
	self.part:SetAttribute("MarkUntil", self.markT)
end
function Enemy:hurt(n, info)
	if not self.alive then return 0 end
	info = info or {}
	info.kind = info.kind or (if info.parry then "parry" elseif (info.charge or 0) > 0 then "heavy" else "light")
	if info.kind == "light" or info.kind == "heavy" then
		self.same = if self.lastKind == info.kind then (self.same or 1) + 1 else 1
		self.lastKind = info.kind
	end
	info.same = self.same or 1
	if self:guarding() and not self.thing and not info.sound then
		if info.kind == "heavy" or info.kind == "parry" then
			self:lower()
			cue("foeBreak", { id = self.id, at = info.at or self:center() })
			if self.o.onBreak then task.spawn(self.o.onBreak, self, info) end
			self:stun((self.o.stunTime or 1.3) + 0.4 + (info.stun or 0))
			n *= 0.6
		elseif info.kind ~= "burn" then
			cue("foeGuard", { id = self.id, at = info.at or self:center(), by = info.by and info.by.UserId })
			if self.o.onGuard then task.spawn(self.o.onGuard, self, info) end
			return 0
		end
	end
	if self.thing then
		if self.o.onHit then task.spawn(self.o.onHit, self, info) end
		return 0
	end
	n *= 1 - (self.o.resist or 0)
	if self:stunned() then n *= 1.35 end
	if now() < (self.markT or -9) then n *= 1.35 end
	if self.filter then n = self.filter(self, n, info) or 0 end
	self.hp = math.max(0, self.hp - n)
	self.part:SetAttribute("HpK", self.hp / self.max)
	info.dmg = n
	cue("dmg", { id = self.id, k = self.hp / self.max, at = info.at or self:center(), n = math.round(n), by = info.by and info.by.UserId, zone = info.zone, crit = info.zone ~= nil or info.parry, kind = info.kind, beat = info.beat, perfect = info.perfect, dead = self.hp <= 0 })
	if self.hp <= 0 then
		self.alive = false
		if self.o.onHit then self.o.onHit(self, info) end
		if self.o.onDeath then task.spawn(self.o.onDeath, self, info) end
		self:remove()
		return n
	end
	if info.kind == "burn" then
		if self.o.onHit then task.spawn(self.o.onHit, self, info) end
		return n
	end
	self.poise += n * (info.charged and 1.8 or 1) * (info.poise or 1)
	if self.o.onHit then task.spawn(self.o.onHit, self, info) end
	if self.o.stagger and self.poise >= self.o.stagger and not self:stunned() then self:stun((self.o.stunTime or 1.3) + (info.stun or 0)) end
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
-- somebody in the ring who cannot run for a moment: flour, knots, roots
local slowed: { [any]: number } = {}
function Combat.slow(player, k: number, seconds: number)
	if not arena[player] then return end
	local till = now() + seconds
	slowed[player] = math.max(slowed[player] or 0, till)
	player:SetAttribute("SpeedMul", k)
	task.delay(seconds + 0.02, function()
		if player.Parent and now() >= (slowed[player] or 0) and arena[player] and player:GetAttribute("SpeedMul") ~= 0 then player:SetAttribute("SpeedMul", nil) end
	end)
end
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
	if t < s.mercy and not o.tick and not o.again then return "none" end
	if not o.tick then n *= Combat.arts(player).soft * (if t < (s.litT or -9) then 1.15 else 1) end
	local src: any = o.source
	if from and not o.noward and not o.tick then
		local owner, w = Combat.behind(player, from, root.Position)
		if w then
			if t - w.t <= Combat.stats(owner).parry and src and src.alive and src.o.parryStun ~= 0 then src:stun(src.o.parryStun or 1.6) end -- hammered in at the very moment: he runs into it
			w.hp -= n
			cue("warded", { who = owner.UserId, at = w.at + Vector3.new(0, 2, 0), plant = true, k = math.max(0, w.hp / w.max) })
			if w.hp <= 0 then Combat.unplant(owner, true) end
			return "ward"
		end
	end
	if s.ward and not o.noward and from then
		local d = (from - root.Position) * Vector3.new(1, 0, 1)
		local f = facing(player) * Vector3.new(1, 0, 1)
		local ahead = d.Magnitude < 1.5 or f.Magnitude < 0.01 or f.Unit:Dot(d.Unit) > -0.1
		if ahead then
			if t - s.wardT <= T.parry * 0.2 + Combat.stats(player).parry * 0.98 and not s.spam and not o.tick then
				s.guard = math.min(1, s.guard + 0.35)
				player:SetAttribute("Guard", s.guard)
				cue("parry", { who = player.UserId, at = root.Position + d.Unit * 2.5 + Vector3.new(0, 1.4, 0), id = src and src.id })
				if src and src.alive then
					if src.o.parryStun ~= 0 then src:stun(src.o.parryStun or 1.6) end
				end
				local form = Combat.arts(player).ward
				if form.scream then -- everybody near holds his ears
					cue("art", { kind = "burst", at = root.Position, r = form.scream, element = "feather", color = "#bfe9ff", who = player.UserId })
					for _, e in table.clone(enemies) do if e.alive and not e.thing and e ~= src and (e:center() - root.Position).Magnitude < form.scream + e.radius then e:stun(1.1) end end
				end
				if form.catch then
					if src and src.alive and src.o.parryStun ~= 0 then src:stun((src.o.parryStun or 1.6) + form.catch) end
					if arena[player] and o.by and rootOf(o.by) then
						local v = (root.Position - rootOf(o.by).Position) * FLAT
						if v.Magnitude > 7 then Combat.push(o.by, v.Unit * 36 + Vector3.new(0, 9, 0), 0.3) end
						shooter(o.by).next = math.max(shooter(o.by).next, t + form.catch)
					end
				end
				if form.ricochet then
					local best, bd = nil, form.ricochet
					for _, e in enemies do if e ~= src and e.alive and not e.thing and src and (e:center() - src:center()).Magnitude < bd then best, bd = e, (e:center() - src:center()).Magnitude end end
					local into = best or src
					if into and into.alive then into:hurt(n * 1.3, { by = player, parry = true, at = into:center() }) end
					if arena[player] and o.by then Combat.hurt(o.by, 4, nil, { sure = true, by = player, how = {} }) end
				end
				if form.clear then Combat.sweep(root.Position, form.clear) end
				Combat.onParry:Fire(player, src, o)
				return "parry"
			end
			local st = Combat.stats(player)
			s.guard -= n / st.ward * st.drain
			player:SetAttribute("Guard", math.max(0, s.guard))
			local form = Combat.arts(player).ward
			if form.clause and (arena[player] or src) then Combat.sign(player, if arena[player] then arena[player].rival else src, 1) end
			if form.riposte then
				if src and src.alive then
					src:hurt(n * form.riposte, { by = player, parry = true, at = src:center() })
				elseif arena[player] and o.by then Combat.hurt(o.by, n * form.riposte, nil, { sure = true, noward = true, again = true, by = player, how = {} }) end
			end
			if form.change and s.guard > 0 then s.guard = math.min(1, s.guard + form.change) end
			if form.dazzle then
				if src and src.alive and src.mark then src:mark(form.dazzle) end
				if arena[player] and o.by then shooter(o.by).litT = t + form.dazzle end
			end
			if form.spare and s.guard <= 0 and t > (s.spareT or -99) + form.spare then -- the second of the two
				s.guard, s.spareT = 0.3, t
				cue("parry", { who = player.UserId, at = root.Position + d.Unit * 2.5 + Vector3.new(0, 1.4, 0) })
			end
			if form.dust then
				if src and src.alive and src.chill then src:chill(form.dust[1], form.dust[2]) end
				if arena[player] and o.by then Combat.slow(o.by, form.dust[1], form.dust[2]) end
			end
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
	if arena[player] then
		n = math.min(T.maxHit, n)
		if n >= 1 and not o.tick then s.mercy = t + 0.3 end
		arena[player].hit(n, o.by, o.how)
		if not o.tick then pose(player, "hurt", 0.45) end
		return "hit"
	end
	n = math.min(T.maxHit, n * (if o.tick then 1 else Combat.scale().dmg))
	local phase = State.data.phase
	if (phase == "Night" or phase == "Finale") and not o.tick then n = if n >= 8 then math.max(n, T.clean) else n * 1.6 end -- at night a blow is a blow: you count them. Who calls by day (server/Visits) keeps his own strength
	if not o.tick then s.mercy = t + T.mercy end
	local pl = P()
	if pl and pl.damage then pl.damage(player, n, from) end
	return "hit"
end
-- ───────────────────────── warnings, slams, bolts
function Combat.tell(part, o)
	o.part, o.t0 = part, now()
	if o.noward then o.color = "#9fd8ff" end -- pale blue: this one is not for blocking, step
	o.t1 = o.t0 + o.time
	o.owner = nil
	cue("tell", o)
end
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
	Combat.tell(o.owner and o.owner.part, { time = o.time, kind = o.kind or "slam", at = o.at, r = o.r, dir = o.dir, len = o.len, width = o.width, shape = o.shape or "ring", color = o.color, cos = o.cos, noward = o.noward })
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
-- a parry with a broom: every bolt within r is swept out of the air
function Combat.sweep(at: Vector3, r: number)
	for _, b in table.clone(bolts) do if (b.pos - at).Magnitude < r then boltEnd(b, "fade", b.pos) end end
end
-- the block that stands in the ground. It shields whoever is behind it from what comes from before it
function Combat.unplant(player, broken: boolean?)
	local w = plants[player]
	if not w then return end
	plants[player] = nil
	cue("unplant", { who = player.UserId, broken = broken })
end
function Combat.behind(player, from: Vector3, to: Vector3): (any, any)
	for owner, w in plants do
		if owner == player or not arena[player] then
			local a, b = (from - w.at):Dot(w.look), (to - w.at):Dot(w.look)
			if a > 0 and b < 0 then
				local x = from + (to - from) * (a / (a - b)) - w.at
				if Vector3.new(x.X, 0, x.Z).Magnitude < w.r and x.Y < 9 and x.Y > -6 then return owner, w end
			end
		end
	end
	return nil, nil
end
local function plant(player)
	local form, root, t = Combat.arts(player).ward.plant, rootOf(player) :: BasePart, now()
	local s, f = shooter(player), facing(player) * Vector3.new(1, 0, 1)
	if s.guard < form.cost * 0.6 then return end
	s.guard, s.wardOff = math.max(0, s.guard - form.cost), t
	if plants[player] then Combat.unplant(player) end
	local look = if f.Magnitude > 0.01 then f.Unit else Vector3.zAxis
	local hp = Combat.stats(player).ward * form.soak * (if arena[player] then Arts.RINGPLANT else 1) -- in the ring a blow is small: so is this
	plants[player] = { at = root.Position - Vector3.new(0, 3, 0) + look * 3, look = look, r = form.r, hp = hp, max = hp, t = t, till = t + form.s }
	cue("plant", { who = player.UserId, at = plants[player].at, look = look, r = form.r, till = t + form.s })
	pose(player, "cast", 0.5)
end
-- fire that lies where it fell
local poolId = 0
local function pour(player, shot, at: Vector3)
	local q = shot.how.pool
	if not q or shot.out then return end
	local k = if shot.heavy then 0.6 + 0.4 * shot.charge else 1
	local mine, oldest = 0, nil
	for i, o in pools do if o.by == player then mine += 1 oldest = oldest or i end end
	if mine >= 5 and oldest then cue("poolEnd", { id = pools[oldest].id }) table.remove(pools, oldest) end -- five at a time, each: a street is not to burn down
	poolId += 1
	local o: any = { id = poolId, kind = q.kind, at = at, r = q.r * k, dps = q.dps, slow = q.slow, till = now() + q.s * k, next = now() + (q.wait or 0.4), by = player }
	if q.kind == "mine" then o.dps = shot.st.dmg * q.dps end
	table.insert(pools, o)
	cue("pool", { id = o.id, kind = q.kind, wait = q.wait, at = at, r = q.r * k, time = q.s * k, color = shot.st.color })
end
local function stepPools(t)
	for i = #pools, 1, -1 do
		local o = pools[i]
		if t > o.till or not o.by.Parent then table.remove(pools, i)
		elseif o.kind == "mine" then
			if t >= o.next then
				o.next = t + 0.1
				local a = arena[o.by]
				local r = a and arena[a.rival] and rootOf(a.rival)
				local trod = r and ((r.Position - o.at) * FLAT).Magnitude < o.r * 0.7 + 0.6 and (r.AssemblyLinearVelocity * FLAT).Magnitude > 2
				for _, e in enemies do if e.alive and not e.thing and e.vel > 1.5 and ((e.part.Position - o.at) * FLAT).Magnitude < o.r * 0.7 + e.radius * 0.5 and math.abs(e.part.Position.Y - o.at.Y) < 7 then trod = true break end end
				if trod then
					table.remove(pools, i)
					cue("poolEnd", { id = o.id, burst = true, at = o.at, r = o.r })
					for _, e in table.clone(enemies) do if e.alive and not e.thing and ((e.part.Position - o.at) * FLAT).Magnitude < o.r + e.radius then e:hurt(o.dps, { by = o.by, at = e:center(), kind = "burst", charged = true, poise = 1.5 }) end end
					if r and ((r.Position - o.at) * FLAT).Magnitude < o.r + 0.6 then Combat.hurt(a.rival, 9 * o.dps / Combat.stats(o.by).dmg, o.at, { by = o.by, noward = true, how = {} }) end
				end
			end
		elseif t >= o.next then
			o.next = t + 0.5
			if o.slow then
				for _, e in enemies do if e.alive and not e.thing and ((e.part.Position - o.at) * FLAT).Magnitude < o.r + e.radius * 0.6 then e:chill(o.slow, 0.8) end end
				local v = arena[o.by] and arena[arena[o.by].rival] and arena[o.by].rival
				if v and rootOf(v) and ((rootOf(v).Position - o.at) * FLAT).Magnitude < o.r + 1 then Combat.slow(v, o.slow, 0.7) end
			end
			for _, e in table.clone(enemies) do
				if e.alive and not e.thing and ((e.part.Position - o.at) * FLAT).Magnitude < o.r + e.radius * 0.6 and math.abs(e.part.Position.Y - o.at.Y) < 7 then e:hurt(o.dps * 0.5, { by = o.by, kind = "burn" }) end
			end
			local a = arena[o.by]
			local r = a and arena[a.rival] and rootOf(a.rival)
			if r and ((r.Position - o.at) * FLAT).Magnitude < o.r + 1 and math.abs(r.Position.Y - o.at.Y) < 7 then Combat.hurt(a.rival, o.dps * 0.5 * Arts.RINGFIRE, o.at, { tick = true, noward = true, by = o.by }) end
		end
	end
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
	if not Combat.active or not may(player) or not isUp(player) or p.dir.Magnitude < 0.5 then return end
	if player:GetAttribute("NoWand") then return end
	local s, t, art, root = shooter(player), now(), Combat.arts(player), rootOf(player) :: BasePart
	local st = art.stats
	if t < s.next - 0.12 then return end
	if (p.origin - root.Position).Magnitude > 11 then return end
	local gap = t - s.last
	local charge = math.clamp(p.charge == p.charge and p.charge or 0, 0, 1)
	charge = math.min(charge, gap / st.charge + 0.2)
	if charge < 0.35 or s.guard < st.cost * 0.6 then charge = 0 end -- nothing left to gather: it goes off as a light
	local heavy = charge > 0
	local perfect = heavy and p.perfect == true and charge >= 0.95
	local beat = 1
	if not heavy and p.beat == (s.beat or 0) + 1 and Arts.inTime(gap, st.rate, 0.12) then beat = p.beat end
	s.beat = if heavy or beat >= 3 then 0 else beat
	local cost = if heavy then st.cost * (0.6 + 0.4 * charge) * (if perfect then 0.5 else 1) else T.lightCost
	local turned = nil
	if art.heavy.turn and heavy then -- THE LATCHKEY: light, block, heavy
		turned = s.notch == 2 and t < (s.notchT or -9)
		s.notch = 0
		Net.fire(player, "MissionCue", "signed", { n = if turned then 3 else 0 })
	end
	s.guard = math.clamp(s.guard - cost + (if beat == 3 then st.beatFocus else 0), 0, 1)
	if heavy then s.wardOff = t end
	s.next, s.last, s.castT = t + 1 / st.rate + (if turned == false then 0.6 else 0), t, t
	local how = if heavy then art.heavy else art.light
	local dmgK = 1
	local dir = p.dir.Unit
	local seq = if type(p.seq) == "number" then p.seq else 0
	for k, sh in s.shots do if t - sh.t > 3.5 then s.shots[k] = nil end end
	if not heavy and t < (s.spentT or -9) then dmgK = Arts.SPENT end
	if heavy and how.spent then s.spentT = t + how.spent end
	local speed = st.speed * how.speed * (1 + 0.25 * charge) * (if arena[player] then Arts.RING else 1)
	local dmg = dmgK * st.dmg * how.dmg * (1 + (T.chargeMul - 1) * charge) * (if perfect then T.perfect else 1) * (if beat == 3 then Arts.THIRD else 1)
	s.shots[seq] = { bend = Arts.bend(how, dir, if arena[player] then Arts.RING else 1), g = (how.lob or 0) * (if arena[player] then Arts.RING ^ 2 else 1), again = false, turned = turned, out = t < (s.outT or -9), t = t, origin = p.origin, dir = dir, charge = charge, dmg = dmg, speed = speed, left = if heavy and how.volley then how.volley.n elseif heavy then how.pierce + (if charge >= 0.95 then 1 else 0) elseif how.fan then how.pierce elseif how.volley then how.volley.n elseif beat == 3 then 2 else 1, hit = {}, how = how, heavy = heavy, beat = beat, perfect = perfect, st = st, element = art.element }
	if beat == 3 and how.mend then Combat.warm(player, how.mend, 0) end
	if heavy and perfect and st.perfectMend > 0 then Combat.warm(player, st.perfectMend, 0) end
	if heavy and how.near then Combat.warm(player, how.mend * (0.5 + 0.5 * charge), how.near) end
	pose(player, "cast", if heavy then 0.8 else 0.5)
	if how.fan then others(player, "fan", { from = p.origin, dir = dir, r = how.fan.r, cos = how.fan.cos, color = st.color, who = player.UserId })
	else others(player, "bolt", { from = p.origin, dir = dir, speed = speed, color = st.color, charge = charge, who = player.UserId, bend = s.shots[seq].bend, volley = how.volley, sound = how.sound, reach = how.reach }) end
	Combat.onCast:Fire(player, p.origin, dir, charge)
end
-- warmth: the caster, and every friend within `near` studs
function Combat.warm(player, hp, near)
	local pl, r = P(), rootOf(player)
	if not (pl and pl.heal and r) then return end
	for _, q in if near > 0 then Combat.players() else { player } do
		local qr = rootOf(q)
		if isUp(q) and qr and (q == player or (qr.Position - r.Position).Magnitude < near) then
			pl.heal(q, math.floor(hp + 0.5))
			cue("mend", { who = q.UserId, k = 1, at = qr.Position })
		end
	end
end
-- what the spell does to whoever stands round the one it struck
local function spread(player, e, shot, at)
	local how, k = shot.how, if shot.heavy then 0.4 + 0.6 * shot.charge else 1
	local function touch(o)
		if how.burn then o:burn(how.burn[1], how.burn[2] * k, player) end
		if how.chill then o:chill(how.chill[1], how.chill[2] * k) end
	end
	if e.alive then
		touch(e)
		if how.mark then e:mark(how.mark * k) end
	end
	local paid = if e.thing then 0 else 1
	if how.burst then
		local r = how.burst.r * (0.6 + 0.4 * shot.charge)
		cue("art", { kind = "burst", at = at, r = r, element = shot.element, color = shot.st.color, perfect = shot.perfect, who = player.UserId })
		for _, o in table.clone(enemies) do
			if o ~= e and o.alive and not o.thing and (o:center() - at).Magnitude < r + o.radius then
				paid += 1
				touch(o)
				o:hurt(shot.dmg * how.burst.k, { by = player, at = o:center(), kind = "burst", charge = shot.charge, charged = true, poise = how.poise, stun = shot.st.stun })
			end
		end
	end
	if how.chain then
		local from, seen, dmg = e, { [e.id] = true }, shot.dmg
		for i = 1, how.chain[1] do
			local best, bd = nil, how.chain[3]
			for _, o in enemies do
				local d = (o:center() - from:center()).Magnitude
				if o.alive and not o.thing and not seen[o.id] and d < bd then best, bd = o, d end
			end
			if not best then break end
			local a, b = from:center(), best:center()
			seen[best.id] = true
			from = best
			dmg *= how.chain[2]
			local n = dmg
			task.delay(0.07 * i, function()
				cue("art", { kind = "chain", at = a, to = b, element = shot.element, color = shot.st.color })
				if best.alive then best:hurt(n, { by = player, at = b, kind = "chain", poise = how.poise, stun = shot.st.stun }) end
			end)
		end
	end
	if how.toll and paid > 0 then
		local s = shooter(player)
		s.guard = math.min(1, s.guard + how.toll * paid)
	end
end
-- THE CLERK'S QUILL: three lights on one and the same foe and he has signed; the heavy collects. key = the foe, or the rival in the ring. → how much harder this one falls
function Combat.sign(player, key, n: number)
	local s = shooter(player)
	if not s.sign or s.sign.key ~= key or now() > s.sign.till then s.sign = { key = key, n = 0 } end
	s.sign.n = math.min(3, s.sign.n + n)
	s.sign.till = now() + 9
	Net.fire(player, "MissionCue", "signed", { n = s.sign.n })
end
local function collect(player, shot, key): number
	if shot.how.sign then
		Combat.sign(player, key, 1)
	elseif shot.how.notch then
		local s = shooter(player)
		s.notch, s.notchT = 1, now() + 5
		Net.fire(player, "MissionCue", "signed", { n = 1 })
	elseif shot.how.turn then
		if shot.turned and typeof(key) == "table" and key.alive and not key.thing then
			key:lower()
			key:stun(1.6)
		end
		return if shot.turned then shot.how.turn else 0.8
	elseif shot.how.collect then
		local s = shooter(player)
		local g = s.sign
		s.sign = nil
		if g and g.key == key and g.n >= 3 and now() <= g.till then
			cue("art", { kind = "burst", at = if typeof(key) == "table" then key:center() else (rootOf(key) or rootOf(player)).Position, r = 3, element = shot.element, color = "#8fb4ff", perfect = true, who = player.UserId })
			return shot.how.collect
		end
	end
	return 1
end
local function onHitClaim(player, p)
	if type(p.seq) ~= "number" or not finite(p.at) then return end
	local s, t = shooter(player), now()
	local shot = s.shots[p.seq]
	if not shot or shot.left <= 0 or not isUp(player) then return end
	local how = shot.how
	local bent = p.at
	if shot.bend then -- it flew in an arc: where would it be, had it flown straight?
		for _ = 1, 4 do
			local eta = math.max(0, (bent - shot.origin):Dot(shot.dir)) / shot.speed
			bent = p.at - shot.bend * (eta * eta / 2)
		end
	end
	local along = (bent - shot.origin):Dot(shot.dir)
	-- nothing in the way? An arc is looked at in two halves, over its top
	local function clear(short: number): boolean
		if along <= 8 then return true end
		if shot.bend then
			local half = along / 2 / shot.speed
			local top = shot.origin + shot.dir * (along / 2) + shot.bend * (half * half / 2)
			return not wallBetween(shot.origin, top) and not wallBetween(top, p.at - (p.at - top).Unit * math.min(short, (p.at - top).Magnitude * 0.9))
		end
		return not wallBetween(shot.origin, shot.origin + shot.dir * math.max(1, along - short))
	end
	local swept = false
	local past = how.reach ~= nil and along > how.reach + 3
	if how.fan then -- no bolt: whoever stands in front, near enough
		local v = (p.at - shot.origin) * FLAT
		local f = shot.dir * FLAT
		swept = v.Magnitude <= how.fan.r + 6 and (v.Magnitude <= 3 or f.Magnitude < 0.01 or v.Unit:Dot(f.Unit) >= how.fan.cos - 0.15) and t - shot.t <= 0.9
	end
	-- past its reach every close wand still throws a spark: a quarter of the blow, so that a lantern or a light in the trees can be hit with whatever one holds (wands, 2 Jan)
	if swept then
	elseif along < -3 or along > T.range + 5 or (bent - (shot.origin + shot.dir * along)).Magnitude > (if shot.bend and not how.volley then 1.6 + along * 0.03 else 4 + along * 0.045) then return end
	local eta = along / shot.speed
	if swept then eta = t - shot.t end
	local spark = how.fan and not swept or past
	if t - shot.t < eta - 0.4 or t - shot.t > eta + 1.2 then return end
	if p.land == true then -- it came down on the ground, or on a wall
		if not (how.pool or how.lob) or not clear(2) then return end
		shot.left = 0
		pour(player, shot, p.at)
		if how.burst then spread(player, { id = -1, alive = false, thing = true, radius = 0 }, shot, p.at) end
		return
	end
	if type(p.friend) == "number" then
		local f = PlayerService:GetPlayerByUserId(p.friend)
		local fr = f and rootOf(f)
		local a = arena[player]
		if a then
			if f ~= a.rival or not fr or not arena[f] then return end
			local v = fr.AssemblyLinearVelocity
			if (fr.Position - p.at).Magnitude > 5 + math.min(6, v.Magnitude * 0.3) then return end
			if spark or not clear(4) then return end
			shot.left = if how.volley then shot.left - 1 else 0
			-- a masterpiece counts for something, and not for everything: two people who play equally well should have a fight of it
			local n = shot.dmg / shot.st.dmg * (9 + 2 * (Combat.arts(player).grade or 30) / 100)
			n *= collect(player, shot, f)
			local r = Combat.hurt(f, n, (rootOf(player) or fr).Position, { by = player, again = shot.again, noward = how.sound or how.under or how.round or shot.turned, how = { heavy = shot.heavy, perfect = shot.perfect, beat = shot.beat } })
			shot.again = how.volley ~= nil
			if r == "hit" then
				if how.mark then shooter(f).litT = now() + how.mark * 0.6 end
				if how.tie then Combat.slow(f, how.tie[1], how.tie[2] * 0.7) end
				if how.hook then -- he comes along, and he does not like it
					local v = ((rootOf(player) or fr).Position - fr.Position) * FLAT
					if v.Magnitude > 7 then Combat.push(f, v.Unit * 36 + Vector3.new(0, 9, 0), 0.3) end
					shooter(f).guard = math.min(1, shooter(f).guard + 0.2)
				end
				pour(player, shot, fr.Position - Vector3.new(0, 3, 0))
				if how.fan and how.fan.push then Combat.push(f, (shot.dir * FLAT).Unit * how.fan.push + Vector3.new(0, 10, 0)) end
			end
			if r == "parry" then shooter(player).guard = math.max(0, shooter(player).guard - (if Combat.arts(f).ward.scream then 0.45 else 0.3)) end -- there is no foe to stagger: it costs him breath
			return
		end
		if fr and f ~= player and (fr.Position - p.at).Magnitude < 9 then
			shot.left = 0
			Combat.mend(f, player, T.mend * (1 + shot.charge))
		end
		return
	end
	local e = type(p.id) == "number" and enemies[p.id]
	if not e or not e.alive or (shot.hit[e.id] or 0) >= (if how.volley then how.volley.n else 1) then return end
	local reach = e.radius * 1.35 + 4 + math.min(9, e.vel * 0.35)
	if (e:center() - p.at).Magnitude > reach + (e.o.slack or 0) then return end
	if not e.o.ghost and not clear(e.radius + 3) then return end
	shot.left -= 1
	shot.hit[e.id] = (shot.hit[e.id] or 0) + 1
	local mul, zone = 1, nil
	if type(p.zone) == "string" then
		for _, z in e.zones do if z.name == p.zone then mul, zone = z.mul or 1.8, z.name end end
	end
	if zone and shot.how.crit then mul *= shot.how.crit end
	mul *= collect(player, shot, e) * (if spark then 0.25 else 1)
	pour(player, shot, e.part.Position)
	e:hurt(shot.dmg * mul, { sound = how.sound or how.under or how.round or shot.turned, by = player, at = p.at, zone = zone, charge = shot.charge, charged = shot.charge > 0.6, dir = shot.dir, kind = if shot.heavy then "heavy" else "light", beat = shot.beat, perfect = shot.perfect, poise = shot.how.poise, stun = shot.st.stun })
	if how.tie and e.alive then e:chill(how.tie[1], how.tie[2] * (0.4 + 0.6 * shot.charge)) end
	if how.hook and e.alive then e:stun(how.hook * (0.5 + 0.5 * shot.charge)) end
	if how.mark and not shot.heavy and e.alive then e:mark(how.mark) end
	if shot.heavy or shot.how.burn or shot.how.chill or shot.how.chain then spread(player, e, shot, p.at) end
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
	if type(on) ~= "boolean" or not Combat.active or not may(player) then return end
	local s, t = shooter(player), now()
	if on then
		if s.ward or not isUp(player) or t < s.broken + T.breakTime or s.guard < 0.08 or player:GetAttribute("NoWand") then return end
		if Combat.arts(player).ward.plant then
			if t - s.lastRaise < 0.6 then return end
			s.lastRaise = t
			plant(player)
			return
		end
		s.spam = t - s.lastRaise < 0.5 -- mashing the ward is a block, never a parry
		s.ward, s.wardT, s.lastRaise = true, t, t
		if Combat.arts(player).ward.notch and s.notch == 1 and t < (s.notchT or -9) then
			s.notch, s.notchT = 2, t + 5
			Net.fire(player, "MissionCue", "signed", { n = 2 })
		end
	else
		if not s.ward then return end
		s.ward, s.wardOff = false, t
		local out = Combat.arts(player).ward.out
		if out then -- the hand was round the flame
			s.outT = t + out
			player:SetAttribute("Snuffed", s.outT)
		end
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
	for _, e in table.clone(enemies) do
		local pos = e.part.Position
		e.vel += ((pos - e.lastPos).Magnitude / math.max(dt, 0.01) - e.vel) * 0.4
		e.lastPos = pos
		local f = e.fire
		if f and t >= f.next then
			f.next = t + 0.5
			if t > f.till then e.fire = nil else e:hurt(f.dps * 0.5, { by = f.by, kind = "burn" }) end
		end
	end
	stepBolts(t)
	if #pools > 0 then stepPools(t) end
	for p, w in plants do if t > w.till or not p.Parent then Combat.unplant(p) end end
	for player, s in shooters do
		if s.ward then
			s.guard -= T.guardDrain / 100 * dt * Combat.stats(player).drain
			if s.guard <= 0 or not isUp(player) then
				s.guard, s.ward, s.broken = math.max(0, s.guard), false, t
				player:SetAttribute("WardUp", nil)
				if isUp(player) then cue("wardBreak", { who = player.UserId }) end
			end
		elseif s.guard < 1 and t - s.wardOff > T.guardWait then
			local r = player.Parent and rootOf(player)
			local v = r and r.AssemblyLinearVelocity
			s.guard = math.min(1, s.guard + T.guardBack / 100 * dt * Combat.stats(player).refill * (if v and (v * FLAT).Magnitude < 2 then T.still else 1))
		end
		local g = math.round(s.guard * 50) / 50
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
	PlayerService.PlayerRemoving:Connect(function(p) shooters[p], posing[p] = nil, nil Combat.unplant(p) end)
	task.spawn(function()
		while true do
			local dt = task.wait(1 / 20)
			if Combat.active or next(bolts) or next(plants) then
				local ok, err = pcall(tick, dt)
				if not ok then warn("[Combat] " .. tostring(err)) end
			end
		end
	end)
end
return Combat
