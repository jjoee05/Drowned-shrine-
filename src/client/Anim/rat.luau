--!nonstrict
-- THE RAT. Owner: creatures chat. Skeleton: beasts/rat.py. Stands on y = 0.
-- Anim names: idle(loop: sniffs, freezes, turns in jerks) walk = run(loop, follows the speed: low, in bursts) sit(loop, up on its haunches, washing its face) squeak(0.6 → idle) sleep(loop, curled). Attribute: LookAt.
local B = require("./_beast")
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local rad, sin, cos, max, min, floor, pi, clamp = math.rad, math.sin, math.cos, math.max, math.min, math.floor, math.pi, math.clamp
local bump, lerp, hash = B.bump, B.lerp, B.hash
return function(rig, s, t, dt)
	if not rig.d.bones.LoArmR then return end -- the old still model
	dt = clamp(dt, 1e-3, 0.1)
	local P, m, n, at, b = rig.pose, rig.mem, s.anim, s.animT, rig.d.bones
	table.clear(P)
	if n == "squeak" and at > 0.6 then n = "idle" end
	local seed = s.seed or 1
	local u = t + seed * 2.7
	local speed = (s.speed or 0) / (rig.scale or 1)
	local go = B.approach(m, "go", ((n == "walk" or n == "run") and speed > 0.2) and 1 or 0, 14, dt)
	local up = B.approach(m, "up", n == "sit" and 1 or 0, 7, dt)
	local nap = B.approach(m, "nap", n == "sleep" and 1 or 0, 2.5, dt)
	local sq = if n == "squeak" then bump(0, 0.08, 0.3, 0.6, at) else 0
	local awake = (1 - nap) * (1 - go)
	-- it freezes, then a burst of small things
	local i = floor(u * 0.7)
	local busy = if hash(i + 9) > 0.45 then 1 else 0
	local sniff = sin(t * 2 * pi * 8) * (0.35 + 0.65 * busy)
	local hy, hp = (hash(i + 3) - 0.5) * 1.3, (hash(i + 5) - 0.35) * 0.7
	if s.lookAt and s.root then hy, hp = B.gaze(s, V3(0, 0.25, -0.35), s.lookAt, 1.3, 0.6, rig.scale) end
	hy, hp = B.approach(m, "hy", hy * awake, 18, dt), B.approach(m, "hp", hp * awake, 18, dt)
	local breath = sin(u * 2 * pi * lerp(2.0, 1.1, nap))
	-- ── legs: a trot, the body low and long
	local L = clamp(0.32 + speed * 0.10, 0.32, 1.05)
	m.ph = ((m.ph or 0) + speed / L * dt) % 1
	local ph = m.ph
	local duty = clamp(0.62 - speed * 0.03, 0.40, 0.62)
	local wag, bob = sin(ph * 2 * pi) * go, cos(ph * 4 * pi) * go
	local wash = up * max(0, sin(u * 0.8)) -- scrubbing its face with both hands
	P.Hips = CF(0, bob * 0.008 - 0.055 * nap - 0.02 * up + 0.015 * sq, 0.02 * up) * A(0.62 * up - 0.02 * go, wag * 0.10 + nap * 0.5, wag * 0.05 + nap * 0.12)
	P.Spine = CF(0, breath * 0.0025, 0) * A(0.35 * up - 0.10 * nap + 0.10 * sq, -wag * 0.12 + nap * 0.75, 0)
	P.Chest = CF(0, breath * 0.002, 0) * A(-0.10 * up - 0.12 * nap, -wag * 0.12 + nap * 0.7, 0)
	P.Neck = A(-0.35 * up + hp * 0.4 + 0.25 * sq - 0.1 * nap, hy * 0.45 + wag * 0.08 + nap * 0.45, 0)
	P.Head = A(-0.35 * up + hp * 0.6 + sniff * 0.035 * awake + 0.2 * sq - wash * (0.45 + 0.14 * sin(t * 15)), hy * 0.55 + nap * 0.3, sin(t * 7.5) * 0.14 * wash)
	P.Jaw = A(-0.4 * sq - 0.03 * max(0, sniff), 0, 0)
	local ear = B.blink(t, seed + 4, 2.7) * 0.4 * awake
	P.EarR, P.EarL = A(-ear - 0.3 * go, 0.25 * sq, 0), A(-B.blink(t, seed + 9, 3.4) * 0.4 * awake - 0.3 * go, -0.25 * sq, 0)
	for k = 1, 7 do -- the tail follows late, a slow wave that runs down it
		local w = sin(u * 0.9 - k * 0.7) * 0.05 * (1 - nap) + sin(ph * 2 * pi - k * 0.6) * 0.07 * go
		P["Tail" .. k] = A(if k == 1 then -(0.62 * up) * 0.95 + 0.16 * go elseif k <= 3 then -0.05 * go else 0, w + nap * 0.42 + (hash(seed + k) - 0.5) * 0.22, 0)
	end
	for q, e in { "R", "L" } do
		local sx = if e == "R" then 1 else -1
		for _, front in { true, false } do
			local U, K, E = if front then "UpArm" else "Thigh", if front then "LoArm" else "Shin", if front then "Hand" else "Foot"
			local r = b[E .. e].pos
			local f, l = B.step(ph + (if (sx > 0) == front then 0 else 0.5) + (if front then 0 else 0.06), duty)
			local foot = r + V3(0, l * 0.07 * go, -f * L * duty * go)
			local tip = A(-l * 0.8 * go, 0, 0)
			if front and up > 0.01 then -- hands off the ground, held at the chest or rubbing the snout
				local chest = B.fk(rig, P, "Head") * V3(sx * 0.045, -0.10 + 0.035 * sin(t * 15 + (q - 1) * 0.6) * wash, lerp(0.02, -0.12, wash))
				foot = foot:Lerp(chest, up)
				tip = tip:Lerp(A(-0.9, 0, sx * 0.4), up)
			end
			if nap > 0.01 then foot = foot:Lerp((B.fk(rig, P, if front then "Chest" else "Hips") * CF(-b[if front then "Chest" else "Hips"].pos)) * r * V3(0.7, 0, 1) + V3(0, 0.03, 0), nap) end
			B.ik(rig, P, U .. e, K .. e, E .. e, foot, if front then V3(sx * 0.3, -0.1, 1) else V3(sx * 0.4, 0.2, -1))
			B.setRot(rig, P, E .. e, tip)
		end
	end
end
