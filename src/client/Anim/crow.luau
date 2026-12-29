--!nonstrict
-- THE CROW. Owner: creatures chat. Skeleton: beasts/crow.py. Stands on y = 0 (a lamp, a ledge, a shoulder). States: idle walk hop fly takeoff peck preen caw
-- It does nothing slowly: the head goes from place to place in one jerk and stops, first one eye, then the other. It wipes its bill, flicks its wings straight, looks down at what may be food, says its piece bowing.
local B = require("./_beast")
local Wing = require("./_wing")
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, cos, max, min, pi, abs, floor, rad = math.sin, math.cos, math.max, math.min, math.pi, math.abs, math.floor, math.rad
local clamp, ss, hash, bump, lerp = math.clamp, B.ss, B.hash, B.bump, B.lerp
local SHUT = { lie = V3(-0.02, -0.36, 1), out = V3(1, 0.42, 0.12), arm = V3(0.22, -0.55, 1), fore = V3(0.10, 0.42, -1), hand = V3(-0.02, -0.34, 1), sink = 0.125 }
local function leg(rig, P, e, at, pitch, curl)
	local s = if e == "R" then 1 else -1
	local b = rig.d.bones
	local foot = b["Foot" .. e].pos
	local R = A(-pitch, 0, 0)
	local ankle = at + V3(0, foot.Y, 0) + R:VectorToWorldSpace(b["Shank" .. e].pos - foot)
	B.ik(rig, P, "Thigh" .. e, "Shin" .. e, "Shank" .. e, ankle, V3(s * 0.15, 0.1, -1))
	B.setRot(rig, P, "Shank" .. e, R)
	B.setRot(rig, P, "Foot" .. e, A(0, 0, 0))
	P["Toes" .. e], P["Hallux" .. e] = A(-curl, 0, 0), A(curl, 0, 0)
