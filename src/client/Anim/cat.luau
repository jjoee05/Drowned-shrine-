--!nonstrict
-- The street cat. Bones and the first version of this movement came from StandIns.luau (core fixes); the model is art/models/front_critters.mjs. Owner: front.
-- walk is a real cat's: the hind foot lands where the front foot was, four beats, spine and shoulders rolling. States: idle walk sit sleep purr hiss
local ANG, CF = CFrame.Angles, CFrame.new
local sin, cos, max, exp = math.sin, math.cos, math.max, math.exp
local function catAnim(rig, s, t, dt)
	local m = rig.mem
	m.k = m.k or { walk = 0, sit = 0, sleep = 0, hiss = 0, purr = 0, phase = s.seed % 7, yaw = 0, pitch = 0 }
	local k, a = m.k, s.anim
	local function to(name, on, rate) k[name] += ((if on then 1 else 0) - k[name]) * (1 - exp(-dt * rate)) end
	to("walk", a == "walk" and s.speed > 0.4, 7)
	to("sit", a == "sit" or a == "purr", 4)
	to("sleep", a == "sleep", 1.6)
	to("hiss", a == "hiss" and s.animT < 1.6, 16)
	to("purr", a == "purr", 5)
	k.phase = (k.phase + dt * s.speed * 1.15) % (2 * math.pi)
	local w, sit, sl, h, ph = k.walk * (1 - k.sleep), k.sit, k.sleep, k.hiss, k.phase
	local breath = sin(t * (if sl > 0.5 then 1.5 else 2.6) + s.seed) * 0.5 + 0.5
	-- where it is looking: at you, or slowly about, with the quick little stops cats make
	local wantY, wantP = sin(t * 0.31 + s.seed) * 0.5 + (if sin(t * 0.83 + s.seed) > 0.6 then 0.35 else 0), sin(t * 0.47) * 0.12
	if s.lookAt and s.root then
		local v = s.root:PointToObjectSpace(s.lookAt)
		wantY, wantP = math.clamp(math.atan2(-v.X, -v.Z), -1.1, 1.1), math.clamp(math.atan2(v.Y - 1, math.sqrt(v.X * v.X + v.Z * v.Z)), -0.4, 0.8)
	end
	local f = 1 - exp(-dt * 9)
	k.yaw += (wantY * (1 - sl) - k.yaw) * f
	k.pitch += (wantP * (1 - sl) - k.pitch) * f
	local P = rig.pose
	local shiver = k.purr * sin(t * 60) * 0.004
	P.Body = CF(0, w * sin(ph * 2) * 0.025 - sit * 0.3 - sl * 0.46 + h * 0.12 + shiver, sit * 0.06) * ANG(sit * 0.78 + h * 0.1, sin(ph) * 0.05 * w, sin(ph) * 0.06 * w + sl * 0.2)
	P.Chest = CF(0, breath * 0.012, 0) * ANG(-sit * 0.42 - h * 0.25 + sl * 0.05, -sin(ph) * 0.08 * w + sl * 0.5, -sin(ph) * 0.05 * w)
	P.Head = ANG(k.pitch - sit * 0.34 - sl * 0.5 + h * 0.2 - w * 0.05 + sin(ph * 2 + 0.6) * 0.04 * w, k.yaw * (1 - w * 0.6) + sl * 0.7, sl * 0.4 + sin(t * 0.4) * 0.05)
	P.Jaw = ANG(-h * 0.5, 0, 0)
	-- lids: shut asleep, half shut when stroked, a slow blink now and then (rest pose = open)
	local shut = max(sl, k.purr * 0.55, 1 - math.min(1, math.abs((t + s.seed) % 5.3 - 0.12) / 0.1)) * (1 - h)
	P.LidR = ANG(-3 * shut, 0, 0)
	P.LidL = P.LidR
	local twitch = max(0, sin(t * 1.7 + s.seed) - 0.96) * 14
	P.EarR = ANG(h * 1.1, -twitch * 0.5 - h * 0.5, -h * 0.8 - sl * 0.2)
	P.EarL = ANG(h * 1.1, h * 0.5, h * 0.8 + sl * 0.2)
	-- every paw is put down on the ground: the leg slides in its socket, inside the fur
	local body = CF(0, 0.78, 0) * P.Body
	local chest = body * CF(0, 0.02, -0.34) * P.Chest
	local function leg(name, off, front)
		local c = ph + off
		local swing, lift = sin(c) * 0.52 * w, max(0, cos(c)) * 0.1 * w
		local fold = if front then -sit * 0.36 + sl * 1.25 else sit * 0.62 + sl * 1.2
		local from = if front then chest * CF(0, -0.18, -0.06) else body * CF(0, -0.16, 0.38)
		local pose = CF(0, 0, if front then -h * 0.04 else 0) * ANG(swing + fold, 0, 0)
		local paw = from * pose * Vector3.new(0, -0.535, if front then -0.01 else 0.06) -- the ankle, 0.085 above the sole
		P[name] = CF(from:VectorToObjectSpace(Vector3.new(0, math.clamp(0.085 + lift - paw.Y, -0.4, 0.4), 0))) * pose
		local pitch = math.asin(math.clamp((from * pose).LookVector.Y, -1, 1))
		P["Paw" .. string.sub(name, 4)] = ANG(-pitch - lift * 4, 0, 0) -- soles flat, toes hanging while the foot is in the air
	end
	leg("LegBL", 0, false) leg("LegFL", -math.pi / 2, true) leg("LegBR", -math.pi, false) leg("LegFR", -math.pi * 1.5, true)
	local lash = if h > 0.3 then 9 else 1.1
	for i = 1, 3 do -- up like a question mark when walking, wrapped round itself asleep, bolt upright and shaking when cross
		local up = (0.5 - i * 0.12) * w + h * (if i == 1 then 1.2 else 0.1) + 0.12 * (1 - sl) - sit * (if i == 1 then 0.5 else -0.1)
		P["Tail" .. i] = ANG(up, sin(t * lash - i * 0.8 + s.seed) * (0.16 + 0.1 * i) * (1 - sl) + sl * 0.85 + sit * 0.6, 0)
	end
end
return catAnim
