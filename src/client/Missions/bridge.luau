--!nonstrict
-- The Bridge Troll, the part you see and feel. Owner: nights. Rules and truth: server/Missions/bridge; numbers: shared/night_troll.
--   Hold Cast: a wheel of wind in front of your wand. What he throws flies into it and goes round and round. Let go: all of it goes back. Hold too long and it lands on you.
--   What hits him stays: a sheep on his head, a wheel round his neck. At the end the bridge comes down like a whip, he drags you all in, and he throws you home over the moon.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local T = require(Shared.night_troll)
local Moon = require("./_moon")
local Ids = require(Shared.gen.AssetIds)
local V3, CF, ANG, FLAT = Vector3.new, CFrame.new, CFrame.Angles, Vector3.new(1, 0, 1)
local FAR = CF(0, -600, 0)
local sin, cos, min, max, clamp, pi = math.sin, math.cos, math.min, math.max, math.clamp, math.pi
local function ease(k) k = clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local function hex(s) return Color3.fromHex(s) end
local function sib(name)
	local ok, m = pcall(require, "../" .. name)
	return ok and type(m) == "table" and m or nil
end
return function(C)
	local Camera, Viewmodel = sib("Camera"), sib("Viewmodel")
	local Draw = C.Draw
	local meshes = RS:FindFirstChild("Meshes")
	local troll, film = nil, nil -- film = the end is running
	local near, over, side = nil, nil, nil
	do
		local function find()
			local map = workspace:FindFirstChild(C.area or "Area_bridge")
			local mk = map and map:FindFirstChild("Markers")
			local a, b = mk and mk:FindFirstChild("BridgeA"), mk and mk:FindFirstChild("BridgeB")
			if not (a and b) then return nil end
			near, over = a.Position, ((b.Position - a.Position) * FLAT).Unit
			side = V3(-over.Z, 0, over.X)
			return false
		end
		C:every(0.3, find)
	end

	-- ── things: made once, used again and again ──
	local pool, live = {}, {}
	local moveP, moveC = {}, {}
	local function make(model, scale)
		local key = model .. scale
		pool[key] = pool[key] or {}
		local h = table.remove(pool[key])
		if h then return h end
		local d = Rig.def(model)
		h = { key = key, parts = {}, rel = {}, cf = FAR, mid = (d and d.height or 1) * scale / 2 }
		local box = Instance.new("Model")
		box.Name, box.Parent = model, C.folder
		for _, pc in d and d.pieces or {} do
			local p = Rig.makePart(model, pc, hex(pc.color), scale, meshes)
			p.Parent = box
			table.insert(h.parts, p)
			table.insert(h.rel, CF(V3(pc.pos[1], pc.pos[2], pc.pos[3]) * scale))
			if model == "lantern_hang" and pc.id == "flame" then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows = hex("#ffb066"), 22, 2.4, false
				l.Parent = p
			end
		end
		return h
	end
	local function put(h, cf) -- cf = the middle of it
		h.cf = cf
		local base = cf * CF(0, -h.mid, 0)
		for i, p in h.parts do
			table.insert(moveP, p)
			table.insert(moveC, base * h.rel[i])
		end
	end
	local function free(h)
		put(h, FAR)
		table.insert(pool[h.key], h)
	end

	local Break = require("./_break")(C, make, put, free)

	-- ── flying ──
	local function trollBone(name, off)
		local rig = troll and C:rig(troll)
		local ok, b = pcall(function() return rig and rig.boneCF and rig:boneCF(name) end)
		if ok and b then return b * off end
		return troll and troll.CFrame * CF(0, 18, -2) * off or nil
	end
	local wheels = {} -- [uid] = {t0, time, a, r, n, list}
	local worn = {} -- what is still on him
	local litter = {}
	local function rootOf(uid)
		for _, p in Players:GetPlayers() do
			if p.UserId == uid then return p.Character and p.Character:FindFirstChild("HumanoidRootPart"), p end
		end
		return nil
	end
	local function hub(uid) -- where somebody's wheel turns, and which way it faces
		if uid == C.uid then
			local o, d = C:eye()
			return CFrame.lookAt(o + d * 8.5 + V3(0, 0.2, 0), o + d * 20)
		end
		local r = rootOf(uid)
		return r and r.CFrame * CF(0, 2, -5) or nil
	end
	C:on("tr_begin", function(d) troll = d.troll end)
	-- what he is about to throw is in his hand: it comes up from behind him, turns with the wrist, and leaves from there
	local held = {}
	C:on("tr_wind", function(d)
		for _, q in held do free(q.h) end
		table.clear(held)
		for i, kind in d.kinds do
			local K = T.KIND[kind]
			if K and i <= 6 then
				local a = i * 2.4
				held[i] = { kind = kind, h = make(K.models[1], K.scale), t0 = d.t0, off = CF(if i == 1 then 0 else 1.3 * cos(a), -1.8 - 0.3 * (i % 3), -1.5 + (if i == 1 then 0 else 0.9 * sin(a))) * ANG(i * 1.1, i * 2, 0) }
			end
		end
	end)
	C:frame(function(_, t)
		for i, q in held do
			local u = t - q.t0
			if u > 1.35 then
				free(q.h)
				held[i] = nil
				continue
			end
			local b = trollBone("HandR", q.off)
			if not b then continue end
			local k = clamp((u - 0.12 - i * 0.03) / 0.3, 0, 1) -- gathered up off the ground beside him
			k = k * k * (3 - 2 * k)
			local low = troll.CFrame * CF(6 + i % 3, 1.4, 4 + i % 2 * 2)
			q.at = low:Lerp(b, k)
			put(q.h, q.at)
		end
	end)
	C:on("tr_throw", function(d)
		local K = T.KIND[d.kind]
		if not K then return end
		local h = make(K.models[d.m] or K.models[1], K.scale)
		local mine = d.by == C.uid
		local o = { id = d.id, kind = d.kind, K = K, h = h, from = d.from, to = d.to, t0 = d.t0, time = d.time, up = d.up, state = "air", rot = ANG(math.random() * 6, math.random() * 6, 0), spin = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * K.spin, pos = d.from }
		for i = 1, 6 do -- out of his hand, and nowhere else
			local q = held[i]
			if q and q.kind == d.kind and q.at then
				o.slip, o.rot = q.at.Position - d.from, q.at.Rotation
				free(q.h)
				held[i] = nil
				break
			end
		end
		if d.kind == "sheep" then o.rot, o.spin = CF(), V3(1.2, 2.6, 0) end
		if d.kind == "wheel" then o.rot, o.spin = ANG(0, 0, 0), V3(-9, 0, 0) end
		live[d.id] = o
		if mine or d.kind == "margaret" then o.warn = Draw.warn("ring", { at = d.to - V3(0, 3, 0), r = K.r, color = if d.kind == "margaret" then "#ff5a3a" else "#ffcf8a" }) end
		C:sound("whoosh", d.from, { pitch = 0.7 + 0.5 * math.random(), vol = 0.6, rolloff = 200 })
		if d.kind == "sheep" then C:sound("troll_voice", d.from, { pitch = 2.6, vol = 0.5 }) end
		if d.kind == "margaret" then
			local f = make("flowers_a", 3.2)
			o.hat = f
			local lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(d.to + V3(0, 14, 0)) })
			o.lamp = lamp
		end
		if not C.did then C:hint("Cast", "Hold: catch it") end
	end)
	C:frame(function(dt, t) -- where everything is
		dt = min(dt, 0.05)
		for uid, w in wheels do
			local at = hub(uid)
			if not at then continue end
			w.at = at
			local k = clamp((t - w.t0) / w.time, 0, 1)
			w.k = k
			w.a += dt * (5 + 9 * k * k)
			w.r += ((2.2 + 0.24 * #w.list) - w.r) * min(1, dt * 7)
		end
		for id, o in live do
			local h = o.h
			o.rot *= ANG(o.spin.X * dt, o.spin.Y * dt, o.spin.Z * dt)
			if o.state == "air" then
				local k = (t - o.t0) / o.time
				if o.kind == "margaret" then
					o.pos = o.from:Lerp(o.to, clamp(k, 0, 1))
					local s = clamp(k, 0, 1)
					C:shake(0.05 + 0.25 * s * s, 0.1)
				else
					o.pos = T.at(o.from, o.to, o.up, min(1.05, k))
					if o.slip then o.pos += o.slip * max(0, 1 - k * 2.2) ^ 2 end
				end
				if o.warn then o.warn.set(clamp(k, 0, 1)) end
				if k > 0.62 and not o.hum then
					o.hum = true
					C:sound("bolt_pass", o.pos, { pitch = if o.kind == "margaret" then 0.35 else 0.7, vol = 0.8 })
				end
				if k > 1.6 then o.state = "gone" end
			elseif o.state == "whirl" then
				local w = wheels[o.by]
				if w and w.at then
					local i = table.find(w.list, o) or 1
					local a = w.a + i / max(1, #w.list) * 2 * pi
					local big = o.kind == "margaret"
					local to = if big then (w.at * CF(0, 7 + sin(t * 5) * 0.4, -6)).Position else (w.at * CF(cos(a) * w.r, sin(a) * w.r * 0.92, 0.6 * sin(a * 2))).Position
					o.k = min(1, (o.k or 0) + dt * 5)
					o.pos = o.pos:Lerp(to, if o.k >= 1 then 1 else o.k * o.k)
				end
			elseif o.state == "back" then
				local k = clamp((t - o.t0) / o.time, 0, 1)
				if t >= o.t0 and not o.gone then
					o.gone = true
					o.from = o.pos
				end
				if o.gone then
					o.pos = o.from:Lerp(o.to, k) + V3(0, 6 * k * (1 - k), 0)
					if t > (o.puff or 0) then
						o.puff = t + 0.06
						C:fx(if o.hot then "embers" else "dust", CF(o.pos), { small = true, size = 0.6, time = 0.2 })
					end
				end
				if k >= 1 and t > o.t0 + o.time + 1 then o.state = "gone" end
			elseif o.state == "fall" then
				o.vel += V3(0, -70 * dt, 0)
				o.pos += o.vel * dt
				if o.floor and o.pos.Y < o.floor then
					o.pos = V3(o.pos.X, o.floor, o.pos.Z)
					if math.abs(o.vel.Y) > 9 then C:sound("hit_stone", o.pos, { pitch = 1.2, vol = 0.3 }) end
					o.vel = V3(o.vel.X * 0.5, -o.vel.Y * 0.32, o.vel.Z * 0.5)
					o.spin *= 0.5
					if math.abs(o.vel.Y) < 2 then o.vel, o.spin = Vector3.zero, Vector3.zero end
				end
				if t > o.till then o.state = "gone" end
			elseif o.state == "roll" then
				local R = h.mid
				o.speed = max(0, o.speed - dt * (if o.speed > 9 then 4.5 else 6))
				o.dir = CFrame.Angles(0, o.lean * dt * 0.9 * clamp(1 - o.speed / 23, 0, 1), 0) * o.dir -- it curls in on itself as it slows
				o.pos += o.dir * o.speed * dt
				o.turn += o.speed / R * dt
				if t > (o.look or 0) then
					o.look = t + 0.12
					o.floor = Draw.ground(o.pos, 3, 60).Y
				end
				o.up -= 60 * dt
				o.y = (o.y or o.pos.Y) + o.up * dt
				local down = o.floor + (if o.tip > 0 then max(0.25, R * cos(min(o.tip, pi / 2))) else R)
				if o.y < down then
					o.y = down
					if o.up < -7 then
						C:sound("hit_stone", o.pos, { pitch = 1.1, vol = 0.45 })
						C:fx("dust", CF(o.pos - V3(0, R, 0)), { size = 0.8 })
					end
					o.up = if o.up < -7 then -o.up * 0.42 else 0
				end
				o.pos = V3(o.pos.X, o.y, o.pos.Z)
				if o.speed < 4 and o.tip < pi / 2 then -- and over it goes, like a coin
					o.fallV = (o.fallV or 0.25) + dt * (0.6 + 5.5 * sin(min(o.tip, 1.5)))
					o.tip = min(pi / 2, o.tip + o.fallV * dt)
					if o.tip >= pi / 2 then
						C:sound("bench_chop", o.pos, { pitch = 0.6, vol = 0.7 })
						C:fx("dust", CF(o.pos), { size = 1.1 })
						o.speed = 0
					end
				end
				o.rot = CFrame.lookAt(Vector3.zero, o.dir) * ANG(0, 0, o.lean * (o.tip + 0.05 * sin(t * 7) * (1 - o.tip / 1.6))) * ANG(-o.turn, 0, 0)
				if t > o.till then o.state = "gone" end
			elseif o.state == "stay" then
				if o.stand then -- a plank stuck in the ground goes on shaking
					local q = max(0, 1 - (t - o.since) / 0.9)
					o.rot = o.stand * ANG(sin(t * 46) * 0.16 * q, 0, 0)
				elseif o.kind == "sheep" then
					o.rot = CFrame.lookAt(Vector3.zero, ((C:eye()) - o.pos) * FLAT + V3(0.01, 0, 0)) * ANG(sin(t * 3 + id) * 0.05, 0, 0)
				end
				if t > o.till then o.state = "gone" end
			elseif o.state == "worn" then
				local b = trollBone(o.bone, o.off)
				if b then
					put(h, b)
					continue
				end
			end
			if o.state == "gone" then
				if o.warn then o.warn.stop() end
				if o.hat then free(o.hat) end
				free(h)
				live[id] = nil
			else
				put(h, CF(o.pos) * o.rot)
				if o.hat then put(o.hat, CF(o.pos) * o.rot * CF(0, h.mid * 0.95, 0)) end
			end
		end
		Break.step(dt, t)
		if #moveP > 0 then
			workspace:BulkMoveTo(moveP, moveC, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(moveP)
			table.clear(moveC)
		end
	end)
	local function settle(o, from) -- it missed everybody
		if o.warn then o.warn.hit() o.warn = nil end
		local me = C:me()
		local k = me and clamp(1.2 - (me.Position - o.to).Magnitude / 40, 0, 1) or 0
		local dir = (o.to - o.from) * FLAT
		dir = if dir.Magnitude > 0.1 then dir.Unit else V3(0, 0, 1)
		local g = Draw.ground(o.to)
		local now = C:now()
		C:fx("dust", CF(g), { size = if o.kind == "margaret" then 5 else 1.3 })
		C:shake((if o.kind == "margaret" then 1 else 0.22) * k, 0.35)
		C:rumble(0.5 * k, 0.3 * k, 0.14)
		if o.kind == "jar" then
			C:sound("bench_crack", o.to, { pitch = 1.6 })
			C:fx("splash", CF(g), { color = "#6b1238", size = 0.7 })
			Break.burst("jar", g + V3(0, 0.6, 0), dir * 9, g.Y)
			o.state = "gone"
		elseif o.kind == "barrel" then
			C:sound("wood_crack", o.to, { pitch = 0.9 })
			C:fx("woodchips", CF(g + V3(0, 1, 0)), { size = 2 })
			Break.burst("barrel", g + V3(0, 1.7, 0), dir * 20, g.Y)
			o.state = "gone"
		elseif o.kind == "plank" then
			C:sound("bench_chop", o.to, { pitch = 0.7 })
			o.state, o.since, o.till = "stay", now, now + 9
			o.pos = g + V3(0, 2, 0)
			o.stand = CFrame.lookAt(Vector3.zero, dir) * ANG(0, math.random() * 2, pi / 2 + (math.random() - 0.5) * 0.5)
		elseif o.kind == "sheep" then
			C:sound("troll_voice", o.to, { pitch = 2.9, vol = 0.8 })
			o.state, o.till = "stay", now + 12
			o.pos, o.spin = g + V3(0, o.h.mid, 0), Vector3.zero
		else
			C:sound(if o.kind == "margaret" then "slam" else "hit_stone", o.to, { pitch = if o.kind == "margaret" then 0.4 else 0.8, vol = 1 })
			if o.kind == "lantern" then
				C:fx("fire", CF(g), { size = 1.4, time = 2.2 })
				C:sound("bench_crack", o.to, { pitch = 1.3, vol = 0.7 })
				Break.burst("lantern", g + V3(0, 0.8, 0), dir * 12, g.Y)
			elseif o.kind == "rock" then Break.burst("rock", g + V3(0, 0.7, 0), dir * 14, g.Y)
			elseif o.kind == "wheel" then -- a wheel does what wheels do: it lands on its rim, bounces, and goes on without him
				o.state, o.till, o.since = "roll", now + 7, now
				o.pos, o.dir, o.speed, o.up, o.turn, o.tip = g + V3(0, o.h.mid, 0), CFrame.Angles(0, (math.random() - 0.5) * 0.7, 0) * dir, 23, 13, 0, 0
				o.lean = if math.random() < 0.5 then -1 else 1
				o.floor = g.Y
				return
			end
			o.state, o.till, o.floor = "fall", now + (if o.kind == "margaret" then 4 else 5), g.Y + o.h.mid * 0.8
			o.vel = if o.kind == "margaret" then Vector3.zero else dir * 24 + V3(math.random(-6, 6), 16, 0)
		end
	end
	C:on("tr_land", function(d)
		local o = live[d.id]
		if o and o.state == "air" then settle(o) end
	end)

	-- ── the wheel of wind ──
	local streaks, glow = {}, nil
	local WIND, SEG = hex("#dcebf0"), 7 -- every wisp is a curl of seven short pieces, bright at the head, nothing at the tail
	local function wind() -- made the first time it is wanted
		if glow then return end
		for i = 1, (if C.small then 4 else 6) * SEG do streaks[i] = C:part({ Size = V3(0.05, 0.05, 1), Transparency = 1, Material = Enum.Material.Neon, Color = WIND }) end
		glow = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
		local l = Instance.new("PointLight")
		l.Range, l.Shadows, l.Brightness = 24, false, 0
		l.Parent = glow
	end
	local pressed, restT, wheelK = false, 0, 0
	local wandColor = hex("#ffd9a0")
	C:frame(function(dt, t)
		local w = wheels[C.uid]
		wheelK += ((if w then 1 else 0) - wheelK) * min(1, dt * (if w then 12 else 9))
		if not glow or (wheelK < 0.01 and not w) then
			if glow and not film and glow.PointLight.Brightness > 0 then
				glow.PointLight.Brightness = 0
				for _, s in streaks do s.Transparency = 1 end
			end
			return
		end
		local at = w and w.at or C.lastHub
		if not at then return end
		C.lastHub = at
		local k = w and w.k or 1
		local hot = clamp((k - 0.62) / 0.38, 0, 1)
		local color = wandColor:Lerp(hex("#ff3a1e"), hot)
		local n = w and #w.list or 0
		for i, s in streaks do
			local curl, j = (i - 1) // SEG, (i - 1) % SEG
			local r = (w and w.r or 3) * (0.62 + 0.13 * (curl % 4)) + 0.12 * sin(t * 6 + curl) + 0.05 * j
			local step = (0.13 + 0.12 * k)
			local a = (w and w.a or t * 9) * (1.3 - 0.12 * (curl % 4)) + curl * 2.399 - j * step
			local function spot(q, rr) return (at * CF(cos(q) * rr, sin(q) * rr * 0.94, 0.7 * sin(curl * 3.1 + q))).Position end
			local p, q = spot(a, r), spot(a - step, r + 0.05)
			local thick = 0.055 * (1 - j / SEG) + 0.012
			s.Size = V3(thick, thick, (p - q).Magnitude * 1.04)
			s.CFrame = CFrame.lookAt((p + q) / 2, q)
			s.Color = color:Lerp(Color3.new(1, 1, 1), 0.4)
			s.Transparency = 1 - wheelK * (1 - j / SEG) * (0.42 + 0.4 * hot)
		end
		glow.CFrame = at
		glow.PointLight.Color = color
		glow.PointLight.Brightness = wheelK * (1.1 + 0.35 * n + 2.2 * hot)
		if w then
			C:shake(0.02 + 0.03 * n * k + 0.16 * hot * hot, 0.08)
			if t > (w.buzz or 0) then
				w.buzz = t + 0.09
				C:rumble(0.06 + 0.07 * n + 0.5 * hot, 0.1 + 0.3 * k, 0.1)
			end
			if t > (w.tick or 0) then
				w.tick = t + 0.42 - 0.27 * k
				C:sound("whoosh", nil, { vol = 0.12 + 0.05 * n + 0.2 * hot, pitch = 0.8 + 0.9 * k })
			end
			if hot > 0 and not w.told then
				w.told = true
				C:sound("charge_full", nil, { vol = 0.4, pitch = 0.8 })
			end
		end
	end)
	C:on("tr_whirl", function(d)
		if d.on then
			wind()
			local w = wheels[d.by]
			if not w then
				w = { t0 = C:now(), a = 0, r = 2, list = {}, k = 0 }
				wheels[d.by] = w
			end
			w.time = d.time
			if d.by == C.uid and d.color then wandColor = Draw.color(d.color) end
			if d.by == C.uid and not pressed then C:send("whirl", { on = false }) end
		else
			if d.no and wheels[d.by] then for _, o in wheels[d.by].list do o.state = "gone" end end
			if d.by == C.uid and not d.no then restT = os.clock() + 0.4 end
			if #(wheels[d.by] and wheels[d.by].list or {}) == 0 then wheels[d.by] = nil else C:after(0.1, function() wheels[d.by] = nil end) end
		end
	end)
	C:on("tr_catch", function(d)
		local o, w = live[d.id], wheels[d.by]
		if not o then return end
		if not w then
			w = { t0 = C:now(), a = 0, r = 2, list = {}, k = 0, time = 2 }
			wheels[d.by] = w
		end
		if o.warn then o.warn.stop() o.warn = nil end
		o.state, o.by, o.k = "whirl", d.by, 0
		table.insert(w.list, o)
		if d.kind == "margaret" then
			C:shake(1, 0.8)
			C:rumble(1, 1, 0.8)
			C:sound("rope_heave", nil, { pitch = 0.5 })
			w.t0 = C:now() - w.time + 1.1
		end
		if d.by == C.uid then
			C:sound(if d.neat then "parry" else "bolt_hit", nil, { vol = 0.7, pitch = 0.8 + 0.09 * d.n })
			C:sound("ui_tick", nil, { vol = 0.35, pitch = 0.8 + 0.12 * d.n })
			C:fx("castHit", CF(o.pos), { color = if d.neat then "#fff0c0" else "#cfe2ec", power = if d.neat then 0.6 else 0.3 })
			C:shake(0.12, 0.15)
			C:rumble(0.55, 0.4, 0.09)
			if not C.did then C:hint("Cast", "Let go: throw it back") end
		end
	end)
	C:on("tr_back", function(d)
		local own = d.by == C.uid
		for _, q in d.list do
			local o = live[q.id]
			if o then
				o.state, o.gone, o.to, o.t0, o.time = "back", nil, q.to, q.t0, max(0.15, q.time)
				o.spin *= 2.5
				if o.kind == "sheep" then o.spin = V3(-9, 3, 0) end
			end
		end
		wheels[d.by] = nil
		if own then
			C.did = true
			C:hint(nil)
			C:gesture("castbig", 1.6)
			C:sound("cast_big", nil, { pitch = 1.15 - 0.06 * min(6, d.n), vol = 0.9 })
			C:sound("whoosh", nil, { pitch = 0.6, vol = 0.9 })
			C:shake(0.14 + 0.07 * d.n, 0.3)
			C:rumble(min(1, 0.5 + 0.1 * d.n), 0.7, 0.2)
			if Camera and Camera.punchFov then Camera.punchFov(3 + d.n) end
		end
	end)
	C:on("tr_drop", function(d) -- on your own head
		local w = wheels[d.by]
		wheels[d.by] = nil
		for _, id in d.list do
			local o = live[id]
			if o then
				local g = Draw.ground(o.pos)
				o.state, o.till, o.floor = "fall", C:now() + 3, g.Y + o.h.mid * 0.8
				o.vel = V3(math.random(-9, 9), 12, math.random(-9, 9))
			end
		end
		if d.by == C.uid then
			restT = os.clock() + 1.1
			pressed = false
			C:hint(nil)
			C:sound("slam", nil, { vol = 0.8, pitch = 1.1 })
			C:sound("wand_fizzle", nil, { vol = 0.6 })
			C:shake(0.7, 0.6)
			C:rumble(1, 0.7, 0.35)
			if Camera and Camera.kick then pcall(Camera.kick, -14, 5) end
		end
	end)
	C:keep(C:grab({ "Cast" }, function(_, down)
		if film then return end
		if down then
			if os.clock() < restT or pressed then
				C:sound("flick", nil, { vol = 0.3 })
				return
			end
			pressed = true
			wind()
			wheels[C.uid] = { t0 = C:now(), a = 0, r = 1.2, list = {}, k = 0, time = 2.4 }
			C:sound("wind_gust", nil, { vol = 0.6, pitch = 1.5 })
			C:gesture("flick", 1)
			C:send("whirl", { on = true })
		elseif pressed then
			pressed = false
			C:send("whirl", { on = false })
			local w = wheels[C.uid]
			if w and #w.list == 0 then
				wheels[C.uid] = nil
				restT = os.clock() + 0.45
			end
		end
	end))
	C:after(2.5, function() if not C.did then C:hint("Cast", "Hold: catch it") end end)

	-- ── what it does to him ──
	local WEAR = { -- where the best things end up
		sheep = { { "Head", CF(0, 5.2, 1.4) }, { "Chest", CF(4.4, 5.6, 0) }, { "Chest", CF(-4.4, 5.6, 0) } },
		wheel = { { "Neck", CF(0, 0.6, 0) * ANG(0, 0, pi / 2) }, { "Hat", CF(0, 1.5, 0) * ANG(0, 0, pi / 2) } },
		lantern = { { "EarR", CF(0.8, -1.6, 0) }, { "EarL", CF(-0.8, -1.6, 0) } },
		barrel = { { "HandL", CF(0, -2.2, 0) } },
	}
	local wornN = {}
	local span, sway = nil, { a = 0, v = 0 }
	C:on("tr_hit", function(d)
		local o = live[d.id]
		local big = d.kind == "margaret"
		C:shake(if big then 1 else 0.1, 0.3)
		if d.by == C.uid then C:rumble(0.35, 0.25, 0.08) end
		C:sound(if d.kind == "jar" then "bench_crack" elseif d.kind == "plank" or d.kind == "barrel" then "wood_crack" else "hit_stone", d.at, { pitch = if big then 0.4 else 0.75 + 0.06 * (d.n % 5), vol = 1, rolloff = 220 })
		C:fx("dust", CF(d.at), { size = if big then 5 else 1.8 })
		if d.n % 3 == 1 then C:sound("troll_voice", d.at, { pitch = 1.05 + 0.1 * (d.n % 4), vol = 0.8, rolloff = 220 }) end
		sway.v += if big then 5 else 0.5
		if not o then return end
		local l = WEAR[d.kind]
		local i = (wornN[d.kind] or 0) + 1
		if l and l[i] and not film then
			wornN[d.kind] = i
			o.state, o.bone, o.off = "worn", l[i][1], l[i][2]
			C:sound(if d.kind == "sheep" then "troll_voice" else "ui_stamp", d.at, { pitch = if d.kind == "sheep" then 2.8 else 0.7, rolloff = 220 })
			return
		end
		local away = -(over or V3(0, 0, -1)) * 9
		local feet = troll and troll.CFrame.Position.Y + 0.1 or nil
		if d.kind == "jar" then
			C:fx("splash", CF(d.at), { color = "#6b1238", size = 1.6 })
			Break.burst("jar", d.at, away, nil)
			o.state = "gone"
			return
		end
		if d.kind == "barrel" or d.kind == "rock" or d.kind == "plank" then Break.burst(d.kind, d.at, away, feet) end
		if d.kind == "barrel" or d.kind == "plank" then
			C:fx("woodchips", CF(d.at), { size = 2.4 })
			o.state = "gone"
			return
		end
		if d.kind == "lantern" then C:fx("fire", CF(d.at), { size = 2, time = 0.9 }) end
		o.state, o.till, o.floor = "fall", C:now() + 3.2, nil
		o.vel = -(over or V3(0, 0, -1)) * math.random(4, 14) + V3(math.random(-16, 16), math.random(14, 30), 0)
		if d.again then C:after(0.35, function() C:sound("hit_stone", d.at, { pitch = 1.3, vol = 0.7, rolloff = 220 }) C:fx("dust", CF(d.at - V3(0, 5, 0)), { size = 1.4 }) end) end
	end)
	-- jam in the eyes
	C:on("tr_jam", function()
		C:sound("splash", nil, { pitch = 1.5, vol = 0.7 })
		local ok, stage = pcall(function() return C.Ui.stage() end)
		if not (ok and stage) then return end
		local blobs = {}
		for i = 1, 9 do
			local f = Instance.new("Frame")
			local s = math.random(60, 210)
			f.AnchorPoint, f.Size, f.BorderSizePixel = Vector2.new(0.5, 0.5), UDim2.fromOffset(s, s * (0.8 + 0.4 * math.random())), 0
			f.BackgroundColor3, f.BackgroundTransparency, f.ZIndex = hex(if i % 3 == 0 then "#7a1a3c" else "#4d0d26"), 0.12, 2
			local c = Instance.new("UICorner")
			c.CornerRadius, c.Parent = UDim.new(0.5, 0), f
			f.Parent = stage
			C:keep(f)
			blobs[i] = { f = f, x = 0.18 + 0.64 * math.random(), y = 0.12 + 0.6 * math.random(), v = 0.03 + 0.1 * math.random() }
		end
		local t0 = os.clock()
		local stop
		stop = C:frame(function()
			local t = os.clock() - t0
			for _, b in blobs do
				if t > 2.6 then b.f.Visible = false else
					b.f.Position = UDim2.fromScale(b.x, b.y + b.v * t * t)
					b.f.BackgroundTransparency = 0.12 + 0.88 * clamp((t - 1.3) / 1.2, 0, 1)
				end
			end
			if t > 2.6 and type(stop) == "function" then stop() end
		end)
	end)

	-- ── the bridge: it is pulled apart, he lands on it, it goes ──
	local function group()
		if span then return span end
		local map = workspace:FindFirstChild(C.area or "Area_bridge")
		local g = map and map:FindFirstChild("BridgeSpan", true)
		if not (g and near) then return nil end
		span = { parts = {}, home = {}, z = {}, out = {} }
		for _, p in g:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(span.parts, p)
				table.insert(span.home, p.CFrame)
				table.insert(span.z, (p.Position - near):Dot(over))
			end
		end
		return span
	end
	local function lay(fn)
		for i, h in span.home do span.out[i] = fn(span.z[i], h) end
		workspace:BulkMoveTo(span.parts, span.out, Enum.BulkMoveMode.FireCFrameChanged)
	end
	C:on("tr_planks", function(d)
		if not (near and d.z) then return end
		sway.v += 2.5
		local at = near + over * d.z
		C:fx("woodchips", CF(at), { size = 3 })
		C:fx("dust", CF(at), { size = 2.5 })
		C:sound("wood_crack", at, { pitch = 0.8, vol = 1, rolloff = 220 })
		C:sound("creak", nil, { pitch = 0.6, vol = 0.6 })
	end)
	C:frame(function(dt)
		if film or math.abs(sway.v) + math.abs(sway.a) < 0.004 or not group() then return end
		dt = min(dt, 0.05)
		sway.v += (-sway.a * 60 - sway.v * 2.6) * dt
		sway.a += sway.v * dt
		if math.abs(sway.v) + math.abs(sway.a) < 0.006 then sway.a, sway.v = 0, 0 end
		lay(function(z, h) return h + V3(0, sway.a * sin(clamp(z / 80, 0, 1) * pi), 0) end)
	end)
	local mover = nil -- where he is while it is my business
	C:on("tr_begin", function(d) C:drive(d.troll, function(t) return mover and mover(t) or nil end) end)
	C:on("tr_up", function(d) -- there goes Margaret
		local h = make("boulder_real_a", 1.35)
		local t0 = C:now()
		local stop
		stop = C:frame(function()
			local t = C:now() - t0
			if t > 2.4 then
				free(h)
				if type(stop) == "function" then stop() end
				t0 = 1e12
				return
			end
			put(h, CF(d.from + V3(0, 95 * t, 0)) * ANG(t * 2, t, 0))
		end)
		C:sound("whoosh", nil, { pitch = 0.4, vol = 0.8 })
	end)
	-- in the air a heavy man does what he can: pushes off with one leg after the other, arms going round to keep him upright, knees up, and then both feet feeling for the ground
	local flying = nil
	function C.leapPose(rig, t)
		if not (flying and rig) then return end
		local k = (t - flying.t0) / flying.time
		if k < -0.32 or k > 1.12 then return end
		local P = rig.pose
		local function b(a0, a1, a2, a3, x) -- up, stay, down, eased
			local function s(a, c, q) q = clamp((q - a) / (c - a), 0, 1) return q * q * (3 - 2 * q) end
			return s(a0, a1, x) * (1 - s(a2, a3, x))
		end
		local function add(n, x, y, z) if P[n] then P[n] = P[n] * ANG(math.rad(x), math.rad(y or 0), math.rad(z or 0)) end end
		local squat = b(-0.32, -0.1, -0.06, 0.05, k)
		for n, late in { R = 0, L = 0.09 } do
			local sx = if n == "R" then 1 else -1
			local q = k - late
			local push, tuck, reach = b(-0.02, 0.08, 0.16, 0.32, q), b(0.2, 0.42, 0.62, 0.84, q), b(0.68, 0.9, 1, 1.1, q)
			add("Hip" .. n, 26 * squat - 38 * push + (66 - 300 * late * 0.3) * tuck + 34 * reach, 0, -sx * 9 * tuck)
			add("Knee" .. n, -52 * squat - 16 * push - 88 * tuck - 14 * reach)
			add("Foot" .. n, 24 * squat - 40 * push + 22 * tuck + 24 * reach)
			local wheel = b(0.02, 0.16, 0.4, 0.62, k)
			local a = t * 10.5 + (if n == "R" then 0 else 2.3)
			add("Shoulder" .. n, 62 * sin(a) * wheel, 0, sx * (26 + 18 * cos(a)) * wheel)
			add("Elbow" .. n, (18 + 16 * sin(a - 0.7)) * wheel)
		end
		add("Spine", -14 * squat - 12 * b(0.2, 0.45, 0.6, 0.85, k) + 7 * b(0, 0.1, 0.15, 0.3, k))
		add("Head", 10 * b(0.55, 0.8, 1, 1.1, k) - 8 * squat)
		rig:apply(rig.root)
	end
	-- two of his own lanterns hang from his belt when he comes over, so that you see who it is
	local belt = nil
	C:frame(function(_, t)
		if not (flying or belt) or not troll then return end
		if not belt then
			belt = { x = 0, vx = 0 }
			for i = 1, 2 do
				belt[i] = make("lantern_hang", 0.72)
				for _, p in belt[i].parts do local l = p:FindFirstChildOfClass("PointLight") if l then l.Range, l.Brightness = 40, 3.4 end end
			end
		end
		local b = trollBone("Hips", CF())
		if not b then return end
		local v = b.Position - (belt.at or b.Position)
		belt.at = b.Position
		-- and the moon finds whichever side of him you are looking at, so that he is never a hole in the sky
		if not belt.moon then
			belt.moon = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = hex("#a9c2ff"), 44, 0, false
			l.Parent = belt.moon
			belt.moonL = l
		end
		local eye = C:eye()
		local side = (eye - b.Position) * FLAT
		belt.moon.CFrame = CF(b.Position + V3(0, 15, 0) + (if side.Magnitude > 1 then side.Unit else V3(0, 0, 1)) * 15)
		belt.moonL.Brightness += ((if film then 0 else 3.8) - belt.moonL.Brightness) * 0.08
		belt.vx += (-belt.x * 0.9 - belt.vx * 0.09 + clamp(v.Y, -2, 2) * 0.25)
		belt.x = clamp(belt.x + belt.vx * 0.1, -0.9, 0.9)
		for i = 1, 2 do
			local at = (b * CF(if i == 1 then 4.9 else -4.9, 0.2, -4.2)).Position
			put(belt[i], CF(at) * b.Rotation * ANG(belt.x + 0.08 * sin(t * 2.1 + i), 0, 0.1 * sin(t * 1.7 + i * 2)) * CF(0, -1, 0))
		end
	end)
	C:frame(function(_, t) if flying and troll then C.leapPose(C:rig(troll), t) if t > flying.t0 + flying.time + 0.4 then flying = nil end end end)
	C:on("tr_leap", function(d)
		flying = d
		local face = CFrame.lookAt(Vector3.zero, ((d.from - d.to) * FLAT) * -1)
		mover = function(t)
			local k = (t - d.t0) / d.time
			if k < 0 then -- his weight goes back, then forward
				local c = clamp(1 + k * d.time / 0.4, 0, 1)
				return CF(d.from) * face * CF(0, 0, 1.6 * sin(c * pi)) * ANG(0.12 * sin(c * pi) - 0.1 * c * c, 0, 0)
			end
			if k > 1.5 then
				mover = nil
				return nil
			end
			k = clamp(k, 0, 1)
			return CF(d.from:Lerp(d.to, k) + V3(0, 26 * 4 * k * (1 - k), 0)) * face * ANG(-0.1 * (1 - k) - 0.16 * sin(k * pi) + 0.1 * k * k, 0, 0)
		end
		C:sound("whoosh", nil, { pitch = 0.4, vol = 1 })
	end)
	C:on("tr_boom", function(d)
		sway.v += 9
		C:shake(1, 0.9)
		C:rumble(1, 1, 0.4)
		C:fx("dust", CF(d.at), { size = 6 })
		C:fx("woodchips", CF(d.at), { size = 5 })
		C:sound("wood_crack", d.at, { pitch = 0.5, vol = 1 })
		for i = 1, 3 do C:after(i * 0.25, function() C:sound("creak", nil, { pitch = 0.5 + i * 0.1, vol = 0.8 }) end) end
	end)

	-- ── THE END: down, in, and home over the moon ──
	do -- a sky with stars in it, and the moon standing over the far bank all night
		local ids = Ids.images
		if ids and ids.sky_ft and ids.sky_up then
			local s = Instance.new("Sky")
			local function uri(n) return "rbxassetid://" .. string.format("%.0f", ids[n]) end
			s.Name, s.SkyboxFt, s.SkyboxLf, s.SkyboxBk, s.SkyboxRt, s.SkyboxUp, s.SkyboxDn = "TrollSky", uri("sky_ft"), uri("sky_lf"), uri("sky_bk"), uri("sky_rt"), uri("sky_up"), uri("sky_dn")
			s.CelestialBodiesShown, s.StarCount = false, 1800
			s.Parent = Lighting
			C:keep(s)
		end
	end
	local moon = nil
	C:frame(function()
		local cam = workspace.CurrentCamera
		if not (near and cam) then return end
		moon = moon or Moon(C)
		local from = cam.CFrame.Position
		local dir = (over * 0.86 + V3(0, 0.47, 0) + side * 0.2).Unit
		local at = from + dir * 210
		moon.at(at, 20)
	end)
	local UNDER, UP, OFFER, FLY, HOME = 3.5, 4.1, 7.6, 11.15, 15.4 -- seconds of the film
	C:on("tr_end", function(d)
		if film or not d or not near then return end
		film = true
		wheels[C.uid], pressed = nil, false
		C:hint(nil)
		group()
		local T0 = d.t0
		wind()
		for _, q in streaks do q.Transparency = 1 end
		local me = 1
		for i, u in d.order do if u == C.uid then me = i end end
		local WATER = near.Y - 57
		local river = near + over * 40
		river = V3(river.X, WATER, river.Z)
		local eye0 = (C:eye())
		local bankG = Draw.ground(near - over * 9 + side * ((me - 1) * 3.4 - 4) + V3(0, 5, 0))
		local home = bankG + V3(0, 4.7, 0)
		local start = troll and troll.CFrame.Position or near + over * 40
		local stand = river + over * 11 - V3(0, 7.6, 0)
		local face = CFrame.lookAt(Vector3.zero, -over)
		local function seat(i) return side * ((i - 1) - (#d.order - 1) / 2) * 3.4 end
		for _, o in live do if o.state == "worn" and (o.bone == "HandR" or o.bone == "HandL") then o.state, o.till, o.vel = "fall", C:now() + 3, V3(0, 5, 0) end end -- he needs that hand
		mover = function(t)
			local u = t - T0
			if u > HOME + 0.3 then mover = nil return nil end
			if u < 0.45 then return CF(start) * face end
			local k = clamp((u - 0.45) / 1.35, 0, 1)
			if k < 1 then return CF(start:Lerp(stand, k) + V3(0, 14 * 4 * k * (1 - k), 0)) * face * ANG(-0.5 * sin(k * pi), 0, 0) end
			return CF(stand + V3(0, -3 * math.exp(-(u - 1.8) * 2) * cos((u - 1.8) * 5), 0)) * face * CF(0, 8, 0) * ANG(-0.24 * ease((u - 2.2) / 1.2) * (1 - ease((u - FLY + 0.8) / 0.5)), 0, 0) * CF(0, -8, 0) -- he leans down to look at you
		end
		local tint = Instance.new("ColorCorrectionEffect")
		tint.Name, tint.Parent = "NightRiver", Lighting
		C:keep(tint)
		local hand, handV = nil, nil
		local function path(i, u, dt) -- where somebody's eyes are
			local s = seat(i)
			local wet = river - over * 11 + s + V3(0, 1.7 + 0.22 * sin(u * 2.3 + i), 0)
			local from = if i == me then eye0 else home + side * (i - me) * 3.4
			local lip = near + over * 2 + s * 0.6 + V3(0, 3.6, 0)
			if u < 1.5 then return from:Lerp(lip, ease((u - 0.35) / 1.1)) end -- to the edge, to see where he went
			if u < UNDER then
				local k = (u - 1.5) / (UNDER - 1.5)
				if k < 0.3 then return lip - V3(0, 2.2 * (k / 0.3) ^ 3, 0) end
				lip -= V3(0, 2.2, 0)
				local q = (k - 0.3) / 0.7
				return lip:Lerp(V3(wet.X, lip.Y, wet.Z), 1 - (1 - q) ^ 2.5) + V3(0, (WATER - 1.6 - lip.Y) * q * q, 0)
			end
			if u < UP then return V3(wet.X, WATER - 1.6 + 3.3 * ease((u - UNDER) / (UP - UNDER)), wet.Z) end
			if u < OFFER + 0.5 then return wet end
			local palm = V3(river.X, WATER + 11.5, river.Z) - over * 3.5 + s * 0.35 -- held up in front of his face
			if hand then palm = palm:Lerp(V3(palm.X, hand.Y + 5, palm.Z), 0.25) end
			palm += (over * -4 - V3(0, 5, 0)) * ease((u - FLY + 0.75) / 0.6) -- and drawn back
			if u < FLY then return wet:Lerp(palm, ease((u - OFFER - 0.5) / 1.3)) end
			local k = clamp((u - FLY) / (HOME - FLY), 0, 1)
			local a = C.flyFrom or palm
			local b = home + side * (i - me) * 3.4
			local e = k
			return a:Lerp(b, e) + V3(0, 4 * 95 * e * (1 - e), 0)
		end
		local fired = {}
		local function once(k, u, at, fn)
			if u >= at and not fired[k] then
				fired[k] = true
				fn()
			end
		end
		local up = V3(0, 1, 0)
		local function headAt() return trollBone("Head", CF(0, 0, -3)) end
		local function view(u)
			local p = path(me, u)
			local look, fov, roll = nil, 78, 0
			local h = headAt()
			local head = h and h.Position or stand + V3(0, 18, 0)
			local low = river + over * 5 + V3(0, 3, 0)
			if u < 1.5 then look = start:Lerp(low, ease((u - 0.5) / 1)) + V3(0, 11 * (1 - ease((u - 0.4) / 0.8)), 0)
			elseif u < UNDER then
				local k = (u - 1.5) / (UNDER - 1.5)
				look, fov, roll = low, 78 + 16 * k, 0.9 * sin(k * 5)
			elseif u < UP then look, roll = low + V3(0, 14 * ease((u - UNDER) / 0.6), 0), 0.25 * (1 - (u - UNDER) / 0.6)
			elseif u < FLY then look, roll = low:Lerp(head, ease((u - UP + 0.3) / 0.8)), 0.04 * sin(u * 1.7)
			else
				local k = (u - FLY) / (HOME - FLY)
				local sky = p + (over * 0.86 + up * 0.47 + side * 0.2) * 60
				local down = near + over * 26 + V3(0, -20, 0)
				local bank = home + over * 60 + V3(0, 6, 0)
				look = sky:Lerp(down, ease((k - 0.3) / 0.25)):Lerp(bank, ease((k - 0.78) / 0.2))
				fov = 78 + 16 * ease(k * 4) * (1 - ease((k - 0.75) / 0.25))
				roll = 0.5 * sin(k * 2 * pi) * (1 - k)
			end
			if (look - p).Magnitude < 0.5 then look = p + over end
			return CFrame.lookAt(p, look) * ANG(0, 0, roll), fov
		end
		local handle = nil
		if Camera and Camera.cutscene then
			handle = Camera.cutscene(function() return view(clamp(C:now() - T0, 0, HOME + 1)) end, { hold = true, blend = 0.25, sway = 0.3 })
			C:keep(function() if handle then handle.stop() end end)
		end
		local others = {}
		for i, u in d.order do if i ~= me then others[i] = u end end
		local ended = false
		C:frame(function(dt)
			if ended then return end
			local u = C:now() - T0
			local b = trollBone("HandR", CF())
			if b and u < FLY then hand = hand and hand:Lerp(b.Position, min(1, dt * 14)) or b.Position end
			-- the bridge comes down like a whip
			if u < 6 and span then
				lay(function(z, h)
					local q = max(0, u - 0.3 - 0.006 * max(0, 74 - z))
					local a = min(1.5, 1.35 * q * q * 1.6)
					if a >= 1.5 then a = 1.5 - 0.1 * math.abs(sin(q * 5)) * math.exp(-q * 1.2) end
					local hinge = CF(near + over * 2) * CFrame.lookAt(Vector3.zero, over)
					return hinge * ANG(-a * clamp(z / 12, 0, 1), 0, 0) * hinge:Inverse() * h
				end)
			end
			once("snap", u, 0.05, function()
				C:sound("rope_snap", nil, { vol = 1 })
				C:sound("wood_crack", nil, { pitch = 0.5, vol = 1 })
				C:sound("sting_legend", nil, { vol = 0.6 })
				C:shake(1, 1.2)
				C:rumble(1, 0.8, 0.6)
			end)
			once("hey", u, 0.7, function() C:sound("troll_laugh", nil, { pitch = 1.2, vol = 0.9 }) end)
			once("his", u, 1.75, function()
				C:sound("splash", nil, { pitch = 0.45, vol = 1 })
				for i = 0, 4 do C:fx("splash", CF(V3(stand.X + (i - 2) * 3, WATER, stand.Z)), { size = 4 + i % 2 * 2 }) end
			end)
			once("tug", u, 1.98, function()
				C:sound("rope_heave", nil, { pitch = 1.2, vol = 1 })
				C:rumble(1, 1, 0.3)
				C:shake(0.8, 0.4)
			end)
			once("drop", u, 2.1, function() C:sound("wind_gust", nil, { vol = 1, pitch = 0.8 }) end)
			once("in", u, UNDER, function()
				C:sound("splash", nil, { vol = 1, pitch = 0.8 })
				C:rumble(1, 1, 0.3)
				C:fx("splash", CF(river - over * 6), { size = 4 })
			end)
			once("out", u, UP, function() C:sound("splash", nil, { vol = 0.7, pitch = 1.2 }) end)
			once("lift", u, OFFER + 0.6, function()
				C:sound("splash", nil, { vol = 0.6, pitch = 1 })
				C:rumble(0.7, 0.2, 0.5)
			end)
			once("wind", u, FLY - 0.6, function() C:sound("rope_heave", nil, { pitch = 0.7 }) end)
			once("fly", u, FLY, function()
				C.flyFrom = path(me, FLY - 0.001)
				C:sound("whoosh", nil, { pitch = 0.45, vol = 1 })
				C:sound("wind_gust", nil, { vol = 1, pitch = 1.2 })
				C:sound("troll_roar", stand + V3(0, 20, 0), { pitch = 1.2, rolloff = 260 })
				C:shake(1, 0.6)
				C:rumble(1, 1, 0.5)
			end)
			once("top", u, FLY + 1.7, function() C:sound("sparkle", nil, { vol = 0.6 }) C:sound("unicorn_chime", nil, { vol = 0.4 }) end)
			once("land", u, HOME - 0.05, function()
				C:sound("slam", nil, { vol = 0.8, pitch = 1.1 })
				C:fx("dust", CF(bankG), { size = 3 })
				C:shake(0.7, 0.5)
				C:rumble(1, 0.6, 0.3)
			end)
			local under = if u > UNDER and u < UP then 1 - ease((u - UP + 0.15) / 0.15) else 0
			tint.TintColor = Color3.new(1, 1, 1):Lerp(hex("#4f9aa0"), under)
			tint.Brightness, tint.Contrast = -0.08 * under, 0.1 * under
			local cam = workspace.CurrentCamera
			if cam then
				if glow then
					glow.CFrame = cam.CFrame * CF(0, 1, -2)
					glow.PointLight.Color, glow.PointLight.Range, glow.PointLight.Brightness = hex("#ffc890"), 46, if u > UP and u < FLY + 0.4 then 2.4 else 0.4
				end
			end
			for i, id in others do
				local r = rootOf(id)
				if r and u < HOME then r.CFrame = CFrame.lookAt(path(i, u), path(i, u) + over) * (if u > 1.8 and u < UNDER or u > FLY then ANG(u * 5 + i, 0, u * 3) else CF(0, -1.4, 0)) end
			end
			if u >= HOME then
				ended = true
				film = nil
				tint.Enabled = false
				if glow then glow.PointLight.Brightness, glow.PointLight.Range = 0, 24 end
				if handle then handle.stop() handle = nil end
				if not (Camera and Camera.face) then return end
				pcall(Camera.face, over)
			end
		end)
	end)
	-- something comes over, gently, tied to a pebble
	C:on("tr_gift", function(d)
		local a, b = make("core_whisker", 3), make("boulder_real_c", 0.14)
		local lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = hex("#d8f0a8"), 16, 2.6, false
		l.Parent = lamp
		local from = troll and troll.CFrame.Position + V3(0, 16, 0) or near + over * 86 + V3(0, 16, 0)
		local got = false
		C:frame(function(_, t)
			local k = (t - d.t0) / d.time
			if k < 0 then return end
			local o, f = C:eye()
			local palm = o + f * 2.6 - V3(0, 0.75, 0)
			local at = from:Lerp(palm, ease(min(1, k))) + V3(0, 4 * 13 * max(0, k) * max(0, 1 - k), 0)
			put(a, CF(at + V3(0, 0.16, 0)) * ANG(0, t * 0.8, 0.3))
			put(b, CF(at) * ANG(t * (if k < 1 then 4 else 0.4), 0, 0))
			lamp.CFrame = CF(at + V3(0, 0.6, 0))
			if k >= 1 and not got then
				got = true
				C:sound("heal", nil, { vol = 0.7 })
				C:sound("reveal_good", nil, { vol = 0.5 })
				C:fx("sparkle", CF(at), { size = 1 })
				C:rumble(0.3, 0.6, 0.2)
			end
		end)
	end)
	C:keep(function() for _, o in live do if o.warn then o.warn.stop() end end end)
end
