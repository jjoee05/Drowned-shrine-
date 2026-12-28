--!nonstrict
-- Point and press, the half you feel. Owner: night. The other half and the rules: server/Missions/_point. The Falling Oak has its own copy of this feeling; everything after it uses this one.
-- local P = require("./_point")(C, {
--   feel = fn(target | nil, own, color, at, d) what a hit looks like for this job. Your own press calls it on the frame the spell lands, everybody else's when the server says so (d = its data, or nil)
--   sure = fn(d, own) when the server has agreed (d = pt_hit)          pick = fn(target) → bool, or a number that makes it easier or harder to point at
--   ground = fn(eye, dir) → Vector3 | nil   the press may also land on the ground      nothing = fn() a press at nothing      hold = true: keep pressing while the button is down
--   wide = degrees of forgiveness (5)   bolt = false: no spell is seen flying })
-- P.targets[id]   P.at(target) → where it is on this screen   P.target = what is under the dot      P.wand()   P.held = ids I carry   P.posOf[id] = fn → Vector3, for a thing this screen moves by itself
-- P.on = false: the button is somebody else's
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local NightWand = require(Shared.NightWand)
local WandMath = require(Shared.WandMath)
local ClientState = require("../ClientState")
local Me = require("../Feel/Me")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local AMBER, BONE = Color3.fromHex("#ffb04a"), Color3.fromHex("#f3e9d2")
local SPEED = 190
return function(C, o)
	local Draw = C.Draw
	local P: any = { targets = {}, held = {}, posOf = {}, on = true, target = nil }
	local actorsOn = {} -- [id] = the thing this screen flies or carries: {cf, vel, by, fly}
	-- ── the dot ──
	local dot, dotK = nil, 0
	do
		local ok, stage = pcall(function() return C.Ui.stage() end)
		if ok and stage then
			dot = Instance.new("Frame")
			dot.Name, dot.AnchorPoint, dot.Position, dot.Size = "Aim", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(9, 9)
			dot.BackgroundColor3, dot.BackgroundTransparency, dot.BorderSizePixel, dot.ZIndex = BONE, 0.35, 0, 3
			local c = Instance.new("UICorner")
			c.CornerRadius, c.Parent = UDim.new(0.5, 0), dot
			local s = Instance.new("UIStroke")
			s.Color, s.Transparency, s.Thickness = Color3.new(0, 0, 0), 0.6, 1.5
			s.Parent = dot
			dot.Parent = stage
			C:keep(dot)
		end
	end
	-- ── my wand ──
	local seenWand, prof = nil, nil
	function P.wand()
		local i = Me.info()
		local w = i and i.wandId and ClientState.data.wands and ClientState.data.wands[i.wandId] or nil
		if not prof or w ~= seenWand then
			local ok, c = pcall(function() return w and WandMath.combat(w) end)
			seenWand, prof = w, NightWand.of(w, ok and c or nil)
		end
		return prof
	end
	-- ── what there is to point at ──
	function P.at(t)
		local f = P.posOf[t.id]
		local at = f and f()
		if at then return at end
		local a = actorsOn[t.id]
		if a and a.cf then return a.cf.Position + V3(0, t.up, 0) end
		return (if t.actor and t.actor.Parent then t.actor.Position elseif t.at then t.at else V3(0, -1e4, 0)) + V3(0, t.up, 0)
	end
	C:on("pt_list", function(d)
		local seen = {}
		for _, t in d.list do
			seen[t.id] = true
			local old = P.targets[t.id]
			if old then for k in old do if t[k] == nil and k ~= "mem" then old[k] = nil end end for k, v in t do old[k] = v end else
				t.mem = {}
				P.targets[t.id] = t
			end
		end
		for id in P.targets do if not seen[id] then P.targets[id] = nil end end
		if P.listed then P.listed() end
	end)
	local wide = math.rad((o.wide or 5) + (if C.small then 2.5 else 0) + (if C:easy() then 3 else 0))
	local function aim()
		local eye, look = C:eye()
		local me = P.wand()
		local best, bs = nil, math.huge
		for id, t in P.targets do
			if t.on then
				local v = P.at(t) - eye
				local dist = v.Magnitude
				if dist < (t.reach or o.reach or 60) * me.reach and dist > 0.05 then
					local want = if o.pick then o.pick(t) else true
					if want then
						local off = math.acos(math.clamp(v.Unit:Dot(look), -1, 1))
						local size = math.atan2(t.r, dist)
						local k = if type(want) == "number" then want else 1
						if off < size + wide * k then
							local s = math.max(0, off - size) + dist * 0.0004 + (if t == P.target then -0.01 else 0)
							if s < bs then best, bs = t, s end
						end
					end
				end
			end
		end
		return best
	end
	-- ── press ──
	local seq, nextAt, down, bolts, mine = math.random(1, 9e5), 0, false, {}, {}
	local function from()
		local eye, look = C:eye()
		return C.tip and C:tip() or (CFrame.lookAt(eye, eye + look) * CF(0.5, -0.4, -1.4)).Position
	end
	P.tip = from
	local function land(q)
		local t = q.id ~= nil and P.targets[q.id] or nil
		mine[q.seq] = true
		if q.id ~= nil then
			if t and t.on then
				C:send("pt", { id = q.id, seq = q.seq })
				if o.feel then o.feel(t, true, P.wand().color, P.at(t)) end
			end
		else
			C:send("pt", { at = q.to, seq = q.seq })
			if o.feel then o.feel(nil, true, P.wand().color, q.to) end
		end
	end
	local function bolt(color, a, b, done)
		local far = (b - a).Magnitude
		local x = Draw.bolt(Draw.color(color), 0.7)
		table.insert(bolts, { b = x, from = a, to = b, t = 0, time = math.max(0.03, far / SPEED), done = done })
	end
	P.bolt = bolt
	local function press()
		local p = P.wand()
		if not P.on or os.clock() < nextAt then return end
		local t = aim()
		local eye, look = C:eye()
		local ground = if not t and o.ground then o.ground(eye, look) else nil
		if not t and not ground then
			if o.nothing then
				nextAt = os.clock() + 0.25
				o.nothing(eye, look)
			else C:sound("flick", nil, { vol = 0.3 }) end
			return
		end
		seq += 1
		nextAt = os.clock() + 1 / (o.rate or p.rate)
		if t and p.stray > 0 and NightWand.dice(seq) < p.stray then -- a wand of its own mind: something else near the dot
			local other, od = nil, math.rad(28)
			for _, q in P.targets do
				if q ~= t and q.on and q.kind == t.kind then
					local v = P.at(q) - eye
					local a = math.acos(math.clamp(v.Unit:Dot(look), -1, 1))
					if v.Magnitude < (q.reach or o.reach or 60) * p.reach and a < od then other, od = q, a end
				end
			end
			if other then
				t = other
				C:fx("sparkle", CF(P.at(t)), { small = true })
			end
		end
		local to = if t then P.at(t) else ground
		local tip = from()
		C:gesture("cast", math.max(1, p.rate / 1.9))
		C:sound("cast", nil, { pitch = 0.95 + math.random() * 0.12, vol = 0.7 })
		C:fx("cast", CFrame.lookAt(tip, to), { color = p.color, power = 0.1 })
		C:rumble(0.12, 0.25, 0.06)
		if C.taught ~= true then
			C.taught = true
			C:hint(nil)
		end
		local q = { id = t and t.id, to = to, seq = seq }
		if o.bolt == false then land(q) else bolt(p.color, tip, to, function() land(q) end) end
	end
	P.press = press
	C:keep(C:grab({ "Cast" }, function(_, d)
		down = d
		if d then press() end
	end))
	C:frame(function(dt, t)
		P.target = if P.on then aim() else nil
		if down and o.hold and os.clock() >= nextAt then press() end
		if dot then
			dotK += ((if P.target then 1 else 0) - dotK) * math.min(1, dt * 16)
			dot.Size = UDim2.fromOffset(9 + 7 * dotK, 9 + 7 * dotK)
			dot.BackgroundColor3 = BONE:Lerp(AMBER, dotK)
		end
		for i = #bolts, 1, -1 do
			local q = bolts[i]
			q.t += dt
			local k = math.min(1, q.t / q.time)
			q.b.move(q.from:Lerp(q.to, k), q.to - q.from)
			if k >= 1 then
				table.remove(bolts, i)
				q.b.stop()
				if q.done then q.done() end
			end
		end
	end)
	C:keep(function() for _, q in bolts do q.b.stop() end end)
	C:on("pt_hit", function(d)
		local own = d.by == C.uid and mine[d.seq] == true
		mine[d.seq] = nil
		local t = d.id ~= nil and P.targets[d.id] or nil
		if not own then -- a friend: see where it came from
			local a = nil
			for _, q in game:GetService("Players"):GetPlayers() do
				if q.UserId == d.by and q.Character and q.Character:FindFirstChild("HumanoidRootPart") then a = q.Character.HumanoidRootPart.Position + V3(0, 0.8, 0) end
			end
			local go = function() if o.feel then o.feel(t, false, d.color, if t then P.at(t) else d.at, d) end end
			if a and o.bolt ~= false then bolt(d.color, a, d.at, go) else go() end
		end
		if o.sure then o.sure(d, own, t) end
	end)
	C:on("pt_no", function(d) mine[d.seq] = nil end)

	-- ── things in the air ──
	local function arc(a, b, k, up) return a:Lerp(b, k) + V3(0, math.sin(k * math.pi) * up, 0) end
	local function take(id)
		local a = actorsOn[id]
		local t = P.targets[id]
		if not a then
			a = { cf = t and t.actor and t.actor.CFrame or CF(0, 0, 0), vel = Vector3.zero }
			actorsOn[id] = a
			if t and t.actor then
				C:drive(t.actor, function() return a.cf end)
				a.actor = t.actor
			end
		end
		return a
	end
	P.things = actorsOn
	local function letGo(id)
		local i = table.find(P.held, id)
		if i then table.remove(P.held, i) end
	end
	C:on("pt_lift", function(d)
		if not P.targets[d.id] then return end
		local a = take(d.id)
		if a.actor and not a.by and not a.fly then a.cf = a.actor.CFrame end
		a.by, a.fly, a.rest, a.steady, a.vel = d.by, nil, nil, d.steady or 0.5, Vector3.zero
		C:fx("glowrune", CF(a.cf.Position), { color = d.color or "#ffb45e", size = 0.6 })
		C:sound("charge_full", a.cf.Position, { vol = 0.4, pitch = 0.9 })
		if d.by == C.uid then
			table.insert(P.held, d.id)
			C:rumble(0.2, 0.3, 0.1)
		end
		if P.lifted then P.lifted(d.id, d.by == C.uid) end
	end)
	C:on("pt_free", function(d)
		local a = actorsOn[d.id]
		letGo(d.id)
		if a then a.by, a.fly, a.rest = nil, nil, d.to end
	end)
	C:on("pt_fly", function(d)
		if not P.targets[d.id] then return end
		local own = table.find(P.held, d.id) ~= nil
		local a = take(d.id)
		letGo(d.id)
		a.by, a.rest = nil, nil
		a.fly = { from = if own then a.cf else d.from, to = d.to, t0 = d.t0, time = d.time, up = d.up, follow = d.follow }
	end)
	C:frame(function(dt, t)
		dt = math.min(dt, 0.05)
		local eye, look = C:eye()
		local right = look:Cross(Vector3.yAxis)
		right = if right.Magnitude > 0.01 then right.Unit else Vector3.xAxis
		for id, a in actorsOn do
			if a.fly then
				local f = a.fly
				local k = math.clamp((t - f.t0) / f.time, 0, 1)
				local e = k * k * (3 - 2 * k)
				a.cf = CF(arc(f.from.Position, f.to.Position, e, f.up)) * f.from.Rotation:Lerp(f.to.Rotation, e)
				if k >= 1 then
					a.fly, a.rest = nil, f.to
					if f.follow then a.by = -1 end
					if P.landed then P.landed(id, f.to) end
				end
			elseif a.by == C.uid then
				local n, k = #P.held, table.find(P.held, id) or 1
				local want = eye + look * (o.hang or 5) + right * (if n > 1 then (k - (n + 1) / 2) * 1.7 else 0) + V3(0, (o.low or -0.7) + math.sin(t * 2.1 + k) * 0.12, 0)
				local floor = Draw.ground(V3(want.X, eye.Y, want.Z), 1, 14).Y + 0.5
				want = V3(want.X, math.max(want.Y, floor), want.Z)
				a.vel += ((want - a.cf.Position) * 80 - a.vel * 13) * dt
				local at = a.cf.Position + a.vel * dt
				if (want - at).Magnitude > 12 then at, a.vel = want, Vector3.zero end
				local wild = 1 - (a.steady or 0.5)
				a.cf = CFrame.lookAt(at, at + look * FLAT + V3(0, 1e-3, 0)) * CFrame.Angles(math.sin(t * 1.7 + k) * 0.1 + wild * 0.2 * math.sin(t * 5.3 + k * 2), math.sin(t * 1.1 + k) * 0.12, math.clamp(-a.vel:Dot(right) * 0.03, -0.5, 0.5))
			elseif a.by then
				if a.actor and a.actor.Parent then a.cf = a.cf:Lerp(a.actor.CFrame, math.min(1, dt * 12)) end
			elseif a.rest then a.cf = a.rest end
		end
	end)
	return P
end