end
return function(rig, s, t, dt)
	if not rig.d.bones.ArmR then return end -- the old still model
	local P, m, a = rig.pose, rig.mem, s.anim
	dt = max(dt, 1e-3)
	local seed = (s.seed or 1) % 91
	local sc = rig.scale or 1
	table.clear(P)
	local speed = (s.speed or 0) / sc
	local fly = a == "fly" or a == "takeoff" or (a == "walk" and speed > 7)
	m.fly = B.approach(m, "flyk", fly and 1 or 0, 9, dt)
	m.go = B.approach(m, "gok", ((a == "walk" or a == "hop") and speed > 0.3 and not fly) and 1 or 0, 9, dt)
	local air, go = m.fly, m.go
	-- what it is up to: a new idea every few seconds
	local n = floor(t / 2.6 + hash(seed) * 5)
	local x = (t / 2.6 + hash(seed) * 5) % 1
	local pick = hash(n * 1.37 + seed)
	local calm = (1 - air) * (1 - go)
	local peck = if a == "peck" then bump(0, 0.10, 0.16, 0.30, (t * 0.9) % 1) elseif pick < 0.16 then bump(0.30, 0.36, 0.42, 0.52, x) + bump(0.55, 0.60, 0.64, 0.74, x) else 0
	local caw = if a == "caw" then bump(0, 0.12, 0.45, 0.7, (t * 1.15) % 1) elseif pick > 0.90 and not s.lookAt then bump(0.1, 0.16, 0.27, 0.36, x) + bump(0.42, 0.48, 0.59, 0.68, x) else 0
	local preen = if a == "preen" then 1 elseif pick > 0.70 and pick < 0.80 then bump(0.05, 0.2, 0.8, 0.95, x) else 0
	local flick = if pick > 0.40 and pick < 0.52 then bump(0.2, 0.25, 0.28, 0.40, x) else 0
	local wipe = if pick > 0.80 and pick < 0.87 then bump(0.1, 0.2, 0.7, 0.85, x) else 0
	peck, caw, preen, flick, wipe = peck * calm, caw * calm, preen * calm, flick * calm, wipe * calm
	-- the head: from stop to stop in a twentieth of a second
	local hn = floor(t * 1.35 + hash(seed + 3))
	local hy, hp, hr = (hash(hn + seed) - 0.5) * 2.5, (hash(hn * 2.1 + seed) - 0.6) * 0.7, (hash(hn * 3.7 + seed) - 0.5) * 0.7
	if s.lookAt and s.root then -- it looks at you with one eye, then the other: never straight
		local v = s.root:PointToObjectSpace(s.lookAt) / sc - V3(0, 0.9, -0.35)
		local side = if hash(floor(t * 0.7) + seed) > 0.5 then 1 else -1
		hy, hp, hr = clamp(math.atan2(-v.X, -v.Z) + side * 0.95, -2.2, 2.2), clamp(math.atan2(v.Y, math.sqrt(v.X * v.X + v.Z * v.Z)), -0.7, 0.8), side * 0.22
	end
	hy, hp, hr = hy * calm * (1 - peck) * (1 - preen) * (1 - caw), hp * calm * (1 - peck) * (1 - preen) * (1 - caw), hr * calm * (1 - preen)
	hy, hp, hr = B.approach(m, "hy", hy, 26, dt), B.approach(m, "hp", hp, 26, dt), B.approach(m, "hr", hr, 26, dt)
	local breath = sin(t * 2 * pi * 0.75)
	-- ── on foot: a rolling walk, or two-footed hops when it is in a hurry
	local hop = if a == "hop" or speed > 2.4 then 1 else 0
	m.ph = ((m.ph or 0) + (if hop == 1 then speed / 1.1 else speed / 0.72) * dt) % 1
	local ph = m.ph
	local up = if hop == 1 then max(0, sin(pi * clamp((ph - 0.3) / 0.7, 0, 1))) * 0.22 * go else 0
	local roll = if hop == 1 then 0 else sin(ph * 2 * pi) * 0.09 * go
	-- ── in the air: the body hangs from the wings, falls a little on the up stroke
	m.beat = ((m.beat or 0) + dt * (if a == "takeoff" then 5.6 else 3.9)) % 1
	local w = m.beat
	local down = if w < 0.55 then 0.5 + 0.5 * cos(pi * w / 0.55) else 0.5 - 0.5 * cos(pi * (w - 0.55) / 0.45) -- 1 = raised, 0 = at the bottom
	local lift = lerp(-32, 58, down)
	local pull = if w >= 0.55 then sin(pi * (w - 0.55) / 0.45) else 0 -- the wing half shuts on its way up
	local pitch = air * -0.42 + peck * -1.05 + caw * -0.30 + wipe * -0.75 + go * -0.06 + preen * 0.05 + calm * 0.05 * (hash(n + seed * 2) - 0.5)
	P.Body = CF(roll * 0.25, (breath * 0.004) * calm - peck * 0.05 - wipe * 0.05 + up + air * (0.10 - 0.05 * cos(2 * pi * w)) - 0.012 * go, 0) * A(pitch, 0, roll * -0.6)
	local undo = -pitch
	local nod = if hop == 1 then 0 else sin(ph * 4 * pi) * 0.05 * go
	P.Neck = CF(0, 0, nod * -0.5) * A(undo * 0.25 - peck * 0.55 - caw * 0.35 + air * 0.35 - wipe * 0.3, hy * 0.35 - preen * 1.1, 0)
	P.Neck2 = CF(0, 0, nod * -0.6 - caw * 0.05) * A(undo * 0.25 - peck * 0.35 + caw * 0.25 - preen * 0.35, hy * 0.35 - preen * 0.9, 0)
	P.Head = A(undo * (0.5 - 0.5 * peck) + hp - peck * 0.15 + caw * 0.30 - preen * (0.75 + 0.12 * sin(t * 22)), hy * 0.3 - preen * 0.6, hr + wipe * sin(t * 26) * 0.7)
	P.Jaw = A(-caw * 0.42 - preen * 0.08 * max(0, sin(t * 22)) - peck * 0.10, 0, 0)
	local shut = B.blink(t, seed, 2.3)
	P.LidR, P.LidL = A(1.25 * shut, 0, 0), A(1.25 * shut, 0, 0)
	P.EyeR, P.EyeL = nil, nil
	Wing.set(rig, P, {
		fold = lerp(1 - 0.10 * caw - 0.30 * flick - 0.12 * preen - 0.25 * up, 0.40 * pull, air), up = lerp(6 * caw + 22 * flick, lift, air), bend = lerp(0, (down - 0.45) * -26, air),
		sweep = air * -6 * (1 - down), twist = air * (w < 0.55 and 14 or -20) * sin(2 * pi * min(1, w / 0.55) * 0.5), fan = air * 6, lag = 0,
	}, SHUT)
	Wing.tail(P, max(air * 0.9, 0.15 + caw * 0.6 + flick * 0.5), 8 * caw + 14 * flick - 6 * peck - air * 8 + 2 * breath * calm - (if go > 0 then nod * 40 else 0), 0)
	for _, e in { "R", "L" } do
		local k = if e == "R" then 1 else -1
		local r = rig.d.bones["Foot" .. e].pos
		local z, y, pit = 0, 0, 0
		if go > 0.05 and hop == 0 then
			local f, l = B.step(ph + (if k > 0 then 0 else 0.5), 0.62)
			z, y, pit = -f * 0.72 * 0.62, l * 0.13, l * 0.9
		elseif go > 0.05 then
			local f, l = B.step(ph + (if k > 0 then 0 else 0.06), 0.34)
			z, y, pit = -f * 1.1 * 0.34, l * 0.26, l * 0.8
		end
		local at = V3(r.X * (1 - 0.25 * go), 0, r.Z + 0.03 * k * (hash(seed + 7) - 0.5) * calm):Lerp(V3(r.X * (1 - 0.25 * go), y, r.Z + z), go)
		at = at:Lerp(P.Body * V3(0, 0, 0) + V3(r.X * 0.7, 0.36, 0.42), air) -- tucked up under the tail
		leg(rig, P, e, at, lerp(pit * go, 1.25, air), lerp(pit * 0.7 * go, 1.1, air))
	end
end
