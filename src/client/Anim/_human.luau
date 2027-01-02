--!nonstrict
-- Shared acting for every person. Owner: people. Pure maths (CFrame/Vector3/math only), so tools/pose can run it.
--
-- HOW IT WORKS. An anim is a small function that writes TARGETS (where the hips, chest, head, hands, brows want to be). Every target is then
-- chased by its own spring: hips are heavy, hands quick, wrists loose. That gives blending between anims, overlap and follow-through for free.
-- Arms and legs are solved by two-bone IK; feet stay planted in the world and take real steps when the body turns or drifts away from them.
-- Hems, cloak, beard, hat tip, hair, basket and satchel are pendulums driven by the real acceleration of the joint they hang from.
--
-- ANIMS (all people): idle walk run talk nod shake think wave offer take flick laugh angry nervous cast hurt down sit work bow point
--   One-shots that settle back into standing by themselves: nod shake flick laugh? (no, loops) hurt bow take(ends holding the thing to the chest).
--   With a real body (client/SkinRig) the hands are folk_acts': every gesture has a life and ends by itself.
--   Beats: flick snaps at 0.45 s, cast releases at 0.30 s, take grabs at 0.45 s, bow is lowest at 0.7 s, down hits the floor at 0.75 s.
-- ATTRIBUTES read here: LookAt, Aim (point/cast direction), Mood (happy sad angry nervous sly afraid surprised proud tired kind cold), SeatHeight (studs, for sit; default 1.75).
-- PERSONA (table passed to Human.new): posture numbers, energy, blink, breath, own anims, fidgets, after(ctx).
local Gait = require("./_gait")
local Folk = require("./folk_acts") -- the hands of real people: every gesture ends
local Fingers = require("./folk_fingers")
local H = {}
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, max, min, exp, pi, sqrt, acos, atan2, asin, floor = math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.pi, math.sqrt, math.acos, math.atan2, math.asin, math.floor
local clamp = math.clamp
local ZERO, ID = V3(0, 0, 0), CFrame.identity

local function ss(a, b, x)
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
local function lerp(a, b, t) return a + (b - a) * t end
local function pulse(t, a, b, c, d) return ss(a, b, t) * (1 - ss(c, d, t)) end -- up a..b, hold, down c..d
local function hash(n) -- 0..1, repeatable
	local x = sin(n * 127.1 + 311.7) * 43758.5453
	return x - floor(x)
end
local function noise(x, seed) -- smooth -1..1
	local i = floor(x)
	local f = x - i
	f = f * f * (3 - 2 * f)
	return lerp(hash(i + seed * 17.3), hash(i + 1 + seed * 17.3), f) * 2 - 1
end
H.ss, H.lerp, H.pulse, H.hash, H.noise = ss, lerp, pulse, hash, noise

-- channel = {rest, stiffness (rad/s), damping}. arms: *R / *L, x = outwards, y from shoulder height, z forward negative, in arm units (1.59 studs = full reach)
local CH = {
	hx = { 0, 8, 0.75 }, hy = { 0, 10, 0.75 }, hz = { 0, 8, 0.75 }, hrx = { 0, 8, 0.75 }, hry = { 0, 7, 0.75 }, hrz = { 0, 8, 0.75 },
	crx = { 0, 8.5, 0.62 }, cry = { 0, 7.5, 0.62 }, crz = { 0, 8, 0.62 },
	nrx = { 0, 10, 0.6 }, nry = { 0, 8.5, 0.7 }, nrz = { 0, 8, 0.6 },
	shR = { 0, 10, 0.6 }, shL = { 0, 10, 0.6 },
	brR = { 0, 15, 0.7 }, brL = { 0, 15, 0.7 }, btR = { 0, 15, 0.8 }, btL = { 0, 15, 0.8 }, lid = { 0, 18, 0.9 }, smR = { 0, 12, 0.75 }, smL = { 0, 12, 0.75 }, jaw = { 0, 34, 0.8 },
}
for _, s in { "R", "L" } do
	CH["ax" .. s] = { 0.22, 11, 0.62 }
	CH["ay" .. s] = { -1.5, 11, 0.62 }
	CH["az" .. s] = { -0.12, 11, 0.62 }
	CH["px" .. s] = { 0.55, 9, 0.8 } -- which way the elbow points
	CH["py" .. s] = { -0.1, 9, 0.8 }
	CH["pz" .. s] = { 1, 9, 0.8 }
	CH["wr" .. s] = { 0, 13, 0.5 } -- wrist bend (+ = fingers forward/up)
	CH["wy" .. s] = { 0, 13, 0.6 } -- wrist side bend
	CH["tw" .. s] = { 0, 11, 0.65 } -- forearm twist (+ = palm turns up / forward)
	CH["gr" .. s] = { 0.12, 15, 0.8 } -- finger curl 0 open .. 1 fist
	CH["idx" .. s], CH["pen" .. s] = { 0, 13, 0.85 }, { 0, 12, 0.9 } -- the first finger out by itself; thumb and two fingers on something thin
end
local LIST = {}
for n, c in CH do table.insert(LIST, { n, c[1], c[2], c[3] }) end

-- set one hand: x out, y, z, then optional elbow direction
local function hand(T, s, x, y, z, px, py, pz)
	T["ax" .. s], T["ay" .. s], T["az" .. s] = x, y, z
	if px then T["px" .. s], T["py" .. s], T["pz" .. s] = px, py, pz end
end
local function wrist(T, s, wr, tw, gr, wy)
	T["wr" .. s], T["tw" .. s], T["gr" .. s], T["wy" .. s] = wr, tw or 0, gr or T["gr" .. s], wy or 0
end
-- hanging arm by angles: pitch forward, abduct outwards, elbow bend
local function hang(T, s, pitch, abd, bend, c)
	local u, l = c.m.ul, c.m.ll
	local a = pitch + bend
	local down = u * cos(pitch) + l * cos(a)
	hand(T, s, 0.0 + abd * down, -down * cos(abd), -(u * sin(pitch) + l * sin(a)), 0.45, -0.1, 1)
end
H.hand, H.wrist, H.hang = hand, wrist, hang

local MOODS = { -- brow lift, brow tilt (+ = worried, - = cross), lid (+ wide, - narrow), smile, head pitch, chest pitch
	happy = { 0.35, 0.1, 0.0, 0.8, 0.03, 0.02 }, kind = { 0.2, 0.25, -0.1, 0.55, -0.02, 0 }, sad = { 0.05, 0.9, -0.35, -0.6, -0.16, -0.06 }, angry = { -0.7, -0.9, -0.1, -0.6, -0.06, -0.06 },
	nervous = { 0.45, 0.85, 0.3, -0.25, -0.04, -0.05 }, sly = { -0.15, -0.35, -0.42, 0.45, -0.05, 0 }, afraid = { 0.8, 1, 0.55, -0.5, 0.04, 0.06 }, surprised = { 1, 0.25, 0.6, 0, 0.05, 0.05 },
	proud = { 0.25, -0.1, -0.2, 0.45, 0.1, 0.08 }, tired = { -0.1, 0.45, -0.5, -0.2, -0.12, -0.07 }, cold = { -0.05, -0.1, -0.12, 0.1, 0.03, 0.02 }, suspicious = { -0.1, -0.3, -0.4, -0.2, -0.03, -0.02 },
}
local function mood(T, name, k)
	local m = MOODS[name or ""]
	if not m then return end
	k = k or 1
	T.brR += m[1] * k
	T.brL += m[1] * k
	T.btR += m[2] * k
	T.btL += m[2] * k
	T.lid += m[3] * k
	T.smR += m[4] * k
	T.smL += m[4] * k
	T.nrx += m[5] * k
	T.crx += m[6] * k
end
H.mood = mood
local function skew(T, k) T.brR += 0.5 * k; T.brL -= 0.35 * k end -- one eyebrow up

local function syllables(t, seed) -- mouth 0..1: words of two to five beats, pauses between phrases
	local p = t * 0.42 + seed
	local talk = ss(0.12, 0.2, p % 1) -- short breath at each phrase start
	local beat = 0.5 + 0.5 * sin(t * 21 + 3 * noise(t * 2.3, seed))
	return talk * (0.25 + 0.75 * beat) * (0.55 + 0.45 * noise(t * 4.1, seed + 5)), talk
end

local A = {}
H.anims = A
function A.idle(T, c)
	local m, P = c.m, c.P
	local w = m.weight -- -1..1: which leg carries him
	T.hx, T.hrz, T.crz, T.nrz = 0.11 * w * P.sway, 0.05 * w * P.sway, -0.06 * w * P.sway, 0.03 * w
	T.hry, T.cry = 0.06 * w, -0.05 * w
	hang(T, "R", 0.02 + 0.03 * w, 0.13 + P.girth * 0.1, 0.28, c)
	hang(T, "L", 0.02 - 0.03 * w, 0.13 + P.girth * 0.1, 0.28, c)
	local f = m.fidget
	if f and c.fidgets then
		local fn = H.fidget[f.name]
		if fn then fn(T, c, f.t) end
	end
