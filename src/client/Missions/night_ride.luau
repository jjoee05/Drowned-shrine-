--!nonstrict
-- THE RIDE, on the player's own screen. Owner: nights. Started by Missions/oak when the tree cracks:  require("./night_ride")(C, d, { wand = fn, hands = fn }) → { news = fn(d) }
-- Sums: shared/night_ride. What stands along the road: shared/night_ride_dress. Referee: server/Missions/oak.
--   the stick leans the log, Jump hops it, Cast blasts whatever lies in its way (it finds its own target: one thumb for each). Nothing else.
--   the rider whose machine steers ("host") runs the sums himself and tells the server; everybody else follows what they hear, smoothed.
--   the road is built a few pieces ahead out of a pool of parts and taken up again behind.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local Ride = require(Shared.night_ride)
local Dress = require(Shared.night_ride_dress)
local NightWand = require(Shared.NightWand)
local Rig = require(Shared.Rig)
local Actor = require(Shared.Actor)
local Ids = require(Shared.gen.AssetIds)
local Moon = require("./_moon")
local ClientState = require("../ClientState")
local V3, CF, ANG, FLAT = Vector3.new, CFrame.new, CFrame.Angles, Vector3.new(1, 0, 1)
local UP = Vector3.yAxis
local AMBER = Color3.fromHex("#ffb04a")
local function sib(name)
	local ok, m = pcall(require, "../" .. name)
	return ok and type(m) == "table" and m or nil
