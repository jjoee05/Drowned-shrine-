--!nonstrict
-- Shared scaffolding for the night missions. Owner: missions.
-- local Kit = require("./_kit")   return Kit.mission({ id, area, minutes, play = function(M) → result, finish = function(M, why) → result })
-- `play` runs in its own thread. A watchdog stops it when the night ends ("time"), everybody is down ("down"), everybody left ("gone") or it errors ("error") and then
-- asks `finish` for a result from whatever progress M.data holds: a mission can therefore never hang. Everything made through M is cleaned up afterwards.
-- M: ctx data players() up() count() root(p) pos(p) feet(p) isUp(p) nearest(v, onlyUp) → player, dist  speed(p) noise(p) look(p) → dir, fov  aliveTime
--   marker(name) markers(prefix) has(name) ground(v) group(name) show(name, on) prompt(where, opts, fn) solid(cf,size) actor(model, cf, attrs, size, name) enemy = Combat.enemy
--   on(kind, fn(player, payload)) every(dt, fn) spawn(fn) wait(s) waitFor(fn, timeout) goal(step, fallback) bars(list) toast(text, tone) say(speaker, text, o) choice(player, tbl, o)
--   fx sound cue(kind,data) keep(kind,data) cueTo(player,kind,data) ally(who, how) prize = result that finish() falls back on, home(seconds) hold(p, on, cf) push(p, v, t) hurt(p, n, from, o) warp(p, cf) give(mat, n, p) rand(a,b) int(a,b) pick(list) flag(k, v)
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Prompt = require(Shared.Prompt)
local Items = require(Shared.Items)
local Actor = require(Shared.Actor)
local Combat = require("../Combat")
local Lines = require("./_lines")

local Kit = {}
Kit.Combat, Kit.Actor, Kit.Net, Kit.Lines = Combat, Actor, Net, Lines
local M = {}
M.__index = M
local FLAT = Vector3.new(1, 0, 1)
Kit.FLAT = FLAT
local V3 = Vector3.new
function Kit.clamp01(x) return math.clamp(x, 0, 1) end
function Kit.lerp(a, b, k) return a + (b - a) * k end
function Kit.flat(v) return v * FLAT end
function Kit.unit(v, fallback) return if v.Magnitude > 1e-3 then v.Unit else fallback or Vector3.zAxis end
function Kit.face(pos, dir, fallback) -- upright CFrame at pos looking along dir
	local d = Kit.unit(dir * FLAT, fallback)
	return CFrame.lookAt(pos, pos + d)
end
function Kit.angle(a, b) -- signed difference in radians, a → b
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

local current: any = nil
local hooked = false
local function hook()
	if hooked then return end
	hooked = true
	Net.on("MissionInput", function(player, kind, payload)
		local m = current
		if not m or type(kind) ~= "string" or type(payload) ~= "table" then return end
		local fns = m._on[kind]
		if not fns or not table.find(m:players(), player) then return end
		local s = m:sense(player)
		local t = os.clock()
		s.rate = (if t - (s.rateT or 0) > 1 then 0 else s.rate or 0) + 1 -- nobody needs more than 40 inputs a second
		if s.rate == 1 then s.rateT = t end
		if s.rate > 40 then return end
		for _, fn in fns do fn(player, payload) end
	end)
	Combat.onCast:Connect(function(player, origin, dir, charge)
		local m = current
		if not m then return end
		m:sense(player).spike = os.clock()
		for _, fn in m._casts do fn(player, origin, dir, charge) end
	end)
end

function Kit.new(ctx, id)
	local self = setmetatable({ ctx = ctx, id = id, data = {}, flags = ctx.flags or {}, _conns = {}, _threads = {}, _things = {}, _on = {}, _casts = {}, _sense = {}, _held = {}, t0 = os.clock(), _warned = {}, _kept = {}, _seen = {}, Combat = Combat, Actor = Actor }, M)
	self.folder = Instance.new("Folder")
	self.folder.Name = "Mission_" .. id
	self.folder.Parent = workspace
	return self
end
-- ── people ──
function M:players()
	local r = {}
	for _, p in self.ctx.players() do if p.Parent and self:root(p) then table.insert(r, p) end end
	return r
end
function M:root(p)
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") or nil
end
function M:isUp(p) return Combat.isUp(p) end
function M:up()
	local r = {}
	for _, p in self:players() do if self:isUp(p) then table.insert(r, p) end end
	return r