end
-- little habits, played now and then while idle; t runs 0..3
H.fidget = {
	chin = function(T, c, t)
		local k = pulse(t, 0, 0.5, 2.1, 2.8)
		hand(T, "R", lerp(T.axR, -0.42, k), lerp(T.ayR, 0.2, k), lerp(T.azR, -0.62, k), 0.8, -0.8, 0.3)
		wrist(T, "R", 0.3 * k + 0.12 * sin(t * 5) * k, 0.4 * k, 0.45)
		T.nrx -= 0.05 * k
		T.nrz += 0.07 * k
		skew(T, 0.6 * k)
	end,
	hat = function(T, c, t) -- settle the hat
		local k = pulse(t, 0, 0.45, 1.0, 1.7)
		hand(T, "R", lerp(T.axR, -0.12, k), lerp(T.ayR, 1.02, k), lerp(T.azR, -0.55, k), 1, 0.1, 0.2)
		wrist(T, "R", 0.2 * k, 0.2 * k, 0.5)
		T.nrx += 0.09 * pulse(t, 0.4, 0.6, 0.8, 1.1) - 0.05 * k
		T.hatTug = 0.12 * pulse(t, 0.45, 0.62, 0.8, 1.05)
	end,
	hands = function(T, c, t) -- rubs his hands together
		local k = pulse(t, 0, 0.4, 2.0, 2.7)
		local r = 0.05 * sin(t * 15) * k
		for i, s in { "R", "L" } do
			local e = i == 1 and 1 or -1
			hand(T, s, lerp(T["ax" .. s], -0.56, k), lerp(T["ay" .. s], -0.62, k), lerp(T["az" .. s], -0.72 + r * e, k), 1, -0.2, 0.4)
			wrist(T, s, 0.15 * k, 0.25 * k, 0.2)
		end
		T.nrx -= 0.12 * k
		T.smR += 0.25 * k
		T.smL += 0.25 * k
	end,
	toes = function(T, c, t) -- rocks on his toes, hands behind the back
		local k = pulse(t, 0, 0.5, 2.3, 2.9)
		local r = max(0, sin(t * 5.2)) * k
		for _, s in { "R", "L" } do hand(T, s, lerp(T["ax" .. s], -0.42, k), lerp(T["ay" .. s], -1.05, k), lerp(T["az" .. s], 0.42, k), 1, 0, 0.6) end
		T.hy += 0.12 * r
		T.tiptoe = r
		T.crx += 0.05 * k
	end,
	crane = function(T, c, t) -- stretches to see past somebody
		local k = pulse(t, 0, 0.45, 1.7, 2.4)
		T.hx += 0.14 * k * c.m.side
		T.crz -= 0.12 * k * c.m.side
		T.hy += 0.05 * k
		T.nrx += 0.06 * k
		T.glanceY = -0.75 * k * c.m.side
		T.brR += 0.4 * k
		T.brL += 0.4 * k
	end,
	cuff = function(T, c, t) -- tugs the left cuff straight
		local k = pulse(t, 0, 0.4, 1.3, 2.0)
		hand(T, "L", lerp(T.axL, -0.3, k), lerp(T.ayL, -0.65, k), lerp(T.azL, -0.75, k), 1, -0.3, 0.4)
		hand(T, "R", lerp(T.axR, -0.75, k), lerp(T.ayR, -0.6 + 0.05 * sin(t * 9) * k, k), lerp(T.azR, -0.72, k), 1, -0.3, 0.4)
		wrist(T, "R", 0.1, 0.4 * k, 0.7 * k + 0.12)
		T.nrx -= 0.2 * k
		T.glanceP = -0.5 * k
		T.markShow = k
	end,
}
function A.talk(T, c)
	A.idle(T, c)
	local t, e = c.at, c.P.energy
	local j, talking = syllables(t, c.seed)
	T.jaw = max(0, j)
	-- a gesture per phrase, the hands take turns; beats land on stressed syllables
	local ph = t * 0.42 + c.seed
	local i, f = floor(ph), ph % 1
	local k = pulse(f, 0.12, 0.3, 0.72, 0.98) * (0.55 + 0.45 * hash(i + 3))
	local beat = max(0, sin(t * 7.3 + noise(t, 2))) * k
	local s = hash(i) > (c.leftBusy and 2 or 0.55) and "L" or "R"
	if c.rightBusy then s = c.leftBusy and nil or "L" end
	local kind = floor(hash(i + 0.5) * 3)
	if s then
		local open = 0.1 + 0.25 * hash(i + 7)
		hand(T, s, lerp(T["ax" .. s], open, k), lerp(T["ay" .. s], -0.5 + 0.16 * e * beat, k), lerp(T["az" .. s], -0.85 - 0.1 * beat, k), 0.8, -0.7, 0.5)
		wrist(T, s, 0.25 * beat, 0.9 * k, 0.1 + (kind == 1 and 0.4 or 0.05) * k)
		if kind == 2 and not (c.leftBusy or c.rightBusy) then -- both hands: "this big"
			local o = s == "R" and "L" or "R"
			hand(T, o, lerp(T["ax" .. o], open, k), lerp(T["ay" .. o], -0.5 + 0.12 * e * beat, k), lerp(T["az" .. o], -0.8, k), 0.8, -0.7, 0.5)
			wrist(T, o, 0.2 * beat, 0.9 * k, 0.1)
		end
	end
	T.crx -= 0.05 * k * e
	T.cry += (s == "L" and -0.08 or 0.08) * k * e
	T.nrx += 0.05 * talking * sin(t * 5.1) * e - 0.05 * beat
	T.nry += 0.07 * noise(t * 1.3, c.seed + 1)
	T.nrz += 0.07 * noise(t * 0.9, c.seed + 2)
	T.brR += 0.35 * beat + 0.2 * noise(t * 1.1, c.seed + 3)
	T.brL += 0.35 * beat + 0.1 * noise(t * 1.4, c.seed + 4)
	T.smR += 0.18 + 0.2 * talking * noise(t * 5, 3)
	T.smL += 0.18 + 0.2 * talking * noise(t * 5, 4)
end
function A.nod(T, c)
	A.idle(T, c)
	local t = c.at
	local d = exp(-t * 1.5) * (t < 1.5 and 1 or 0)
	T.nrx += -0.34 * sin(t * 10.5) * d
	T.crx += -0.05 * sin(t * 10.5 - 0.6) * d
	T.smR += 0.4
	T.smL += 0.4
	T.brR += 0.3 * d
	T.brL += 0.3 * d
end
function A.shake(T, c)
	A.idle(T, c)
	local t = c.at
	local d = exp(-t * 1.1) * (t < 2 and 1 or 0)
	T.nry += 0.5 * sin(t * 9) * d
	T.cry -= 0.06 * sin(t * 9 - 0.7) * d
	T.nrx -= 0.08 * d
	T.lid -= 0.3 * d
	T.brR -= 0.3 * d
	T.brL -= 0.3 * d
	T.smR -= 0.3
	T.smL -= 0.3
end
function A.think(T, c)
	A.idle(T, c)
	local t = c.at
	T.hx, T.hrz, T.crz = 0.1, 0.05, -0.05
	T.crx -= 0.03
	hand(T, "L", -0.62, -0.72, -0.5, 1, -0.4, 0.3) -- left arm folded, right elbow resting on it
	wrist(T, "L", 0.2, 0.3, 0.4)
	local tap = max(0, sin(t * 6.5)) * ss(0.2, 0.5, sin(t * 0.9))
	if not c.rightBusy then
		hand(T, "R", -0.44, 0.16 + 0.02 * tap, -0.6, 0.75, -1, 0)
		wrist(T, "R", 0.35 + 0.2 * tap, 0.35, 0.55)
	end
	T.nrx += 0.1
	T.nrz += 0.13
	T.nry += 0.12
	T.glanceP, T.glanceY = 0.42, -0.35 + 0.5 * noise(t * 0.45, c.seed) -- eyes hunt the ceiling
	T.brR += 0.55
	T.brL -= 0.3
	T.smR -= 0.35
	T.lid -= 0.05
end
function A.wave(T, c)
	A.idle(T, c)
	local t = c.at
	local w = sin(t * 10.5)
	local s = c.rightBusy and "L" or "R"
	hand(T, s, 0.36 + 0.24 * w, 0.62, -0.36, 1, -0.6, 0.2)
	wrist(T, s, 0.05, 1.5, 0, 0.45 * sin(t * 10.5 - 1.1))
	T.crz += (s == "R" and -0.07 or 0.07)
	T.nrz += (s == "R" and 0.1 or -0.1) + 0.03 * w
	T.hy += 0.02 * abs(w)
	T.brR += 0.6
	T.brL += 0.6
	T.smR += 0.9
	T.smL += 0.9
end
function A.offer(T, c)
	A.idle(T, c)
	local t = c.at
	local k = ss(0, 0.5, t)
	hand(T, "R", -0.24, lerp(-0.7, -0.44, k) + 0.012 * sin(t * 2.2), -lerp(0.5, 1.22, k), 0.7, -0.9, 0.4)
	wrist(T, "R", 0.12, 1.1, c.held and 0.5 or 0.05)
	T.crx -= 0.12 * k
	T.hrx -= 0.05 * k
	T.cry += 0.14 * k
	T.hz -= 0.1 * k
	T.brR += 0.45
	T.brL += 0.45
	T.smR += 0.35
	T.smL += 0.35
	T.markShow = k
end
function A.take(T, c)
	A.idle(T, c)
	local t = c.at
	local out, back = ss(0, 0.36, t), ss(0.52, 1.05, t)
	hand(T, "R", lerp(-0.2, -0.42, back), lerp(lerp(-0.8, -0.42, out), -0.45, back), -lerp(lerp(0.4, 1.28, out), 0.72, back), 0.7, -0.9, 0.4)
	wrist(T, "R", 0.1 + 0.3 * back, lerp(0.5, 0.9, out), t < 0.4 and 0 or 0.75)
	if back > 0 then -- the other hand comes over to admire it
		hand(T, "L", lerp(0.2, -0.32, back), lerp(-1.4, -0.52, back), -lerp(0.2, 0.74, back), 0.8, -0.8, 0.4)
		wrist(T, "L", 0.2, 0.9 * back, 0.3)
	end
	T.crx -= 0.13 * out * (1 - back) + 0.02
	T.hz -= 0.12 * out * (1 - back)
	T.nrx -= 0.26 * back
	T.glanceP = -0.55 * back
	T.brR += 0.5 * out
	T.brL += 0.5 * out
	T.smR += 0.6 * back
	T.smL += 0.6 * back
	T.markShow = out
	T.stiff = 1.35
end
function A.flick(T, c)
	A.idle(T, c)
	local t = c.at
	local wind, snap, rest = ss(0, 0.32, t), ss(0.4, 0.5, t), ss(1.1, 1.8, t)
	local k = wind - snap
	local w = snap * (1 - rest)
	hand(T, "R", lerp(0.0, 0.35, k) - 0.1 * w, lerp(-0.6, 0.5, k) + 0.28 * w, -(0.65 + 0.6 * w - 0.5 * k), 0.9, -0.5, 0.3)
	wrist(T, "R", 0.9 * k - 0.25 * w, 0.35, 0.8)
	hand(T, "L", lerp(0.2, 0.62, wind * (1 - rest)), lerp(-1.4, -0.75, wind * (1 - rest)), 0.05, 0.6, 0, 1)
	T.cry += 0.3 * k - 0.26 * w
	T.crx += 0.1 * k - 0.12 * w
	T.hz += 0.09 * k - 0.12 * w
	T.hy -= 0.08 * k + 0.03 * w
	T.lid += 0.25 * k - 0.45 * pulse(t, 0.4, 0.46, 0.6, 0.8) + 0.5 * pulse(t, 0.7, 0.9, 1.4, 1.9)
	T.brR += 0.7 * snap - 0.4 * k
	T.brL += 0.7 * snap - 0.4 * k
	T.jaw = 0.55 * pulse(t, 0.55, 0.7, 1.2, 1.6)
	T.stiff = t > 0.38 and t < 0.9 and 2.4 or 1.4