end
local Camera, Controls, Atmosphere, Audio = nil, nil, nil, nil
local SEATS = { -7.2, -3.6, 0, 3.6 } -- along the log, from the nose
local TOP = 4.65 -- its back, above the ground it slides on
return function(C, plan, own)
	Camera, Controls, Atmosphere, Audio = Camera or require("../Camera"), Controls or require("../Controls"), Atmosphere or sib("Atmosphere"), Audio or sib("Audio")
	local Draw = C.Draw
	local lay = Ride.layout(plan.seed, plan.n, plan.origin, plan.a0)
	local st = Ride.new(lay)
	local meshes = RS:FindFirstChild("Meshes")
	local small = C.small
	local rng = math.random
	local mode = "wait" -- wait | fly up | ride | off (the cliff) | pond | home
	local host = plan.host == C.uid
	local folder = Instance.new("Folder")
	folder.Name = "Ride"
	folder.Parent = C.folder

	-- ── things made of pieces, kept for next time ──
	local pool, hexes = {}, {}
	local function hex(s)
		hexes[s] = hexes[s] or Color3.fromHex(s)
		return hexes[s]
	end
	local FAR = CF(0, -3000, 0)
	local function take(model)
		local l = pool[model]
		local h = l and table.remove(l)
		if h then return h end
		local d = Rig.def(model)
		h = { model = model, parts = {}, rel = {}, size = {}, cfs = {}, m = Instance.new("Model") }
		h.m.Name = "Prop_" .. model
		for _, pc in d and d.pieces or {} do
			if not pc.group then
				local p = Rig.makePart(model, pc, hex(pc.color), 1, meshes)
				table.insert(h.parts, p)
				table.insert(h.rel, V3(pc.pos[1], pc.pos[2], pc.pos[3]))
				table.insert(h.size, p.Size)
				p.CFrame = FAR
				p.Parent = h.m
			end
		end
		h.m.Parent = folder
		return h
	end
	local function move(h, cf)
		h.cf = cf
		for i, r in h.rel do h.cfs[i] = cf * CF(r * h.k) end
		if #h.parts > 0 then workspace:BulkMoveTo(h.parts, h.cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	end
	local function put(e)
		local h = take(e.model)
		local k = if type(e.scale) == "number" then V3(e.scale, e.scale, e.scale) else e.scale
		if h.k ~= k then
			for i, p in h.parts do p.Size = h.size[i] * k end
			h.k = k
		end
		for _, p in h.parts do p.LocalTransparencyModifier = 0 end
		if e.lamp and not h.lamp then
			local l = Instance.new("PointLight")
			l.Name, l.Color, l.Range, l.Brightness, l.Shadows = "RideLamp", hex(Dress.LAMP.color), Dress.LAMP.r, Dress.LAMP.b, false
			for _, p in h.parts do if p.Name == "flame" then l.Parent = p end end
			if not l.Parent and h.parts[1] then l.Parent = h.parts[1] end
			h.lamp = l
		end
		if e.model == "night_acorn" and not h.halo and h.parts[1] and Ids.images and Ids.images.fx_glow then -- the light it gives to the mist round it
			local g = Instance.new("BillboardGui")
			g.Name, g.LightInfluence, g.MaxDistance, g.Size = "fx_glow", 0, 260, UDim2.fromScale(7.5, 7.5)
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency, im.Size, im.Image = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. string.format("%.0f", Ids.images.fx_glow)
			im.ImageColor3, im.ImageTransparency = hex("#ffa848"), 0.35
			im.Parent, g.Parent = g, h.parts[1]
			h.halo = im
		end
		move(h, e.cf)
		return h
	end
	local function free(h)
		if not h or h.freed then return end
		move(h, FAR)
		pool[h.model] = pool[h.model] or {}
		table.insert(pool[h.model], h)
	end

	-- ── the road, a few pieces ahead ──
	local AHEAD, RATE = if small then 2 else 3, if small then 4 else 9
	local built, jobs, props = {}, {}, {} -- [piece] = handles; props[thing] = handle
	local want = 0
	local function order(i)
		if built[i] or not lay.pieces[i] then return end
		local b = { list = {} }
		built[i] = b
		for _, e in Dress.piece(Ride, lay, i, small) do
			if e.ground then table.insert(b.list, put(e)) else table.insert(jobs, { b, e }) end -- the ground at once, the rest as it comes
		end
		for _, t in lay.things do
			if t.s >= (i - 1) * Ride.L and t.s < i * Ride.L and not st.gone[t.i] then table.insert(jobs, { b, Dress.thing(Ride, lay, t), t }) end
		end
	end
	local function drop(i)
		local b = built[i]
		if not b then return end
		built[i] = nil
		b.dead = true
		for _, h in b.list do free(h) end
		for t, h in props do
			if t.s < i * Ride.L then
				free(h)
				props[t] = nil
			end
		end
	end
	local function lay_(n) -- n things a frame
		while n > 0 and #jobs > 0 do
			local j = table.remove(jobs, 1)
			if not j[1].dead then
				local t = j[3]
				if not t then table.insert(j[1].list, put(j[2])) elseif not st.gone[t.i] then
					local h = put(j[2])
					props[t] = h
					if t.falls then t.up = 1 end
				end
				n -= 1
			end
		end
	end
	local function road(s)
		local i = math.floor(s / Ride.L) + 1
		if i == want then return end
		want = i
		for k in built do if k < i - 1 then drop(k) end end
		for k = math.max(1, i - 1), i + AHEAD do order(k) end
	end
	for k = 1, AHEAD + 1 do order(k) end

	-- ── the log itself ──
	local log, lamp, nose, segs, ends = nil, nil, nil, {}, {}
	local lens = Ride.LENGTHS
	local function build()
		log = put({ model = "night_log", cf = FAR, scale = 1 })
		for _, p in log.parts do
			local a, n = string.match(p.Name, "^(%a+)(%d)$")
			if a == "seg" then segs[tonumber(n)] = p elseif a == "end" then ends[tonumber(n)] = p end
		end
		lamp = put({ model = "lantern_hang", cf = FAR, scale = 0.62, lamp = true })
		local p = C:part({ Size = V3(0.2, 0.2, 0.2), Transparency = 1 })
		nose = { p = p }
		for i, q in { { "SpotLight", 60, 3.4, 96, not small }, { "PointLight", 15, 1.7 } } do
			local l = Instance.new(q[1])
			l.Color, l.Range, l.Brightness = if i == 1 then Color3.fromHex("#ffb45e") else AMBER, q[2], q[3]
			if q[4] then l.Angle, l.Face = q[4], Enum.NormalId.Front end
			l.Shadows = q[5] == true
			l.Parent = p
			nose[i] = l
		end
	end
	build()
	local logCF, pose = FAR, { pitch = 0, roll = 0, yaw = 0, y = 0, v = 0 }
	local function pieceShown(n, on)
		for _, p in { segs[n], ends[n] } do p.LocalTransparencyModifier = if on then 0 else 1 end
		if n <= 2 then for _, p in log.parts do if p.Name == "twigs" or p.Name == "leaves" and n == 1 then p.LocalTransparencyModifier = if on then 0 else 1 end end end
	end

	-- ── bits in the air ──
	local flying = {}
	local MAX = if small then 16 else 46
	local function fling(e, v, w, life)
		while #flying >= MAX do free(table.remove(flying, 1).h) end
		local h = if e.parts then e else put(e)
		table.insert(flying, { h = h, v = v, w = w, t = 0, life = life or 1.8 })
		return h
	end
	local function rnd(k) return V3(rng() - 0.5, rng() - 0.5, rng() - 0.5) * 2 * k end
	local function burst(at, n, model, hard, sc, wide)
		local f = logCF.LookVector * FLAT
		for _ = 1, if small then math.ceil(n / 2) else n do
			local side = rnd(1)
			fling({ model = model, cf = CF(at + V3(side.X * (wide or 1.5), side.Y * 1.5 + 0.5, side.Z * 1.5)) * ANG(rng() * 6, rng() * 6, rng() * 6), scale = sc * (0.6 + rng() * 0.7) }, f * (pose.v * (0.7 + rng() * 0.5)) * hard + side * V3(16, 0, 9) + UP * (12 + rng() * 17), rnd(9))
		end
	end

	-- ── sound that goes on ──
	local loops = {}
	local function loop(name, o)
		local h = C:sound(name, nil, o)
		if h then
			loops[name] = h
			C:keep(function() pcall(h.stop, h, 0.4) end)
		end
		return h
	end
	local function set(name, vol, pitch) local h = loops[name] if h and h.set then pcall(h.set, h, { vol = vol, pitch = pitch }) end end

	-- ── the sky for it ──
	local moon
	local skyMade = false
	local function night()
		if skyMade then return end
		skyMade = true
		if Atmosphere and Atmosphere.set then
			Atmosphere.set("Area_ride", 4)
			C:keep(function() Atmosphere.set(nil, 1.5) end)
		end
		require("./_heaven")(C)
	end
	moon = Moon(C)
	local moonDir = (V3(math.sin(plan.a0 + 0.16), 0.17, -math.cos(plan.a0 + 0.16))).Unit
	local function moonAt(eye, dir, far)
		local at = eye + dir * far
		moon.at(at, 20)
	end

	-- ── who sits where ──
	local ids = plan.order
	local function seat(i) -- the shorter the log, the closer they stand
		local tail = 13 - 5.2 * (Ride.LENGTHS - lens)
		return math.min(SEATS[i] or 0, tail - 1.6 - (math.min(#ids, 4) - i) * 1.5)
	end
	local thrown = {} -- [uid] = {from, t0}
	local ups = {} -- [uid] = height of their own little hop
	local function bodies(t)
		for i, id in ids do
			local p = nil
			for _, q in game:GetService("Players"):GetPlayers() do if q.UserId == id then p = q end end
			local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r then
				local up = ups[id]
				local lift = 0
				if up then
					local k = (t - up) / 0.55
					if k >= 1 then ups[id] = nil else lift = math.sin(k * math.pi) * 1.4 end
				end
				local to = logCF * CF(0, TOP + 3 + lift, seat(i))
				to = CFrame.lookAt(to.Position, to.Position + logCF.LookVector * FLAT)
				local q = thrown[id]
				if not q then
					q = { from = r.Position, spin = (rng() - 0.5) * 2 }
					thrown[id] = q
				end
				local k = math.clamp((t - plan.t0 - i * 0.07) / 1.45, 0, 1)
				if k < 1 then -- the ground throws you up, and you come down on it
					local at = q.from:Lerp(to.Position, k * k * (2 - k)) + UP * math.sin(k * math.pi) * 21
					to = CF(at) * to.Rotation * ANG(0, 0, if id == C.uid then 0 else math.sin(k * math.pi) * q.spin * 3)
				end
				if id == C.uid then
					C.seatK = k
					local b = C.balance
					if b then to = to * CF(b.x, b.y, 0) end
				end
				r.CFrame = to
			end
		end
	end

	-- ── what happens to things ──
	local S_at = nil -- where the stump is (below)
	local combo, comboT = 0, 0
	local riders = {} -- sheep who got on
	local function where(t)
		local h = props[t]
		return h and h.cf.Position or (Ride.at(lay, t.s, t.x))
	end
	local function clear(t)
		local h = props[t]
		props[t] = nil
		return h
	end
	local function got(t)
		local h = clear(t)
		local at = h and h.cf.Position or where(t)
		if h then free(h) end
		local now = os.clock()
		combo = if now - comboT < 1.3 then math.min(combo + 1, 24) else 0
		comboT = now
		C:sound("coin", nil, { pitch = 0.9 * 2 ^ (({ 0, 2, 4, 7, 9 })[combo % 5 + 1] / 12 + combo // 5), vol = 0.45, vary = 0 })
		C:fx("sparkle", CF(at), { small = true, color = "#ffc860" })
		if nose then nose.flash = 1 end
	end
	local function smash(t)
		local h = clear(t)
		local at = where(t)
		if h then at = h.cf.Position end
		C:sound("wood_crack", at, { pitch = 1 + rng() * 0.3 })
		C:shake(0.16, 0.2)
		C:rumble(0.5, 0.4, 0.1)
		if t.kind == "door" then
			if h then free(h) end
			C:sound("tree_crash", at, { pitch = 1.2 })
			C:sound("crack", at, { pitch = 0.7 })
			C:shake(0.6, 0.6)
			C:rumble(1, 1, 0.3)
			burst(at + V3(0, 6, 0), 20, "night_plank", 0.9, 1.1, 12)
			C:fx("dust", CF(at), { size = 4 })
			C:sound("crow", at, { vol = 0.9 })
			return
		end
		burst(at + V3(0, 1.4, 0), if t.kind == "hurdle" then 5 elseif t.kind == "sack" then 0 else 6, "night_plank", 1, 0.42)
		if h then
			if t.kind == "sack" then
				fling(h, logCF.LookVector * FLAT * pose.v * 1.1 + V3((rng() - 0.5) * 20, 26, 0), rnd(8), 2.4) -- off it goes, feathers everywhere
				C:fx("feathers", CF(at + V3(0, 2, 0)), { n = if small then 8 else 18 })
				C:sound("whoosh", at, { pitch = 0.8 })
			else free(h) end
		end
		C:fx("dust", CF(at), { small = true })
	end
	local function crash(t)
		local h = clear(t)
		local at = where(t)
		if h then at = h.cf.Position end
		C:sound("slam", nil, { vol = 1 })
		C:sound("tree_split", at, { vol = 0.8, pitch = 1.1 })
		C:shake(0.95, 0.8)
		C:rumble(1, 0.8, 0.35)
		if Camera.kick then Camera.kick(-5, (rng() - 0.5) * 6, (rng() - 0.5) * 14) end
		if Camera.punchFov then Camera.punchFov(-9) end
		C:fx("dust", CF(at), { size = 3 })
		burst(at + V3(0, 2, 0), 7, "night_shard", 0.8, 1.6)
		combo = 0
		if not h then return end
		if t.kind == "rock" then
			burst(at, 4, "rock_real_a", 0.5, 0.7)
			free(h)
		elseif t.kind == "pine" then
			t.fell = { h = h, k = 0, side = if st.x > t.x then -1 else 1, cf = h.cf }
			props[t] = h
		else
			free(h)
			burst(at + V3(0, 1, 0), 9, "night_plank", 0.8, 0.8, 9)
		end
	end
	local function blasted(t, color)
		local h = clear(t)
		local at = where(t)
		if h then at = h.cf.Position end
		if t.kind == "trunk" then
			local _, _, right = Ride.at(lay, t.s, 0)
			local near = Ride.at(lay, t.s, st.x)
			at = near + V3(0, 1.5, 0)
			if h then free(h) end
			for _, e in { -1, 1 } do -- the two halves swing away
				fling({ model = "log_real", cf = CFrame.fromMatrix((Ride.at(lay, t.s, e * 12)) + V3(0, -0.4, 0), right, UP), scale = V3(1.6, 1.05, 1.05) }, right * e * 17 + V3(0, 15, 0) + logCF.LookVector * FLAT * 16, V3(0, e * 2.6, e * 1.4), 2.6)
			end
			C:sound("tree_split", at, { vol = 0.9, pitch = 1.15 })
		elseif t.kind == "pine" then
			if h then
				t.fell = { h = h, k = 0, side = if t.x >= st.x then 1 else -1, cf = h.cf }
				props[t] = h
			end
			C:sound("tree_split", at, { vol = 0.7, pitch = 1.35 })
		elseif t.kind == "rock" then
			if h then free(h) end
			burst(at, 7, "rock_real_a", 0.35, 0.8)
			C:sound("explode", at, { vol = 0.8, pitch = 1.1 })
		else
			props[t] = h
			smash(t)
		end
		C:fx("castHit", CF(at), { color = color or "#ffd58a", power = 0.9 })
		C:fx("dust", CF(at), { size = 1.6 })
		burst(at, if t.kind == "rock" then 0 else 7, "night_shard", 0.4, 1.4)
	end
	local function aboard(t)
		local h = clear(t)
		C:sound("troll_voice", nil, { pitch = 2.3, vol = 0.8 })
		C:sound("chop", nil, { pitch = 0.6, vol = 0.6 })
		C:fx("sparkle", CF(where(t)), { color = "#fff2d8" })
		table.insert(riders, { h = h or put({ model = "night_sheep", cf = FAR, scale = 1 }), from = h and h.cf.Position or where(t), t = 0, n = #riders + 1 })
	end
	local function gone(i, why, color)
		if st.gone[i] and not props[lay.things[i]] then
			st.gone[i] = true
			return
		end
		st.gone[i] = true
		local t = lay.things[i]
		if why == "got" then got(t) elseif why == "smash" then smash(t) elseif why == "crash" then crash(t) elseif why == "sheep" then aboard(t) else blasted(t, color) end
	end
	local function lost(n, wipe, bite) -- a length breaks off the tail (or the stump spits one out again, and it comes back)
		while lens < n do
			local k = Ride.LENGTHS - lens
			lens += 1
			local b = put({ model = "night_billet", cf = FAR, scale = 1.9 })
			local from, e = S_at and S_at() or logCF, 0
			local stop
			stop = C:frame(function(dt)
				e = math.min(1, e + dt / 0.75)
				local to = logCF * CF(0, 2.4, 13 - 5.2 * (k - 0.5)) * ANG(0, math.pi / 2, 0)
				move(b, CF(from.Position:Lerp(to.Position, e) + UP * math.sin(e * math.pi) * 14) * to.Rotation * ANG((1 - e) * 9, 0, 0))
				if e >= 1 then
					stop()
					free(b)
					if lens >= Ride.LENGTHS - k + 1 then pieceShown(k, true) end
					C:sound("chop", nil, { pitch = 0.5 })
					C:sound("levelup", nil, { vol = 0.5 })
					C:fx("ringPulse", logCF, { size = 1.2 })
					C:shake(0.25, 0.25)
					C:rumble(0.6, 0.4, 0.15)
				end
			end)
		end
		while lens > n and lens > 1 do
			local k = Ride.LENGTHS - lens + 1
			local seg = segs[k]
			pieceShown(k, false)
			local at = seg.CFrame
			lens -= 1
			for _ = 1, 2 do burst(at.Position, 3, "night_shard", 0.6, 1.8) end
			fling({ model = "night_billet", cf = at * ANG(0, math.pi / 2, 0), scale = 1.9 }, logCF.LookVector * FLAT * pose.v * 0.55 + V3((rng() - 0.5) * 20, 22, 0), rnd(5), 2.4)
			C:sound("wood_crack", nil, { pitch = 0.75 })
			C:sound("tree_crash", at.Position, { vol = 0.6, pitch = 1.3 })
		end
		if wipe then
			mode = "wipe"
			st.wipe, st.safe = 2.6, 3
			C:sound("tree_crash", nil, { vol = 1 })
			C:sound("sting_wrong", nil, { vol = 0.4 })
			C:shake(1, 1.4)
			C:rumble(1, 1, 0.8)
			if Camera.kick then Camera.kick(-18, 0, 40) end
			for _ = 1, 4 do C:fx("leafburst", logCF * CF(rnd(5)), { size = 4 }) end
			C:after(2.6, function() if mode == "wipe" then mode = "ride" end end)
		end
	end

	-- ── the stump ──
	local S = { rig = nil, n = 0, state = nil, t = 0, cf = nil, ph = 0, hurt = 0 }
	do
		S.rig = Rig.new("night_stump", { scale = 1 }, folder, meshes)
		if S.rig then
			S.rig:apply(FAR)
			C:keep(function() S.rig:destroy() end)
			local e = S.rig:pieces("eyes")[1]
			if e then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex("#ff9a3a"), 18, 2.2, false
				l.Parent = e
				S.eyes = l
			end
		end
	end
	S_at = function() return S.cf end
	local function legs(speed, wild, dt)
		S.ph += dt * speed
		for i = 1, 8 do
			local a = (i - 0.5) / 8 * 2 * math.pi
			local out, side = V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a))
			local p = S.ph + (i % 2) * math.pi + i * 0.35
			local lift, swing = math.max(0, math.sin(p)), math.cos(p)
			S.rig.pose["Hip" .. i] = CFrame.fromAxisAngle(UP, swing * 0.32 * wild) * CFrame.fromAxisAngle(side, -(0.1 + lift * 0.62) * wild)
			S.rig.pose["Knee" .. i] = CFrame.fromAxisAngle(side, (lift * 0.7 - 0.1) * wild)
		end
		S.rig.pose.Body = CF(0, math.abs(math.sin(S.ph)) * 0.5 * wild, 0) * ANG(math.sin(S.ph * 2) * 0.05 * wild, 0, math.sin(S.ph) * 0.09 * wild)
	end
	local function roar(at, k) C:sound("tree_groan", at, { pitch = 1.5 * (k or 1), vol = 1 }) C:sound("wight_screech", at, { pitch = 0.62 * (k or 1), vol = 0.9 }) end
	local function stumpStep(dt, t)
		if not S.rig then return end
		if S.state == nil then return end
		S.hurt = math.max(0, S.hurt - dt * 4)
		local e = lay.stump[S.n]
		local eye = logCF.Position
		if S.state == "gone" then
			S.t += dt
			if S.t > 1.9 then
				S.state = nil
				S.rig:apply(FAR)
				return
			end
			S.v -= V3(0, 60 * dt, 0)
			S.cf = CF(S.v * dt) * S.cf * ANG(dt * 7, dt * 2, dt * 5 * S.side)
			legs(26, 1.2, dt)
			S.rig:apply(S.cf)
			return
		end
		local m, off, x, k, n = Ride.stumpAt(e, st.s)
		if not m or m == "face" and k >= 1 then
			if S.state == "comes" and m == "face" then
				S.state, S.t, S.side = "gone", 0, 1
				S.v = logCF.LookVector * FLAT * pose.v * 0.6 + V3(0, 26, 0)
			end
			return
		end
		local at, f, right = Ride.at(lay, st.s + off, x)
		local face = f
		local up = 0
		if m == "leap" then
			up = math.sin(k * math.pi) * 13
			face = (f * math.cos(k * math.pi) + right * math.sin(k * math.pi)).Unit
		elseif m == "face" then
			face = -f
			up = math.max(0, math.sin(t * 5)) * 1.1
			if k > 0.8 then up = math.sin((k - 0.8) / 0.2 * math.pi) * 6 end
		elseif m == "ram" then
			local lean = math.clamp((e.side * 17 - x) / 11.5 * e.side, 0, 1)
			face = (f - right * e.side * (0.25 + lean * 0.9)).Unit
			up = lean * 1.5
		elseif m == "behind" then
			face = (f - right * e.side * 0.2 * k).Unit
		end
		local cf = CFrame.lookAt(at + UP * up, at + UP * up + face)
		S.cf = if S.cf and (S.cf.Position - at).Magnitude < 60 then S.cf:Lerp(cf, math.min(1, dt * 14)) else cf
		legs(if m == "face" then 21 else 25, if m == "leap" then 0.5 else 1, dt)
		if S.hurt > 0 then S.rig.pose.Body = (S.rig.pose.Body or CF()) * ANG(S.hurt * 0.24, 0, math.sin(t * 60) * 0.12 * S.hurt) end
		S.rig:apply(S.cf)
		if S.eyes then S.eyes.Brightness = 2 + 1.2 * math.sin(t * 9) + S.hurt * 5 end
		-- its feet, and its temper
		S.step = (S.step or 0) - dt
		if S.step < 0 then
			S.step = 0.13
			C:sound("hoof", S.cf.Position, { pitch = 0.6, vol = 0.8, rolloff = 90 })
			C:fx("dust", CF(at), { small = true })
			if (at - eye).Magnitude < 26 then C:shake(0.1, 0.1) end
		end
		if S.part ~= m .. (n or 0) then
			S.part = m .. (n or 0)
			S.hitN = nil
			if m == "behind" then
				C:sound("tree_groan", at, { pitch = 0.8, vol = 1 })
				C:shake(0.3, 0.9)
				C:rumble(0.6, 0.2, 0.6)
			elseif m == "ram" then roar(at, 1.1) elseif m == "leap" then C:sound("whoosh", at, { pitch = 0.6 }) elseif m == "face" then
				roar(at, 0.9)
				C:shake(0.4, 0.8)
				if not C.taughtStump then
					C.taughtStump = true
					C:hint("Cast", "Blast it!")
					C:after(3.5, function() C:hint(nil) end)
				end
			end
		end
		if m == "ram" and k > 0.52 and k < 0.7 and S.hitN ~= S.part and mode == "ride" then
			if math.abs(st.x - x) < 9.5 and (not st.air or st.y - Ride.ground(lay, st.s, st.x) < 3) then
				S.hitN = S.part
				if host then st.vx -= e.side * 30 end
				C:sound("slam", at, { vol = 0.9, pitch = 1.2 })
				C:shake(0.55, 0.4)
				C:rumble(0.9, 0.7, 0.2)
				if Camera.kick then Camera.kick(0, 0, -e.side * 9) end
				burst(at + V3(0, 3, 0), 5, "night_shard", 0.8, 1.2)
			end
		end
	end

	-- ── what my wand is for ──
	local prof, bw = nil, nil
	local function wand()
		local p = own.wand()
		if p ~= bw then
			bw = p
			prof = table.clone(p)
			prof.force = math.clamp((p.bite - 9) / 24, 0, 1) -- as NightWand.of
		end
		return prof
	end
	local mark = Instance.new("Highlight")
	mark.FillTransparency, mark.OutlineTransparency, mark.OutlineColor, mark.FillColor, mark.Enabled = 0.86, 0.15, AMBER, AMBER, false
	pcall(function() mark.DepthMode = Enum.HighlightDepthMode.Occluded end)
	mark.Parent = folder
	local bolts, nextAt, casting, mineHp = {}, 0, false, {}
	local function open() -- the stump, while it can be struck
		if S.state ~= "comes" or not S.cf then return false end
		local m, _, _, k = Ride.stumpAt(lay.stump[S.n], st.s)
		return m == "face" and k < 0.97
	end
	local function target()
		local _, reach = Ride.blast(wand())
		local t = Ride.aim(st, lay, reach)
		if open() and not (t and Ride.KIND[t.kind].hurts and t.s - st.s < 38) then return "stump" end
		return t
	end
	local function cast()
		if mode ~= "ride" or os.clock() < nextAt then return end
		local w = wand()
		local dmg, _, gap = Ride.blast(w)
		nextAt = os.clock() + gap
		C:gesture("cast", math.max(1, w.rate / 1.9))
		C:sound("cast", nil, { pitch = 0.95 + rng() * 0.12, vol = 0.7 })
		local t = target()
		local eye, look = C:eye()
		local tip = C:tip() or eye + look
		local b = Draw.bolt(Draw.color(w.color), 1)
		C:fx("cast", CFrame.lookAt(tip, tip + look), { color = w.color, power = 0.1 })
		table.insert(bolts, { b = b, k = 0, from = CF(), t = t, dmg = dmg, w = w, far = if t then nil else 70 })
	end
	local function hopNow()
		if mode ~= "ride" then return end
		if host then
			if Ride.hop(st, 1, wand().trick == "light") then C.hopT = os.clock() else return end
		end
		ups[C.uid] = C:now()
		C:send("hop", {})
		C:sound("whoosh", nil, { pitch = 1.1, vol = 0.6 })
		C:sound("creak", nil, { pitch = 1.2, vol = 0.6 })
		C:rumble(0.3, 0.5, 0.08)
		if Camera.punchFov then Camera.punchFov(3) end
	end
	local release = nil
	local function grab()
		own.hands()
		release = C:grab({ "Cast", "Jump" }, function(action, d)
			if action == "Cast" then
				casting = d
				if d then cast() end
			elseif d then hopNow() end
		end)
		C:keep(release)
	end

	-- ── the news ──
	local net = nil -- the last word on where the log is, for those who only ride along
	C:on("log", function(d)
		if d.own and host then -- I had gone quiet: carry on from where it got to
			if d.s > st.s + 4 or math.abs(d.x - st.x) > 6 then st.s, st.x, st.vx, st.v, st.y, st.vy, st.air = d.s, d.x, d.vx, d.v, d.y, d.vy, d.a == true end
			return
		end
		if not host then net = { d = d, t = os.clock() } end
	end)
	C:on("ride_gone", function(d)
		local t = lay.things[d.i]
		if t and (not st.gone[d.i] or props[t] and not t.fell) then gone(d.i, d.why, nil) end
	end)
	C:on("ride_hit", function(d)
		local t = lay.things[d.i]
		if t and d.by ~= C.uid then C:fx("castHit", CF(where(t) + V3(0, 1.5, 0)), { color = "#ffd58a", power = 0.4 }) end
	end)
	C:on("ride_len", function(d) lost(d.n, d.wipe, d.bite) end)
	C:on("ride_up", function(d) if d.by ~= C.uid then ups[d.by] = C:now() end end)
	local mates = { k = 0, n = 0 }
	C:on("ride_lean", function(d) mates = d end)
	C:on("ride_hop", function() -- a friend jumped: together with mine it goes higher
		if not host then return end
		if C.hopT and os.clock() - C.hopT < 0.35 and st.air then
			st.vy += 8
			C:sound("levelup", nil, { vol = 0.4, pitch = 1.3 })
			C:fx("ringPulse", logCF, { size = 1.5 })
		else Ride.hop(st, 1) end
		C.hopT = os.clock()
	end)
	C:on("ride_stump", function(d)
		if d.what == "comes" then
			S.n, S.state, S.part, S.cf = d.n, "comes", nil, nil
			return
		end
		if d.n ~= S.n or not S.cf then return end
		local at = S.cf.Position + V3(0, 5, 0)
		if d.what == "hit" or d.what == "beaten" then
			S.hurt = 1
			if d.by ~= C.uid then C:fx("castHit", CF(at), { color = "#ffd58a", power = 0.6 }) end
			burst(at, 3, "night_shard", 0.9, 1)
		end
		if d.what == "beaten" then -- head over heels, over yours
			S.state, S.t, S.side = "gone", 0, if rng() < 0.5 then -1 else 1
			S.v = logCF.LookVector * FLAT * pose.v * 0.35 + logCF.RightVector * S.side * 13 + V3(0, 34, 0)
			C:sound("wight_screech", at, { pitch = 1.1 })
			C:sound("explode", at, { vol = 0.7 })
			C:sound("sting_legend", nil, { vol = 0.35 })
			C:shake(0.5, 0.5)
			C:rumble(0.8, 0.8, 0.25)
			C:fx("leafburst", CF(at), { size = 3 })
			C:fx("embers", CF(at), { size = 1.4 })
		elseif d.what == "fed" then
			S.state, S.t, S.side = "gone", 0.6, 1
			S.v = logCF.LookVector * FLAT * pose.v * 0.7 + V3(0, 22, 0)
			roar(at, 1.3)
			C:sound("crack", nil, { pitch = 0.6 })
			C:shake(0.8, 0.6)
			C:rumble(1, 0.7, 0.3)
			if Camera.kick then Camera.kick(-8, 0, 10) end
		end
	end)

	-- ── every frame, before the eye is placed ──
	local lastA, sendT, events, sprayT, windT, landed = plan.a0, 0, {}, 0, 0, 0
	-- leaning is the one thing that is asked of you all the way down, and nobody had ever shown it (2 Jan): a knob that goes from side to side until you have done it yourself, both ways
	local lesson = { t = 0, l = false, r = false, over = ((((ClientState.data.flags or {}).missions or {}).oak or {}).n or 0) > 0 }
	local function teach(dt, steer)
		if lesson.over then return end
		lesson.t += dt
		if lesson.t < 1.1 then return end
		if not lesson.ui then
			lesson.ui = C.Ui and C.Ui.lean and C.Ui.lean()
			if not lesson.ui then lesson.over = true return end
			C:keep(lesson.ui.destroy)
		end
		if steer < -0.45 then lesson.l = true elseif steer > 0.45 then lesson.r = true end
		if math.abs(steer) > 0.12 then lesson.own = true end
		lesson.ui.at(if lesson.own then steer else math.sin(lesson.t * 2.6))
		if lesson.l and lesson.r and lesson.t > 3 or lesson.t > 14 then
			lesson.over = true
			lesson.ui.destroy()
		end
	end
	local function drive(dt)
		local ax = Controls.axis and Controls.axis("Move")
		local steer = if ax then ax.X else 0
		if C.pilot then steer = C.pilot(st, lay) or steer end -- tests
		teach(dt, steer)
		if host then
			local s2 = if mates.n > 0 then (steer + mates.k) / (1 + mates.n) * 1.25 else steer
			local out, n = {}, math.max(1, math.ceil(dt * 90))
			for _ = 1, n do Ride.step(st, lay, s2, dt / n, out) end
			for _, e in out do
				local what, i = e[1], e[2]
				if what == "land" then
					landed = math.clamp(i / 40, 0, 1)
					table.insert(events, { "land" })
				elseif what == "scrape" then
					C:sound("wood_crack", nil, { pitch = 1.4, vol = 0.4 })
					C:rumble(0.3, 0.6, 0.12)
				elseif what == "home" then table.insert(events, { "home", 0 }) elseif what ~= "air" then
					table.insert(events, { what, i })
					st.gone[i] = nil
					gone(i, what)
				end
			end
			sendT += dt
			if sendT > 1 / 15 or #out > 0 then
				sendT = 0
				C:send("drive", { s = st.s, x = st.x, vx = st.vx, v = st.v, y = st.y, vy = st.vy, a = st.air, w = st.wipe, ev = events })
				events = {}
			end
		else
			sendT += dt
			if sendT > 0.1 and math.abs(steer - (C.sentLean or 9)) > 0.04 then
				sendT, C.sentLean = 0, steer
				C:send("lean", { k = math.clamp(steer, -1, 1) })
			end
			if net then
				local d, age = net.d, math.min(0.4, os.clock() - net.t)
				local s, x = d.s + d.v * age, d.x + d.vx * age
				local wasAir = st.air
				st.v, st.vx, st.vy, st.air = d.v, d.vx, d.vy - (if d.a then Ride.G * age else 0), d.a == true
				local k = 1 - math.exp(-dt * 12)
				st.s += st.v * dt
				st.s += (s - st.s) * (if math.abs(s - st.s) > 25 then 1 else k)
				st.x += (x - st.x) * k
				local g = Ride.ground(lay, st.s, st.x)
				st.y = if d.a then math.max(g, d.y + d.vy * age - Ride.G * age * age / 2) else g
				if wasAir and not st.air then landed = 0.6 end
			end
			while st.next <= #lay.things and lay.things[st.next].s < st.s + Ride.FRONT do st.next += 1 end
		end
	end
	local knock, press = 0, { y = 0, v = 0 }
	local me_ = { y = 0, vy = 0, x = 0, vx = 0 } -- the body on top: knees, and a balance that is always a little late
	local function placeLog(dt)
		local at, f, right, a = Ride.at(lay, st.s, st.x)
		at = V3(at.X, st.y, at.Z)
		local slope = (Ride.ground(lay, math.min(st.s + 9, lay.total - 1), st.x) - Ride.ground(lay, math.max(1, st.s - 9), st.x)) / 18
		if slope < -1 or slope > 0.6 then slope = pose.pitch end -- over the edge of the ravine
		local bank = (Ride.bank(st.x + 1) - Ride.bank(st.x - 1)) / 2
		local ks = 1 - math.exp(-dt * 11)
		pose.v += (st.v - pose.v) * ks
		pose.pitch += ((if st.air then math.clamp(st.vy / math.max(st.v, 20) * 0.75, -0.5, 0.5) else slope) - pose.pitch) * (1 - math.exp(-dt * (if st.air then 3.5 else 7 + 7 * math.min(1, (os.clock() - (C.downT or 0)) / 0.5))))
		pose.roll += (bank * (if st.air then 0.3 else 0.8) + st.vx * 0.006 - pose.roll) * ks
		pose.yaw += (math.clamp(st.vx / math.max(st.v, 25) * 0.55, -0.5, 0.5) - pose.yaw) * ks
		-- the ground comes up through the wood: long swells and short knocks that belong to THIS bit of hill, not a tremble
		local k = if st.air then 0 else math.min(1, st.v / 50)
		knock += (k - knock) * (1 - math.exp(-dt * 9))
		local up = (0.11 * math.noise(st.s * 0.11, 1.5) + 0.05 * math.noise(st.s * 0.47, 7.5)) * knock
		-- and it lands with its own weight: down into the leaves, up again, and still
		press.v += (-press.y * 210 - press.v * 15) * dt
		press.y = math.clamp(press.y + press.v * dt, -0.7, 0.3)
		local rock = 0.03 * math.noise(st.s * 0.06, 3.5) * knock
		logCF = CF(at + V3(0, up + press.y, 0)) * ANG(0, -a - pose.yaw, 0) * ANG(math.atan(pose.pitch) + 0.012 * math.noise(st.s * 0.2, 5.5) * knock, 0, 0) * ANG(0, 0, pose.roll + rock)
		return a
	end
	local function pre(dt)
		if C.over then return end
		dt = math.min(dt, 0.1)
		local t = C:now()
		if mode == "off" or mode == "home" then return end
		local a
		if t >= plan.t0 or C.late then
			if mode == "wait" then
				mode = "ride"
				lastA = plan.a0
				grab()
				night()
				loop("amb_wind", { loop = true, vol = 0.1, group = "SFX" })
				loop("amb_river", { loop = true, vol = 0.1, group = "SFX" })
				C:sound("tree_groan", nil, { pitch = 0.7 })
				C:sound("whoosh", nil, { pitch = 0.7 })
				C:rumble(1, 0.8, 0.4)
				C:shake(0.8, 1)
				if Camera.kick then Camera.kick(10, 0, 6) end
				if Audio and Audio.music then
					pcall(Audio.music, "dragon", 1.5)
					C:keep(function() pcall(Audio.music, nil, 1.5) end)
				end
			end
			local was, fell = st.air, st.vy
			drive(dt)
			if was and not st.air then
				local hard = math.clamp((-fell - 6) / 34, 0, 1)
				C.downT = os.clock()
				press.v -= 3 + 9 * hard
				me_.vy -= 4 + 11 * hard
			elseif st.air and not was then me_.vy += 2 + math.clamp(st.vy * 0.12, 0, 3) end
			a = placeLog(dt)
			do
				local d = math.min(dt, 0.05)
				me_.vy += (-me_.y * 95 - me_.vy * 11 + (if st.air then 16 else 0)) * d
				me_.y = math.clamp(me_.y + me_.vy * d, -1.25, 0.45)
				me_.vx += ((-st.vx * 0.022 - me_.x) * 60 - me_.vx * 8) * d
				me_.x = math.clamp(me_.x + me_.vx * d, -0.7, 0.7)
				C.balance = me_
			end
			-- the view goes round with the road, and drifts back to it when nobody is looking about
			local turn = lastA - a
			lastA = a
			if Camera.turn and Camera.mode == "play" and type(Camera.yaw) == "number" then
				local off = (-a - Camera.yaw + math.pi) % (2 * math.pi) - math.pi
				local pull = if C.seatK and C.seatK < 1 then 3.5 else 1.1
				Camera.turn(turn + off * math.min(1, dt * pull), (-0.25 + math.atan(pose.pitch) * 0.55 - Camera.pitch) * math.min(1, dt * pull))
			end
			if was ~= st.air and st.air and st.vy > 6 then C:sound("whoosh", nil, { pitch = 0.75, vol = 0.8 }) end
			bodies(t)
		else
			a = placeLog(dt)
		end
		move(log, logCF)
		-- the lantern swings late behind everything the log does
		local sw = C.swing or { x = 0, z = 0, vx = 0, vz = 0 }
		C.swing = sw
		local gx, gz = -pose.roll * 1.2 - st.vx * 0.02, (if st.air then st.vy * 0.012 else 0) - pose.pitch
		sw.vx += ((gx - sw.x) * 38 - sw.vx * 2.6) * dt
		sw.vz += ((gz - sw.z) * 38 - sw.vz * 2.6) * dt
		sw.x, sw.z = math.clamp(sw.x + sw.vx * dt, -1.1, 1.1), math.clamp(sw.z + sw.vz * dt, -1.1, 1.1)
		move(lamp, logCF * CF(-4.2, 6.5, -12.1) * ANG(sw.z, 0, sw.x))
		nose.p.CFrame = logCF * CF(0, 2.6, -15.2) * ANG(-0.05, 0, 0)
		nose.flash = math.max(0, (nose.flash or 0) - dt * 4)
		nose[2].Brightness = 1.7 + 0.25 * math.sin(t * 11) + nose.flash * 2.2
		moonAt(logCF.Position + V3(0, 9, 0), moonDir, 200)
	end
	RunService:BindToRenderStep("NightRide", Enum.RenderPriority.Camera.Value - 1, function(dt)
		local ok, err = pcall(pre, dt)
		if not ok and C.preWarned ~= err then
			C.preWarned = err
			warn("[NightRide] " .. tostring(err))
		end
	end)
	C:keep(function() RunService:UnbindFromRenderStep("NightRide") end)

	-- ── every frame, after it ──
	local film -- the leap at the end
	local headR = 0
	C:frame(function(dt, t)
		dt = math.min(dt, 0.1)
		road(st.s)
		lay_(if mode == "wait" then RATE + 5 else RATE)
		-- what flies falls
		for i = #flying, 1, -1 do
			local q = flying[i]
			q.t += dt
			q.v -= V3(0, 58 * dt, 0)
			local turn = q.w.Magnitude * dt
			move(q.h, CF(q.h.cf.Position + q.v * dt) * (if turn > 1e-4 then CFrame.fromAxisAngle(q.w.Unit, turn) else CF()) * q.h.cf.Rotation)
			if q.t > q.life then
				free(q.h)
				table.remove(flying, i)
			end
		end
		if mode == "home" or mode == "off" then return end
		-- golden acorns turn; trees that were struck go over; trees that are going to fall, fall
		for tg, h in props do
			if tg.kind == "acorn" then
				if tg.s - st.s < 110 then
					local a = t * 2.4 + tg.i * 0.5
					h.at = h.cf0 == tg and h.at or h.cf.Position
					h.cf0 = tg
					move(h, CF(h.at + V3(0, 0.28 * math.sin(t * 2.1 + tg.i), 0)) * ANG(0.12 * math.sin(a * 0.7), a, 0.2))
					if h.halo then h.halo.ImageTransparency = 0.4 - 0.18 * math.sin(t * 5 + tg.i * 1.7) end
				end
			elseif tg.fell then
				local q = tg.fell
				q.k = math.min(1, q.k + dt * (0.5 + q.k * 3))
				local ang = q.k * q.k * 1.5
				local _, _, right = Ride.at(lay, tg.s, tg.x)
				move(h, CF(q.cf.Position) * CFrame.fromAxisAngle(UP:Cross(right * q.side), ang) * q.cf.Rotation)
				if q.k >= 1 then
					tg.fell = nil
					C:sound("tree_crash", h.cf.Position, { vol = 0.6 })
				end
			elseif tg.falls and tg.up > 0 then
				local far = tg.s - st.s
				if far < 150 then
					if not tg.heard then
						tg.heard = true
						C:sound("tree_split", h.cf.Position, { vol = 1, rolloff = 200 })
					end
					local u = math.clamp((far - 78) / 72, 0, 1)
					tg.home = tg.home or h.cf
					tg.up = u
					move(h, tg.home * CF(-21, 0, 0) * ANG(0, 0, (u ^ 0.6) * 1.35) * CF(21, 0, 0))
					if u <= 0 then
						C:sound("tree_crash", h.cf.Position, { vol = 0.9, rolloff = 200 })
						C:shake(0.3, 0.4)
						C:fx("dust", h.cf, { size = 4 })
					end
				end
			end
		end
		-- the sheep: a jump, and then it simply stands there
		for _, q in riders do
			q.t += dt
			local z = 13 - 5.2 * (Ride.LENGTHS - lens) - 0.6 - q.n * 0.4
			local to = logCF * CF(if q.n == 1 then 0.3 else -0.4, TOP - 0.1 + math.abs(math.sin(q.t * 7)) * 0.12, z - (q.n - 1) * 3) * ANG(0, math.sin(q.t * 0.7) * 0.5, 0)
			local k = math.min(1, q.t / 0.55)
			move(q.h, if k < 1 then CF(q.from:Lerp(to.Position, k) + UP * math.sin(k * math.pi) * 5) * ANG(k * 6.28, 0, 0) * to.Rotation else to)
			if rng() < dt * 0.12 then C:sound("troll_voice", nil, { pitch = 2.3 + rng() * 0.3, vol = 0.45 }) end
		end
		stumpStep(dt, t)
		-- spells find what they were meant for
		for i = #bolts, 1, -1 do
			local q = bolts[i]
			local e, l = C:eye()
			local from = C:tip() or e + l
			q.start = q.start or from
			local to
			if q.t == "stump" then to = if S.cf then S.cf.Position + V3(0, 5, 0) else from + l * 50 elseif q.t then
				to = where(q.t) + V3(0, if q.t.kind == "pine" then 5 else 1.5, 0)
				if q.t.kind == "trunk" then to = (Ride.at(lay, q.t.s, st.x)) + V3(0, 1.4, 0) end
			else to = q.aim or from + l * 80 q.aim = to end
			local far = (to - from).Magnitude
			q.k += dt * 210 / math.max(20, far)
			local at = from:Lerp(to, math.min(1, q.k))
			q.b.move(at, to - from)
			if q.k >= 1 then
				table.remove(bolts, i)
				q.b.stop()
				if q.t == "stump" then
					if open() then
						C:send("blast", { stump = S.n })
						S.hurt = 1
						C:sound("bolt_wood", to)
						C:sound("wight_grumble", to, { pitch = 0.8 })
						C:fx("castHit", CF(to), { color = q.w.color, power = 0.7 })
						C:rumble(0.3, 0.5, 0.08)
						C:shake(0.12, 0.15)
					end
				elseif q.t and not st.gone[q.t.i] then
					C:send("blast", { i = q.t.i })
					mineHp[q.t.i] = (mineHp[q.t.i] or Ride.KIND[q.t.kind].hp) - q.dmg
					C:rumble(0.3, 0.5, 0.08)
					if mineHp[q.t.i] <= 0 then
						C:shake(0.2, 0.25)
						gone(q.t.i, "blast", q.w.color)
					else
						C:sound("bolt_wood", to)
						C:fx("castHit", CF(to), { color = q.w.color, power = 0.5 })
						burst(to, 3, "night_shard", 0.3, 1)
					end
				end
			end
		end
		if casting then cast() end
		if mode ~= "ride" and mode ~= "wipe" then return end
		-- what it would strike has a thin edge of light
		local tg = target()
		local m = if tg == "stump" then S.rig.model elseif tg and props[tg] then props[tg].m else nil
		if mark.Adornee ~= m then mark.Adornee = m end
		mark.Enabled = m ~= nil
		if tg and tg ~= "stump" and not C.taughtCast and Ride.KIND[tg.kind].hurts then
			C.taughtCast = true
			C:hint("Cast", "Blast it!")
			C:after(2.4, function() C:hint(nil) end)
		end
		if not C.taughtHop then
			for i = st.next, math.min(#lay.things, st.next + 14) do
				local q = lay.things[i]
				if q.kind == "trunk" and q.s - st.s < 95 and C.taughtCast then
					C.taughtHop = true
					C:hint("Jump", "Hop it!")
					C:after(2.2, function() C:hint(nil) end)
					break
				end
			end
		end
		-- speed: the eye opens, the wind rises, leaves and mud go by
		local k = math.clamp((st.v - 30) / 48, 0, 1)
		if Camera.setFov then Camera.setFov("ride", 5 + 15 * k + (if st.air then 3 else 0)) end
		set("amb_wind", 0.25 + 0.75 * k, 0.9 + 0.5 * k)
		set("amb_river", if st.air then 0.02 else 0.15 + 0.5 * k, 0.5 + 0.25 * k)
		sprayT -= dt
		if sprayT < 0 and not st.air and st.v > 20 then
			sprayT = if small then 0.24 else 0.11
			local side = if st.vx > 0 then -1 else 1
			C:fx("leafburst", logCF * CF(side * 3, 0.4, -9 + rng() * 6), { small = true, size = 0.8 + math.abs(st.vx) * 0.04 })
			if math.abs(st.vx) > 14 then C:fx("dust", logCF * CF(side * 3.4, 0.3, 2), { size = 1 }) end
		end
		if landed > 0 then
			C:shake(0.2 + landed * 0.6, 0.45)
			C:rumble(landed, landed * 0.6, 0.2)
			C:sound("slam", nil, { vol = 0.35 + 0.6 * landed, pitch = 1.05 })
			C:fx("dust", logCF, { size = 1.5 + 3 * landed })
			C:fx("leafburst", logCF * CF(0, 0, -8), { size = 2 + 2 * landed })
			if Camera.kick then Camera.kick(-3 - 7 * landed, 0, 0) end
			landed = 0
		end
		-- the eye leans with the log
		local cam = workspace.CurrentCamera
		if cam and Camera.mode == "play" then
			local r = pose.roll * 0.45 + st.vx * 0.002
			if mode == "wipe" then r += math.sin(math.min(1, (2.6 - st.wipe) / 1.1) * math.pi * 2) * 0.35 end
			-- the head: it drops and nods when the knees give, rights itself against the lean, and is never quite still
			local b = C.balance or { x = 0, y = 0 }
			headR += (r - headR) * (1 - math.exp(-dt * 7))
			cam.CFrame *= ANG(0.075 * b.y + 0.008 * math.noise(t * 0.9, 2.5) + 0.01 * math.noise(st.s * 0.16, 8.5), 0.007 * math.noise(t * 0.7, 6.5), -headR + 0.09 * b.x)
		end
	end)

	-- ── off the edge, across the moon, into the pond ──
	C:on("ride_fly", function(d)
		if mode == "home" or film then return end
		if C.late and not C.seatK then return end
		mode = "off"
		mark.Enabled = false
		if release then release() end
		C:hint(nil)
		if Camera.setFov then Camera.setFov("ride", nil) end
		for i in built do if i < #lay.pieces - 1 then drop(i) end end
		if S.rig then S.state = nil end
		local lip, f, right = Ride.at(lay, lay.total - 0.5, 0)
		local x0 = math.clamp(d.x or 0, -10, 10)
		local a = math.atan2(f.X, -f.Z)
		local DEEP = 50 + 0.5
		local water = lip.Y - 50
		local shine = require("./_moonwater")(C)
		local frame = CFrame.fromMatrix(V3(lip.X, water, lip.Z), right, UP) -- under the lip, forward = -Z
		S.pond = frame
		local function onPond(at) return frame:PointToObjectSpace(at).Z > -307 end
		local list = { put({ model = "night_pond", cf = frame, scale = 1 }), put({ model = "night_jetty", cf = frame * CF(9, 0.3, -300), scale = 1 }) }
		local pond = C:part({ Size = V3(230, 0.2, 330), CFrame = frame * CF(0, -0.1, -172), Material = Enum.Material.Glass, Color = Color3.fromHex("#0c131c"), Transparency = 0.12, Reflectance = 0.32 })
		pond.Parent = folder
		local r = Ride.dice(plan.seed + 9)
		local function shore(model, x, z, s, y, o)
			o = o or {}
			-- nothing tall between you and the moon when you come up for air
			if y > 1 and z < -265 and math.abs(x - 0.6 * (-z - 245)) < 30 then return end
			o.model, o.cf, o.scale = model, frame * CF(x, y, z) * ANG(0, o.yaw or r(0, 6.28), 0), s
			table.insert(list, put(o))
		end
		for i = 1, if small then 16 else 34 do
			local side = if i % 2 == 0 then 1 else -1
			local z = -r(40, 330)
			shore(({ "pine_mid", "birch_mid", "pine_far", "oak_mid" })[1 + math.floor(r() * 3.99)], side * (66 + 48 * math.min(1, -z / 200) + r(8, 60)), z, r(0.9, 1.5), 1.5)
		end
		for i = 1, if small then 6 else 14 do shore(if i % (if small then 3 else 2) == 0 then "pine_mid" else "pine_far", -90 + i * (if small then 28 else 13), if i % 2 == 0 then -r(340, 356) else -r(366, 392), r(1, 1.5), 3) end -- the near row in full, the far-away kind only behind it
		for i = 1, if small then 6 else 14 do shore("reeds_real", (if i % 2 == 0 then 1 else -1) * r(14, 80), -r(306, 316), r(1, 1.6), -0.6) end
		-- the mill lights, and the cart waiting at the end of the boards
		local cart = frame * CF(9, 2.2, -327) * ANG(0, math.pi, 0)
		table.insert(list, put({ model = "cart_tiny", cf = cart, scale = 1.15 }))
		table.insert(list, put({ model = "cart_wheel_a", cf = cart * CF(3.0, 1.35, 0), scale = 1.15 }))
		table.insert(list, put({ model = "cart_wheel_b", cf = cart * CF(-3.0, 1.35, 0) * ANG(0, math.pi, 0), scale = 1.15 }))
		table.insert(list, put({ model = "lantern_hang", cf = cart * CF(-2, 7.95, -1.35), scale = 0.7, lamp = true }))
		for _, q in { { 3.9, -291 }, { 14.2, -306 }, { -16, -318 }, { 34, -322 } } do
			table.insert(list, put({ model = "night_pole", cf = frame * CF(q[1], if q[2] > -310 then 0.4 else 1.6, q[2]), scale = 1 }))
			table.insert(list, put({ model = "lantern_hang", cf = frame * CF(q[1] + 2.35, (if q[2] > -310 then 0.4 else 1.6) + 8.1, q[2]), scale = 0.8, lamp = true }))
		end
		-- the flight: time runs slow at the top
		local T0 = d.t0
		local LAND, REACH = 4.3, 205
		local function flight(u) -- u 0..1
			local z = 2 + REACH * u
			local y = 50 + 30 * u - 80 * u * u
			return frame * CF(x0 * (1 - u), y, -z) * ANG(0.32 - 0.95 * u, 0, math.sin(u * 5) * 0.12)
		end
		local function clock(t) -- real seconds → along the flight
			local k = math.clamp(t / LAND, 0, 1)
			return k + 0.115 * math.sin(k * 2 * math.pi)
		end
		local mine = nil
		do -- the only time you see yourself
			local me = game:GetService("Players").LocalPlayer
			local attrs = {}
			for _, n in { "Look", "Coat", "Seed" } do attrs[n] = me:GetAttribute(n) end
			attrs.Anim = "laugh"
			local ok, p = pcall(Actor.spawn, me:GetAttribute("Model") or "apprentice", logCF, attrs)
			if ok then
				mine = p
				C:keep(p)
			end
		end
		local function all(cf)
			logCF = cf
			move(log, cf)
			move(lamp, cf * CF(-4.2, 6.5, -12.1) * ANG(math.sin(os.clock() * 3) * 0.3, 0, 0))
			nose.p.CFrame = cf * CF(0, 2.6, -15.2)
			for i, id in ids do
				for _, p in game:GetService("Players"):GetPlayers() do
					local hrp = p.UserId == id and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if hrp then hrp.CFrame = cf * CF(0, TOP + 3, seat(i)) end
				end
				if id == C.uid and mine then mine.CFrame = cf * CF(0, TOP, seat(i)) end
			end
			for _, q in riders do move(q.h, cf * CF(if q.n == 1 then 0.3 else -0.4, TOP - 0.1, 13 - 5.2 * (Ride.LENGTHS - lens) - 1 - q.n * 0.4 - (q.n - 1) * 3)) end
		end
		C:sound("whoosh", nil, { pitch = 0.5, vol = 1 })
		C:sound("sting_legend", nil, { vol = 0.6 })
		set("amb_river", 0, 1)
		set("amb_wind", 0.5, 0.7)
		local handle = nil
		local side = -1
		local stumpCF = nil
		if Camera.cutscene then
			handle = Camera.cutscene(function()
				local t = C:now() - T0
				if t < LAND - 0.75 then -- from the side: the log, everybody on it, and the moon
					local u = clock(t)
					local at = flight(u).Position
					local cam = frame * CF(side * (44 - 6 * u), 50 + 10 - 16 * u, -(26 + REACH * u * 0.93))
					return CFrame.lookAt(cam.Position, at + V3(0, 3.5, 0)), 40
				end
				local k = math.clamp((t - LAND) / 5, 0, 1)
				k = k * k * (3 - 2 * k)
				local cam = frame * CF(-26 + 13 * k, 7 + 2 * k, -(236 + 31 * k)) -- low over the water, as it comes in
				return CFrame.lookAt(cam.Position, logCF.Position:Lerp((frame * CF(5, 3, -318)).Position, math.clamp((t - LAND - 1.6) / 2, 0, 1)) + V3(0, 3, 0)), 62
			end, { hold = true, blend = 0.01, sway = 0.6 })
			C:keep(function() if handle then handle.stop() end end)
		end
		mode = "home"
		for i = 1, 5 do pieceShown(i, i > Ride.LENGTHS - lens) end
		local splashed, wet, piled, rise = false, 0, 0, 0
		film = C:frame(function(dt)
			local t = C:now() - T0
			lay_(RATE + 8)
			local cam = workspace.CurrentCamera
			if t < LAND then
				local u = clock(t)
				all(flight(u))
				if cam then -- the moon stands exactly behind them at the top of it
					local dir = (flight(0.42).Position + V3(0, 8.5, 0) - (frame * CF(side * 41, 53, -(26 + REACH * 0.39))).Position).Unit
					if t < LAND - 0.75 then moonAt(cam.CFrame.Position, dir, 210) else
						local to = (frame.LookVector + V3(0, 0.3, 0) + frame.RightVector * 0.5).Unit
						moonAt(cam.CFrame.Position, to, 200)
						shine(t, true, to, water, onPond)
					end
				end
				if S.rig then -- and somebody else jumped
					local q = clock(t - 0.55)
					local s = frame * CF(-6 * side * 0 + 7, 50 + 34 * q - 104 * q * q, 12 - 150 * q) * ANG(-q * 3, 0, q * 5)
					if t > 0.55 and s.Position.Y > water - 6 then
						legs(24, 1.3, dt)
						S.rig:apply(s)
						if not S.yell then
							S.yell = true
							roar(s.Position, 1.2)
						end
						if s.Position.Y < water + 1 and not S.wet then
							S.wet = true
							C:sound("splash", s.Position, { pitch = 0.6, rolloff = 200 })
							for i = 1, 3 do C:fx("splash", CF(s.Position.X, water, s.Position.Z), { size = 3 + i }) end
						end
					else S.rig:apply(FAR) end
				end
				return
			end
			-- down
			local q = t - LAND
			local far = REACH + 2 + 58 * (1 - math.exp(-q * 1.15))
			local bob = math.sin(q * 5) * 1.6 * math.exp(-q * 1.3)
			all(frame * CF(4.5 * math.min(1, q / 2), -2.6 + bob * 0.5 - 1.6 * math.exp(-q * 6), -far) * ANG(0.05 * bob - 0.35 * math.exp(-q * 5), 0, 0.05 * math.sin(q * 3.1) * math.exp(-q * 0.7)))
			if cam then
				local to = (frame.LookVector + V3(0, 0.26, 0) + frame.RightVector * 0.62).Unit
				moonAt(cam.CFrame.Position, to, 200)
				shine(t, true, to, water, onPond)
			end
			if not splashed then
				splashed = true
				local at = (frame * CF(0, 0, -REACH)).Position
				C:sound("splash", nil, { vol = 1, pitch = 0.6 })
				C:sound("slam", nil, { vol = 0.9 })
				C:shake(1, 1)
				C:rumble(1, 1, 0.6)
				for i = -2, 2 do C:fx("splash", CF(at + right * i * 4), { size = 7 - math.abs(i) }) end
				set("amb_wind", 0.05, 0.8)
			end
			wet -= dt
			if wet < 0 and q < 2.4 then
				wet = 0.07
				for _, e in { -1, 1 } do C:fx("splash", logCF * CF(e * 3, 2.6, -10 + rng() * 8), { size = 3.4 * math.exp(-q) }) end
			end
			-- length by length it goes up onto the cart
			local want_ = math.min(lens, math.floor((q - 2.4) / 0.42))
			while piled < want_ do
				piled += 1
				local b = put({ model = if piled == 5 then "night_billet_heart" else "night_billet", cf = FAR, scale = 1.1 })
				local slot = ({ { 0, 3.15, -0.7 }, { 0.1, 3.15, 0.75 }, { -0.05, 3.75, 0.05 }, { 0.1, 4.35, -0.5 }, { 0, 4.45, 0.6 } })[piled]
				local from, to, n = logCF * CF(0, 4, -4 + piled * 2), cart * CF(slot[1], slot[2], slot[3]), piled
				local k = 0
				local stop
				stop = C:frame(function(d2)
					k = math.min(1, k + d2 / 0.7)
					local e = k * k * (3 - 2 * k)
					move(b, CF(from.Position:Lerp(to.Position, e) + UP * math.sin(e * math.pi) * 9) * from.Rotation:Lerp(to.Rotation, e))
					if k >= 1 then
						stop()
						C:sound("chop", to.Position, { pitch = 0.6 + n * 0.09, rolloff = 120 })
						C:sound("coin", nil, { pitch = 0.8 * 2 ^ (({ 0, 4, 7, 12, 16 })[n] / 12), vol = 0.5, vary = 0 })
						C:fx("sparkle", to, { color = "#ffc860" })
						C:rumble(0.4, 0.3, 0.08)
						if n == Ride.LENGTHS then
							C:sound("sting_legend", nil, { vol = 0.6 })
							C:fx("confetti", to, {})
						end
					end
				end)
			end
			-- and up comes the stump, dripping, and sits down
			if S.rig and q > 4.4 then
				rise = math.min(1, rise + dt * 0.7)
				local e = rise * rise * (3 - 2 * rise)
				local s = frame * CF(-17, -11 + 7.6 * e + math.sin(q * 1.6) * 0.12, -298) * ANG(0, math.rad(186), 0)
				if S.how == "cruel" then s *= CF(0, -9 * math.min(1, (C:now() - S.howT) / 3) ^ 2, 0) end
				legs(1.2, if S.how then 0.05 else 0.25, dt)
				for i = 1, 8 do -- it sits: the knees go down under the water, or they lie round it like petals
					local an = (i - 0.5) / 8 * math.pi * 2
					local out = V3(math.cos(an), 0, math.sin(an))
					S.rig.pose["Hip" .. i] = CFrame.fromAxisAngle(out:Cross(UP), -0.62) * (S.rig.pose["Hip" .. i] or CF())
				end
				S.rig:apply(s)
				if S.how == "kind" then -- it takes at once: he has been waiting for it
					S.tree = S.tree or put({ model = "sapling_real", cf = FAR, scale = 0.5 })
					local g = math.min(1, (C:now() - S.howT) / 2.6)
					move(S.tree, s * CF(0.2, 8.2 + 0.4 * g - 0.8 * (1 - g), 0.3) * ANG(0, 0, 0.03 * math.sin(t * 1.3)))
				end
				if not S.up then
					S.up = true
					C:sound("splash", s.Position, { pitch = 0.8, rolloff = 160 })
					C:fx("splash", CF(s.Position.X, water, s.Position.Z), { size = 4 })
					C:after(1.1, function() C:sound("wight_purr", s.Position, { pitch = 0.7, rolloff = 160, vol = 1 }) end)
				end
			end
		end)
	end)
	C:on("ride_choice", function(d)
		S.how, S.howT = d.how, C:now()
		local at = S.pond and (S.pond * CF(-17, 4, -298)).Position
		if not at then return end
		if d.how == "kind" then
			C:sound("wight_purr", at, { pitch = 0.6, vol = 1, rolloff = 200 })
			C:fx("sparkle", CF(at + UP * 5), { size = 3, color = "#bfe08a", time = 1.4 })
			C:sound("levelup", nil, { vol = 0.4 })
			for _, e in S.rig and S.rig:pieces("eyes") or {} do C:after(1.2, function() e.Transparency = 1 end) end -- shut
		else
			for i = 0, 5 do C:after(i * 0.4, function() C:fx("fire", CF(at + V3(math.sin(i * 2) * 2, 1, math.cos(i * 2) * 2)), { size = 3, time = 1.2 }) end) end
			C:sound("cast_fire", at, { pitch = 0.6, vol = 1 })
		end
	end)
	return { news = function(d)
		plan.order, ids = d.order, d.order
		plan.host = d.host
		local was = host
		host = d.host == C.uid
		if host and not was and net then st.y = Ride.ground(lay, st.s, st.x) st.air = false end
	end }
end