end
function M:count() return math.clamp(#self:players(), 1, 4) end
function M:pos(p) local r = self:root(p) return r and r.Position or Vector3.zero end
function M:feet(p) return self:pos(p) - V3(0, 3, 0) end
function M:nearest(v, all)
	local best, bd = nil, math.huge
	for _, p in all and self:players() or self:up() do
		local d = (self:feet(p) - v).Magnitude
		if d < bd then best, bd = p, d end
	end
	return best, bd
end
function M:sense(p)
	local s = self._sense[p]
	if not s then
		s = { v = 0, pos = self:pos(p), noise = 0, spike = -9 }
		self._sense[p] = s
	end
	return s
end
function M:speed(p) return self:sense(p).v end
-- 0 = silent, .35 = walking softly, 1 = running or casting
function M:noise(p) return self:sense(p).noise end
function M:look(p)
	local s = Combat.shooter(p)
	if s.look and workspace:GetServerTimeNow() - s.lookT < 0.8 then return s.look, s.fov or 80, true end
	local r = self:root(p)
	return r and r.CFrame.LookVector or Vector3.zAxis, 80, false
end
function M:_sample(dt)
	local t = os.clock()
	for _, p in self:players() do
		local s, pos = self:sense(p), self:pos(p)
		local d = (pos - s.pos) * FLAT
		local raw = if d.Magnitude > 30 * math.max(dt, 0.1) + 3 then 0 else d.Magnitude / math.max(dt, 0.02)
		s.pos = pos
		s.v += (raw - s.v) * math.min(1, dt * 7)
		if s.v < 0.15 then s.v = 0 end
		local n = Kit.clamp01(s.v / 17) ^ 1.25
		if t - s.spike < 0.5 then n = 1 end
		s.noise += (n - s.noise) * math.min(1, dt * (if n > s.noise then 9 else 3.5))
	end
end
-- ── places ──
function M:has(name)
	local ok, cf = pcall(self.ctx.marker, name)
	return ok and typeof(cf) == "CFrame"
end
function M:marker(name)
	local ok, cf = pcall(self.ctx.marker, name)
	if ok and typeof(cf) == "CFrame" then return cf end
	if not self._warned[name] then
		self._warned[name] = true
		warn(`[Mission {self.id}] no marker {name}, using a spot near the arrival`)
	end
	local ok2, base = pcall(self.ctx.marker, "Arrive1")
	if not ok2 or typeof(base) ~= "CFrame" then base = self.folder:GetAttribute("Base") or CFrame.new() end
	local h = 0
	for i = 1, #name do h = (h * 31 + string.byte(name, i)) % 997 end
	local a = h / 997 * 2 * math.pi
	return CFrame.new(self:ground(base.Position + V3(math.cos(a) * 30, 0, math.sin(a) * 30)))
end
function M:markers(prefix, max)
	local r = {}
	for i = 1, max or 14 do
		if not self:has(prefix .. i) then break end
		table.insert(r, self:marker(prefix .. i))
	end
	if #r == 0 then r[1] = self:marker(prefix .. 1) end
	return r
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
function M:ground(v, up, down)
	local ig = { workspace:FindFirstChild("Actors"), self.folder }
	for _, p in self.ctx.players() do if p.Character then table.insert(ig, p.Character) end end
	local from = v + V3(0, up or 7, 0)
	for _ = 1, 5 do
		rp.FilterDescendantsInstances = ig
		local hit = workspace:Raycast(from, V3(0, -(down or 40) - (up or 7), 0), rp)
		if not hit then return v end
		if hit.Instance.CanCollide then return hit.Position end
		table.insert(ig, hit.Instance)
	end
	return v
end
function M:group(name) return self.ctx.map and self.ctx.map:FindFirstChild(name, true) or nil end
-- shows or hides a map group (groups the world builder hid at the start carry attributes T and C)
function M:show(name, on)
	local g = if type(name) == "string" then self:group(name) else name
	if not g then return false end
	for _, p in g:GetDescendants() do
		if p:IsA("BasePart") then
			if p:GetAttribute("T") == nil then
				p:SetAttribute("T", p.Transparency)
				p:SetAttribute("C", p.CanCollide)
			end
			p.Transparency = if on then p:GetAttribute("T") else 1
			p.CanCollide = on and p:GetAttribute("C") == true
		elseif p:IsA("Light") or p:IsA("ParticleEmitter") or p:IsA("Beam") or p:IsA("SurfaceGui") then
			p.Enabled = on
		end
	end
	return true
end
-- ── things ──
function M:part(cf, size, name)
	local p = Instance.new("Part")
	p.Name = name or "Spot"
	p.Size = size or V3(1, 1, 1)
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Parent = self.folder
	return p
end
function M:solid(cf, size, name)
	local p = self:part(cf, size, name or "Solid")
	p.CanCollide = true
	p.CanQuery = true
	return p
end
function M:prompt(where, o, fn)
	local part, own = where, false
	if typeof(where) == "CFrame" or typeof(where) == "Vector3" then
		part, own = self:part(if typeof(where) == "CFrame" then where else CFrame.new(where)), true
	end
	local h = { part = part, alive = true }
	h.prompt = Prompt.make(part, o, function(player)
		if not h.alive or self.over or not h.prompt.Enabled then return end
		if not table.find(self:players(), player) or not self:isUp(player) then return end
		if self._held[player] and not o.held then return end
		if o.once then h.enable(false) end
		self:spawn(fn, player)
	end)
	function h.enable(on) if h.alive then h.prompt.Enabled = on end end
	function h.destroy()
		if not h.alive then return end
		h.alive = false
		h.prompt:Destroy()
		if own then part:Destroy() end
	end
	table.insert(self._things, h)
	return h
end
function M:actor(model, cf, attrs, size, name)
	local a = Actor.spawn(model, cf, attrs, size, name)
	table.insert(self._things, { destroy = function() a:Destroy() end })
	return a
end
-- turns an actor smoothly towards a direction and moves it one step; returns the remaining distance
function M:step(a, target, speed, dt, o)
	o = o or {}
	local pos = a.Position
	local d = (target - pos) * FLAT
	local dist = d.Magnitude
	local go = math.min(dist, speed * dt)
	local dir = Kit.unit(d, a.CFrame.LookVector)
	local np = if dist > 0.05 then pos + dir * go else pos
	if o.follow ~= false then
		local s = a:GetAttribute("GroundT")
		if not s or os.clock() - s > 0.25 then
			a:SetAttribute("GroundT", os.clock())
			a:SetAttribute("GroundY", self:ground(np + dir * go * 2).Y)
		end
		local gy = a:GetAttribute("GroundY") or pos.Y
		np = V3(np.X, pos.Y + (gy - pos.Y) * math.min(1, dt * 8), np.Z)
	else
		np = V3(np.X, pos.Y + (target.Y - pos.Y) * math.min(1, if dist > 0.05 then go / dist else 1), np.Z)
	end
	local want = Kit.unit((o.look and (o.look - pos) or d) * FLAT, a.CFrame.LookVector)
	local cur = Kit.unit(a.CFrame.LookVector * FLAT)
	local look = Kit.unit(cur:Lerp(want, math.min(1, dt * (o.turn or 7))), want)
	Actor.move(a, CFrame.lookAt(np, np + look), if go > 0.01 then speed else 0)
	return dist - go
end
function M:anim(a, name) if a:GetAttribute("Anim") ~= name then Actor.anim(a, name) end end
-- ── time ──
function M:spawn(fn, ...)
	local th
	th = task.spawn(function(...)
		local ok, err = pcall(fn, ...)
		if not ok and not self.over then warn(`[Mission {self.id}] {err}`) end
	end, ...)
	if coroutine.status(th) ~= "dead" then table.insert(self._threads, th) end
	return th
end
function M:every(dt, fn)
	return self:spawn(function()
		while not self.over do
			local d = task.wait(dt)
			if self.over or fn(d) == false then return end
		end
	end)
end
function M:wait(s) return task.wait(s) end
function M:waitFor(fn, timeout)
	local t = 0
	while not self.over do
		local v = fn()
		if v then return v end
		t += task.wait(0.1)
		if timeout and t >= timeout then return nil end
	end
	return nil
end
function M:left() local ok, t = pcall(self.ctx.timeLeft) return ok and type(t) == "number" and t or 120 end
function M:on(kind, fn)
	self._on[kind] = self._on[kind] or {}
	table.insert(self._on[kind], fn)
	return function()
		local i = table.find(self._on[kind], fn)
		if i then table.remove(self._on[kind], i) end
	end
end
function M:onCast(fn) table.insert(self._casts, fn) end
-- ── telling the players ──
function M:line(key, vars) return Lines.get(self.id .. "." .. key, vars, self.ctx.rng) end
function M:goal(step, vars) -- objective ribbon: the writer's line for this step, or ours
	self.goalKey = step
	pcall(self.ctx.setObjective, Lines.goal(self.id, step, vars), step)
end
function M:bars(list) pcall(self.ctx.setBars, list or {}) end
function M:toast(key, tone, vars)
	local text = self:line(key, vars)
	if text ~= "" then pcall(self.ctx.toast, text, tone or "info") end
end
function M:say(speaker, key, o)
	o = o or {}
	local text = if o.raw then key else self:line(key, o.vars)
	if text == "" then return end
	local auto = o.auto or math.clamp(#text * 0.055, 2.2, 6.5)
	if self.ctx.say then task.spawn(pcall, self.ctx.say, speaker, text, { actor = o.actor, mood = o.mood, auto = auto })
	else Net.all("Dialogue", { speaker = speaker, text = text, mood = o.mood, actor = o.actor, auto = auto, key = "m" .. os.clock() }) end
	if o.actor and o.anim ~= false then Actor.anim(o.actor, o.anim or "talk") end
	if o.wait then task.wait(auto * o.wait) end
end
-- asks a question; always comes back (default after `timeout`, or when the night ends)
function M:choice(player, tbl, o)
	o = o or {}
	local answer, done = nil, false
	tbl.text = tbl.text or self:line(tbl.key or "", tbl.vars)
	task.spawn(function()
		local ok, r = pcall(self.ctx.choice, player, tbl)
		answer = ok and r or nil
		done = true
	end)
	local t = 0
	while not done and t < (o.timeout or 40) and not self.over do
		t += task.wait(0.1)
		if player and not (player.Parent and self:isUp(player)) then break end
	end
	for _, c in tbl.choices or {} do if c.id == answer then return answer end end
	return o.default or (tbl.choices and tbl.choices[1] and tbl.choices[1].id)
end
function M:fx(name, cf, params) pcall(self.ctx.fx, name, cf, params) end
function M:sound(name, pos, params) pcall(self.ctx.sound, name, pos, params) end
function M:cue(kind, data) for _, p in self.ctx.players() do Net.fire(p, "MissionCue", kind, data or {}) end end
-- like cue, but remembered: somebody who joins (or respawns) halfway gets it too. keep(kind, nil) forgets it
function M:keep(kind, data)
	for i, k in self._kept do if k[1] == kind then table.remove(self._kept, i) break end end
	if data then
		table.insert(self._kept, { kind, data })
		self:cue(kind, data)
	end
end
function M:_newcomers()
	for _, p in self.ctx.players() do
		local c = p.Character
		if c and self._seen[p] ~= c and self:root(p) then
			local late = self._ready
			self._seen[p] = c
			if late then
				self:cueTo(p, "begin", { id = self.id, late = true, area = self.ctx.map and self.ctx.map.Name })
				self:cueTo(p, "combat", { on = Combat.active })
				for _, k in self._kept do self:cueTo(p, k[1], k[2]) end
				if self._held[p] then self:hold(p, false) end
			end
		end
	end
	self._ready = true
end
function M:cueTo(p, kind, data) if p.Parent then Net.fire(p, "MissionCue", kind, data or {}) end end
-- ── doing things to them ──
function M:hold(p, on, cf)
	local r = self:root(p)
	self._held[p] = if on then true else nil
	if r then
		if on and cf then p.Character:PivotTo(cf) end
		r.Anchored = on == true
	end
	p:SetAttribute("Busy", if on then true else nil)
end
function M:isHeld(p) return self._held[p] == true end
function M:push(p, v, t) Combat.push(p, v, t) end
function M:hurt(p, n, from, o) return Combat.hurt(p, n, from, o) end
function M:warp(p, cf)
	local r = self:root(p)
	if r then
		r.Anchored = false
		p.Character:PivotTo(cf + V3(0, 3, 0))
		self:sense(p).pos = cf.Position + V3(0, 3, 0)
		self:cueTo(p, "warp", { look = cf.LookVector })
	end
end
function M:give(mat, n, p) -- into p's bag (four slots); false when it is full
	local ok, r = pcall(self.ctx.give, mat, n or 1, p)
	return ok and r ~= false
end
-- ── dice, memory ──
function M:rand(a, b)
	local r = self.ctx.rng
	local u = if type(r) == "function" then r() elseif r ~= nil then r:NextNumber() else math.random()
	return if a then a + (b - a) * u else u
end
function M:int(a, b) return math.min(b, a + math.floor(self:rand() * (b - a + 1))) end
function M:pick(l) return l[self:int(1, #l)] end
function M:shuffle(l)
	local r = table.clone(l)
	for i = #r, 2, -1 do
		local j = self:int(1, i)
		r[i], r[j] = r[j], r[i]
	end
	return r
end
function M:flag(k, v)
	self.flags[k] = v
	self.newFlags = self.newFlags or {}
	self.newFlags[k] = v
end
-- how a creature will remember us; the finale reads flags.allies
function M:ally(who, how)
	local a = table.clone(self.flags.allies or {})
	a[who] = how
	self:flag("allies", a)
end
-- the last thing every night asks, the same way each time: lines ask, ask_kind, ask_cruel of this night. → "kind" | "cruel" (nobody there: kind), and whoever it was remembers: flags.allies[who] = "kind" | "wronged"
function M:ask(p, who)
	p = if p and p.Parent and self:isUp(p) then p else self:up()[1]
	local c = p and self:choice(p, { speaker = "narrator", key = "ask", auto = 24, choices = { { id = "kind", text = self:line("ask_kind") }, { id = "cruel", text = self:line("ask_cruel") } } }, { timeout = 25, default = "kind" }) or "kind"
	self:ally(who, if c == "cruel" then "wronged" else "kind")
	self.data.how = c
	return c
end
-- how well it went: 0..1 → "bronze" | "silver" | "gold", and everybody sees the card. rows = up to four { text, k = 0..1, n = "3 of 5" }: what they did, never what happened to them
Kit.GRADES = { "bronze", "silver", "gold" }
-- what a silver (one) or a gold (two) brings home besides: a little of the wood that comes NEXT, a step ahead of what the shop has. (It was emberwood on every night: the best wood but one, on the very first.)
local PRIZE = { oak = "birch", wood = "willow", bridge = "yew", glade = "yew", church = "stormpine", cliffs = "emberwood", dragon = "ghostwood" }
Kit.PRIZE = PRIZE
local function extra(grade) return if grade == "gold" then 2 elseif grade == "silver" then 1 else 0 end
function M:grade(rows, less)
	local sum, w = 0, 0
	for _, r in rows do
		local x = r.w or 1
		sum += Kit.clamp01(r.k) * x
		w += x
	end
	local score = Kit.clamp01(sum / math.max(w, 1e-3) - 0.08 * (self.fell or 0) - (less or 0))
	local g = if score >= 0.72 then "gold" elseif score >= 0.42 then "silver" else "bronze"
	local worst = nil
	for _, r in rows do if not worst or r.k < worst.k then worst = r end end
	local list = {}
	for i, r in rows do list[i] = { text = r.text, k = Kit.clamp01(r.k), n = r.n } end
	if (self.fell or 0) > 0 then table.insert(list, { text = "Got up again", k = 0, n = "x " .. self.fell }) end
	self.graded = { grade = g, score = score }
	local prize = Items.materials[PRIZE[self.id] or ""]
	self:cue("grade", { grade = g, red = self.red, rows = list, prize = prize and { name = prize.name, n = extra(g), color = prize.color } or nil, tip = if g ~= "gold" and worst then worst.tip else nil, best = (self.flags.grades or {})[self.id] })
	local all = table.clone(self.flags.grades or {})
	if (table.find(Kit.GRADES, g) or 0) > (table.find(Kit.GRADES, all[self.id] or "") or 0) then
		all[self.id] = g
		self:flag("grades", all)
	end
	return g
end
function M:award(p, title, text)
	self.awards = self.awards or {}
	table.insert(self.awards, { player = p, name = p.Name, title = title, text = text })
end
-- the job is done: point at the lantern, let people pick up what they want, then return
function M:home(seconds)
	self:goal("leave")
	local exit, t = self:marker("Exit").Position, 0
	while t < (seconds or 40) do
		t += task.wait(0.25)
		local far = 0
		for _, p in self:up() do if ((self:pos(p) - exit) * FLAT).Magnitude > 16 then far += 1 end end
		if far == 0 and t > 1 then return end
	end
end
function M:clean()
	self.over = true
	for _, th in self._threads do if coroutine.status(th) == "suspended" then pcall(task.cancel, th) end end
	for _, c in self._conns do c:Disconnect() end
	for _, h in self._things do pcall(h.destroy) end
	for p in self._held do
		local r = self:root(p)
		if r then r.Anchored = false end
	end
	for _, p in self.ctx.players() do
		p:SetAttribute("Busy", nil)
		p:SetAttribute("NoWand", nil)
	end
	pcall(self.ctx.setBars, {})
	self:cue("over", { id = self.id })
	Combat.clear()
	Combat.setActive(false)
	self.folder:Destroy()
end

function Kit.mission(def)
	local mod = { id = def.id, area = def.area, minutes = def.minutes }
	function mod.run(ctx)
		Combat.init()
		hook()
		if current then current:clean() end
		local m = Kit.new(ctx, def.id)
		current = m
		-- A RED MOON: a night you have won before may come back worse, and pay double. Every night's rules read ctx.mercy; under a red moon it is less than none
		if def.area and def.id ~= "finale" and def.id ~= "raid" and ((ctx.flags or {}).redMoon == "now" or (ctx.level or 1) >= 2 and (ctx.mercy or 0) == 0 and m:rand() < 0.34) then
			m.red, ctx.mercy = true, -2
		end
		mod.live = m
		if Kit.setup then Kit.setup(m) end -- a fight in the daytime puts its people in before it starts (server/Visits)
		Combat.setActive(def.combat ~= false, ctx.players)
		m:cue("begin", { id = def.id, area = ctx.map and ctx.map.Name })
		if m.red then
			m:keep("redmoon", {})
			pcall(ctx.toast, "A RED MOON. Everything out here is worse tonight. It pays double.", "bad", "moon")
		end
		m:_newcomers()
		m:every(0.5, function() m:_newcomers() end)
		m:every(0.1, function(dt) m:_sample(dt) end)
		local result, why
		local th = task.spawn(function()
			local ok, r = xpcall(def.play, function(e) return tostring(e) .. "\n" .. debug.traceback() end, m)
			if m.over then return end
			if ok and type(r) == "table" then result = r else
				if not ok then warn(`[Mission {def.id}] {r}`) end
				why = why or (if ok then "time" else "error")
			end
		end)
		local down, gone = 0, 0
		while not result and not why do
			local dt = task.wait(0.2)
			down = if #m:players() > 0 and #m:up() == 0 then down + dt else 0
			gone = if #ctx.players() == 0 then gone + dt else 0
			local ok, ended = pcall(ctx.ended)
			if ok and ended then why = if #ctx.players() == 0 then "gone" elseif down > 0 then "down" else "time" end
			if down > 1.8 and (def.again or (if def.area and def.id ~= "raid" then 2 else -9)) + (if ctx.mercy and ctx.mercy > 0 then 1 else 0) > (m.fell or 0) and m.data.fair ~= false then -- everybody is on the floor: up again, where you fell, and it goes on. It costs you your grade
				m.fell = (m.fell or 0) + 1
				down = 0
				local ok2, pl = pcall(function() return require("../Players") end)
				for _, p in m:players() do
					if ok2 and pl.revive then
						pl.revive(p)
						if pl.heal then pl.heal(p, 20) end
					end
					Combat.shooter(p).mercy = workspace:GetServerTimeNow() + 2.5
				end
				m:cue("again", { n = m.fell })
				if m.data.onAgain then task.spawn(m.data.onAgain) end
			end
			if down > 3 then why = "down" end
			if gone > 1 then why = "gone" end
		end
		if not result then
			m.over = true
			if coroutine.status(th) == "suspended" then pcall(task.cancel, th) end
			local ok, r = true, m.prize
			if not r then ok, r = pcall(def.finish or function() return nil end, m, why) end
			if not ok then warn(`[Mission {def.id}] finish: {r}`) end
			result = ok and type(r) == "table" and r or { success = false }
		end
		result.success = result.success == true
		result.materials = result.materials or {}
		result.flags = result.flags or {}
		for k, v in m.newFlags or {} do result.flags[k] = v end
		result.awards = result.awards or m.awards or {}
		result.why = why or "done"
		if m.red and result.success then
			for id, n in result.materials do result.materials[id] = n * 2 end
			if result.best then result.best = "Under a red moon. " .. result.best end
		end
		if m.graded and result.success then -- worth doing twice
			result.grade = m.graded.grade
			local more, what = extra(result.grade), PRIZE[def.id]
			if more > 0 and what then result.materials[what] = (result.materials[what] or 0) + more end
			if result.best then result.best = string.upper(string.sub(result.grade, 1, 1)) .. string.sub(result.grade, 2) .. ". " .. result.best end
		end
		m:clean()
		if current == m then current = nil end
		return result
	end
	return mod
end
return Kit