end
function A.laugh(T, c)
	A.idle(T, c)
	local t = c.at
	local k = ss(0, 0.4, t)
	local ha = abs(sin(t * 8.6)) * (0.65 + 0.35 * noise(t * 0.8, c.seed))
	T.crx += (0.13 + 0.06 * ha) * k
	T.nrx += (0.2 + 0.1 * ha) * k
	T.hy -= 0.05 * ha
	T.shR += 0.09 * ha
	T.shL += 0.09 * ha
	T.jaw = (0.45 + 0.5 * ha) * k
	T.smR += 1.1 * k
	T.smL += 1.1 * k
	T.lid -= 0.75 * k
	T.brR += 0.5 * k
	T.brL += 0.5 * k
	T.btR += 0.2
	T.btL += 0.2
	hand(T, "L", -0.52 - 0.0 * ha, -0.75 + 0.05 * ha, -0.52 - c.P.girth * 0.35, 1, -0.4, 0.3) -- holds his belly
	wrist(T, "L", 0.3, 0.3, 0.15)
	if not c.rightBusy then
		hand(T, "R", 0.16, -0.85 + 0.12 * ha, -0.42 - c.P.girth * 0.2, 1, -0.2, 0.5)
		wrist(T, "R", 0.2, 0.5, 0.2)
	end
	T.nrz += 0.08 * sin(t * 1.7)
end
function A.angry(T, c)
	A.idle(T, c)
	local t = c.at
	local jab = max(0, sin(t * 8)) * ss(-0.2, 0.4, sin(t * 1.7))
	mood(T, "angry", 1)
	T.crx -= 0.1
	T.hz -= 0.05
	T.shR += 0.08
	T.shL += 0.08
	hand(T, "L", 0.18, -1.0, -0.12, 1, 0, 0.5) -- fist on the hip
	wrist(T, "L", -0.6, -0.6, 0.9)
	if not c.rightBusy then
		hand(T, "R", -0.1, -0.15 + 0.1 * jab, -0.75 - 0.22 * jab, 0.9, -0.8, 0.2) -- the finger wags
		wrist(T, "R", 0.25 - 0.5 * jab, 0.5, 0.55)
	end
	T.nrx -= 0.1 * jab
	T.nry += 0.06 * sin(t * 4)
	T.jaw = 0.6 * max(0, syllables(t, c.seed)) + 0.1
end
function A.nervous(T, c)
	A.idle(T, c)
	local t = c.at
	local q = noise(t * 2.6, c.seed)
	mood(T, "nervous", 1)
	T.shR += 0.14
	T.shL += 0.14
	T.crx -= 0.07
	T.hx += 0.07 * noise(t * 1.1, c.seed + 9)
	local r = 0.05 * sin(t * 7 + q)
	if not c.rightBusy then
		hand(T, "R", -0.55, -0.58 + r, -0.66, 1, -0.6, 0.3) -- wrings his hands
		wrist(T, "R", 0.5 + r * 5, 0.2 + r * 6, 0.65)
	end
	if not c.leftBusy then
		hand(T, "L", -0.5, -0.63 - r, -0.58, 1, -0.6, 0.3)
		wrist(T, "L", 0.4 - r * 5, 0.5, 0.45)
	end
	T.nrx -= 0.05
	local d = floor(t * 1.4 + c.seed)
	T.glanceY = hash(d) > 0.45 and (hash(d + 0.3) - 0.5) * 1.8 or nil
	T.jaw = 0.12 * ss(0.5, 0.8, noise(t * 3, 4))
end
function A.cast(T, c)
	A.idle(T, c)
	local t = c.at
	local wind, go, rest = ss(0, 0.2, t), ss(0.24, 0.32, t), ss(0.75, 1.25, t)
	local k, w = wind - go, go * (1 - rest)
	local ay, ap = c.aimYaw, c.aimPitch
	hand(T, "R", lerp(-0.1, 0.42, k) - 0.32 * w - ay * 0.6 * w, lerp(-0.45, 0.45, k) + (0.32 + ap * 0.9) * w, -(0.6 + 0.88 * w - 0.75 * k), 0.8, -0.4, 0.6)
	wrist(T, "R", 0.7 * k - 0.35 * w, 0.2, 0.85)
	hand(T, "L", 0.45, lerp(-1.1, -0.35, max(k, w)), 0.38 * w - 0.35 * k, 0.6, -0.4, 1)
	wrist(T, "L", -0.3 * w, 0.8, 0.05)
	T.cry += 0.45 * k + 0.55 * w * 0.6 + ay * 0.5
	T.hry += 0.15 * k + ay * 0.3
	T.crx += 0.08 * k - 0.13 * w
	T.hz += 0.14 * k - 0.2 * w
	T.hy -= 0.16
	T.lunge = 0.6
	mood(T, "angry", 0.7)
	T.lid += 0.25
	T.jaw = 0.5 * w
	T.stiff = 2.2
	T.fight = true
end
function A.hurt(T, c)
	A.idle(T, c)
	local t = c.at
	local k = exp(-t * 2.4) * ss(0, 0.05, t)
	T.crx -= 0.55 * k
	T.crz += 0.25 * k * c.m.side
	T.cry += 0.3 * k * c.m.side
	T.hz += 0.38 * k
	T.hy -= 0.22 * k
	T.nrx += 0.35 * k
	T.lid -= 1.3 * k
	T.btR += 0.9 * k
	T.btL += 0.9 * k
	T.smR -= 1 * k
	T.smL -= 1 * k
	T.jaw = 0.7 * k
	T.hatHop = 0.3 * k
	for _, s in { "R", "L" } do
		hand(T, s, lerp(T["ax" .. s], -0.2, k), lerp(T["ay" .. s], 0.05, k), lerp(T["az" .. s], -0.62, k), 1, -0.3, 0.2)
		wrist(T, s, -0.4 * k, 1.2 * k, 0.1)
	end
	T.stiff = 2
end
function A.down(T, c) -- knees go, then over on to the side; breathing continues
	local t = c.at
	local k1, k2 = ss(0, 0.4, t), ss(0.3, 0.78, t)
	local breathe = sin(c.t * 1.7) * 0.02
	T.lie = k2
	T.hy = -lerp(0.9 * k1, c.m.hip - 0.42, k2)
	T.hz = 0.25 * k1 + 0.1 * k2
	T.hrx = 0.25 * k1 * (1 - k2)
	T.crx = -0.3 * k1 * (1 - k2) - 0.2 * k2 + breathe
	T.nrx = -0.35 * k1 + 0.05 * k2
	T.nrz = 0.25 * k2
	T.lid = -1.6 * ss(0.4, 0.9, t)
	T.btR, T.btL = 0.6, 0.6
	T.smR, T.smL = -0.4, -0.4
	T.jaw = 0.25 * k2
	hand(T, "R", lerp(0.3, -0.35, k2), lerp(-0.9, -0.35, k2), lerp(-0.4, -0.85, k2), 0.5, -0.5, 0.5)
	hand(T, "L", lerp(0.4, 0.15, k2), lerp(-0.8, 0.35, k2), lerp(-0.3, -0.8, k2), 0.6, 0, 0.6)
	wrist(T, "R", 0.4, 0.3, 0.35)
	wrist(T, "L", 0.3, 0.6, 0.3)
	T.stiff = 1.5
	T.noLook = true
end
function A.sit(T, c)
	local t = c.at
	T.sit = 1
	T.hy = -(c.m.hip - (c.s.attr("SeatHeight") or 1.75) / c.scale - 0.32)
	T.hz = 0.15
	T.hrx = 0.06
	T.crx = 0.02 + 0.03 * noise(t * 0.3, c.seed)
	T.crz = 0.04 * noise(t * 0.23, c.seed + 1)
	for _, s in { "R", "L" } do
		hand(T, s, -0.06, -1.02, -0.72, 0.9, -0.2, 0.6) -- hands on the knees
		wrist(T, s, 0.5, 0.1, 0.25)
	end
	T.axR += 0.02 * sin(t * 1.2)
end
function A.work(T, c) -- whittling at a bench: long strokes away, short pulls back, blows the dust off
	A.idle(T, c)
	local t = c.at
	local u = (t * 1.15) % 1
	local st = u < 0.62 and ss(0, 0.62, u) or 1 - ss(0.62, 1, u)
	local blow = pulse(t % 7.4, 5.7, 6.0, 6.5, 6.8)
	T.crx -= 0.2 + 0.05 * st + 0.06 * blow
	T.hrx -= 0.05
	T.nrx -= 0.26 + 0.06 * blow
	T.cry += 0.1 * (st - 0.5)
	hand(T, "L", -0.44, -0.66, -0.78, 1, -0.3, 0.4)
	wrist(T, "L", 0.2, 0.7, 0.8)
	hand(T, "R", -0.36 + 0.14 * st, -0.6 - 0.05 * sin(u * pi) + 0.1 * blow, -(0.62 + 0.38 * st * (1 - blow)), 0.9, -0.4, 0.6)
	wrist(T, "R", 0.25 - 0.3 * st, 0.15, 0.85)
	T.glanceP, T.glanceY = -0.6, 0.05 * sin(t * 2)
	T.lid -= 0.15
	T.brR -= 0.2
	T.brL -= 0.2
	T.smR += 0.35 * (1 - blow) -- tongue-in-the-corner concentration
	T.jaw = 0.25 * blow
end
function A.bow(T, c)
	A.idle(T, c)
	local t = c.at
	local k = pulse(t, 0.1, 0.7, 1.05, 1.75)
	T.hrx -= 0.42 * k
	T.crx -= 0.42 * k
	T.nrx -= 0.22 * k - 0.1 * pulse(t, 0, 0.12, 0.15, 0.3)
	T.hz += 0.3 * k
	T.hy -= 0.06 * k
	if not c.rightBusy then
		hand(T, "R", lerp(T.axR, -0.5, k), lerp(T.ayR, -0.55, k), lerp(T.azR, -0.62, k), 1, -0.3, 0.4) -- hand on heart
		wrist(T, "R", 0.3 * k, 0.2 * k, 0.12)
	end
	hand(T, "L", lerp(T.axL, 0.5, k), lerp(T.ayL, -0.95, k), lerp(T.azL, 0.55, k), 0.6, 0, 1) -- the other sweeps out behind
	wrist(T, "L", -0.3 * k, 0.6 * k, 0.05)
	T.lid -= 0.7 * k
	T.smR += 0.3
	T.smL += 0.3
end
function A.point(T, c)
	A.idle(T, c)
	local t = c.at
	local k = ss(0.05, 0.4, t)
	local ay, ap = c.aimYaw, c.aimPitch
	local s = (ay > 0.5 or c.rightBusy) and "L" or "R"
	local e = s == "R" and 1 or -1
	local bob = 0.02 * sin(t * 6) * exp(-max(0, t - 0.5))
	hand(T, s, -0.1 * k - e * sin(ay) * 1.45 * k, lerp(-0.9, 0.02 + 1.3 * sin(ap) + bob, k), -cos(ay) * lerp(0.4, 1.5, k), 0.7, -0.6, 0.5)
	wrist(T, s, 0.05, 0.25, 0.35)
	T.cry += clamp(ay, -1, 1) * 0.45 * k
	T.crx -= 0.05 * k
	T.hry += ay * 0.15 * k
	T.brR += 0.35
	T.brL += 0.35
	T.pointing = s
	T.markShow = s == "L" and k or 0
end

-- ===== solver =====
local function limbIK(S, P, pole, l1, l2, flip)
	local d = P - S
	local dist = clamp(d.Magnitude, abs(l1 - l2) + 0.03, (l1 + l2) * 0.9985)
	local dir = d.Magnitude > 1e-4 and d.Unit or V3(0, -1, 0)
	local a = acos(clamp((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1))
	local pp = pole - dir * pole:Dot(dir)
	if pp.Magnitude < 1e-3 then pp = V3(0.01, 0, flip and -1 or 1) end
	pp = pp.Unit
	local u = dir * cos(a) + pp * sin(a)
	local w = ((S + dir * dist) - (S + u * l1)).Unit
	local X = pp:Cross(dir)
	if flip then X = -X end
	local Y1, Y2 = -u, -w
	return CFrame.fromMatrix(ZERO, X, Y1, X:Cross(Y1)), CFrame.fromMatrix(ZERO, X, Y2, X:Cross(Y2)), u, w
end
local function pend(m, key, dt, tx, tz, w, z) -- two-axis pendulum angle; returns pitch, roll
	local p = m[key]
	if not p then
		p = { tx, tz, 0, 0 }
		m[key] = p
	end
	p[3] += (w * w * (tx - p[1]) - 2 * z * w * p[3]) * dt
	p[4] += (w * w * (tz - p[2]) - 2 * z * w * p[4]) * dt
	p[1] += p[3] * dt
	p[2] += p[4] * dt
	return p[1], p[2]
end
local REAL = Folk.build(H)
local DEF = { -- persona defaults
	sway = 1, energy = 1, girth = 0, lean = 0, neck = 0, head = 0, breath = 1, breathRate = 1.75, blink = { 2.2, 5.5 }, stance = 1, gaze = 1, bounce = 1, swing = 1, stride = 1, tall = 0, torso = 0, headFirst = false, lids = 0, brows = 0,
	fidgets = { "chin", "hands", "crane", "toes" },
}

local function init(rig, P, s)
	local m, b = rig.mem, rig.d.bones
	m.human = true
	m.corners = rig.corners == true -- Shared/FolkSmile
	m.real = rig.person ~= nil -- a body made to measure (client/SkinRig)
	if m.real then -- who he is, as a number: his own habits are his, every day he comes
		local n = 7
		for i = 1, #rig.person do n = (n * 31 + string.byte(rig.person, i)) % 9973 end
		m.whoN, m.person = n * 0.137, rig.person
	end
	m.chest0, m.neck0, m.head0 = b.Chest.off.Position, b.Neck.off.Position, b.Head.off.Position
	m.hip = b.Hips.pos.Y
	m.sh = { R = b.UpperArmR.pos - b.Chest.pos, L = b.UpperArmL.pos - b.Chest.pos }
	m.ul, m.ll = (b.LowerArmR.pos - b.UpperArmR.pos).Magnitude, (b.HandR.pos - b.LowerArmR.pos).Magnitude
	m.k = (m.ul + m.ll) / 1.59
	m.ul /= m.k
	m.ll /= m.k
	m.th = { R = b.ThighR.pos - b.Hips.pos, L = b.ThighL.pos - b.Hips.pos }
	m.l1, m.l2, m.ankle = (b.ShinR.pos - b.ThighR.pos).Magnitude, (b.FootR.pos - b.ShinR.pos).Magnitude, b.FootR.pos.Y
	m.x, m.v = {}, {}
	m.ball, m.heel = if b.ToeR then b.FootR.pos.Z - b.ToeR.pos.Z else 0.165 * (m.l1 + m.l2), 0.085 * (m.l1 + m.l2)
	m.gb = { w = 0 }
	m.foot = {}
	m.phase = hash(s.seed)
	m.weight, m.nextShift = hash(s.seed + 1) > 0.5 and 1 or -1, 2
	m.side = hash(s.seed + 2) > 0.5 and 1 or -1
	m.nextFidget, m.fidgetN = 3 + 5 * hash(s.seed + 3), 0
	m.gy, m.gp, m.gyT, m.gpT, m.nextGaze = 0, 0, 0, 0, 0
	m.blinkAt, m.blink = 1 + 2 * hash(s.seed + 4), 9
	m.vel, m.acc = ZERO, ZERO
	m.clock = 0
	m.has = {}
	for n in b do m.has[n] = true end
end

function H.new(persona)
	local P = setmetatable(persona or {}, { __index = DEF })
	return function(rig, s, t, dt)
		local m = rig.mem
		dt = clamp(dt, 1e-3, 1 / 24)
		if not m.human then init(rig, P, s) end
		m.clock += dt
		local clock, seed, scale, pose, has = m.clock, (s.seed or 1) % 997, rig.scale, rig.pose, m.has
		local Pm = m.persona or P -- a model may swap persona per Look (customer does)
		-- ---- motion of the root in the world ----
		local root = s.root
		local speed = s.speed or 0
		local inv = CFrame.fromMatrix(ZERO, root.XVector, root.YVector, root.ZVector):Inverse()
		local wv = m.lastRoot and (root.Position - m.lastRoot.Position) / dt or ZERO
		if wv.Magnitude > 60 then wv = ZERO end
		local lv = inv * wv
		if lv.Magnitude < 0.05 and speed > 0.5 then lv = V3(0, 0, -speed) end
		local yawRate = 0
		if m.lastRoot then
			local r = m.lastRoot:ToObjectSpace(root)
			yawRate = clamp(atan2(-r.LookVector.X, -r.LookVector.Z) / dt, -8, 8)
		end
		m.yawRate = lerp(m.yawRate or 0, yawRate, 1 - exp(-dt * 12))
		local v0 = m.vel
		m.vel = v0:Lerp(lv, 1 - exp(-dt * 14))
		m.acc = m.acc:Lerp((m.vel - v0) / dt, 1 - exp(-dt * 10))
		m.lastRoot = root
		-- ---- anim bookkeeping ----
		local anim = s.anim or "idle"
		if anim ~= m.anim then
			m.prev, m.anim, m.t0 = m.anim, anim, clock
			m.fidget = nil
			m.side = -m.side
		end
		local at = (s.animT and s.animT > 0) and s.animT or clock - m.t0
		if clock > m.nextShift then
			m.weight = hash(clock) > 0.25 and -m.weight or m.weight * 0.3
			if abs(m.weight) < 0.05 then m.weight = m.side end
			m.nextShift = clock + 3.5 + 5 * hash(clock + seed)
			if hash(clock * 1.3 + seed) > 0.6 and not m.saying then m.stood = clock % 97 end -- and now and then stands another way
		end
		if m.fidget then
			m.fidget.t += dt
			if m.fidget.t > 3 then m.fidget = nil end
		elseif anim == "idle" and speed < 0.4 and clock > m.nextFidget then
			m.fidgetN += 1
			m.nextFidget = clock + (if m.real then 11 else 7) + 9 * hash(clock * 1.7 + seed)
			local l = if m.real then Folk.fidgets else Pm.fidgets
			if #l > 0 then m.fidget = { name = l[1 + floor(hash(m.fidgetN * 3.3 + seed) * #l * 0.999)], t = 0 } end
		end
		local moving = ss(0.25, 2.2, speed)
		if anim == "down" or anim == "sit" then moving = 0 end
		local running = ss(9, 13, speed)
		-- ---- targets ----
		local T = {}
		for i = 1, #LIST do T[LIST[i][1]] = LIST[i][2] end
		local c = m.ctx
		if not c then
			c = { m = m }
			m.ctx = c
		end
		c.P, c.s, c.t, c.at, c.seed, c.scale, c.rig, c.dt = Pm, s, clock, at, seed, scale, rig, dt
		c.fidgets = speed < 0.4
		c.held = m.held
		c.rightBusy, c.leftBusy = m.rightBusy, m.leftBusy
		c.aimYaw, c.aimPitch = 0, 0
		local headW = m.headPos or V3(0, m.hip + 2, 0)
		local aim = s.aim or s.lookAt
		if aim then
			local d = root:PointToObjectSpace(aim) / scale - V3(0, headW.Y - 0.8, 0)
			c.aimYaw, c.aimPitch = clamp(atan2(-d.X, -d.Z), -1.5, 1.5), clamp(atan2(d.Y, sqrt(d.X * d.X + d.Z * d.Z)), -0.9, 0.9)
		end
		c.carrying = m.real and s.attr("Holding") ~= nil and not m.held or nil
		c.tone = m.tone
		-- a gesture is over when its time is up, whether or not anybody says so: back to standing, or to talking while the voice goes on
		local act = anim
		if m.real then -- never twice at the same speed
			if m.rateFor ~= m.t0 then m.rateFor, m.rate = m.t0, 0.92 + 0.18 * hash(m.t0 * 7.7 + seed) end
			if not Folk.LEAD[act] then c.at = max(0, at - 0.14) * m.rate end
		end
		if Folk.life[act] and at > (if m.real and not Folk.LEAD[act] then Folk.life[act] / m.rate + 0.1 else Folk.life[act]) and not (act == "point" and s.aim and at < 4) then act = "idle" end
		if m.real and act == "idle" and (m.voice or m.saying) then act = "talk" end
		local set0 = if m.real then REAL else A
		local fn = (Pm.anims and Pm.anims[act]) or set0[act] or A[act]
		if act == "walk" or act == "run" or not fn then fn = (Pm.anims and Pm.anims.idle) or set0.idle end
		if act == "talk" and anim ~= "talk" then
			m.talkT = m.talkT or clock
			c.at = clock - m.talkT
		else m.talkT = nil end
		m.wandK = nil -- only the swish holds a wand by its own rule (day_swish)
		c.act = act
		fn(T, c)
		if m.real then Folk.seat(T, c, dt, m.vel.Magnitude) end
		if m.real then Folk.speak(T, c) end
		if Pm.tweak then Pm.tweak(T, c, anim) end -- one person's own habits, before the springs
		if anim ~= "down" then
			mood(T, s.mood, 0.8)
			T.crx += Pm.lean
			T.nrx += Pm.head - Pm.lean * 0.8
		end
		T.lid += Pm.lids
		T.brR += Pm.brows
		T.brL += Pm.brows
		-- ---- walk and run ----
		local cyc = 1.9 + 0.25 * speed * Pm.stride + m.l1 - 1.17
		-- a walk is _gait's; only running and fighting feet are still these ones
		local W
		local afoot = running < 0.3 and not T.sit and not T.lie and not T.fight and not Pm.oldWalk
		m.way = m.way or Gait.of(s.who, seed)
		if afoot and m.foot.L then
			local on = m.walk and m.walk.on
			W = Gait.step(m, root, scale, speed, root:VectorToWorldSpace(m.vel), dt, if m.real then Folk.going(m, s.attr("Going")) else m.way)
			if on and not W then
				m.nextShift = clock + 2
				-- the foot that is in front stays there and rests; only the one behind is brought up. One step, not a shuffle
				local r, l = root:PointToObjectSpace(m.foot.R.p), root:PointToObjectSpace(m.foot.L.p)
				if m.real then m.weight = (if r.Z < l.Z then -1 else 1) * max(0.6, abs(m.weight)) end
			end
		elseif m.walk then m.walk.on, m.walk.w = false, 0 end
		local gb = m.gb
		if W then for n, val in W do if type(val) == "number" then gb[n] = val end end else for n, val in gb do gb[n] = val * exp(-dt * (n == "w" and 6 or 8)) end end
		if not afoot then m.phase = (m.phase + speed * dt / scale / cyc) % 1 end
		local ph = m.phase * 2 * pi
		if afoot then
			if gb.w > 0.01 then T.grR, T.grL = max(T.grR, 0.42 * gb.w), max(T.grL, 0.42 * gb.w) end
		elseif moving > 0 then
			local mv, rn, B = moving, running, Pm.bounce
			local amp = mv * lerp(0.75, 1.05, clamp(speed / 8, 0, 1))
			T.hy += mv * (lerp(-0.08 - 0.055 * cos(2 * ph - 0.35) * B, -0.2 + 0.15 * sin(2 * ph + 0.9) * B, rn))
			T.hx = T.hx * (1 - mv) - mv * lerp(0.1, 0.03, rn) * sin(ph + 0.35) * Pm.sway
			T.hrz = T.hrz * (1 - mv) - amp * 0.06 * sin(ph + 0.2) * Pm.sway
			T.hry = T.hry * (1 - mv) - amp * lerp(0.13, 0.2, rn) * cos(ph)
			T.crz = T.crz * (1 - mv) + amp * 0.05 * sin(ph - 0.1) * Pm.sway
			T.cry = T.cry * (1 - mv) + amp * lerp(0.2, 0.34, rn) * cos(ph - 0.25)
			T.hrx -= mv * lerp(0.03, 0.12, rn)
			T.crx -= mv * lerp(0.035, 0.16, rn) + amp * 0.025 * cos(2 * ph)
			T.nrx += mv * (lerp(0.03, 0.18, rn) + 0.03 * cos(2 * ph - 0.9))
			for _, k in { "R", "L" } do
				if not ((k == "R" and m.rightBusy) or (k == "L" and m.leftBusy) or (T.pointing == k) or T.fight) then
					local sw = -cos(ph + (k == "R" and 0 or pi) - 0.2) * amp * Pm.swing
					local X, Y, Z = T["ax" .. k], T["ay" .. k], T["az" .. k]
					local keep = (anim == "walk" or anim == "run" or anim == "idle") and 1 or 0.35
					hang(T, k, sw * lerp(0.42, 0.75, rn) + 0.05, 0.14 + Pm.girth * 0.1 + 0.06 * rn, lerp(0.35, 1.5, rn) + max(0, sw) * 0.35, c)
					local w = mv * keep
					T["ax" .. k], T["ay" .. k], T["az" .. k] = lerp(X, T["ax" .. k] - 0.12 * rn, w), lerp(Y, T["ay" .. k], w), lerp(Z, T["az" .. k], w)
					T["gr" .. k] = lerp(T["gr" .. k], lerp(0.2, 0.75, rn), w)
				end
			end
			T.stiff = max(T.stiff or 1, 1 + mv * lerp(0.9, 1.6, rn))
		end
		if m.busyArms then m.busyArms(T, c) end -- staff, basket, cane…
		-- ---- where to look: the eyes jump first, the head follows, the chest comes last ----
		local gy, gp
		local eyes = m.real and not s.aim and at > 0 and act == anim and Folk.EYES[act]
		if eyes and at < eyes[3] and not (at > 0.35 and (T.glanceY or T.glanceP)) then
			gy, gp = eyes[1], eyes[2]
		elseif T.glanceY or T.glanceP then
			gy, gp = T.glanceY or 0, T.glanceP or 0
		elseif s.lookAt and not T.noLook then
			local d = root:PointToObjectSpace(s.lookAt) / scale - headW
			gy, gp = atan2(-d.X, -d.Z), atan2(d.Y, sqrt(d.X * d.X + d.Z * d.Z))
			if abs(gy) > 2.3 then gy = 0 end
			gy, gp = clamp(gy, -1.45, 1.45), clamp(gp, -0.8, 0.8)
			if m.aside and m.real then
				gy += 0.34 * m.aside * m.side
				gp += if m.tone == "shy" or m.tone == "sad" then -0.22 else 0.07
			elseif m.saying then
				m.awayAt = max(m.awayAt or 0, clock + 0.8)
			elseif clock > (m.awayAt or 0) and not Pm.stare then -- nobody stares without a break
				if clock > (m.awayAt or 0) + 0.5 + 0.5 * hash(floor(clock)) then m.awayAt = clock + 3 + 5 * hash(clock + 2) end
				gy += 0.28 * m.side
				gp -= 0.12
			end
		else
			if clock > m.nextGaze then
				m.nextGaze = clock + 0.9 + 3 * hash(clock * 3.1 + seed)
				local far = moving > 0.5 and 0.35 or 1
				m.wy, m.wp = (hash(clock + 5) - 0.5) * 1.5 * far, (hash(clock + 6) - 0.45) * 0.45 * far
			end
			gy, gp = m.wy or 0, m.wp or 0
		end
		if T.noLook then gy, gp = 0, 0 end
		if abs(gy - m.gyT) + abs(gp - m.gpT) > 0.09 and clock > (m.sacc or 0) then
			if abs(gy - m.gyT) > 0.5 and m.blink > 1 and not Pm.noBlink then m.blink = 0 end -- people blink on big glances
			m.gyT, m.gpT, m.sacc = gy, gp, clock + 0.11
		end
		local ek = 1 - exp(-dt * 34)
		m.gy += (m.gyT - m.gy) * ek
		m.gp += (m.gpT - m.gp) * ek
		local lk = T.lie and 0 or 1
		if m.real then -- the head is after the eyes, the chest after the head
			local h, h2, b = m.look or { 0, 0, 0, 0, 0 }, 1 - exp(-dt / 0.055), 1 - exp(-dt / 0.21)
			m.look = h
			h[1] += (m.gyT - h[1]) * h2
			h[2] += (m.gpT - h[2]) * h2
			h[3] += (h[1] - h[3]) * h2
			h[4] += (h[2] - h[4]) * h2
			h[5] += (h[3] - h[5]) * b
			T.nry += h[3] * 0.6 * Pm.gaze * lk
			T.nrx += h[4] * 0.62 * Pm.gaze * lk
			T.cry += h[5] * 0.19 * Pm.gaze * lk * (1 - moving * 0.6)
			T.hry += h[5] * 0.05 * Pm.gaze * lk * (1 - moving)
			for i, k in { "R", "L" } do -- hands are alive: fingers settle, wrists turn a little, never both alike
				T["gr" .. k] += 0.07 * noise(clock * 0.7 + i * 9, seed + 21) + 0.04 * noise(clock * 2.1 + i * 5, seed + 22)
				T["wr" .. k] += 0.05 * noise(clock * 0.55 + i * 7, seed + 23)
				T["tw" .. k] += 0.05 * noise(clock * 0.43 + i * 3, seed + 24)
				T["az" .. k] += 0.014 * noise(clock * 0.8 + i * 4, seed + 25)
				T["ax" .. k] += 0.010 * noise(clock * 0.6 + i * 6, seed + 26)
			end
			m.ahead, m.armsOn = 0, 0
			if not (T.sit or T.lie or T.fight) then m.ahead, m.armsOn = Folk.weight(m, m.vel, dt) end
			if not m.rightBusy and not c.carrying then T.azR -= 1.15 * m.armsOn end
			if not m.leftBusy then T.azL -= 0.95 * m.armsOn end
			Folk.relay(m, T, dt)
		else
			T.nry += m.gyT * 0.6 * Pm.gaze * lk
			T.nrx += m.gpT * 0.62 * Pm.gaze * lk
			T.cry += m.gyT * 0.17 * Pm.gaze * lk * (1 - moving * 0.6)
		end
		-- ---- springs ----
		local x, v, stiff = m.x, m.v, T.stiff or 1
		if m.real then
			Folk.round(T, x, "R")
			Folk.round(T, x, "L")
		end
		for i = 1, #LIST do
			local l = LIST[i]
			local n = l[1]
			local w, z, target = l[3] * (stiff > 1 and i > 0 and stiff or 1), l[4], T[n]
			local most = 1.5 * (math.sqrt(z * z + 1) - z) -- a spring stepped at a low frame rate must stay under this or it blows up (stable below 2 x)
			if w * dt > most then w = most / dt end
			local xi, vi = x[n], v[n]
			if not xi then xi, vi = target, 0 end
			vi += (w * w * (target - xi) - 2 * z * w * vi) * dt
			xi += vi * dt
			x[n], v[n] = xi, vi
		end
		-- ---- breathing ----
		local br = sin(clock * Pm.breathRate + seed) * Pm.breath * (1 + 0.8 * running)
		local lie = T.lie or 0
		m.lie = lerp(m.lie or 0, lie, 1 - exp(-dt * 14))
		-- ---- trunk ----
		local tall, torso = Pm.tall, Pm.torso
		local g0 = 1 - 0.85 * gb.w
		local ghrx, ghrz, gcrx, gcrz = x.hrx + (gb.hrx or 0), x.hrz * g0 + (gb.hrz or 0), x.crx + (gb.crx or 0) - 0.62 * (m.ahead or 0), x.crz * g0 + (gb.crz or 0)
		local hips = CF(x.hx * g0 + (gb.hx or 0), m.hip + tall + x.hy + (gb.hy or 0) + 0.006 * br, x.hz + (gb.hz or 0) - 0.45 * (m.ahead or 0)) * ANG(0, x.hry * g0 + (gb.hry or 0), 0) * ANG(ghrx, 0, ghrz)
		if m.lie > 0.001 then hips = CF(0, 0, 0) * CF(hips.Position) * ANG(0, 0.35 * m.lie, 0) * ANG(0, 0, -1.42 * m.lie * m.side) * ANG(x.hrx, 0, 0) end
		local function set(bone, cf) pose[bone] = scale == 1 and cf or CF(cf.Position * scale) * cf.Rotation end
		set("Hips", CF(0, -m.hip, 0) * hips)
		local chestP = CF(0, torso + 0.016 * br, 0) * ANG(0, x.cry + (gb.cry or 0), 0) * ANG(gcrx + 0.014 * br, 0, gcrz)
		set("Chest", chestP)
		local chest = hips * CF(m.chest0) * chestP
		-- the neck shares the turn with the head
		local ny, nx, nz = clamp(x.nry + (gb.nry or 0), -1.25, 1.25), clamp(x.nrx + (gb.nrx or 0) + 0.5 * (m.ahead or 0) - 0.07 * (T.beat or 0), -0.85, 0.75), x.nrz + (gb.nrz or 0)
		if m.real and not T.noLook and not T.lie and not Folk.BOWS[c.act] then -- a face is not hidden under its own hat brim: from about twenty degrees on, the eyes go down and the head stays
			local all = ghrx + gcrx + nx
			if all < -0.26 then nx += -0.26 - 0.15 * (1 - exp((all + 0.26) / 0.15)) - all end
			nx = min(nx, 0.75)
		end
		local neckP = CF(0, Pm.neckUp or 0, 0) * ANG(0, ny * 0.35, 0) * ANG(nx * 0.35 + Pm.neck, 0, nz * 0.4)
		local headP = ANG(0, ny * 0.65, 0) * ANG(nx * 0.65 - Pm.neck - 0.02 * br, 0, nz * 0.6)
		set("Neck", neckP)
		set("Head", headP)
		local head = chest * CF(m.neck0) * neckP * CF(m.head0) * headP
		m.headPos = head * V3(0, 0.5, 0)
		if m.real then -- where his own chin and knees are, seen from his chest: hands that touch themselves really touch
			local eyes = rig.d.bones.EyeR
			local ep = if eyes then eyes.off.Position else V3(0, 0.4, -0.35)
			m.faceK = if eyes then clamp(abs(ep.X) / 0.093, 0.7, 1.15) else 1 -- a child's mouth is a small mouth
			m.chin = chest:PointToObjectSpace(head * V3(0.03, ep.Y - 0.40, ep.Z - 0.06))
			m.chestCF = chest
		end
		-- ---- face ----
		m.blink += dt
		if clock > m.blinkAt and not Pm.noBlink and m.blink > 0.5 then
			m.blink = 0
			m.blinkAt = clock + lerp(Pm.blink[1], Pm.blink[2], hash(clock * 5.7))
			if hash(clock * 9.1) > 0.82 then m.blinkAt = clock + 0.32 end -- a double blink
		end
		local function lidShut(d) return d < 0.07 and d / 0.07 or max(0, 1 - (d - 0.07) / 0.13) end
		local bR, bL = lidShut(m.blink), lidShut(m.blink)
		if s.tells and s.tells.LateBlink then bL = m.blink > 0.27 and lidShut((m.blink - 0.27) * 0.55) or (m.blink < 0.2 and 0 or 0) end
		local lid = clamp(x.lid, -1.9, 0.9)
		local ht = head.LookVector
		local hy, hp = atan2(-ht.X, -ht.Z), asin(clamp(ht.Y, -1, 1))
		local ey, ep = clamp(m.gy - hy, -0.55, 0.55), clamp(m.gp - hp, -0.42, 0.42)
		if lie > 0 then ey, ep = 0, -0.2 end
		ey += 0.018 * noise(clock * 2.1, seed + 4)
		ep += 0.012 * noise(clock * 1.7, seed + 5)
		if Pm.headFirst then ey, ep = clamp(m.eyeStill and ey or 0, -0.1, 0.1), ep * 0.3 end
		-- a smile is not drawn, it happens: one corner goes first and stays a little higher (whose, is his own), the cheeks come after it and push the lower lids up, and the eyes narrow
		local lead = if hash(seed * 3.7) > 0.5 then "R" else "L"
		local joy = m.joy or { R = 0, L = 0, cheek = 0 }
		m.joy = joy
		if m.real then
			local want = max(0, min(x.smR, x.smL))
			joy.lead = lerp(joy.lead or 0, want, 1 - exp(-dt * 9))
			joy.R = lerp(joy.R, joy.lead * (if lead == "R" then 1 else 0.80), 1 - exp(-dt * (if lead == "R" then 30 else 5)))
			joy.L = lerp(joy.L, joy.lead * (if lead == "L" then 1 else 0.80), 1 - exp(-dt * (if lead == "L" then 30 else 5)))
			-- anger: the lower lids harden and the lips are pressed together. fear: the mouth is pulled wide, not down
			local bent = (x.btR + x.btL) / 2
			joy.cross = lerp(joy.cross or 0, clamp((-bent - 0.15) / 0.6, 0, 1), 1 - exp(-dt * 7))
			joy.fear = lerp(joy.fear or 0, clamp((bent - 0.3) / 0.4, 0, 1) * clamp((x.lid - 0.12) / 0.28, 0, 1), 1 - exp(-dt * 9))
			joy.cheek = lerp(joy.cheek, clamp((joy.lead - 0.22) / 0.68, 0, 1), 1 - exp(-dt * 4.5))
		end
		for _, k in { "R", "L" } do
			local e = k == "R" and 1 or -1
			local b = k == "R" and bR or bL
			set("Eye" .. k, ANG(ep, 0, 0) * ANG(0, ey - e * 0.025, 0))
			local open = 0.42 * lid * (1 - 0.6 * joy.cheek) - 0.07 * joy.cheek + 0.55 * max(0, ep) + 0.5 * min(0, ep)
			local bt = x["bt" .. k]
			if m.real then bt += 0.62 * clamp(1 + bt, 0, 1) - 0.55 * joy.cheek end -- the made faces were born with their brows down: the whole queue looked cross with you. At rest they are easy; who means to be angry still is
			set("Lid" .. k, ANG(lerp(clamp(open, -0.95, 0.4), -0.98, b), 0, e * (-0.16 * bt) * (1 - b)))
			local br2 = x["br" .. k] + (if m.real then 0.10 * clamp(1 + bt, 0, 1) else 0)
			set("Brow" .. k, CF(0, 0.062 * clamp(br2, -1.1, 1.3) - 0.022 * b, 0) * ANG(0, 0, -e * 0.3 * clamp(bt, -1.2, 1.2)))
			local sm = clamp(x["sm" .. k], -1.2, 1.3)
			if m.real and sm > 0 then sm = min(sm, 1) + joy[k] - max(0, min(x.smR, x.smL)) end -- what is meant for one corner only stays
			if has["Cheek" .. k] then
				local q = max(joy.cheek, 0.62 * (joy.cross or 0)) * (if k == lead then 1 else 0.88)
				set("Cheek" .. k, CF((m.faceK or 1) * V3(e * 0.010 * q, 0.033 * q, -0.021 * q)))
			end
			if m.real and m.corners then sm += 0.40 * clamp(1 + sm * 3, 0, 1) end -- and the corners of the mouth do not hang
			if m.real then -- a made face (Shared/FolkSmile). Until 31 Dec the bone lifted the MIDDLE of the lip: whoever was happy frowned
				local up, dn = max(0, sm) * (if s.who and s.who.grin then s.who.grin else 1), max(0, -sm) -- grin: a small face has a small smile (PeopleWay)
				local fk = m.faceK or 1
				local cross, fear = joy.cross or 0, joy.fear or 0
				dn *= 1 - 0.45 * cross - 0.60 * fear
				local lp = (m.lips or 0) - 0.30 * cross + 0.75 * fear -- speaking: + wide (ee), - round and pushed out (oo)
				if m.corners then set("Mouth" .. k, CF(fk * V3(e * (0.034 * up - 0.008 * dn + (if lp > 0 then 0.020 else 0.034) * lp), 0.026 * up - 0.026 * dn - 0.004 * abs(lp), 0.027 * up + (if lp < 0 then 0.030 else 0.010) * lp)))
				else set("Mouth" .. k, CF(0, -0.024 * up + 0.016 * dn, 0.008 * up) * ANG(0, 0, e * (0.30 * up - 0.20 * dn))) end
			else set("Mouth" .. k, CF(0, 0.012 * sm, 0) * ANG(0, 0, e * 0.24 * sm)) end
		end
		local jaw = clamp(x.jaw, 0, 1.1)
		if m.real then -- the bone of a made body lies just behind the lips; a jaw hangs by the ears. So it goes down and back as well as round (until 31 Dec nobody's mouth could be seen to open)
			local oo = max(0, -(m.lips or 0))
			set("Jaw", CF((m.faceK or 1) * V3(0, -(0.082 - 0.022 * oo) * jaw, 0.022 * jaw - 0.012 * oo)) * ANG(-0.20 * jaw, 0, 0))
		else set("Jaw", ANG(-0.2 * jaw, 0, 0)) end
		-- ---- arms ----
		m.armW = (m.armW or 0) + (gb.w - (m.armW or 0)) * (1 - exp(-dt * (if m.real then 5.5 else 60))) -- arms fall into step a little after the feet
		local lowerR, lowerL
		for _, k in { "R", "L" } do
			local e = k == "R" and 1 or -1
			local S0 = m.sh[k]
			local up = x["sh" .. k] + 0.012 * br + 0.045 * (T.beat or 0) -- a clap shakes the shoulders
			local S = V3(S0.X, S0.Y + up, S0.Z)
			local K = m.k
			local hx_, hy_, hz_, px_, py_, pz_ = x["ax" .. k], x["ay" .. k], x["az" .. k], x["px" .. k], x["py" .. k], x["pz" .. k]
			if m.armW > 0.01 and not ((k == "R" and (m.rightBusy or c.carrying)) or (k == "L" and m.leftBusy) or T.pointing == k or T.fight) then
				local G2 = m.arm or {}
				m.arm = G2
				local swing = gb["pitch" .. k] or 0
				if m.real and swing < 0 and not Folk.slim(s.girth) then swing *= 0.3 end -- a cloak or a wide coat holds the arm back
				hang(G2, k, swing, (gb["abd" .. k] or 0.1) + Pm.girth * 0.08, gb["bend" .. k] or 0.3, c)
				local w = min(1, m.armW * 1.02) * ((anim == "walk" or anim == "run" or anim == "idle") and 1 or 0.35)
				hx_, hy_, hz_ = lerp(hx_, G2["ax" .. k] - (gb["in" .. k] or 0), w), lerp(hy_, G2["ay" .. k], w), lerp(hz_, G2["az" .. k], w)
				px_, py_, pz_ = lerp(px_, 0.4, w), lerp(py_, -0.1, w), lerp(pz_, 1, w)
			end
			if m.real and running > 0.02 and not (T.fight or T.sit or T.lie) then -- running: too quick for the springs. The elbow drives back past the ribs, the fist comes up in front of the chest
				local G2 = m.arm or {}
				m.arm = G2
				local go = -cos(m.phase * 2 * pi + (if k == "R" then 0 else pi) - 0.1) * Pm.swing
				local tight = if Folk.slim(s.girth) then 1 else 0.6
				hang(G2, k, -0.22 + 0.80 * go * (if go < 0 then tight else 1), 0.16 + Pm.girth * 0.08, 1.45 + 0.30 * go, c)
				local w = running * moving
				hx_, hy_, hz_ = lerp(hx_, G2["ax" .. k] - 0.20 * max(0, go), w), lerp(hy_, G2["ay" .. k], w), lerp(hz_, G2["az" .. k], w)
				px_, py_, pz_ = lerp(px_, 0.35, w), lerp(py_, -0.1, w), lerp(pz_, 1, w)
			end
			if T.open then hx_ += T.open * (if k == "R" then 1 else 0.7) end
			local reach = V3(e * hx_ * K, hy_ * K, hz_ * K)
			if m.real then reach = Folk.clear(reach, S0.X, s.girth) end
			local tgt = S0 + reach
			-- raised arms lift the shoulder with them
			local lift = clamp((hy_ + 0.35) * 0.09, 0, 0.13)
			S += V3(0, lift, 0)
			local r1, r2 = limbIK(S, tgt, V3(e * px_, py_, pz_), m.ul * K, m.ll * K)
			set("UpperArm" .. k, CF(0, up + lift, 0) * r1)
			local tw = x["tw" .. k]
			if m.real then tw = -1.5 * clamp(tw, -0.5, 1.45) end -- a made body's palm rests against its thigh; + turns it up
			local half = if m.real then 0.45 * tw else 0
			set("LowerArm" .. k, r1:Inverse() * r2 * ANG(0, e * half, 0))
			-- loose wrist: the hand trails behind quick moves
			local hv = V3(e * v["ax" .. k], v["ay" .. k], v["az" .. k]) * K
			local lag = clamp(hv:Dot(r2.ZVector) * 0.055, -0.55, 0.55)
			local mark = (k == "L" and T.markShow or 0)
			local wr, wy = x["wr" .. k] + lag + (gb["wrist" .. k] or 0), x["wy" .. k]
			if m.real then wr, wy = clamp(wr, -0.32, 0.32), wy + 0.24 * ss(-1.25, -0.7, hy_) + 0.4 * clamp(x["wr" .. k], -0.6, 0.6) end -- wrists bend back, they do not flop
			local hp2 = ANG(0, e * tw, 0) * ANG(wr, 0, e * wy)
			local busy = m.busyHand and m.busyHand[k] and m.busyHand[k](chest * CF(S) * r2.Rotation, c)
			if busy then hp2 = busy end
			local want = T["hold" .. k] -- a hand that has to lie just so on something: { how it is turned in the room, how much }
			if want then hp2 = hp2:Lerp((chest.Rotation * r2.Rotation):Inverse() * want[1], want[2]) end
			set("Hand" .. k, ANG(0, -e * half, 0) * hp2)
			set("Fingers" .. k, ANG(0, 0, -e * 1.25 * clamp(x["gr" .. k], -0.1, 1.05)))
			local own = k == "R" and (m.held or s.attr("Holding") ~= nil) and x.penR < 0.3 -- round a wand, not beside it
			if has["Index1" .. k] then
				if own then x["gr" .. k] = max(x["gr" .. k], 0.80) end
				local g, p, n = x["gr" .. k], x["idx" .. k] - x["pen" .. k], (m.fingN or 0) + 1
				m.fingN = n
				if n % 8 < 2 or abs(g - (m["fingG" .. k] or 9)) + abs(p - (m["fingP" .. k] or 9)) > 0.012 then -- a hand at rest is not worked out afresh every frame
					m["fingG" .. k], m["fingP" .. k] = g, p
					Fingers.set(set, k, e, g, { t = clock, life = 0.035, point = clamp(x["idx" .. k], 0, 1), pinch = clamp(x["pen" .. k], 0, 1) })
				end
			end
			local elbow = chest * CF(S) * r1 * V3(0, -m.ul * K, 0)
			local wristCF = CF(elbow) * (chest.Rotation * r2) * CF(0, -m.ll * K, 0) * hp2
			m["hand" .. k] = wristCF
			m["up" .. k] = r1
		end
		-- ---- legs: planted feet ----
		local w1 = m.wide or 0
		local lunge = T.lunge or 0
		local plant = {}
		for i, k in { "R", "L" } do
			local e = k == "R" and 1 or -1
			local f = m.foot[k]
			local st = m.th[k].X * e * (Pm.stance or 1) + 0.05 + w1
			local want = V3(e * (st + 0.1 * lunge), 0, (e > 0 and -0.35 or 0.45) * lunge + (e == m.side and -0.06 or 0.05))
			local wantYaw = -e * (0.16 + 0.1 * lunge)
			if m.real and lunge == 0 and not T.sit then
				local free = if m.weight * e > 0.05 then 0 else 1 -- the leg that only rests: a little ahead, a little out, toes turned away
				want = V3(e * (0.21 + (if m.way then m.way.width * 0.5 else 0.07) + 0.09 * free), 0, 0.05 - 0.2 * free)
				wantYaw = -e * (0.12 + 0.24 * free)
			end
			if not f then
				f = { p = root * (want * scale), y = wantYaw, lift = 0, st = nil }
				m.foot[k] = f
				f.yw = 0
			end
			-- standing: keep the foot where it is in the world; step when it is too far off
			local lp = root:PointToObjectSpace(f.p) / scale
			f.y = f.y - yawRate * dt
			local off = (lp - want) * V3(1, 0, 1)
			local other = m.foot[k == "R" and "L" or "R"]
			f.off = off.Magnitude -- the foot that is further from its place goes first
			if f.st then
				f.st += dt / 0.27
				local q = ss(0, 1, f.st)
				lp = f.from:Lerp(want, q)
				f.y = lerp(f.fy, wantYaw, q)
				f.lift = (1 - cos(2 * pi * min(1, f.st))) * 0.085
				if f.st >= 1 then f.st, f.lift = nil, 0 end
			elseif ((off.Magnitude > 0.2 and off.Magnitude >= (other and other.off or 0) - 0.02) or abs(f.y - wantYaw) > 0.3) and not (other and other.st) and (if afoot then not W else moving < 0.4) then
				f.st, f.from, f.fy = 0, V3(lp.X, 0, lp.Z), f.y
			end
			local pos, pitch, yaw = V3(lp.X, f.lift, lp.Z), -f.lift * 1.2, f.y
			local toe, wf = 0, W and W.feet[k]
			if off.Magnitude > 1.6 then pos, yaw = want, wantYaw end
			if wf then
				pos, pitch, yaw, toe = wf.ankle - V3(0, m.ankle, 0), wf.pitch, wf.yaw, wf.toe
				f.th = pitch
			elseif afoot and (f.th or 0) ~= 0 then -- the last of the roll dies away
				f.th = f.th * exp(-dt * 12)
				if abs(f.th) < 0.01 then f.th = 0 end
				pitch += f.th
				local piv, h = if f.th > 0 then -m.heel else m.ball, m.ankle -- the ankle carried round by the ball of the foot, just as _gait left it
				local fore, high = piv - piv * cos(f.th) - h * sin(f.th), h * cos(f.th) - piv * sin(f.th) - h
				pos += V3(-sin(yaw) * fore, high, -cos(yaw) * fore)
				toe = max(0, -f.th)
			end
			if not afoot and moving > 0 then -- the gait: ground speed and foot speed match, so feet do not skate
				local p = (m.phase + (k == "R" and 0 or 0.5)) % 1
				local stance = lerp(0.6, 0.37, running)
				local a = cyc * stance / 2
				local gx, gz, y, pt = e * st * lerp(0.55, 0.35, running), 0, 0, 0
				if p < stance then
					local q = p / stance
					gz = lerp(-a, a, q)
					pt = 0.32 * (1 - ss(0, 0.2, q)) - 0.75 * ss(0.58, 1, q)
				else
					local q = (p - stance) / (1 - stance)
					local eq = q - sin(2 * pi * q) / (2 * pi) * 0.55
					gz = lerp(a, -a, eq)
					y = lerp(0.34, 0.62, running) * sin(pi * min(1, q * 1.04)) ^ 1.2 * (1 - 0.25 * q)
					pt = lerp(-0.75, 0.32, ss(0.05, 0.85, q)) - 0.35 * running * sin(pi * q)
				end
				-- strafing/backwards: steer the gait along the real direction of travel
				local d = m.vel * V3(1, 0, 1)
				local dir = d.Magnitude > 0.8 and d.Unit or V3(0, 0, -1)
				local gp3 = V3(gx, 0, 0) + dir * -gz * 1 + V3(0, y + 0.42 * max(0, -pt) * 0.55, 0.04)
				pos = pos:Lerp(gp3, moving)
				pitch = lerp(pitch, pt, moving)
				yaw = lerp(yaw, -e * 0.07, moving)
				f.st = nil
				f.y = yaw
				lp = V3(pos.X, 0, pos.Z)
			end
			if T.sit then
				local q = V3(e * (st + 0.08), 0, -0.82 - (e == m.side and 0.12 or 0))
				if T.out then q = V3(e * (st + 0.16), 0.04, -(m.ul and (m.l1 + m.l2) * (if e == m.side then 0.97 else 0.80))) end -- on the ground, the legs out in front of him, one knee up
				local k = T.sitK or T["seat" .. k] or 1
				pos, pitch, yaw = pos:Lerp(q, k) + V3(0, (if T.out then 0.35 * T.out else 0.14) * sin(pi * k), 0), (T.out or 0) * k * (if e == m.side then 0.75 else 0.25), lerp(yaw, -e * (0.12 + 0.2 * (T.out or 0)), k)
			end
			if T.tiptoe then pos += V3(0, 0.16 * T.tiptoe, 0); pitch -= 0.38 * T.tiptoe end
			local step = T["step" .. k] -- dancing: this foot leaves the ground, 1 = to the height of the other shin
			if step then pos += V3(0, 0.85 * step, -0.52 * step); pitch -= 0.7 * step end
			if not wf then f.p = root * (V3(lp.X, 0, lp.Z) * scale) end
			if m.tap and m.weight * e < 0 and not wf and lunge == 0 then pitch += 0.30 * m.tap end -- the foot he does not stand on taps
			if has["Toe" .. k] then set("Toe" .. k, ANG(toe, 0, 0)) end
			local hipJ = hips * m.th[k]
			local foot
			if m.lie > 0.02 then -- on the ground: relaxed, one knee drawn up
				local b1, b2 = (e == m.side) and 0.75 or 0.25, (e == m.side) and -1.15 or -0.45
				local r1, r2 = ANG(b1, 0, e * 0.06), ANG(b2, 0, 0)
				pose["Thigh" .. k] = (pose["Thigh" .. k] or ID):Lerp(r1, 1 - exp(-dt * 11))
				pose["Shin" .. k] = (pose["Shin" .. k] or ID):Lerp(r2, 1 - exp(-dt * 11))
				pose["Foot" .. k] = (pose["Foot" .. k] or ID):Lerp(ANG(-0.5, 0, 0), 1 - exp(-dt * 11))
				plant[k] = { 0, 0 }
			else
				local ank = pos + V3(0, m.ankle, 0)
				local hr = hips.Rotation
				local hi = hr:Inverse()
				local l1, l2 = m.l1 * (1 + tall / (m.l1 + m.l2)), m.l2 * (1 + tall / (m.l1 + m.l2))
				-- if the leg cannot reach, come up on the toes rather than stretch
				local reach = (ank - hipJ).Magnitude - (l1 + l2) * 0.996
				if reach > 0 then
					local up = min(0.35, reach * 1.25)
					ank += V3(0, up, 0)
					pitch -= up * 1.1
				end
				local r1, r2, u, w = limbIK(ZERO, hi * (ank - hipJ), hi * V3(e * (wf and 0.05 or 0.16) - sin(yaw) * 0.6, 0, -1), l1, l2, true)
				set("Thigh" .. k, r1)
				if T.sit then m["knee" .. k], m["hipJ" .. k] = hipJ + hr * r1 * V3(0, -l1, 0), hipJ end
				set("Shin" .. k, CF(0, -(l1 - m.l1), 0) * (r1:Inverse() * r2))
				local desired = ANG(0, yaw, 0) * ANG(pitch, 0, 0)
				set("Foot" .. k, CF(0, -(l2 - m.l2), 0) * ((hr * r2):Inverse() * desired))
				local wu = hr * u
				local dn = max(0.3, hipJ.Y - ank.Y)
				plant[k] = { atan2(-wu.Z, -wu.Y), atan2(-(ank.Z - hipJ.Z), dn), (ank.X - hipJ.X) / dn }
			end
			m["footCF" .. k] = CF(pos)
		end
		-- ---- cloth, hair and hats ----
		local acc, vel = m.acc, m.vel
		local bodyV = m.lastHips and (hips.Position - m.lastHips) / dt or ZERO
		m.bodyA = (m.bodyA or ZERO):Lerp(m.lastBodyV and (bodyV - m.lastBodyV) / dt or ZERO, 1 - exp(-dt * 18))
		m.lastHips, m.lastBodyV = hips.Position, bodyV
		local ax, az = clamp(acc.X + m.bodyA.X * 0.5, -40, 40), clamp(acc.Z + m.bodyA.Z * 0.5, -40, 40)
		local drag = clamp(vel.Z * 0.026, -0.5, 0.4) -- walking forward (−Z) blows cloth back (−pitch)
		local swirl = clamp(m.yawRate, -6, 6)
		local wind = 0.012 * noise(clock * 0.6, seed) + 0.008 * sin(clock * 1.3 + seed)
		local flat = 1 - m.lie
		local function hangBone(bone, key, parentPitch, parentRoll, k, w, z, lo, hi, extraRoll, extraPitch)
			if not has[bone] then return 0, 0 end
			local tx = -parentPitch * 0.85 * flat + (drag + az * 0.011) * k + wind + (extraPitch or 0)
			local tz = -parentRoll * 0.85 * flat - (vel.X * 0.02 + ax * 0.01) * k + (extraRoll or 0)
			local a, b = pend(m, key, dt, tx, tz, w, z)
			local q = m[key]
			if lo and a < lo then a = lo; q[1] = lo; q[3] = max(q[3], 0) end
			if hi and a > hi then a = hi; q[1] = hi; q[3] = min(q[3], 0) end
			set(bone, ANG(a, 0, b))
			return a, b
		end
		local hipP, hipR = ghrx, ghrz
		local chP, chR = hipP + gcrx, hipR + gcrz
		if not m.skirtRest then m.skirtRest = 0.12 end
		local rs = m.skirtRest
		local sitK = T.sit and 0.8 or 1
		local fR = max(plant.R[1], plant.R[2]) * sitK - rs - hipP * 0
		local fL = max(plant.L[1], plant.L[2]) * sitK - rs - hipP * 0
		hangBone("SkirtFR", "sFR", hipP, hipR, 0.55, 11, 0.38, max(-0.12, if T.sit then min(0.80, fR) else fR), nil, 0.03 * abs(swirl) + max(0, (plant.R[3] or 0)) * 0.5, 0.03 * abs(swirl))
		hangBone("SkirtFL", "sFL", hipP, hipR, 0.55, 10.4, 0.38, max(-0.12, if T.sit then min(0.80, fL) else fL), nil, -0.03 * abs(swirl) + min(0, (plant.L[3] or 0)) * 0.5, 0.03 * abs(swirl))
		local bk = min(plant.R[1], plant.R[2], plant.L[1], plant.L[2]) + rs + 0.03
		local sB = hangBone("SkirtB", "sB", hipP, hipR, 0.9, 9, 0.32, nil, min(0.05, bk) + (T.sit and 0.3 or 0), -0.04 * swirl, -0.04 * abs(swirl) - (T.sit and 0.12 or 0))
		-- raised or spread arms carry the cloak with them
		local function armOut(k) return clamp(-(m["up" .. k].YVector.X) * (k == "R" and 1 or -1) - 0.2, 0, 1) end
		local oR, oL = armOut("R"), armOut("L")
		local cb = min(0.02, sB * 0.8 + 0.06, bk * 0.7 + 0.06) + max(0, -chP) * 0.85
		hangBone("CloakBR", "cBR", chP, chR, 1.15, 7.2, 0.27, nil, cb, 0.32 * oR - 0.05 * swirl, -0.06 * abs(swirl) - 0.1 * running)
		hangBone("CloakBL", "cBL", chP, chR, 1.1, 6.8, 0.27, nil, cb, -0.32 * oL - 0.05 * swirl, -0.06 * abs(swirl) - 0.1 * running)
		local fc = max(0, fR, fL) * 0.55
		hangBone("CloakFR", "cFR", chP, chR, 0.5, 8.5, 0.32, max(-0.04 - chP * 0.5, fc), 0.9, 0.1 * oR, 0.02)
		hangBone("CloakFL", "cFL", chP, chR, 0.5, 8.1, 0.32, max(-0.04 - chP * 0.5, fc), 0.9, -0.1 * oL, 0.02)
		-- head things feel the head's own motion
		local hpos = head.Position
		local hvv = m.lastHead and (hpos - m.lastHead) / dt or ZERO
		m.headA = (m.headA or ZERO):Lerp(m.lastHV and (hvv - m.lastHV) / dt or ZERO, 1 - exp(-dt * 16))
		m.lastHead, m.lastHV = hpos, hvv
		local hyr = m.lastHY and clamp((hy - m.lastHY) / dt, -9, 9) or 0
		m.lastHY = hy
		m.hyr = lerp(m.hyr or 0, hyr, 1 - exp(-dt * 14))
		local ha = V3(clamp(acc.X + m.headA.X, -45, 45), clamp(m.headA.Y, -45, 45), clamp(acc.Z + m.headA.Z, -45, 45))
		local hr = atan2(head.XVector.Y, head.YVector.Y)
		if lie > 0 then hr, hp = 0, 0 end
		local function headBone(bone, key, grav, k, w, z, lo, hi, base)
			if not has[bone] then return end
			local tx = -hp * grav + (drag * 0.8 + ha.Z * 0.012) * k + (base or 0)
			local tz = -hr * grav - ha.X * 0.01 * k + m.hyr * 0.045 * k
			local a, b = pend(m, key, dt, tx, tz, w, z)
			a, b = clamp(a, lo, hi), clamp(b, -0.5, 0.5)
			set(bone, ANG(a, 0, b))
		end
		local chin = max(0, chP - hp) -- how far the head is down on the chest: a beard swings, but it does not go through him
		headBone("Beard1", "b1", 0.45, 0.45, 11, 0.35, -0.12 + 1.30 * chin, 0.6 + 0.6 * chin, 0.05 * jaw + max(0, -hp) * 0.25)
		headBone("Beard2", "b2", 0.3, 0.9, 8.5, 0.24, -0.25 + 0.95 * min(chin, 0.6), 0.7, max(0, -hp) * 0.2)
		headBone("HairB", "hb", 0.55, 0.8, 8.8, 0.3, -0.5, 0.12)
		if has.HatTip then -- the tip whips the other way: it stands up instead of hanging
			local a, b = pend(m, "ht", dt, -ha.Z * 0.02 - drag * 0.9 + 0.012 * ha.Y, ha.X * 0.018 - m.hyr * 0.07, 9.5, 0.17)
			set("HatTip", ANG(clamp(a, -0.7, 0.7), 0, clamp(b, -0.7, 0.7)))
		end
		if has.Hat then
			local h = pend(m, "hat", dt, clamp(-ha.Y * 0.0016, 0, 0.12) + (T.hatHop or 0), 0, 16, 0.45)
			local off = T.hatOff or 0 -- lifted to you (folk_acts wave): up, a little to his right, and tipped
			local hatP = CF(0.13 * off, max(-0.03, h) - (T.hatTug or 0) * 0.35 + (0.30 + (T.hatUp or 0)) * off, -0.10 * off) * ANG((T.hatTug or 0) * 1.1 - max(0, h) * 0.5 - (0.42 - 0.9 * (T.hatUp or 0)) * off, 0, max(0, h) * 0.8 * m.side - 0.22 * off)
			m.hatH = (m.hatH or 0) + ((T.hatHeart or 0) - (m.hatH or 0)) * (1 - exp(-dt * 9)) -- off, and against his chest (folk_acts hatheart): the crown to the front, the brim to his coat
			if m.hatH > 0.002 and rig.d.bones.Hat and m.real then
				local h01 = m.hatH
				local want = chest * CF(0.06, 0.02 * (m.k or 1), -((T.hatFront or 0.5) + 0.12) * (m.k or 1)) * ANG(-1.42, 0, 0)
				local here = (head * rig.d.bones.Hat.off):Inverse() * want
				local arc = 4 * h01 * (1 - h01)
				hatP = hatP:Lerp(here, h01) + V3(0.30, 0.16, -0.30) * arc
			end
			set("Hat", hatP)
		end
		hangBone("Satchel", "sat", hipP, hipR, 0.8, 8, 0.25, -0.5, 0.5, 0.05)
		c.T, c.x, c.hips, c.chest, c.head, c.set, c.moving, c.running, c.speed, c.swirl, c.br, c.hv = T, x, hips, chest, head, set, moving, running, speed, swirl, br, hvv
		if Pm.after then Pm.after(rig, s, c) end
	end
end
-- keeps a held thing upright in the world: returns the Grip pose. tilt = CFrame rotation wanted in root space, swing (rad) optional
function H.upright(handCF, gripOff, want) return (handCF * CF(gripOff)).Rotation:Inverse() * want end
H.pend = pend
return H
