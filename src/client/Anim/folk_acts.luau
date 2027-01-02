--!nonstrict
-- THE HANDS OF REAL PEOPLE. Owner: characters. Used by _human for everybody with a body of their own (client/SkinRig). Same rules: write targets, the springs do the rest.
-- The rule: at rest, hands rest. A hand moves for a reason you could name, and comes back by itself: every gesture here has a LIFE (seconds). When it is over the person talks on if his voice is
-- still going, or just stands. No caller has to remember to end anything (that was the fault: "wave" and "point" went on for minutes).
-- Units: x outwards from that shoulder, y from the shoulder, z forward negative; 1.59 = a whole arm. On these bodies: belt -1.25, breastbone -0.4, lips +0.5, eyes +0.8; the far shoulder is x = -1.1.
local Swish = require("./day_swish")
local Stamp = require("./day_stamp")
local Sign = require("./folk_sign")
local DayCase = require("./day_case")
local DaySeven = require("./day_seven")
local F = {}
local sin, max, abs, exp, floor = math.sin, math.max, math.abs, math.exp, math.floor
local min, pi = math.min, math.pi
-- not in the list: goes on for as long as somebody wants it (work, sit, down, doze, fiddle, hold: those have a reason all the time)
F.life = {
	wave = 1.95, point = 1.85, lift = 2.75, take = 3.1, flick = 1.5, swish = 14, offer = 7, warm = 4.4, breathe = 2.9, think = 3.6, laugh = 2.3, angry = 2.6, nervous = 5.5, shade = 2, peer = 7,
	show = 3.5, hatheart = 90, cradle = 90, finger = 90, weave = 90, pay = 1.5, clap = 2.9, greet = 1.9, hug = 3, cheer = 2.4, hop = 2.2, kiss = 2.6, pocket = 2.8, doff = 2.6, weigh = 2.8, draw = 2.4, reap = 1.9, snuff = 2.6, floor = 7.6,
	hail = 90, keen = 90, solong = 3.6, -- the first quarter of an hour (2 Jan)
	nod = 1.6, shake = 2, startle = 1.7, bow = 2, hurt = 2.2, cast = 1.5, lookback = 3.4, puddle = 3.6,
}
F.fidgets = { "crane", "toes", "cuff", "crane", "rub", "coat" }
-- WHO GOES FIRST (30 Dec: "the animations look terrible": the hand started, the chest came after it and the eyes last of all). A person looks, turns, reaches: eyes at once, the head a tenth of a
-- second later, the chest after it, then the arm, the wrist and the fingers last. LAG = how late a target reaches its spring (seconds); it also takes the jolt out of every start and stop.
F.LAG = {
	hx = 0.03, hy = 0.03, hz = 0.03, hrx = 0.03, hry = 0.03, hrz = 0.03, crx = 0.04, cry = 0.04, crz = 0.04, nrx = 0.03, nry = 0.03, nrz = 0.05, shR = 0.05, shL = 0.05,
	axR = 0.07, ayR = 0.07, azR = 0.07, axL = 0.07, ayL = 0.07, azL = 0.07, pxR = 0.05, pyR = 0.05, pzR = 0.05, pxL = 0.05, pyL = 0.05, pzL = 0.05,
	wrR = 0.12, twR = 0.12, wyR = 0.12, wrL = 0.12, twL = 0.12, wyL = 0.12, grR = 0.13, grL = 0.13,
}
F.LEAD = { take = 0, hurt = 0, startle = 0, shade = 0, flick = 0, talk = 0, idle = 0, walk = 0, run = 0, cast = 0, draw = 0, reap = 0, snuff = 0, hold = 0, floor = 0, down = 0, jig = 0, jigclap = 0, jigplay = 0 } -- every other movement starts in the eyes this long before the body: 0.14
F.EYES = { -- where the eyes go as it begins, until the body has its own idea: yaw, pitch, how long
	take = { 0.05, -0.42, 0.95 }, offer = { -0.10, -0.40, 0.6 }, think = { -0.35, 0.18, 0.5 }, warm = { 0, -0.5, 1.2 }, cuff = { 0.2, -0.5, 1 }, lift = { -0.1, -0.15, 0.6 }, nervous = { 0.1, -0.5, 0.5 }, angry = { 0, -0.03, 1 }, peer = { 0, -0.3, 2 },
}
-- HE HAS A WEIGHT. To stop he leans back against his own weight, then it catches up with him, tips him forward a little and is still; the arms, which nobody brakes, swing on. When he sets off he leans into it. vel = the root's own speed, forward is -Z. Returns how far the body is ahead of its feet
function F.weight(m, vel, dt)
	local q = m.mass
	if not q then
		q = { p = 0, v = 0, a = 0, was = vel.Z, sp = 0 }
		m.mass = q
	end
	local a = math.clamp((q.was - vel.Z) / max(dt, 1 / 240), -14, 14) -- + faster forward, - slower
	q.was = vel.Z
	q.a += (a - q.a) * (1 - exp(-dt / 0.07)) -- the server's small jerks are not his
	local small = min(1, abs(q.a) / 1.2)
	local push = (if q.a < 0 then q.a * 0.80 else q.a * 0.45) * small
	local arms = (if q.a < 0 then -q.a * 0.95 else -q.a * 0.25) * small
	local left = math.min(dt, 0.1)
	while left > 0 do
		local h = math.min(left, 1 / 90)
		q.v += (push - 34 * q.p - 4.6 * q.v) * h
		q.w = (q.w or 0) + (arms - 36 * (q.s or 0) - 5 * (q.w or 0)) * h
		q.s = math.clamp((q.s or 0) + q.w * h, -0.15, 0.32)
		q.p += q.v * h
		left -= h
	end
	q.p = math.clamp(q.p, -0.28, 0.18)
	return q.p, q.s
end
-- HOW HE GOES AWAY (attribute Going, server/Customers leave): the same legs, another man. Returns his own walk, bent to it
local GOING = {
	glad = { stride = 1.06, bounce = 1.75, swingR = 0.75, swingL = 1.55, lift = 1.5, lean = 0.045, hip = 1.25 },
	cross = { stride = 0.90, bounce = 1.45, swingR = 0.55, swingL = 0.55, lift = 1.9, lean = -0.13, elbow = 2.0, hip = 0.8 },
	sad = { stride = 0.80, bounce = 0.55, swingR = 0.35, swingL = 0.35, lift = 0.5, lean = -0.11, hip = 0.7 },
}
function F.going(m, how)
	local g = GOING[how or ""]
	if not g then return m.way end
	if m.goneAs ~= how or m.goneFrom ~= m.way then
		local w = table.clone(m.way)
		for n, x in g do w[n] = if n == "lean" then w.lean + x else (w[n] or 1) * x end
		m.goneAs, m.goneFrom, m.goneWay = how, m.way, w
	end
	return m.goneWay
end
function F.relay(m, T, dt) -- targets on their way to the springs
	local q = m.relay
	if not q then
		q = {}
		m.relay = q
	end
	-- a wand that is aimed: along the arm and at the mark, turning there and not jumping (the swish has its own hand on it)
	local w = m.aimWand
	if w then
		m.wandSoft = min(1, (m.wandSoft or 0) + dt * 7)
		local was = m.wandNow or w
		m.wandNow = was:Lerp(w, 1 - exp(-dt / (m.wandLag or 0.05)))
		if m.wandNow.Magnitude > 0.05 then m.wandDir, m.wandK = m.wandNow.Unit, m.wandSoft * 0.94 end
		m.aimWand, m.wandLag = nil, nil
	elseif (m.wandSoft or 0) > 0 and not m.wandK then
		m.wandSoft = max(0, m.wandSoft - dt * 4)
		m.wandDir, m.wandK = (m.wandNow or Vector3.new(0, 0, -1)).Unit, m.wandSoft * 0.94
	end
	for _, k in { "R", "L" } do -- from behind the back to the front, or the other way: round the hip, not through it
		local at, to = m.x["az" .. k], T["az" .. k]
		if at and to and T["ay" .. k] < -0.5 and m.vel.Magnitude < 1 and ((at > 0.0 and to < 0.55) or (at < 0.45 and to > 0.4)) then T["ax" .. k] = max(T["ax" .. k], 0.37) end
	end
	for n, lag in F.LAG do
		local t = T[n]
		if t then
			local a = q[n] or t
			a += (t - a) * (1 - exp(-dt / lag / (if T.snap then 0.2 elseif (T.stiff or 1) > 1.3 then 0.6 else 1)))
			q[n], T[n] = a, a
		end
	end
end
-- SITTING DOWN AND GETTING UP (2 Jan: he fell into the seat in a third of a second and his feet jumped). The seat is where he stands; so: a step forward with one foot and the other, bent forward, the hips go back and
-- down; up again the same way, the hands pushing off the knees. m.seat 0 = stands .. 1 = sits. Whoever is first seen sitting has been sitting all along
local function sm(a, b, x)
	x = math.clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
F.BOWS = { bow = true, hatheart = true, salute = true, casepeer = true, sleep = true, sitdoze = true, down = true, hurt = true, puddle = true, sweep = true } -- here the head may go right down
function F.seat(T, c, dt, speed)
	local m = c.m
	local sits = T.sit ~= nil and not T.out and not T.sitK
	if T.sit and not sits then m.seat = nil return end
	if not m.seat then m.seat = if sits then 1 else 0 end
	local q = m.seat
	q = if sits then min(1, q + dt / 1.5) else max(0, q - dt * (1 + 1.5 * (speed or 0)) / 1.35)
	m.seat = q
	if q <= 0 then return end
	if sits then m.seatHy = T.hy end
	if q >= 1 then return end
	local low = sm(0.36, 0.96, q)
	T.hy = if sits then T.hy * low else T.hy + (m.seatHy or -1) * low
	T.hz = (if sits then 0 else T.hz * (1 - q)) + -0.70 * sm(0.02, 0.34, q) + 0.85 * sm(0.40, 0.94, q)
	local bow = sm(0.30, 0.62, q) * (1 - sm(0.74, 1, q))
	T.hrx -= 0.42 * bow
	T.crx -= 0.26 * bow
	T.nrx += 0.40 * bow
	T.sit, T.seatR, T.seatL = 1, sm(0, 0.20, q), sm(0.15, 0.36, q)
	if sits then
		local k = 1 - sm(0.30, 0.66, q)
		for _, s in { "R", "L" } do -- the arms hang until he bends
			T["ax" .. s] += (0.02 - T["ax" .. s]) * k
			T["ay" .. s] += (-1.43 - T["ay" .. s]) * k
			T["az" .. s] += (-0.10 - T["az" .. s]) * k
		end
	else
		local k = sm(0.35, 0.7, q)
		for _, s in { "R", "L" } do -- a push off the knees
			T["ax" .. s] += (-0.06 - T["ax" .. s]) * k
			T["ay" .. s] += (-1.06 - T["ay" .. s]) * k
			T["az" .. s] += (-0.72 - T["az" .. s]) * k
		end
	end
end
function F.build(H)
	local ss, hash, noise, hand, wrist, hang, mood, pulse = H.ss, H.hash, H.noise, H.hand, H.wrist, H.hang, H.mood, H.pulse
	local function lerp(a, b, t) return a + (b - a) * t end
	-- brings a hand from where it rests to a place, k = how far
	local function to(T, s, k, x, y, z, px, py, pz)
		hand(T, s, lerp(T["ax" .. s], x, k), lerp(T["ay" .. s], y, k), lerp(T["az" .. s], z, k), lerp(T["px" .. s], px or 0.4, k), lerp(T["py" .. s], py or -1, k), lerp(T["pz" .. s], pz or 0.5, k))
	end
	local OWN = { -- the ways of standing that belong together in one person; the first is his usual one
		{ "down", "belt", "elbow" }, { "clasp", "down", "wrist" }, { "belt", "down", "hip" }, { "behind", "half", "down" }, { "elbow", "hip", "down" }, { "hip", "down", "belt" }, { "down", "half", "elbow" }, { "half", "behind", "belt" },
		{ "belt", "behind", "down" }, { "hip", "elbow", "belt" }, { "hips", "down", "hip" }, { "wrist", "elbow", "down" },
	}
	-- and who stands how (2 Jan: dealt by chance, Osric and Fred both had their arms behind them, like one man copied). Anybody not named here: by chance, as before
	local STANDS = {
		wat = { "down", "belt", "half" }, nan = { "clasp", "down", "elbow" }, hob = { "belt", "down", "hip" }, bess = { "clasp", "down", "elbow" }, jory = { "belt", "hip", "down" }, mags = { "elbow", "down", "hip" },
		silas = { "wrist", "elbow", "down" }, enoch = { "behind", "down", "half" }, tam = { "belt", "down", "elbow" }, strake = { "half", "behind", "down" }, osric = { "elbow", "down", "wrist" }, nib = { "down", "wrist", "belt" },
		brimble = { "belt", "clasp", "down" }, fitch = { "down", "half", "hip" }, tobias = { "belt", "down", "clasp" }, posy = { "wrist", "down", "elbow" }, ned = { "down", "belt", "hip" }, alf = { "hips", "down", "belt" },
		fred = { "clasp", "down", "half" }, walter = { "hips", "down", "belt" }, percy = { "down", "half", "clasp" }, ben = { "belt", "elbow", "down" }, crake = { "behind", "clasp", "down" }, rafe = { "hip", "down", "belt" },
		ann = { "clasp", "elbow", "down" }, dora = { "hip", "down", "clasp" }, ivy = { "down", "elbow", "wrist" }, granny = { "clasp", "wrist", "down" }, edie = { "clasp", "down", "wrist" }, moll = { "hips", "hip", "down" }, fenella = { "elbow", "clasp", "down" },
		hollow = { "behind", "half", "down" }, collector = { "half", "down", "clasp" }, pip = { "down", "hips", "wrist" }, brack = { "belt", "hips", "down" }, tansy = { "elbow", "hip", "down" }, clerk = { "clasp", "down", "wrist" }, jack = { "belt", "down", "half" }, hugh = { "down", "belt", "elbow" },
	}
	local function touch(T, m, s, k, p, px, py, pz) -- a hand to a place given in his chest's own space
		local S = m.sh[s]
		local d = (p - Vector3.new(S.X, S.Y, S.Z)) / m.k
		to(T, s, k, if s == "R" then d.X else -d.X, d.Y, d.Z, px, py, pz)
	end
	local A = {}
	-- ── standing ───────────────────────────────────────────────────────────────────────────────────────────
	-- ── the duel (attribute Guard: he is fighting). One foot forward, side on, the weight between his feet; the wand is always on you ──────────────
	local V = Vector3.new
	local function put(T, s, A, x, y, z, px, py, pz) -- a hand by where it is in front of HIM, however far his chest is turned (A)
		local sn, cs = sin(A), math.cos(A)
		local xx, zz = x * cs - z * sn, x * sn + z * cs
		hand(T, s, if s == "R" then xx else -xx, y, zz, px or 0.6, py or -0.6, pz or 0.5)
	end
	local function aimed(c, up, out) -- a direction: at the mark, lifted by up, turned out by out
		local y, p = c.aimYaw + (out or 0), c.aimPitch + up
		return V(-sin(y) * math.cos(p), sin(p), -math.cos(y) * math.cos(p))
	end
	local function stance(T, c, turn, deep, fore) -- turn: right shoulder towards you; deep: how low; fore: -1 back foot .. 1 front foot
		local t, seed = c.t, c.seed
		T.hry, T.cry = 0.55 * turn + c.aimYaw * 0.4, 0.45 * turn + c.aimYaw * 0.35
		T.hx, T.hz = 0.03 * noise(t * 0.6, seed), -0.16 * fore + 0.03 * sin(t * 2.3 + noise(t * 0.4, seed) * 2)
		T.hy -= 0.10 + 0.13 * deep + 0.018 * sin(t * 2.3 + 1)
		T.hrz, T.crz, T.nrz = 0, 0.03 * noise(t * 0.5, seed + 2), 0
		T.hrx, T.crx = -0.05 - 0.05 * fore, -0.05 - 0.11 * fore
		T.nry -= (T.hry + T.cry - c.aimYaw * 0.75) * 0.75 -- the face stays on you
		T.nrx -= T.crx + T.hrx
		T.lunge = 1.15
		T.fight = true
		mood(T, "angry", 0.45)
		return T.hry + T.cry
	end
	-- everybody fights in his own way; the BEATS are the same for all (the spell leaves at 0.12 s), so nobody is harder to read than he was.
	-- g: the wand hand on guard; gl: the free hand on guard; d, dl: both while he draws; cl: the free hand in the strike; deep: how low; lean: how far he goes back and forward;
	-- turn: how far the shoulder comes round when he draws; up, out: where the wand points then; from: where the strike starts
	local PLAIN = { g = V(0.10, -0.72, -1.05), gl = V(-0.42, -1.02, 0.34), d = V(0.50, 0.34, 0.28), dl = V(-0.05, -0.38, -1.05), cl = V(-0.62, -0.72, 0.62), deep = 1, lean = 1, turn = -0.55, up = 2.05, out = -0.15 }
	local FIGHTS = {
		-- Crake: upright, hardly moves, the free hand lies behind his back; the wand goes up before his face like a candle
		crake = { g = V(0.16, -0.80, -0.98), gl = V(-0.22, -1.02, 0.46), d = V(0.06, 0.02, -0.72), dl = V(-0.20, -1.00, 0.48), cl = V(-0.22, -1.00, 0.48), deep = 0.15, lean = 0.55, turn = 0.45, up = 1.45, out = 0 },
		-- Rafe: half a book about it. Far too wide, hand on the hip, the whole arm flung out
		rafe = { g = V(0.05, -0.50, -1.25), gl = V(-0.34, -0.98, 0.02), d = V(0.86, 0.46, 0.0), dl = V(-0.34, -0.98, 0.02), cl = V(-0.80, -0.20, 0.62), deep = 1.35, lean = 1.3, turn = -0.85, up = 1.75, out = -0.75 },
		-- Granny: no fuss. The shawl held shut with one hand, and it comes from the hip
		granny = { g = V(0.24, -0.98, -0.80), gl = V(0.02, -0.62, -0.42), d = V(0.46, -0.98, 0.10), dl = V(0.02, -0.58, -0.42), cl = V(0.02, -0.62, -0.42), deep = 0.35, lean = 0.5, turn = 0.1, up = 0.55, out = -0.2 },
		-- the thief: low, and the wand is hidden across him until it comes, backhanded
		thief = { g = V(-0.02, -0.92, -0.74), gl = V(-0.50, -0.86, -0.62), d = V(-0.52, -0.52, -0.52), dl = V(-0.40, -0.66, -0.98), cl = V(-0.66, -0.90, 0.30), deep = 1.5, lean = 0.9, turn = 0.9, up = 0.7, out = 1.25 },
		-- Mags: elbows in, both hands close to her, quick
		mags = { g = V(0.16, -0.66, -0.72), gl = V(-0.16, -0.78, -0.70), d = V(0.36, 0.06, -0.20), dl = V(-0.16, -0.62, -0.78), cl = V(-0.40, -0.66, -0.20), deep = 0.9, lean = 0.7, turn = -0.1, up = 1.9, out = 0.1 },
		-- Hollow: arms wide open, as if he were asking you in
		hollow = { g = V(0.42, -0.62, -0.96), gl = V(-0.62, -0.74, -0.72), d = V(0.78, 0.44, -0.30), dl = V(-0.78, 0.30, -0.42), cl = V(-0.70, -0.30, -0.66), deep = 0.1, lean = 0.6, turn = 0.3, up = 1.35, out = -0.3 },
	}
	local function way(c) return FIGHTS[c.m.person] or PLAIN end
	function A.guard(T, c)
		local t = c.t
		local w = way(c)
		local a = stance(T, c, 1, 0.5 * w.deep, -0.1 + 0.25 * noise(t * 0.35, c.seed + 8))
		local b = noise(t * 0.7, c.seed + 5)
		put(T, "R", a, w.g.X + 0.05 * b, w.g.Y + 0.05 * noise(t * 0.9, c.seed + 6), w.g.Z, 0.6, -0.9, 0.5)
		put(T, "L", a, w.gl.X, w.gl.Y + 0.04 * b, w.gl.Z, 0.9, -0.2, 0.7)
		T.grR, T.grL = 0.85, 0.38
		c.m.aimWand, c.m.wandLag = aimed(c, 0.22 + 0.10 * b, 0.08 * noise(t * 0.8, c.seed + 7)), 0.10
	end
	function A.draw(T, c) -- before every spell: the weight goes back, the wand goes up behind his ear, and there it waits a breath
		local t = c.at
		local k, w = ss(0, 0.42, t), way(c)
		local a = stance(T, c, lerp(1, w.turn, k), (0.5 + 0.5 * k) * w.deep, -1.1 * k * w.lean)
		local r, l = w.g:Lerp(w.d, k), w.gl:Lerp(w.dl, k)
		put(T, "R", a, r.X, r.Y + 0.02 * sin(t * 19) * k, r.Z, 1, -0.3 + 0.3 * k, 0.4)
		put(T, "L", a, l.X, l.Y, l.Z, 0.6, -1, 0.3) -- the free hand measures the way to you
		wrist(T, "L", -0.1, 0.1 * k, 0.12)
		T.grR = 0.95
		T.lid -= 0.35 * k
		c.m.aimWand, c.m.wandLag = aimed(c, lerp(0.22, w.up, k), w.out * k), 0.07
	end
	function A.cast(T, c) -- the strike: over the top, the whole of him behind it; the spell leaves at 0.12 s (server: duel LEAVE). Then he comes back
		local t = c.at
		local g = ss(0, 0.10, t)
		local over = ss(0.10, 0.20, t) * (1 - ss(0.22, 0.45, t)) -- a little too far, and back
		local rest = ss(0.42, 1.0, t)
		local w = way(c)
		local fore = lerp(lerp(-1.1, 1.5, g) * w.lean, -0.1, rest)
		local a = stance(T, c, lerp(lerp(w.turn + 0.15, 1.35, g), 1, rest), lerp(1, 0.5, rest) * w.deep, fore)
		T.hz -= 0.12 * over
		local r, l = w.d:Lerp(V(0.02, -0.02, -1.46), g):Lerp(w.g, rest), w.dl:Lerp(w.cl, g):Lerp(w.gl, rest)
		put(T, "R", a, r.X, r.Y - 0.14 * over + c.aimPitch * 0.7 * g * (1 - rest), r.Z, 0.7, -0.6, 0.5)
		put(T, "L", a, l.X, l.Y, l.Z, 0.9, -0.2, 0.7) -- the other arm is thrown back for it
		T.grR, T.grL = 0.95, 0.15
		T.jaw = max(T.jaw, 0.55 * g * (1 - ss(0.25, 0.5, t)))
		c.m.aimWand, c.m.wandLag = aimed(c, lerp(lerp(w.up * 0.83, 0, g), 0.22, rest) - 0.20 * over, w.out * (1 - g)), 0.018
		T.stiff = lerp(2.6, 1.2, rest)
		T.snap = t < 0.3 or nil
	end
	function A.reap(T, c) -- the long shadow (1.15 s): both hands lift it, it hangs, and it is brought down like a scythe
		local t = c.at
		local k, g, rest = ss(0, 0.6, t), ss(1.02, 1.17, t), ss(1.35, 1.9, t)
		local up = k * (1 - g)
		local a = stance(T, c, lerp(1, -0.2, up), 0.5 + 0.3 * up + 0.9 * g * (1 - rest), -0.9 * up + 1.6 * g * (1 - rest))
		T.crx += 0.16 * up - 0.26 * g * (1 - rest)
		T.hy += 0.10 * up
		put(T, "R", a, 0.14, lerp(-0.72, 0.98, up) - 0.25 * g * (1 - rest) + 0.02 * sin(t * 23) * up, lerp(-1.05, -0.12, up) - 0.2 * g * (1 - rest), 1, 0, 0.3)
		put(T, "L", a, lerp(-0.42, -0.06, up), lerp(-1.02, 0.86, up), lerp(0.34, -0.10, up), 1, 0, 0.3)
		T.grR, T.grL = 0.95, lerp(0.38, 0.8, up)
		c.m.aimWand, c.m.wandLag = aimed(c, lerp(0.22, 1.9, up) - 0.65 * g * (1 - rest)), 0.035
		T.snap = (t > 1.0 and t < 1.4) or nil
		T.stiff = if t > 1 and t < 1.5 then 2.4 else 1.2
	end
	function A.snuff(T, c) -- over a lantern: bent down to it, the wand on the flame, the light being drawn out of it
		local t = c.at
		local k = ss(0, 0.5, t) * (1 - ss(2.1, 2.6, t))
		local a = stance(T, c, lerp(1, 0.5, k), 0.5 + 0.7 * k, 0.8 * k)
		T.crx -= 0.26 * k
		T.hrx -= 0.12 * k
		put(T, "R", a, 0.08, -0.72 - 0.26 * k + 0.015 * sin(t * 21) * k, -1.05 - 0.12 * k, 0.8, -0.5, 0.4)
		put(T, "L", a, -0.42 + 0.1 * k, -1.02 + 0.5 * k, 0.34 - 0.2 * k, 1, 0, 0.6)
		T.grR = 0.95
		c.m.aimWand, c.m.wandLag = V(-sin(c.aimYaw + 0.12 * sin(t * 6) * k), -0.75 * k + 0.2 * (1 - k), -math.cos(c.aimYaw)), 0.06
	end
	function A.hold(T, c) -- the lock: two spells against each other. Lock = 0 (he is winning) .. 1 (you are): he comes on, or he is driven back over his heels
		local t = c.at
		local k = ss(0, 0.3, t)
		local want = tonumber(c.s.attr("Lock")) or 0.5
		local m = c.m
		m.lockAt = lerp(m.lockAt or want, want, 1 - exp(-c.dt * 3.2)) -- he gives way slowly, like a man leaning on a door
		local q = (0.5 - m.lockAt) * 2 -- + he pushes you
		local surge = noise(t * 0.9, c.seed) * 0.35 -- it comes in waves
		local lose = max(0, -q)
		local a = stance(T, c, lerp(1, 0.75, k), 0.6 + 0.6 * k + 0.3 * lose, k * (0.65 + 1.05 * q + surge))
		local hard = (0.6 + 0.7 * lose + 0.3 * surge) * k
		local s1, s2 = 0.020 * sin(t * 31) + 0.014 * sin(t * 47), 0.018 * sin(t * 37 + 1) + 0.012 * sin(t * 53)
		put(T, "R", a, 0.06 + s1 * hard, lerp(-0.72, -0.08, k) - 0.10 * lose + s2 * hard, -lerp(1.05, 1.30 + 0.12 * q, k), 0.8, -0.8, 0.4)
		put(T, "L", a, -0.02 + s1 * hard, lerp(-1.02, -0.26, k) - 0.10 * lose + s2 * hard, lerp(0.34, -1.08 - 0.10 * q, k), 0.7, -1, 0.3) -- and the left hand on the right wrist
		wrist(T, "L", 0.1, 0.4, 0.75)
		T.grR = 1
		T.hx += 0.02 * sin(t * 23) * hard
		T.crz += 0.05 * noise(t * 1.3, c.seed + 4) * k
		T.nrx -= 0.10 * k
		mood(T, "angry", 0.8 * k)
		T.jaw = max(T.jaw, (0.12 + 0.3 * lose) * k)
		T.lid -= 0.4 * k
		m.aimWand, m.wandLag = aimed(c, 0.03 + 0.10 * lose + 1.6 * s2 * hard, 1.6 * s1 * hard), 0.03
	end
	function A.struck(T, c) -- he is hit in the middle of a fight: the shoulder is knocked round, he goes back on his heel, and has himself in hand again
		local t = c.at
		local k = ss(0, 0.05, t) * exp(-max(0, t - 0.05) * 3.4)
		local late = ss(0.04, 0.16, t) * exp(-max(0, t - 0.16) * 3.4)
		local d = if hash(floor((c.t - t) * 10) + c.seed) > 0.5 then 1 else -1
		local a = stance(T, c, 1 - 1.1 * k * d, 0.5 + 0.7 * late, -1.9 * k)
		T.hz += 0.16 * k
		T.crx += 0.26 * k
		T.crz += 0.24 * k * d
		T.nrx -= 0.30 * k - 0.24 * late -- the head stays behind, then whips after
		T.nrz -= 0.20 * k * d
		put(T, "R", a, 0.10 + 0.42 * k, -0.72 + 0.35 * late, -1.05 + 0.45 * k, 0.9, -0.4, 0.5)
		put(T, "L", a, -0.42 - 0.30 * late, -1.02 + 0.55 * late, 0.34 - 0.5 * late, 0.9, -0.2, 0.7)
		wrist(T, "L", 0, 0, 0.05)
		T.grR = 0.95
		T.lid -= 1.1 * k
		T.btR += 0.8 * k
		T.btL += 0.8 * k
		T.jaw = max(T.jaw, 0.7 * k)
		c.m.aimWand, c.m.wandLag = aimed(c, 0.22 + 1.1 * k, 0.7 * k * d), 0.05
		T.stiff = 1.9
		T.snap = t < 0.14 or nil
	end
	function A.salute(T, c) -- the old manners: the wand upright before his face, down and away to the side, and a bow over it that never takes the eyes off you
		local t = c.at
		local up = pulse(t, 0, 0.45, 0.75, 1.15)
		local bow = pulse(t, 0.75, 1.25, 1.55, 2.0)
		local a = stance(T, c, 0.35, 0.1, 0)
		T.lunge = 0.5
		T.hrx -= 0.20 * bow
		T.crx -= 0.26 * bow
		T.nrx += 0.20 * bow
		T.hz += 0.16 * bow
		put(T, "R", a, 0.10 - 0.06 * up + 0.42 * bow, -0.80 + 0.46 * up - 0.20 * bow, -0.85 + 0.12 * up + 0.35 * bow, 0.9, -0.7, 0.4)
		put(T, "L", a, -0.40 + 0.12 * bow, -1.12 + 0.05 * bow, 0.12 + 0.5 * bow, 0.9, -0.1, 0.7)
		T.grR = 0.9
		T.lid -= 0.3 * bow
		c.m.aimWand, c.m.wandLag = V(0.35 * bow, 0.25 + 1.5 * up - 0.9 * bow, -0.55 + 0.5 * up), 0.07
	end
	function A.idle(T, c)
		if c.s.attr("Guard") and (c.s.speed or 0) < 0.4 then return A.guard(T, c) end
		local m, w, way, seed = c.m, c.m.weight, c.m.way, c.seed
		-- the weight on one leg: that hip out and up, the other knee loose, the shoulders level it out
		local g = (if way then way.abd - 0.03 else 0.07)
		local sway = c.P.sway
		T.hx, T.hrz, T.crz, T.nrz = 0.23 * w * sway, 0.115 * w, -0.135 * w, 0.045 * w + 0.05 * (hash(seed + 17) - 0.5)
		T.hry, T.cry, T.hy = 0.13 * w + 0.22 * (hash(seed + 9) - 0.5), -0.12 * w, T.hy - 0.05 -- he does not stand square to you
		T.hx += 0.034 * noise(c.t * 0.42, seed) -- nobody is a post
		T.hz += 0.026 * noise(c.t * 0.37, seed + 3)
		T.crx += (if way then way.lean * 0.8 else 0)
		T.shR, T.shL = -0.02, -0.02
		-- the arm over the straight leg rests against him, the other hangs free and a little in front
		hang(T, "R", 0.02 - 0.07 * w, g - 0.03 * w, 0.16 + 0.10 * hash(seed) - 0.05 * w, c)
		hang(T, "L", 0.02 + 0.07 * w, g + 0.03 * w, 0.16 + 0.10 * hash(seed + 1) + 0.05 * w, c)
		T.grR, T.grL = 0.50 + 0.16 * hash(seed + 5) - 0.05 * w, 0.50 + 0.16 * hash(seed + 6) + 0.05 * w
		wrist(T, "R", 0.10, -0.22, T.grR)
		wrist(T, "L", 0.10, -0.22, T.grL)
		local busy = c.rightBusy or c.leftBusy
		if c.carrying then -- something of his own in the right hand: held low, in front of him
			hand(T, "R", -0.04, -1.12, -0.62, 0.4, -0.4, 1)
			wrist(T, "R", 0.1, 0.15, 0.85)
		elseif not busy and (c.s.speed or 0) < 0.4 then
			-- how he likes to stand: two or three ways of his own, changed as he shifts his weight; one he changes less than the other. Never two arms alike
			local own = STANDS[m.person] or OWN[1 + floor(hash((m.whoN or seed) * 1.7 + 4) * #OWN * 0.999)]
			local way2 = own[1 + floor(hash((m.stood or 0) * 3.3 + seed) ^ 1.3 * #own * 0.999)]
			if c.tone == "shy" or c.tone == "sad" then way2 = if hash(seed) > 0.5 then "clasp" else "wrist" end
			if way2 == "behind" and not F.slim(c.s.girth) then way2 = "wrist" end
			local a, b = "R", "L"
			if hash(seed * 2.9) > 0.6 then a, b = b, a end
			if way2 == "clasp" then
				hand(T, a, -0.47, -1.30, -0.66, 0.7, -0.2, 0.7)
				hand(T, b, -0.40, -1.36, -0.56, 0.7, -0.2, 0.7)
				wrist(T, a, 0.1, 0.1, 0.35)
				wrist(T, b, 0.1, 0.1, 0.45)
			elseif way2 == "behind" then
				hand(T, a, -0.40, -1.24, 0.70, 0.9, 0, 0.5)
				hand(T, b, -0.32, -1.32, 0.66, 0.9, 0, 0.5)
			elseif way2 == "wrist" then -- one arm hangs across, the other hand holds it above the wrist
				hand(T, a, -0.30, -1.40, -0.52, 0.6, -0.2, 0.8)
				hand(T, b, -0.62, -1.16, -0.68, 0.75, -0.3, 0.6)
				wrist(T, a, 0.15, 0.1, 0.5)
				wrist(T, b, 0.05, 0.05, 0.72)
			elseif way2 == "elbow" then -- one arm hangs, the other reaches across and holds it at the elbow
				hand(T, a, -0.02, -1.44, -0.36, 0.45, -0.1, 1)
				hand(T, b, -0.84, -1.17, -0.70, 0.8, -0.5, 0.4)
				wrist(T, b, 0.05, 0.1, 0.6)
			elseif way2 == "hip" or way2 == "hips" then -- a hand on the hip, over the leg that carries him
				local n = if way2 == "hips" then 2 else 1
				for q = 1, n do
					local h = if q == 1 then a else b
					hand(T, h, 0.20, -1.14, -0.42, 1, 0, 0.5)
					wrist(T, h, 0.3, 0.1, 0.5)
				end
			elseif way2 == "belt" then -- a thumb in the belt, the elbow out behind
				hand(T, a, -0.08, -1.17, -0.52 - (if c.s.girth then 0.35 * max(0, (c.s.girth.f and c.s.girth.f[4] or 0.45) - 0.45) else 0), 1, -0.15, 0.6)
				wrist(T, a, 0.35, 0.15, 0.55)
				T["sh" .. a] += 0.03
			elseif way2 == "half" and F.slim(c.s.girth) then -- one hand behind him, the other forgotten
				hand(T, a, -0.34, -1.24, 0.68, 0.9, 0, 0.5)
				wrist(T, a, 0, 0, 0.5)
			end
		end
		local kn = tonumber(c.s.attr("Keen")) -- what they think of the wand in your hand (server/Customers keen, day): 1 not that one, 2 perhaps, 3 warm, 4 that one!
		if kn ~= m.keenWas then m.keenWas, m.keenT = kn, 0 end
		m.keenT = (m.keenT or 9) + c.dt
		m.keen = lerp(m.keen or 0, if kn == 4 then 1 elseif kn == 3 then 0.55 elseif kn == 2 then 0.18 elseif kn == 1 then -0.8 else 0, 1 - exp(-c.dt * 7))
		if abs(m.keen) > 0.03 then
			local q, t = m.keen, m.keenT
			if q > 0 then -- the eyes open, the brows go up, he leans to it; and when it is the one, a hand comes up by itself
				-- first he sees it: eyes and brows, and nobody blinks at that moment; only then it reaches the mouth. One corner first, cheeks and lids follow: _human "face" does that for every smile
				local start = q * pulse(t, 0, 0.12, 0.3, 0.95)
				local glad = q * ss(0.10, 0.55, t)
				local warm = q * q * ss(0.7, 1.4, t)
				T.lid += 0.75 * start
				T.brR += 0.52 * q + 0.60 * start
				T.brL += 0.52 * q + 0.60 * start
				T.smR += 1.0 * glad
				T.smL += 1.0 * glad
				T.crx -= 0.10 * q * q
				T.hz -= 0.07 * q
				T.nrx += 0.12 * q * q + 0.10 * q -- he leans, but his face stays up: you must be able to see it
				T.nrz += 0.05 * warm * m.side -- and the head goes over a little to that side
				if not m.voice then T.jaw = max(T.jaw, 0.16 * start) end -- a breath in, no gape
				if t < 1.6 and m.blinkAt then m.blinkAt += c.dt end
				T.tiptoe = max(T.tiptoe or 0, 0.4 * ss(0.8, 1, q) * (0.6 + 0.4 * sin(t * 5)))
				local want = ss(0.75, 1, q) * ss(0.15, 0.6, t)
				if want > 0.01 and not busy and not c.carrying then
					to(T, "R", want, -0.12, -0.72 + 0.03 * sin(t * 6), -0.86, 0.45, -1, 0.4)
					wrist(T, "R", 0.1 * want, 0.95 * want, 0.10 + 0.10 * (0.5 + 0.5 * sin(t * 7)) * want) -- open, and the fingers cannot wait
				end
			else -- a little back from it, one brow, and a slow no
				local n = -q
				local no = sin(t * 7.5) * pulse(t, 0.05, 0.25, 0.9, 1.35)
				if t < 1.4 and m.blinkAt then m.blinkAt += c.dt end
				T.lid -= 0.22 * n
				T.brR += 0.35 * n
				T.brL -= 0.30 * n
				T.smR -= 0.45 * n
				T.smL -= 0.30 * n
				T.crx += 0.07 * n
				T.nry += 0.20 * no * n
				T.nrz += 0.07 * n * m.side
			end
		end
		local fed = tonumber(c.s.attr("Fed")) or 0 -- how fed up he is with waiting, 0..3 (server/Customers): you see it before you are told
		m.fed = lerp(m.fed or 0, fed, 1 - exp(-c.dt * 1.2))
		if m.fed > 0.05 and not m.voice and not m.saying then
			local q, t = m.fed / 3, c.t
			local tap = max(0, sin(t * 9.5)) * ss(0.55, 0.75, sin(t * 0.55 + seed)) * min(1, q * 1.6) -- a foot that taps, in fits
			m.tap = tap
			T.crx += 0.05 * q
			T.nrz += 0.07 * q * m.side
			T.brR -= (if m.side > 0 then 0.55 else 0.05) * q -- one brow down, the other not; the lids heavy; one corner of the mouth drawn in: enough of this
			T.brL -= (if m.side > 0 then 0.05 else 0.55) * q
			T.btR -= 0.50 * q
			T.btL -= 0.50 * q
			T.lid -= 0.42 * q
			T.smR -= (if m.side > 0 then 0.95 else 0.45) * q
			T.smL -= (if m.side > 0 then 0.45 else 0.95) * q
			local cyc = (t * 0.17 + hash(seed)) % 1 -- and every six seconds: a look at the road, or a breath let out through the nose
			local sigh = pulse(cyc, 0.05, 0.14, 0.17, 0.32) * q
			T.shR += 0.17 * sigh
			T.shL += 0.17 * sigh
			T.crx += 0.09 * sigh
			T.nrx += 0.14 * sigh
			if q > 0.4 and cyc > 0.5 and cyc < 0.68 then T.glanceY, T.glanceP = 0.9 * m.side, 0.05 end
			if q > 0.6 and not busy and not c.carrying then -- both hands on the hips, near the end of it
				local h = ss(0.6, 0.9, q)
				to(T, "R", h, 0.10, -1.00, -0.14, 1, 0, 0.5)
				to(T, "L", h, 0.10, -1.00, -0.14, 1, 0, 0.5)
				wrist(T, "R", 0.3 * h, 0.1, 0.5)
				wrist(T, "L", 0.3 * h, 0.1, 0.5)
			end
		else m.tap = nil end
		local how = c.s.attr("Going")
		if how then
			m.goT = (m.goT or 0) + c.dt
			local t, on = m.goT, ss(0.2, 1.1, c.s.speed or 0)
			if how == "glad" then -- he carries it in front of him and cannot stop looking at it
				local look = on * ss(0.3, 0.9, t) * (0.55 + 0.45 * ss(-0.2, 0.2, sin(t * 1.15 + seed)))
				if c.carrying then
					to(T, "R", on, -0.22, -0.66 + 0.03 * sin(t * 5), -0.98, 0.5, -1, 0.4)
					wrist(T, "R", 0.1, 0.35 + 0.25 * sin(t * 1.9), 0.8)
					c.m.aimWand, c.m.wandLag = Vector3.new(-0.45, 0.85, -0.45), 0.09
					T.nrx -= 0.34 * look
					T.nry += 0.10 * look
					if look > 0.5 then T.glanceY, T.glanceP = 0.05, -0.45 end
				else T.nrx += 0.10 * on end
				T.smR += 1.0 * on
				T.smL += 1.0 * on
				T.brR += 0.4 * on
				T.brL += 0.4 * on
				T.shR -= 0.02 * on
				local bye = (if hash(seed * 5.3) > 0.35 then pulse(t, 1.15, 1.45, 2.45, 2.85) * on else 0) -- once (two in three do, or it would be a habit of the house) he turns round, still walking, and waves it at you
				local show = (if hash(seed * 7.1) > 0.35 then pulse(t, 3.5, 3.8, 5.0, 5.4) * on else 0) -- and further off, when he thinks nobody sees: a great wizard
				if c.carrying and bye > 0 then
					local w = sin((t - 1.4) * 9.5)
					to(T, "R", bye, 0.56 + 0.10 * w, 0.62, 0.05, 1, 0.1, 0.4)
					wrist(T, "R", 0.1, 0.2, 0.85)
					c.m.aimWand, c.m.wandLag = V(0.15 + 0.75 * w, 1, 0.15) * bye + V(-0.45, 0.85, -0.45) * (1 - bye), 0.05
					T.cry -= 0.55 * bye
					T.nry -= 0.95 * bye
					T.nrx += (0.10 + 0.34 * look) * bye
					T.glanceY, T.glanceP = -1.2 * bye, 0
					T.jaw = max(T.jaw, 0.22 * bye)
				elseif c.carrying and show > 0 then
					local a = (t - 3.6) * 7.4
					to(T, "R", show, 0.02 + 0.30 * sin(a), -0.10 + 0.26 * math.cos(a), -1.05, 0.7, -0.8, 0.3)
					c.m.aimWand, c.m.wandLag = V(0.65 * sin(a - 0.5), 0.35 + 0.65 * math.cos(a - 0.5), -1), 0.04
					T.nrx += 0.40 * look * show
					T.shR += 0.08 * show
				end
				local who = c.s.who
				if who and (who.age or 0.5) < 0.28 then T.hy += 0.13 * abs(sin(t * 6.3)) * on T.tiptoe = 0.5 * abs(sin(t * 6.3)) * on end -- the young ones skip
			elseif how == "cross" then -- fists, chin down, and once a look over the shoulder to see whether you are sorry
				local back = pulse(t, 1.3, 1.6, 2.2, 2.6) * on
				mood(T, "angry", 0.9 * on)
				T.crx -= 0.10 * on
				T.nrx -= 0.10 * on - 0.16 * back
				T.shR += 0.09 * on
				T.shL += 0.09 * on
				T.grR, T.grL = lerp(T.grR, 1.05, on), lerp(T.grL, 1.05, on)
				T.cry += 0.45 * back * m.side
				T.nry += 0.75 * back * m.side
				if back > 0.3 then T.glanceY, T.glanceP = 1.3 * m.side, 0 end
			else -- the shoulders go down with him, and a breath that lifts them once
				local sigh = pulse(t, 0.8, 1.3, 1.5, 2.3) * on
				mood(T, "sad", 0.9 * on)
				T.crx -= 0.12 * on - 0.10 * sigh
				T.nrx -= 0.19 * on - 0.12 * sigh
				T.shR += 0.16 * sigh - 0.05 * on
				T.shL += 0.16 * sigh - 0.05 * on
				T.glanceP = -0.5 * on
				T.glanceY = 0
			end
		else m.goT = nil end
		local f = m.fidget
		if f and c.fidgets and not m.voice then
			local fn = F.habit[f.name]
			if fn then fn(T, c, f.t) end
		end
	end
	F.habit = {
		crane = function(T, c, t) -- looks past somebody
			local k = pulse(t, 0, 0.45, 1.7, 2.4)
			T.hx += 0.12 * k * c.m.side
			T.crz -= 0.10 * k * c.m.side
			T.glanceY = -0.75 * k * c.m.side
			T.brR += 0.3 * k
			T.brL += 0.3 * k
		end,
		toes = function(T, c, t) -- up on his toes and down again
			local k = pulse(t, 0, 0.4, 1.9, 2.6)
			local r = max(0, sin(t * 4.4)) * k
			T.hy += 0.10 * r
			T.tiptoe = r * 0.8
			T.crx += 0.04 * k
		end,
		cuff = function(T, c, t) -- pulls the left cuff straight, looking at it
			local k = pulse(t, 0, 0.45, 1.2, 1.9)
			if c.rightBusy or c.leftBusy or c.carrying then k = 0 end
			to(T, "L", k, -0.30, -0.98, -0.78, 0.6, -0.8, 0.5)
			to(T, "R", k, -0.66, -0.93 + 0.03 * sin(t * 9) * k, -0.80, 0.6, -0.8, 0.5)
			T.grR = lerp(T.grR, 0.75, k)
			T.nrx -= 0.16 * k
			T.glanceP = if k > 0.05 then -0.5 * k else nil
			T.markShow = k
		end,
		coat = function(T, c, t) -- pulls the front of his coat straight with both hands, and stands up in it
			local k, tug = pulse(t, 0, 0.45, 1.1, 1.7), pulse(t, 0.55, 0.68, 0.72, 1.0)
			if c.rightBusy or c.leftBusy or c.carrying then k = 0 end
			to(T, "R", k, -0.24, -0.86 - 0.13 * tug, -0.70, 0.9, -0.6, 0.4)
			to(T, "L", k, -0.24, -0.86 - 0.13 * tug, -0.70, 0.9, -0.6, 0.4)
			wrist(T, "R", 0.15, 0.1, 0.85)
			wrist(T, "L", 0.15, 0.1, 0.85)
			T.crx += 0.09 * tug * k
			T.nrx += 0.06 * tug * k - 0.08 * k * (1 - tug)
			T.hy += 0.02 * tug * k
		end,
		rub = function(T, c, t) -- rubs his hands, low
			local k = pulse(t, 0, 0.45, 1.7, 2.4)
			if c.rightBusy or c.leftBusy or c.carrying then k = 0 end
			local r = 0.05 * sin(t * 13) * k
			to(T, "R", k, -0.52, -1.04, -0.78 + r, 0.7, -0.6, 0.5)
			to(T, "L", k, -0.50, -1.08, -0.78 - r, 0.7, -0.6, 0.5)
			T.nrx -= 0.05 * k
		end,
	}
	-- ── talking: the hands belong to the voice (rig.mem.voice). No voice, no hands ─────────────────────────
	local TALK = {
		function(T, s, k, b) to(T, s, k, 0.06, -0.90 + 0.17 * b, -0.80 - 0.07 * b, 0.3, -1, 0.5) wrist(T, s, 0.1 * b, 0.95 * k, 0.14) end, -- an open hand: "you see"
		function(T, s, k, b) to(T, s, k, -0.12, -0.82 + 0.20 * b, -0.82 - 0.05 * b, 0.35, -1, 0.4) wrist(T, s, 0.12 * b, 0.25 * k, lerp(0.4, 0.75, k)) end, -- beating time: exactly
		function(T, s, k, b) to(T, s, k, -0.44, -0.52, -0.66 - 0.05 * b, 0.6, -1, 0.3) wrist(T, s, 0.1, 0.05 * k, 0.22) end, -- a hand on the chest: "me"
		function(T, s, k, b) for _, h in { "R", "L" } do to(T, h, k, 0.0, -0.88 + 0.15 * b, -0.82, 0.35, -1, 0.5) wrist(T, h, 0.08 * b, 0.5 * k, 0.18) end end, -- both: a size or a weight
		function(T, s, k, b) to(T, s, k, 0.26, -0.98 + 0.13 * b, -0.62, 0.45, -1, 0.6) wrist(T, s, 0, 0.6 * k, 0.3, 0.12 * b) end, -- "over there"
		function(T, s, k, b) -- a shrug
			for _, h in { "R", "L" } do to(T, h, k, 0.18, -1.04, -0.62, 0.35, -1, 0.7) wrist(T, h, 0.05, 1.2 * k, 0.12) end
			T.shR, T.shL = T.shR + 0.08 * k, T.shL + 0.08 * k
			T.nrz += 0.07 * k
		end,
	}
	local PICK = { -- which gestures suit which way of speaking, and how much of them
		happy = { { 1, 4, 5, 1 }, 1.05, 0.2 }, cross = { { 2, 2, 5 }, 1, 0.3 }, shy = { { 3 }, 0.8, 0.8 }, sad = { { 6, 3 }, 0.7, 0.8 }, asking = { { 1, 6, 1 }, 0.95, 0.35 }, sly = { { 2, 1 }, 0.8, 0.6 }, afraid = { { 3, 6 }, 0.9, 0.5 },
	}
	local ANY = { { 1, 2, 3, 4, 5, 6, 1 }, 0.95, 0.4 }
	local SOME = {} -- a voice with no words known (a test, an old line): phrases of about a second and a half
	for i = 0, 5 do SOME[i + 1] = { from = i * 1.7, to = i * 1.7 + 1.45, hit = i * 1.7 + 1.05, stop = ".", beats = { i * 1.7 + 0.3, i * 1.7 + 0.65, i * 1.7 + 1.05 } } end
	local function lineOf(m, clock) -- the phrases and where he is in them; stays for a moment when the voice has gone, so a hand can come down in its own time
		local q = m.saying
		if m.voice then
			if not q or q.over or (m.line and q.line ~= m.line) then
				q = { line = m.line or SOME, t0 = clock, n = (m.lines or 0) + 1, own = m.line == nil }
				m.lines, m.saying = q.n, q
			end
			q.t = if q.own then clock - q.t0 else m.lineT
			q.last = clock
		elseif q then
			if not q.over then q.over, q.cut = true, q.t end -- skipped or done: what was still to be said is not said by the hands either
			q.t += clock - q.last
			q.last = clock
			if q.t > q.line[#q.line].to + 1.6 then m.saying = nil end
		end
		return m.saying
	end
	-- A hand goes up before the word, strikes ON the word that is said hardest, stays while the phrase lasts, and comes down when nothing more is coming. Two phrases with a gesture each: it goes from one straight to the next.
	local AHEAD = 0.46 -- the arm is this much later than its order
	function A.talk(T, c)
		A.idle(T, c)
		local m, e = c.m, c.P.energy
		local q = m.saying
		if not q then return end
		local pick = PICK[m.tone or ""] or ANY
		local id = q.n * 7.3 + c.seed * 1.37
		local s = if hash(id) > 0.72 then "L" else "R" -- one hand does the talking for the whole line
		if c.rightBusy or c.carrying then s = "L" end
		if s == "L" and c.leftBusy then return end
		local t, sum = q.t + AHEAD, 0
		for i, ph in q.line do
			local h = hash(id + i * 3.1)
			local long = ph.to - ph.from
			if h >= pick[3] and not (q.cut and ph.hit > q.cut + 0.05) and long > 0.5 and t > ph.hit - 0.75 and t < ph.to + 1.6 then
				local nx = q.line[i + 1]
				local rise = min(0.55, 0.32 + 0.15 * long)
				local k = ss(ph.hit - rise - 0.06, ph.hit - 0.06, t)
				local stay = ph.to + 0.12 + 0.35 * hash(id + i)
				if q.cut then stay = min(stay, q.cut + 0.10 + AHEAD * 0.5) end
				k *= 1 - ss(stay, stay + 0.62, t)
				local n = pick[1][1 + floor(hash(id + i * 5.7) * #pick[1] * 0.999)]
				if (n == 4 or n == 6) and (c.rightBusy or c.leftBusy or c.carrying) then n = 1 end
				if ph.stop == "?" and n ~= 6 and h > 0.6 then n = 1 end
				-- the stroke: a little higher just before, down hard on the word, then still
				local x = t - ph.hit
				local b = 1.0 * ss(-0.30, -0.08, x) * (1 - ss(-0.06, 0.05, x)) - 0.9 * ss(-0.06, 0.05, x) * (1 - ss(0.12, 0.5, x))
				for _, bt in ph.beats do
					local y = t - bt
					if bt ~= ph.hit and y > -0.12 and y < 0.3 then b -= 0.35 * sin(pi * (y + 0.12) / 0.42) end
				end
				local size = pick[2] * (0.72 + 0.42 * hash(id + i * 2.3))
				if k > 0.005 then TALK[n](T, s, k * size, b * k) end
				if nx and nx.hit - t < 0.6 then k *= 0.9 end
				sum = max(sum, k * size)
			end
		end
		T.crx -= 0.035 * sum * e
		T.cry += (if s == "L" then -0.07 else 0.07) * sum * e
		T.hz -= 0.02 * sum
	end
	-- what the voice does to the face and the head, whatever the body is busy with (called for every movement)
	function F.speak(T, c)
		local m, t = c.m, c.t
		local v = m.voice
		m.said = lerp(m.said or 0, if v then 1 else 0, 1 - exp(-c.dt * (if v then 7 else 5)))
		m.loud = lerp(m.loud or 0, v or 0, 1 - exp(-c.dt * 9))
		local q = lineOf(m, t)
		m.aside = nil
		local h = m.hears -- somebody else is speaking and he looks at them: now and then he nods as a phrase of theirs ends, or smiles, or lifts his brows
		if h and not q and h.line and c.act == "idle" then
			for i, ph in h.line do
				local x = h.t - ph.to - 0.12 - 0.2 * hash(i + c.seed)
				local r = hash(h.n * 5.1 + i * 2.7 + c.seed * 1.3)
				if x > -0.1 and x < 1.1 and r > 0.45 then
					local k = 0.6 + 0.8 * hash(r * 91)
					T.nrx -= 0.12 * k * sin(pi * min(1, max(0, x) / 0.5))
					if r > 0.8 then T.nrx -= 0.07 * k * sin(pi * min(1, max(0, x - 0.45) / 0.45)) end -- twice
					if ph.stop == "!" or r > 0.7 then
						T.brR += 0.5 * k * ss(0, 0.15, x) * (1 - ss(0.4, 1, x))
						T.brL += 0.5 * k * ss(0, 0.15, x) * (1 - ss(0.4, 1, x))
						T.smR += 0.4 * k
						T.smL += 0.4 * k
					end
				end
			end
		end
		if m.said < 0.02 then
			m.lips = nil
			return
		end
		local w, l, tone = m.said, m.loud, m.tone
		if v then T.jaw = max(T.jaw, 0.04 + 0.92 * v) end
		-- the lips make the vowels: every syllable is wide or round, and between two they close
		if v and v > 0.28 and not m.sylOn then
			m.sylOn, m.syl = true, (m.syl or 0) + 1
			local h = hash(m.syl * 3.7 + c.seed)
			m.vowel = if h < 0.42 then -(0.55 + 0.45 * h / 0.42) elseif h < 0.62 then 0.1 else 0.45 + 0.55 * (h - 0.62) / 0.38
		elseif not v or v < 0.18 then m.sylOn = false end
		m.lipW = lerp(m.lipW or 0, if m.sylOn then m.vowel else 0, 1 - exp(-c.dt * 17))
		m.lips = m.lipW * w
		-- the head keeps time with the words: a dip on the one that matters, small ones on the rest, and it hangs a little to one side for a phrase, then to the other
		T.nrx += 0.025 * noise(t * 1.1, c.seed) * w
		T.nry += 0.04 * noise(t * 0.5, c.seed + 1) * w
		if q then
			local at = q.t + 0.21
			local id = q.n * 3.7 + c.seed
			for i, ph in q.line do
				if at > ph.from - 0.4 and at < ph.to + 0.9 and not (q.cut and ph.hit > q.cut) then
					local x = at - ph.hit
					local big = (if c.act == "talk" then 1 elseif c.act == "breathe" then 0 else 0.3) * (0.6 + 0.7 * hash(id + i)) * (if ph.stop == "?" then 0.55 elseif ph.stop == "!" then 1.35 else 1)
					T.nrx += big * (0.05 * ss(-0.34, -0.10, x) * (1 - ss(-0.08, 0.06, x)) - 0.13 * ss(-0.08, 0.08, x) * (1 - ss(0.12, 0.55, x)))
					local br = ss(-0.25, -0.05, x) * (1 - ss(0.15, 0.6, x)) * big
					T.brR += 0.5 * br
					T.brL += 0.45 * br
					for _, bt in ph.beats do
						local y = at - bt
						if bt ~= ph.hit and y > -0.1 and y < 0.26 and c.act ~= "breathe" then T.nrx -= 0.04 * sin(pi * (y + 0.1) / 0.36) end
					end
					local on = ss(ph.from - 0.3, ph.from + 0.15, at) * (1 - ss(ph.to, ph.to + 0.6, at))
					if c.act == "breathe" then on = 0 end -- warm hands at his mouth: the head keeps still
					T.nrz += 0.10 * (hash(id + i * 2.9) - 0.5) * 2 * on
					T.nry += 0.10 * (hash(id + i * 4.3) - 0.5) * 2 * on
					if ph.stop == "." and i == #q.line and c.act == "talk" then T.nrx -= 0.05 * ss(ph.hit, ph.to, at) * (1 - ss(ph.to + 0.2, ph.to + 0.8, at)) end -- done: the chin settles
				end
			end
			-- he looks for his words, then looks at you with them: away as a longer line begins, back before its first hard word, and at you as it ends
			local a = q.line[1]
			local all = q.line[#q.line].to
			if all > 1.6 and hash(id + 31) < 0.7 and q.t < min(a.hit - 0.12, 0.9) then m.aside = 1
			elseif #q.line > 2 and hash(id + 37) < 0.5 then
				local mid = q.line[#q.line - 1]
				if q.t > mid.from - 0.25 and q.t < mid.from + 0.45 then m.aside = -1 end
			end
			if c.act ~= "talk" then m.aside = nil end -- a gesture has its own eyes
			if m.aside and (tone == "shy" or tone == "sad") then m.aside *= 1.5 end
			-- people blink between phrases
			for _, ph in q.line do if v and q.t >= ph.to and q.t - c.dt < ph.to and m.blink > 0.6 then m.blink = 0 end end
		end
		T.brR += (0.40 * l + 0.2 * noise(t * 0.9, c.seed + 3)) * w
		T.brL += (0.40 * l + 0.15 * noise(t * 1.1, c.seed + 4)) * w
		if tone == "happy" then
			T.smR += 0.6 * w
			T.smL += 0.6 * w
			T.hy += 0.012 * l
		elseif tone == "cross" then
			mood(T, "angry", 0.75 * w)
			T.nrx += 0.13 * w -- he says it to your face: chin up and forward
			T.crx -= 0.05 * w
			T.hz -= 0.05 * w
		elseif tone == "shy" then
			mood(T, "nervous", 0.4 * w)
			T.nrx -= 0.07 * w
			T.shR += 0.05 * w
			T.shL += 0.05 * w
		elseif tone == "sad" then mood(T, "sad", 0.7 * w)
		elseif tone == "sly" then mood(T, "suspicious", 0.8 * w)
		elseif tone == "afraid" then mood(T, "afraid", 0.55 * w)
		end
		if m.asking then -- the head goes over and the brows go up as the question does
			local q = m.asking * w
			T.nrz += 0.10 * q * m.side
			T.nrx += 0.05 * q
			T.brR += 0.55 * q
			T.brL += 0.55 * q
		end
	end
	-- ── one thing, then back ───────────────────────────────────────────────────────────────────────────────
	-- hats that come off to say hello, half as wide as here (hoods and linen caps stay on)
	local ROBE: { [string]: number } = { adela = 2, avery = 2, granny = 2, lil = 2, moll = 2, nan = 2, dorcas = 2, hester = 2, tansy = 2, edie = 2 } -- those in a shawl (the robes are one piece of cloth since 1 Jan, tools/folk_robe.py, and bear it)
	local HAT = { wat = 0.43, hob = 0.62, jory = 0.30, mags = 0.54, silas = 0.27, enoch = 0.37, strake = 0.43, joan = 0.29, ezra = 0.41, brimble = 0.39, ada = 0.64, avery = 0.54, hugh = 0.45, ned = 0.33, george = 0.51, fred = 0.33, hester = 0.53, lil = 0.51, percy = 0.33, martha = 0.63, crake = 0.54, nib = 0.31, collector = 0.39, pip = 0.28 }
	function A.wave(T, c) -- hello, and by it you know who has come: a hat is lifted, a child waves with the whole arm, the old lay a hand on the heart, the others have a small wave beside the shoulder
		A.idle(T, c)
		local t, m = c.at, c.m
		local age = c.s.who and c.s.who.age or 0.5
		local s = if c.rightBusy or c.carrying then "L" else "R"
		local free = not (s == "L" and c.leftBusy)
		local hat = free and s == "R" and m.chin and ROBE[m.person] ~= 2 and HAT[m.person]
		T.smR += 0.6
		T.smL += 0.6
		if hat then
			local k, off, n = pulse(t, 0, 0.40, 1.35, 1.85), pulse(t, 0.66, 0.86, 1.06, 1.30), pulse(t, 0.66, 0.90, 1.0, 1.32)
			local wide = max(0, hat - 0.36) * 0.8 -- a broad brim goes higher, or it hides him
			touch(T, m, "R", k, m.chin + V(max(0.54, hat * 1.00) + 0.13 * off, 0.33 + (0.26 + wide) * off, -0.36 - 0.06 * off), 0.9, -0.7, 0.2)
			T.axR += 0.80 * sin(pi * k) -- up past the ear, not across the face
			T.hatUp = wide
			wrist(T, "R", 0.15 * k, 0.25 * k, lerp(0.35, 0.62, k))
			T.hatOff = pulse(t, 0.82, 1.02, 1.20, 1.42) -- the hand is a moment behind what it is told
			T.crx -= 0.10 * n
			T.nrx -= 0.12 * n
			T.brR += 0.5 * k
			T.brL += 0.5 * k
		elseif age < 0.16 and free then -- the whole arm, and up on the toes
			local k = pulse(t, 0, 0.26, 1.35, 1.75)
			local w = sin(t * 11.5)
			to(T, s, k, 0.36 + 0.20 * w * k + 0.60 * sin(pi * k), 0.92, -0.22, 1, 0, 0.3)
			wrist(T, s, 0, 0.6 * k, 0.05, 0.35 * sin(t * 11.5 - 0.8) * k)
			T.crz += 0.07 * w * k
			T.tiptoe = 0.6 * k
			T.hy += 0.05 * abs(w) * k
			T.nrx += 0.12 * k
			T.smR += 0.5 * k
			T.smL += 0.5 * k
			T.brR += 0.7 * k
			T.brL += 0.7 * k
			if not m.voice then T.jaw = max(T.jaw, 0.25 * k) end
		elseif age > 0.66 and free then -- a hand on the heart, and a bow that costs something
			local k, n = pulse(t, 0, 0.45, 1.25, 1.85), pulse(t, 0.35, 0.80, 1.05, 1.6)
			to(T, s, k, -0.42, -0.40, -0.60, 0.9, -0.8, 0.2)
			wrist(T, s, 0.05, 0.05, 0.12)
			T.crx -= 0.20 * n
			T.hrx -= 0.05 * n
			T.nrx -= 0.14 * n
			T.lid -= 0.9 * pulse(t, 0.6, 0.78, 0.95, 1.15)
			T.brR += 0.35 * k
			T.brL += 0.35 * k
		else
			local k = if free then pulse(t, 0, 0.3, 1.0, 1.4) else 0
			to(T, s, k, 0.20 + 0.09 * sin(t * 11) * k, -0.02, -0.58, 0.5, -1, 0.3)
			wrist(T, s, 0, 0.95 * k, 0.1, 0.34 * sin(t * 11 - 1) * k)
			T.nrx += 0.12 * pulse(t, 0, 0.2, 0.3, 0.5) - 0.12 * pulse(t, 0.4, 0.6, 0.65, 0.9)
			T.nrz += 0.10 * k * m.side
			T.brR += 0.5 * k
			T.brL += 0.5 * k
		end
	end
	-- ── THE FIRST QUARTER OF AN HOUR (characters, 2 Jan): the people who show a new player what to do, with their bodies, before anybody reads a word ──────────
	function A.hail(T, c) -- "over HERE!": the whole arm, up on the toes; then the same hand draws you in, twice, and points at the ground before him. Goes on until somebody changes it: he has all evening
		A.idle(T, c)
		local t = c.at % 4.6
		local s = if c.rightBusy or c.carrying then "L" else "R"
		if s == "L" and c.leftBusy then return end
		local e = if s == "R" then 1 else -1
		local up = pulse(t, 0, 0.30, 1.75, 2.15)
		local call = pulse(t, 2.05, 2.45, 3.75, 4.3)
		local w = sin(t * 11)
		to(T, s, up, 0.34 + 0.26 * w, 1.38, -0.16, 1, 0, 0.3)
		wrist(T, s, 0, 0.6 * up, 0.05, 0.35 * sin(t * 11 - 0.8) * up)
		local draw = pulse(t, 2.50, 2.78, 2.84, 3.08) + pulse(t, 3.10, 3.36, 3.42, 3.66) -- the elbow comes back, the hand scoops after it
		to(T, s, call, 0.48 - 0.30 * draw, -0.02 + 0.34 * draw, -1.28 + 0.84 * draw, 0.9, -0.8, 0.3)
		wrist(T, s, (-0.25 + 0.75 * draw) * call, 1.15 * call, 0.10 + 0.35 * draw)
		T.tiptoe = 0.75 * up
		T.hy += 0.05 * up * abs(sin(t * 5.5))
		T.crz += 0.07 * w * up * e
		T.crx -= 0.07 * call + 0.05 * draw
		T.nrx += 0.06 * up - 0.05 * draw
		T.brR += 0.5 * (up + call)
		T.brL += 0.5 * (up + call)
		T.smR += 0.8
		T.smL += 0.8
		T.jaw = 0.22 * pulse(t, 0.25, 0.4, 0.55, 0.7) + 0.22 * pulse(t, 2.45, 2.6, 2.75, 2.9)
	end
	function A.solong(T, c) -- "about so long": both hands before him hold a wand that is not there yet, a hand's breadth too long; he looks at it, shortens it, and shows you
		A.idle(T, c)
		if c.rightBusy or c.carrying then return A.talk(T, c) end
		local t = c.at
		local k = pulse(t, 0, 0.55, 2.85, 3.5)
		if c.leftBusy then -- he has his staff in the other: a flat hand says how high, thinks better of it, and comes down a hand
			local high = 0.10 - 0.52 * ss(1.15, 1.55, t)
			to(T, "R", k, 0.16, high, -1.02, 0.9, -0.5, 0.3)
			wrist(T, "R", 0.10 * k, -0.95 * k, 0.05)
			if t > 0.3 and t < 1.7 then T.glanceY, T.glanceP = -0.3, -0.25 end
			T.nrz += 0.10 * pulse(t, 1.7, 2.0, 2.5, 2.9)
			T.nry -= 0.18 * pulse(t, 0.3, 0.6, 1.5, 1.8)
			T.brR += 0.5 * pulse(t, 1.7, 1.95, 2.6, 3.0)
			T.brL += 0.5 * pulse(t, 1.7, 1.95, 2.6, 3.0)
			return
		end
		local wide = 0.62 - 0.20 * ss(1.15, 1.5, t) + 0.015 * sin(t * 2.3)
		local give = ss(1.7, 2.1, t) * 0.16
		for _, s in { "R", "L" } do
			to(T, s, k, -0.55 + wide, -0.52 + 0.05 * sin(pi * k) + 0.4 * give, -0.98 - give, 0.85, -0.6, 0.35)
			wrist(T, s, -0.10 * k, 0.55 * k, 0.22)
		end
		T.nrx -= 0.16 * pulse(t, 0.35, 0.6, 1.5, 1.8)
		T.crx -= 0.05 * k
		if t > 0.3 and t < 1.6 then T.glanceY, T.glanceP = 0, -0.5 end
		T.nrz += 0.07 * pulse(t, 1.7, 2.0, 2.5, 2.9)
		T.brR += 0.5 * pulse(t, 1.7, 1.95, 2.6, 3.0)
		T.brL += 0.4 * pulse(t, 1.7, 1.95, 2.6, 3.0)
	end
	function A.keen(T, c) -- watching his own wand being made (Aim: the bench): hands held together so that they do not help, the neck out, now and then up on his toes, a look at you, and back to it
		A.idle(T, c)
		local t = c.at
		local u = t % 9.5
		local rise = pulse(u, 3.1, 3.6, 4.7, 5.2)
		local you = pulse(u, 6.3, 6.55, 7.5, 7.9) -- is it going well? You would say, wouldn't you
		local crane = ss(0, 0.8, t) * (1 - 0.7 * you)
		local ay = math.clamp(c.aimYaw or 0, -1.2, 1.2) * (1 - you)
		T.cry += 0.30 * ay
		T.hry += 0.14 * ay
		T.nry += 0.42 * ay
		T.glanceY, T.glanceP = 0.1 * ay, -0.22 * (1 - you)
		T.hrx -= 0.05 * crane
		T.crx -= (0.15 + 0.02 * sin(t * 0.9)) * crane
		T.nrx += 0.07 * crane
		T.nrz += 0.09 * sin(t * 0.5) * crane + 0.08 * you
		T.tiptoe = 0.6 * rise
		T.hy += 0.05 * rise
		T.brR += 0.35 + 0.3 * rise + 0.3 * you
		T.brL += 0.35 + 0.3 * rise + 0.2 * you
		T.smR += 0.25 + 0.5 * you
		T.smL += 0.25 + 0.5 * you
		if not (c.rightBusy or c.leftBusy or c.carrying) then
			local rub = 0.05 * sin(t * 5) * pulse(u, 4.6, 5.0, 5.9, 6.3) -- he cannot quite keep them still
			to(T, "R", 1, -0.44 + 0.5 * rub, -0.94, -0.60, 1, -0.2, 0.5)
			to(T, "L", 1, -0.46 - 0.5 * rub, -1.00, -0.56, 1, -0.2, 0.5)
			wrist(T, "R", 0.2, 0.25, 0.55)
			wrist(T, "L", 0.2, 0.25, 0.55)
		end
	end
	function A.point(T, c)
		if c.s.aim then return H.anims.point(T, c) end
		A.idle(T, c) -- not at anything in particular: an open hand at the waist, "it is like this"
		local k = pulse(c.at, 0.05, 0.45, 1.1, 1.65)
		local s = if c.rightBusy or c.carrying then "L" else "R"
		if s == "L" and c.leftBusy then k = 0 end
		to(T, s, k, 0.02, -0.90, -0.92, 0.3, -1, 0.5)
		wrist(T, s, 0.05, 0.95 * k, 0.12)
		T.crx -= 0.04 * k
		T.brR += 0.3 * k
		T.brL += 0.3 * k
	end
	function A.show(T, c) -- a real thing in the room (attribute Aim): the eyes go to it, the shoulder follows, the arm goes out straight at it; then he looks round at you, his arm still up, to see whether you have seen it
		A.idle(T, c)
		local t, ay, ap = c.at, c.aimYaw, c.aimPitch
		local s = if c.rightBusy or c.carrying or (ay > 0.45 and not c.leftBusy) then "L" else "R"
		local k = ss(0.22, 0.74, t) * (1 - ss(2.65, 3.4, t))
		if (s == "L" and ay < -0.10) or (s == "R" and ay > 0.6) then k = 0 end -- the free hand is on the wrong side: then the head shows it, not an arm across the face
		local jab = pulse(t, 0.70, 0.82, 0.88, 1.12) + 0.7 * pulse(t, 1.95, 2.07, 2.13, 2.4) -- there; and again: THERE
		local turn = ay * 0.62 * ss(0.10, 0.6, t) * (1 - ss(2.7, 3.45, t))
		T.hry += turn * 0.35
		T.cry += turn * 0.65
		local far = 0.90 + 0.07 * jab
		local lift = 1.45 * far
		local flat = math.cos(ap) * lift
		local drop = (1 - k) * -1.15 + sin(math.pi * k) * -0.10 -- up from his side in a curve, not on a rail
		if k > 0 then
			put(T, s, turn, -sin(ay) * flat * k, sin(ap) * lift * k + drop, -math.cos(ay) * flat * k - 0.30 * (1 - k), 0.7, -0.9, 0.3)
			wrist(T, s, 0.10 * k - 0.12 * jab, 0.30 * k, 0.12)
			T["idx" .. s] = k
		else T.nrx += 0.20 * pulse(t, 0.55, 0.72, 0.78, 1.05) end -- chin up: there
		T.crx -= 0.05 * k * (1 - ap)
		T["sh" .. s] += 0.10 * k
		local seen = ss(1.22, 1.40, t)
		if seen < 0.5 then T.glanceY, T.glanceP = ay, ap end -- after that at you
		T.nry -= turn * 0.55 * seen
		T.brR += 0.45 * pulse(t, 1.35, 1.6, 2.3, 2.8)
		T.brL += 0.45 * pulse(t, 1.35, 1.6, 2.3, 2.8)
		T.nrx -= 0.16 * pulse(t, 1.85, 2.05, 2.1, 2.4)
	end
	-- ── what is acted and not told (Story/Dialogue: anim, first). These three hold until he does something else (server/Cast HOLD) ──
	function A.hatheart(T, c) -- the hat comes off and is held against the chest, the head goes down: a door he has not stood in front of for fifteen years
		A.idle(T, c)
		local t, m = c.at, c.m
		local k = ss(0.05, 0.75, t)
		local over = pulse(t, 0.05, 0.42, 0.5, 0.95) -- up to the brim first, and then down with it
		if m.chin then touch(T, m, "R", over, m.chin + V(0.62, 0.36, -0.36), 0.9, -0.7, 0.2) end
		local d = ss(0.55, 1.15, t)
		local front = (c.s.girth and c.s.girth.f and c.s.girth.f[3] or 0.5) -- before a belly and a beard, not in them
		if m.person == "ambrose" then front += 0.10 end
		T.hatFront = front
		to(T, "R", d, -0.30, -0.66, -front - 0.17, 0.8, -0.7, 0.2)
		wrist(T, "R", 0.1 * d, 0.3 * k, 0.62)
		if m.person ~= "ambrose" then -- he has his staff in that one
			to(T, "L", ss(1.0, 1.7, t), -0.50, -0.80, -front - 0.17, 0.8, -0.7, 0.2) -- the other hand finds it too
			wrist(T, "L", 0.05, 0.25 * d, 0.45)
		end
		T.hatHeart = ss(0.42, 1.10, t)
		local breath = 0.5 + 0.5 * sin(t * 1.5)
		T.nrx -= 0.20 * d * (0.8 + 0.2 * noise(t * 0.3, c.seed))
		T.crx -= 0.06 * d - 0.03 * breath * d
		T.shR += 0.03 * breath
		T.shL += 0.03 * breath
		T.btR += 0.35 * d
		T.btL += 0.35 * d
		T.lid -= 0.35 * d
		T.stiff = 0.9
	end
	function A.cradle(T, c) -- a hedge twig, held in both hands like glass
		c.carrying = nil
		A.idle(T, c)
		local t = c.at
		local k = ss(0, 0.9, t)
		local rock = sin(t * 1.3)
		local staff = c.m.person == "ambrose" -- one hand, then, up where he can see it
		if staff then to(T, "R", k, -0.30, -0.22 + 0.015 * rock, -1.18, 0.35, -1, 0.5)
		else
			to(T, "R", k, -0.28, -0.62 + 0.015 * rock, -0.80, 0.35, -1, 0.5)
			to(T, "L", k, -0.42, -0.60 + 0.015 * rock, -0.86, 0.4, -1, 0.5)
			wrist(T, "L", 0.05, 1.15 * k, 0.16)
		end
		wrist(T, "R", 0.1, 0.7 * k, 0.55)
		c.m.aimWand, c.m.wandLag = if staff then V(-0.75, 0.62 + 0.05 * rock, -0.15) else V(-1, 0.06 + 0.04 * rock, -0.2), 0.14
		T.nrx -= (if staff then 0.04 else 0.30) * k -- his brim is wide: a bowed head is only a hat
		T.nrz += 0.12 * k * c.m.side
		T.crx -= 0.07 * k
		T.glanceP, T.glanceY = if staff then -0.3 else -0.6, 0
		T.smR += 0.45 * k
		T.smL += 0.45 * k
		T.btR += 0.25 * k
		T.btL += 0.25 * k
		T.lid -= 0.3 * k
		T.stiff = 0.9
	end
	function A.finger(T, c) -- one finger goes out to it, and does not quite touch
		A.idle(T, c)
		local t = c.at
		local k = ss(0.2, 1.5, t)
		local shy = pulse(t, 1.7, 1.85, 2.0, 2.6)
		to(T, "R", k, -0.18, -0.16, -1.28 + 0.16 * shy, 0.5, -1, 0.3)
		wrist(T, "R", 0.10 + 0.05 * noise(t * 7, c.seed) * k, 0.1, 0.42)
		T.idxR = k
		T.crx -= 0.12 * k - 0.10 * shy
		T.cry += 0.12 * k
		T.nrx += 0.06 * k
		T.hz -= 0.06 * k
		T.btR += 0.6 * k
		T.btL += 0.6 * k
		T.lid += 0.25 * k
		T.brR += 0.3 * k
		T.brL += 0.3 * k
		if not c.m.voice then T.jaw = max(T.jaw, 0.10 * k) end
		T.stiff = 0.9
	end

	function A.pay(T, c) -- the free hand goes into the pocket, digs, and comes out over your counter: poured from the palm, or (attribute Pay = 1: he is delighted) tossed up with a flick. The coins leave it at 0.92 s: server/Customers PAID
		A.idle(T, c)
		local t = c.at
		local toss = c.s.attr("Pay") == 1
		local dig = pulse(t, 0, 0.24, 0.36, 0.60)
		local out = pulse(t, 0.34, 0.64, 0.98, 1.45)
		local fling = if toss then pulse(t, 0.60, 0.74, 0.86, 1.1) else 0
		local wind = if toss then pulse(t, 0.46, 0.60, 0.62, 0.72) else 0
		if c.carrying or c.rightBusy then -- the wand stays with him, held to his chest: it is his
			to(T, "R", ss(0, 0.3, t) * (1 - ss(1.1, 1.5, t)), -0.34, -0.66, -0.62, 0.6, -1, 0.3)
			c.m.aimWand, c.m.wandLag = V(0.30, 0.62, -0.72), 0.12
		end
		if not c.leftBusy then
			to(T, "L", dig, 0.09, -1.20 + 0.035 * sin(t * 30) * dig, -0.38, 1, -0.1, 0.5)
			to(T, "L", out, -0.06, -0.66 - 0.16 * wind + 0.34 * fling, -1.30 - 0.04 * fling, 0.4, -1, 0.5)
			local pour = if toss then 0 else ss(0.64, 0.78, t) * (1 - ss(1.0, 1.3, t))
			wrist(T, "L", 0.10 - 0.5 * fling, lerp(1.25 * out, -0.55, pour) + 0.10 * sin(t * 26) * pour, lerp(0.75, 0.06, max(pour, fling))) -- palm up with it, and over
			T.shL += 0.10 * dig
			T.cry -= 0.16 * out - 0.10 * dig
		end
		T.hrz -= 0.05 * dig
		T.crx -= 0.12 * out * (1 - fling)
		T.nrx -= 0.16 * dig + 0.05 * out * (1 - fling) - 0.26 * fling
		if t < 0.70 and fling < 0.2 then T.glanceY, T.glanceP = 0.22, -0.5 elseif fling > 0.2 then T.glanceY, T.glanceP = 0.1, 0.35 end -- he finds it in his pocket with his eyes, and looks at YOU while he pays; or watches it fly
		T.smR += 0.3 + 0.8 * fling
		T.smL += 0.3 + 0.8 * fling
		T.brR += 0.5 * fling
		T.brL += 0.5 * fling
		T.stiff = 1.6
		if fling > 0.05 then T.snap = true end
	end

	function A.offer(T, c) -- palm up, at the waist, held out over the counter
		A.idle(T, c)
		local k = ss(0, 0.55, c.at) * (1 - ss(6.2, 7, c.at))
		to(T, "R", k, -0.14, -0.78 + 0.01 * sin(c.at * 2.2), -1.12, 0.22, -1, 0.7)
		wrist(T, "R", 0.12 * k, 1.05 * k, if c.held or c.carrying then 0.5 else 0.08)
		T.crx -= 0.10 * k
		T.hrx -= 0.04 * k
		T.cry += 0.10 * k
		T.hz -= 0.08 * k
		T.brR += 0.35 * k
		T.brL += 0.35 * k
		T.smR += 0.3
		T.smL += 0.3
		T.markShow = k
	end
	function A.take(T, c) -- they look at it, lean, the hand comes out in a curve and closes on it (0.70 s: server/Customers GRAB), brings it home, and they look at it
		c.carrying = nil
		A.idle(T, c)
		local t = c.at
		local L = tonumber(c.s.attr("Admire")) or 1.9 -- how long he has it before he tries it (server/Customers sets it): everything below fits into that, or nobody ever sees it
		local done = 0.70 + L
		local out, back, low = ss(0.10, 0.60, t), ss(0.76, 0.80 + min(0.5, 0.45 * L), t), ss(done, done + 0.5, t)
		local lean = ss(0.02, 0.5, t)
		local up = sin(3.14159 * out) * (1 - back) -- over the edge of the counter, not through it
		local lay = back * (1 - low) -- it lies across both his hands, as one holds something that was made for one
		local you = if L < 0.5 then 0 else pulse(t, done - min(0.72, 0.58 * L), done - min(0.72, 0.58 * L) + 0.17, done, done + 0.45) -- and then he looks up, at whoever made it
		to(T, "R", out, lerp(-0.10, -0.26, back), lerp(-0.62, -0.60, back) - 0.5 * low + 0.12 * up + 0.05 * you, lerp(-1.34, -0.92, back) + 0.16 * low, 0.35, -1, 0.5)
		wrist(T, "R", 0.1 + 0.05 * back, lerp(0.8, 0.55, back) * out, if t < 0.60 then lerp(0.25, 0.04, out) else 0.8)
		if back > 0.02 then c.m.aimWand, c.m.wandLag = V(-1, 0.10 + 0.05 * sin(t * 2.4), -0.22) * lay + V(-0.25, 0.7, -0.6) * (1 - lay), 0.09 end
		if not c.leftBusy then
			to(T, "L", lay, -0.43, -0.57 + 0.05 * you, -1.00, 0.4, -1, 0.5)
			wrist(T, "L", 0.05, 1.15 * lay, 0.16) -- palm up, under it
		end
		T.crx -= 0.19 * lean * (1 - back) + 0.05 * lay - 0.10 * you
		T.cry += 0.20 * lean * (1 - back) -- that shoulder comes forward with the arm
		T.hz -= 0.16 * lean * (1 - back)
		T.nrx -= 0.26 * lay * (1 - you) - 0.05 * you
		T.nrz += 0.09 * lay * (1 - you) * c.m.side
		if back > 0.1 and low < 0.6 and you < 0.3 then T.glanceP, T.glanceY = -0.55, -0.12 + 0.24 * sin(t * 3.2) end -- along it, from the handle to the tip
		T.brR += 0.45 * out * (1 - low) + 0.45 * you
		T.brL += 0.45 * out * (1 - low) + 0.45 * you
		T.lid += 0.25 * you
		T.shR += 0.10 * you
		T.shL += 0.10 * you
		T.smR += 0.35 * back + 0.75 * you
		T.smL += 0.35 * back + 0.75 * you
		if not c.m.voice then T.jaw = max(T.jaw, 0.20 * you) end
		T.markShow = out
		T.stiff = 1.25
	end
	function A.flick(T, c) -- a short dry flick from the wrist, away from everybody
		c.carrying = true
		A.idle(T, c)
		local t = c.at
		local wind, snap, rest = ss(0, 0.32, t), ss(0.4, 0.5, t), ss(0.95, 1.45, t)
		local k, w = wind - snap, snap * (1 - rest)
		local up = max(k, w)
		to(T, "R", up, lerp(0.10, 0.22, k), lerp(-0.55, -0.28, k), lerp(-1.18, -0.72, k), 0.5, -1, 0.4)
		wrist(T, "R", 0.5 * k - 0.25 * w, 0.2, 0.85)
		T.cry += 0.18 * k - 0.16 * w
		T.crx += 0.05 * k - 0.07 * w
		T.lid += 0.2 * k - 0.45 * pulse(t, 0.4, 0.46, 0.6, 0.8)
		T.brR += 0.6 * snap * (1 - rest)
		T.brL += 0.6 * snap * (1 - rest)
		T.stiff = if t > 0.38 and t < 0.9 then 2.2 else 1.3
	end
	A.swish = Swish.build(H, to, A) -- the whole gesture of trying a wand (day chat: client/Anim/day_swish)
	A.stamp = Stamp.build(H, to, touch, A) -- the inspector fills in his sheet and stamps it (day chat: client/Anim/day_stamp)
	A.case = DayCase.build(H, to, touch, A) -- the collector and his case (day chat: client/Anim/day_case)
	A.seven = DaySeven.build(H, to, touch, A) -- the inspector's case with seven hollows (day chat: client/Anim/day_seven)
	A.sevened = DaySeven.build(H, to, touch, A, DaySeven.SHOWN)
	function A.weave(T, c) -- Mags' three thimbles go round before her (client/Thimbles): nothing touches them, her fingers only tell them where. Her eyes are on yours
		c.carrying = nil
		A.idle(T, c)
		local t = c.at
		local k = ss(0, 0.6, t)
		local a = t * 5.2
		local r, l = sin(a), sin(a + 2.3)
		to(T, "R", k, 0.02 - 0.20 * r, -0.30 + 0.09 * math.cos(a), -1.02 + 0.10 * math.cos(a), 0.15, -1, -0.45)
		to(T, "L", k, 0.02 - 0.20 * l, -0.30 + 0.09 * math.cos(a + 2.3), -1.02 + 0.10 * math.cos(a + 2.3), 0.15, -1, -0.45)
		wrist(T, "R", 0.25 * k * r, -0.30 * k, 0.25)
		wrist(T, "L", 0.25 * k * l, -0.30 * k, 0.25)
		T.nrx -= 0.13 * k
		T.crx -= 0.07 * k
		T.nrz += 0.06 * k * sin(t * 1.3)
		T.smR += 0.5 * k
		T.smL += 0.5 * k
	end
	A.stamped = Sign.build(H, touch, Stamp.build(H, to, touch, A, Stamp.SHOWN), Stamp.SHOWN) -- and Hollow signs it, before your eyes
	function A.lift(T, c) -- holds the thing before his eyes and turns it to the light
		c.carrying = true
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.5, 2.0, 2.6)
		local roll = sin(t * 2.0) * ss(0.4, 0.9, t)
		to(T, "R", k, -0.16, -0.16 + 0.02 * sin(t * 1.9), -1.0, 0.45, -1, 0.3)
		wrist(T, "R", 0.2 * k, (0.3 + 0.35 * roll) * k, 0.8)
		T.nrz += 0.07 * roll * k
		T.nrx += 0.03 * k
		if k > 0.3 then T.glanceY, T.glanceP = -0.12, 0.02 end
		T.lid -= 0.2 * k * (0.5 + 0.5 * roll)
		T.brR += 0.4 * k
		T.brL += 0.25 * k
	end
	function A.warm(T, c) -- a cold dusk: both hands cupped at the mouth and two long breaths into them, then a hard quick rub, the shoulders in it, and from one cold foot to the other
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.5, 3.75, 4.4)
		local rub = pulse(t, 1.85, 2.15, 3.45, 3.9)
		local cup = k * (1 - rub)
		local blow = pulse(t, 0.55, 0.75, 0.95, 1.12) + pulse(t, 1.22, 1.38, 1.62, 1.8)
		local r = sin(t * 19) * rub * (0.75 + 0.25 * sin(t * 2.6))
		for _, s in { "R", "L" } do
			if not ((s == "R" and (c.rightBusy or c.carrying)) or (s == "L" and c.leftBusy)) then
				local e = if s == "R" then 1 else -1
				if c.m.chin then touch(T, c.m, s, cup, c.m.chin + V(0.10 * e, -0.43 - 0.02 * blow, -0.21 - 0.02 * e), 0.55, -1, 0.1) else to(T, s, cup, -0.46, -0.30, -0.70, 0.5, -1, 0.2) end
				to(T, s, rub, -0.52, -0.56 + 0.07 * r * e, -0.86 + 0.09 * r * e, 0.7, -0.75, 0.3)
				wrist(T, s, 0.1 * cup + 0.2 * r * e, 0.15 * k, lerp(0.42, 0.10, rub))
			end
		end
		if k * rub > 0.5 then T.snap = true end
		T.crx -= 0.05 * k + 0.03 * blow * cup + 0.10 * rub
		T.nrx -= (0.17 + 0.05 * blow) * cup - 0.02 * rub -- and the mouth comes down to them
		T.shR += 0.13 * k + 0.05 * abs(r)
		T.shL += 0.13 * k + 0.05 * abs(r)
		T.cry += 0.035 * r
		T.hy -= 0.05 * k
		T.hx += 0.11 * sin(t * 6.2) * rub -- stamping
		T.hrz += 0.06 * sin(t * 6.2) * rub
		T.lid -= 0.55 * cup
		T.jaw = max(T.jaw, 0.16 * blow * cup)
		if blow * cup > 0.3 then c.m.lips, c.m.blew = -0.8, true elseif c.m.blew then c.m.lips, c.m.blew = nil, nil end
		T.smR += 0.45 * rub
		T.smL += 0.45 * rub
		T.brR += 0.25 * blow
		T.brL += 0.25 * blow
	end
	function A.breathe(T, c) -- blows into his hands: before the mouth, never over the eyes
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.5, 2.0, 2.7)
		local blow = pulse(t, 0.8, 1.0, 1.6, 1.9)
		for _, s in { "R", "L" } do
			if not ((s == "R" and (c.rightBusy or c.carrying)) or (s == "L" and c.leftBusy)) then
				local e = if s == "R" then 1 else -1
				if c.m.chin then touch(T, c.m, s, k, c.m.chin + V(0.11 * e, -0.42 - 0.02 * blow, -0.21 - 0.02 * e), 0.55, -1, 0.1) else to(T, s, k, -0.46, -0.30, -0.70, 0.5, -1, 0.2) end
				wrist(T, s, 0.15 * k, 0.1 * k, 0.5)
			end
		end
		T.shR += 0.10 * k
		T.shL += 0.10 * k
		T.crx -= 0.05 * blow
		T.nrx -= 0.20 * k
		T.lid -= 0.2 * k
		T.jaw = max(T.jaw, 0.15 * blow)
	end
	function A.think(T, c) -- finger and thumb at the chin, the elbow in the other hand
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.55, 2.9, 3.55)
		local ah = pulse(t, 2.30, 2.48, 2.95, 3.5) -- and there it is: the thought arrives, the brows go up, the finger leaves the chin with it
		if c.rightBusy or c.leftBusy or c.carrying then k = 0 end
		to(T, "L", k, -0.86, -0.90, -0.60, 0.8, -0.8, 0.4)
		wrist(T, "L", -0.1, 0.1 * k, 0.75)
		if c.m.chin then touch(T, c.m, "R", k, c.m.chin + Vector3.new(0.09 + 0.10 * ah, -0.33 + 0.035 * sin(t * 3.1) * (k - ah) - 0.02 * ah, -0.07 - 0.26 * ah), 0.45, -1, 0.1) else to(T, "R", k, -0.50, -0.14, -0.72, 0.35, -1, 0) end -- it is ON the chin, and strokes it
		wrist(T, "R", -0.55 * k + 0.25 * ah * k, 0.15 * k, 0.8)
		T.nrx += 0.34 * ah
		T.crx += 0.05 * ah
		T.brR += 0.35 * ah
		T.brL += 1.0 * ah
		T.lid += 0.35 * ah
		T.smR += 0.55 * ah
		T.smL += 0.55 * ah
		if not c.m.voice then T.jaw = max(T.jaw, 0.22 * ah) end
		T.nrx -= 0.26 * k -- the head comes down to the hand
		T.crx -= 0.05 * k
		T.hx += 0.05 * k * c.m.side
		T.nrz += 0.09 * k
		T.nry += 0.06 * k
		if k > 0.2 and ah < 0.1 then T.glanceP, T.glanceY = 0.22, -0.35 + 0.3 * noise(t * 0.45, c.seed) end
		T.brR += 0.45 * k
		T.brL -= 0.2 * k
	end
	function A.laugh(T, c) -- it takes hold of him: the head goes back, he folds over it with a hand on his belly, the shoulders shake, and he comes up out of it wiping an eye
		A.idle(T, c)
		local t = c.at
		local back = pulse(t, 0, 0.22, 0.45, 0.85)
		local fold = pulse(t, 0.45, 0.85, 1.35, 1.95)
		local k = max(back, fold)
		local ha = abs(sin(t * 10.5 - 2 * t * t * 0.35)) * (0.75 + 0.25 * noise(t * 1.3, c.seed)) -- quick at first, then slower
		T.crx += 0.15 * back - 0.30 * fold - 0.045 * ha * k
		T.hrx -= 0.12 * fold
		T.hz += 0.10 * fold - 0.05 * back
		T.nrx += 0.30 * back - 0.12 * fold + 0.05 * ha * k
		T.nrz += 0.10 * fold * c.m.side
		T.hy -= 0.08 * fold + 0.025 * ha * k
		T.shR += 0.11 * ha * k
		T.shL += 0.11 * ha * k
		T.jaw = (0.35 + 0.45 * ha) * k
		T.smR += 1.2 * k
		T.smL += 1.2 * k
		T.lid -= 0.9 * k
		T.brR += 0.5 * k
		T.brL += 0.5 * k
		if not c.leftBusy then
			to(T, "L", k, -0.46, -0.92, -0.76, 0.7, -0.7, 0.4)
			wrist(T, "L", 0.1, 0.05, 0.2)
		end
		if not (c.rightBusy or c.carrying) then
			to(T, "R", fold * 0.9, -0.05, -1.22, -0.62, 0.8, -0.6, 0.4) -- the other one on his thigh
			wrist(T, "R", 0.2, 0.05, 0.2)
		end
		T.stiff = 1.5
	end
	function A.floor(T, c) -- knocked down on the seat of his trousers: off his feet, the bump, propped on his hands with his legs out in front of him; then he looks at one wet hand
		local t = c.at
		local fall, bump = ss(0, 0.34, t), exp(-max(0, t - 0.34) * 6) * sin(max(0, t - 0.34) * 17)
		local set = ss(0.34, 0.75, t)
		local look = pulse(t, 1.3, 1.9, 3.2, 3.9)
		T.sit, T.sitK, T.out = 1, ss(0.05, 0.36, t), 1
		T.hy = -(c.m.hip - 0.40) * fall * (0.55 + 0.45 * fall) + 0.10 * max(0, bump)
		T.hz = 0.45 * fall
		T.hrx = 0.20 * fall
		T.crx = lerp(-0.42 * fall, 0.10, set) - 0.10 * bump + 0.02 * noise(c.t * 0.5, c.seed) - 0.12 * look
		T.crz = 0.05 * noise(c.t * 0.3, c.seed + 1)
		T.nrx = lerp(0.10 * fall, -0.10, set) - 0.25 * look
		for _, s in { "R", "L" } do
			local up = fall * (1 - set) -- the arms fly up and forward, then go back to catch him
			hand(T, s, lerp(0.25 * up + 0.1, 0.20, set), lerp(-1.1 + 0.85 * up, -1.20, set), lerp(-0.3 - 0.9 * up, 0.62, set), 0.7, -0.2, 0.8)
			wrist(T, s, -0.3 * set, 0.2, 0.12)
		end
		to(T, "R", look, -0.22, -0.52, -0.92, 0.6, -1, 0.3)
		wrist(T, "R", 0.05, 1.05 * look, 0.12, 0.2 * sin(t * 21) * pulse(t, 2.5, 2.6, 2.9, 3.0)) -- and shakes the water off it
		if look > 0.1 and look < 1.1 then T.glanceY, T.glanceP = -0.15, -0.55 * look end
		T.jaw = max(0.5 * fall * (1 - set), 0.10 * set)
		T.brR, T.brL = T.brR + 0.6, T.brL + 0.6
		T.stiff = if t < 0.7 then 2.2 else 1
		T.snap = (t > 0.18 and t < 0.6) or nil
	end
	function A.down(T, c) -- hit, the knees go, he puts out a hand for the ground, and lies there breathing
		H.anims.down(T, c)
		local t = c.at
		local jolt = pulse(t, 0, 0.08, 0.12, 0.35)
		local reach, lie = pulse(t, 0.12, 0.42, 0.55, 0.85), ss(0.55, 0.95, t)
		local a, b = if c.m.side > 0 then "R" else "L", if c.m.side > 0 then "L" else "R" -- the side he goes over on
		hand(T, a, lerp(0.10 + 0.35 * reach, -0.05, lie), lerp(-1.25 + 0.25 * reach, -0.85, lie), lerp(-0.10 - 0.35 * reach, -0.95, lie), 0.6, -0.4, 0.6)
		hand(T, b, lerp(0.08 + 0.25 * jolt, -0.10, lie), lerp(-1.25 + 0.5 * jolt, -0.80, lie), lerp(-0.15 - 0.4 * jolt, -0.75, lie), 0.6, -0.5, 0.6)
		wrist(T, "R", 0.1, 0.1, 0.3)
		wrist(T, "L", 0.1, 0.1, 0.3)
		T.crx += 0.30 * jolt
		T.nrx -= 0.30 * jolt
		T.nrz += 0.25 * reach * c.m.side
	end
	function A.angry(T, c) -- he comes at you over the counter: chin out, and the flat of his hand comes down on every point he makes; the last one hardest
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.3, 2.35, 2.95)
		local hit = 0
		for n, at in { 0.52, 0.92, 1.42 } do
			local x = t + 0.12 - at
			hit += (if n == 3 then 1.35 else 0.9) * (0.8 * ss(-0.24, -0.06, x) * (1 - ss(-0.05, 0.04, x)) - 1.0 * ss(-0.05, 0.05, x) * (1 - ss(0.10, 0.34, x)))
		end
		local bah = pulse(t, 1.72, 1.88, 2.35, 2.95) -- and then he throws the whole matter away from him
		mood(T, "angry", 1)
		T.crx -= 0.24 * k - 0.13 * hit * k - 0.22 * bah
		T.nry += (if c.rightBusy or c.carrying then -0.42 else 0.42) * bah
		T.nrx += 0.10 * bah
		T.hrx -= 0.05 * k
		T.hz -= 0.16 * k
		T.nrx += 0.40 * k + 0.06 * min(0, hit) * k
		T.shR += 0.05 * k
		T.shL += 0.05 * k
		local s = if c.rightBusy or c.carrying then "L" else "R"
		T.cry += (if s == "R" then 0.16 else -0.16) * k
		if not (s == "L" and c.leftBusy) then
			to(T, s, k * (1 - bah), -0.12, -0.60 + (if hit > 0 then 0.62 else 0.20) * hit, -1.10 + 0.10 * max(0, hit), 0.6, -1, 0.4)
			to(T, s, bah, 1.15, -0.34, -0.42, 0.7, -1, 0.3)
			if bah > 0 then T.snap = true end
			local how = floor((c.m.whoN or 0) / 0.137 + 0.5) % 3 -- each has his own: the flat of the hand, a finger under your nose, a fist on the counter
			local on = k * (1 - bah)
			if how == 1 then
				local wag = sin(t * 15) * pulse(t, 0.95, 1.05, 1.32, 1.42)
				to(T, s, on * 0.55, -0.05, -0.12 + 0.10 * max(0, hit), -1.12, 0.7, -1, 0.3)
				wrist(T, s, 0.28 * on - 0.12 * hit, 0.05, 0.12, 0.22 * wag * on)
				T["idx" .. s] = on
			elseif how == 2 then
				wrist(T, s, -0.10 * hit, 0.25 * k, lerp(0.12, 1, on))
				T.stiff = 1.8
			else wrist(T, s, -0.15 * hit, 0.35 * k, 0.12) end
		end
		local o = if s == "R" then "L" else "R"
		T["gr" .. o] = lerp(T["gr" .. o], 1, k) -- and the other one is a fist
		if not c.m.voice then T.jaw = 0.25 * k * (0.6 + 0.4 * abs(hit)) end
		T.stiff = 1.6
	end
	function A.nervous(T, c) -- wrings his hands low, then holds his own arm and rubs it; from foot to foot, the shoulders up, the eyes anywhere but on you and quickly back
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.45, 4.7, 5.4)
		local hug = pulse(t, 2.0, 2.6, 4.2, 4.9)
		mood(T, "nervous", 0.9)
		T.shR += 0.13 * k
		T.shL += 0.13 * k
		T.crx -= 0.09 * k
		T.nrx -= 0.05 * k
		T.hx += 0.15 * sin(t * 2.6 + c.seed) * k
		T.hrz += 0.06 * sin(t * 2.6 + c.seed) * k
		T.crz -= 0.09 * sin(t * 2.6 + c.seed - 0.3) * k
		local r = sin(t * 9 + 2 * sin(t * 1.7)) * (0.6 + 0.4 * noise(t * 1.5, c.seed))
		if not (c.rightBusy or c.leftBusy or c.carrying) then
			to(T, "R", k, -0.50, -1.02 + 0.055 * r, -0.80, 0.6, -0.7, 0.5)
			to(T, "L", k, -0.46, -1.10 - 0.055 * r, -0.72, 0.6, -0.7, 0.5)
			wrist(T, "R", 0.10 * r, 0.1 + 0.35 * r, 0.6)
			wrist(T, "L", -0.10 * r, 0.2 - 0.2 * r, 0.45)
			to(T, "R", hug, -0.86, -0.66 + 0.10 * sin(t * 5.2), -0.66, 0.7, -0.8, 0.3)
			to(T, "L", hug, -0.02, -1.18, -0.34, 0.5, -0.2, 0.8)
			wrist(T, "R", 0.05, 0.05, 0.35)
		end
		local d = floor(t * 1.1 + c.seed)
		if hash(d) > 0.42 then T.glanceY, T.glanceP = (if hash(d + 0.3) > 0.5 then 1 else -1) * (0.45 + 0.4 * hash(d + 0.6)), -0.32 * hash(d + 0.8) end
	end
	-- ── they have a wand and it is theirs: everybody is glad in his own way (server/Customers glad) ─────────────
	local function glow(T, k, wide)
		T.smR += 1.2 * k
		T.smL += 1.2 * k
		T.brR += (wide or 0.5) * k
		T.brL += (wide or 0.5) * k
		T.lid -= 0.35 * k
	end
	-- FITCH'S JIG (Shared/Jig): two beats a second, and everybody on the same one: these three have no pace of their own. t is given a tenth early, that is what the body needs to get there
	function A.jigclap(T, c)
		A.idle(T, c)
		local t = c.at + 0.09
		local k = ss(0, 0.45, t)
		if c.rightBusy or c.leftBusy or c.carrying or c.m.person == "ambrose" then k = 0 end
		local g = ss(0, 0.45, t)
		local u = ((c.at + 0.012) % 0.5) / 0.5 -- the palms go straight to the arms, without a spring
		local open = sin(pi * u) ^ 0.8 -- shut on the beat
		if u < (c.m.jigU or 0) and k > 0.6 then c.m.clapped = (c.m.clapped or 0) + 1 end
		c.m.jigU = u
		T.open = 0.85 * open * k
		T.beat = (0.5 - open) * k
		local dip = math.cos(2 * pi * u)
		T.hy -= 0.045 * (0.5 + 0.5 * dip) * g
		T.hx += 0.05 * sin(pi * t / 0.5) * g
		T.nrx += 0.06 * dip * g
		T.nrz += 0.07 * sin(pi * t / 0.5) * g
		to(T, "R", k, -0.41, -0.46, -0.94, 1.25, -0.25, 0.35)
		to(T, "L", k, -0.41, -0.51, -0.94, 1.25, -0.25, 0.35)
		wrist(T, "R", 0.05, 0.15 * k, 0.10)
		wrist(T, "L", 0.05, 0.50 * k, 0.12)
		glow(T, g, 0.7)
		T.stiff = 1.7
	end
	function A.jig(T, c) -- a hop on one foot, the other up before it, and over again on the other side. The old do it lower, the arms go as they like
		A.idle(T, c)
		local t = c.at + 0.09
		local k = ss(0, 0.5, t)
		local u = (t % 0.5) / 0.5
		local left = math.floor(t / 0.5) % 2 == 0
		local old = (c.s and c.s.who and c.s.who.age) or 0.4
		local own = hash(c.seed * 1.31 + 3)
		local big = lerp(1.25, 0.75, old) * (0.85 + 0.3 * own)
		local hop = sin(pi * u)
		local s = if left then 1 else -1
		T.hy += (0.17 * hop * big - 0.09 * (1 - hop)) * k
		T["step" .. (if left then "L" else "R")] = (0.35 + 0.65 * hop) * k * big
		T["step" .. (if left then "R" else "L")] = 0.30 * hop * k * big
		T.hx += 0.07 * s * k
		T.crz += 0.06 * s * k
		T.nrz -= 0.10 * s * k
		T.cry += 0.16 * s * hop * k
		T.nrx += 0.06 * k
		local way = math.floor(own * 3)
		local free = not (c.rightBusy or c.carrying or c.m.person == "ambrose") -- he has his staff in it
		if way == 0 then -- hands on the hips
			if free then to(T, "R", k, 0.16, -1.02, -0.18, -0.6, -0.3, 0.7) end
			if not c.leftBusy then to(T, "L", k, 0.16, -1.02, -0.18, -0.6, -0.3, 0.7) end
		elseif way == 1 then -- one in the air, and change over
			local a, b = if left then 1 else 0.15, if left then 0.15 else 1
			local high = if ROBE[c.m.person] then 0.42 else 0.92 -- a shawl opens under an arm straight up
			if free then to(T, "R", k, 0.34, lerp(-0.55, high, a), -0.42, 0.6, 0.2, 0.7) end
			if not c.leftBusy then to(T, "L", k, 0.34, lerp(-0.55, high, b), -0.42, 0.6, 0.2, 0.7) end
		else -- elbows
			if free then to(T, "R", k, 0.06, -0.50 + 0.14 * s, -0.62, 0.8, -0.7, 0.3) wrist(T, "R", 0.1, 0.1, 0.9) end
			if not c.leftBusy then to(T, "L", k, 0.06, -0.50 - 0.14 * s, -0.62, 0.8, -0.7, 0.3) wrist(T, "L", 0.1, 0.1, 0.9) end
		end
		T.jaw = max(T.jaw, 0.25 * k)
		glow(T, k, 1)
		T.stiff = 2
	end
	function A.jigplay(T, c) -- the fiddle under his chin (client/Jig puts it there): the left hand far out and turned up under the neck of it, the bow three to a beat, and he cannot keep his feet still either
		c.carrying = nil
		A.idle(T, c)
		local t = c.at + 0.07
		local k = ss(0, 0.5, t)
		local u = (t % 0.5) / 0.5
		local bow = sin(t * 4 * pi) * (0.8 + 0.3 * sin(t * pi))
		to(T, "L", k, 0.10, -0.02 + 0.012 * sin(t * 17), -1.22, 0.55, -1, 0.1)
		wrist(T, "L", 0.15, 1.5 * k, 0.55)
		to(T, "R", k, 0.20 + 0.30 * bow, -0.16 - 0.10 * bow, -0.98 - 0.16 * bow, 1, -0.35, 0.25)
		wrist(T, "R", 0.15, 0.35 + 0.18 * bow, 0.6)
		T.shR += 0.05 * k
		T.nrz += 0.24 * k
		T.nry += 0.34 * k
		T.nrx -= 0.10 * k - 0.05 * math.cos(2 * pi * u) * k
		T.crz += 0.05 * sin(pi * t / 0.5) * k
		T.hx += 0.06 * sin(pi * t / 0.5) * k
		T.hy -= 0.05 * (0.5 + 0.5 * math.cos(2 * pi * u)) * k
		T.stepR = max(0, sin(2 * pi * u)) * 0.22 * k -- his boot
		T.lid -= 0.35 * k
		T.smR += 0.6 * k
		T.smL += 0.6 * k
		T.stiff = 1.6
	end
	function A.clap(T, c) -- for somebody else's luck: elbows out, the hands a good hand's breadth apart and together again; it shakes the shoulders and the head. Everybody has his own time, and it slows
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.35, 2.3, 2.9)
		if c.rightBusy or c.leftBusy or c.carrying then k = 0 end
		local own = hash(c.seed * 1.31 + 3)
		local ph = t * (17.5 + 6 * own) - t * t * (0.9 + 0.7 * own) + c.seed * 2.3
		local open = (0.5 + 0.5 * sin(ph)) ^ 0.75 * (0.8 + 0.2 * noise(t * 2.3, c.seed))
		if open < 0.2 and (c.m.wasOpen or 0) >= 0.2 and k > 0.6 then c.m.clapped = (c.m.clapped or 0) + 1 end -- the palms meet: client/Voices lets it be heard
		c.m.wasOpen = open
		T.open = 0.80 * open * k -- too quick for the springs: straight to the arms (_human)
		T.beat = (0.5 - open) * k
		local high = 0.10 * (own - 0.5)
		to(T, "R", k, -0.41, -0.50 + high, -0.94, 1.25, -0.25, 0.35)
		to(T, "L", k, -0.41, -0.55 + high, -0.94, 1.25, -0.25, 0.35)
		wrist(T, "R", 0.05, 0.15 * k, 0.10)
		wrist(T, "L", 0.05, 0.50 * k, 0.12)
		T.crx += 0.05 * k
		T.nrz += 0.09 * sin(t * 3 + c.seed) * k
		T.nrx += 0.10 * k
		T.hy += 0.02 * sin(ph * 0.5) * k
		glow(T, k, 0.7)
		T.stiff = 1.8
	end
	function A.greet(T, c) -- to somebody he knows by sight: the chin goes up, a small wave from the hip, a nod after it
		A.idle(T, c)
		local t = c.at
		local up, n, w = pulse(t, 0, 0.18, 0.3, 0.5), pulse(t, 0.45, 0.62, 0.68, 0.95), pulse(t, 0.0, 0.3, 1.1, 1.55)
		T.nrx += 0.20 * up - 0.30 * n
		T.crx -= 0.04 * n
		local s = if c.rightBusy or c.carrying then "L" else "R"
		if not (s == "L" and c.leftBusy) then
			to(T, s, w, 0.24, -0.34, -0.80, 0.7, -1, 0.4)
			wrist(T, s, -0.1, 0.95 * w, 0.12, 0.25 * sin(t * 13) * w)
		end
		glow(T, pulse(t, 0, 0.3, 1.2, 1.9), 0.8)
	end
	function A.hug(T, c) -- holds it to the chest with both hands, eyes shut, and rocks it
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.5, 2.3, 3.0)
		local r = sin(t * 3.4)
		to(T, "R", k, -0.44, -0.44, -0.66, 0.7, -1, 0.2)
		wrist(T, "R", 0.1, 0.1 * k, 0.9)
		if not c.leftBusy then
			to(T, "L", k, -0.52, -0.62, -0.70, 0.7, -1, 0.2)
			wrist(T, "L", 0.1, 0.05, 0.35)
		end
		c.m.aimWand, c.m.wandLag = Vector3.new(0.28, 1, 0.05) * k + Vector3.new(0, 0.2, -1) * (1 - k), 0.08
		T.hx += 0.10 * r * k
		T.crz -= 0.11 * r * k
		T.nrz += 0.16 * r * k + 0.10 * k
		T.nrx -= 0.20 * k
		T.shR += 0.09 * k
		T.shL += 0.09 * k
		glow(T, k, 0.6)
		T.lid -= 1.3 * pulse(t, 0.5, 0.8, 2.0, 2.4)
	end
	-- a shawl rides up and opens with an arm straight up. Whoever wears one holds the wand high before him, and says hello with a small wave
	function A.cheer(T, c) -- the arm with the wand straight up, twice, from the knees
		A.idle(T, c)
		local t = c.at
		local dip = pulse(t, 0, 0.16, 0.2, 0.34) + 0.7 * pulse(t, 0.72, 0.86, 0.9, 1.02)
		local up = max(pulse(t, 0.2, 0.42, 0.62, 0.86), pulse(t, 0.92, 1.10, 1.6, 2.2))
		T.hy -= 0.22 * dip
		T.hy += 0.07 * up
		T.tiptoe = 0.7 * up
		T.crx += 0.12 * up - 0.12 * dip
		T.nrx += 0.26 * up
		local robe = ROBE[c.m.person] ~= nil
		to(T, "R", max(up, dip * 0.6), if robe then 0.16 else 0.42 + 0.22 * sin(pi * up), lerp(-0.7, if robe then 0.12 else 1.42, up), if robe then lerp(-0.6, -1.05, up) else -0.20, 1, if robe then -0.5 else 0, 0.2)
		wrist(T, "R", 0.1 * up, 0.2, 0.95)
		c.m.aimWand, c.m.wandLag = Vector3.new(0.05, 1, -0.25) * up + Vector3.new(0, 0.3, -1) * (1 - up), 0.05
		if not c.leftBusy then
			to(T, "L", max(up, dip), 0.30, -0.62 - 0.1 * dip, -0.66, 0.9, -0.6, 0.6)
			wrist(T, "L", 0, 0.1, 1)
		end
		T.jaw = max(T.jaw, 0.7 * up)
		glow(T, max(up, 0.5 * ss(0, 0.2, t) * (1 - ss(1.9, 2.4, t))), 0.9)
		T.stiff = 1.6
	end
	function A.hop(T, c) -- the young cannot stand still for it: three small jumps, the fists together under the chin
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.18, 1.45, 2.1)
		local j = max(0, sin((t - 0.12) * 14.5)) * (if t > 0.12 and t < 1.42 then 1 else 0)
		local land = max(0, -sin((t - 0.12) * 14.5)) * (if t > 0.12 and t < 1.5 then 1 else 0)
		T.hy += 0.20 * j - 0.11 * land
		T.tiptoe = 1.2 * j
		T.crx -= 0.06 * land * k
		T.shR += 0.10 * k
		T.shL += 0.10 * k
		to(T, "R", k, -0.36, -0.42 + 0.10 * j - 0.05 * land, -0.72, 0.8, -1, 0.3)
		wrist(T, "R", 0.1, 0.1, 0.95)
		if not c.leftBusy then
			to(T, "L", k, -0.38, -0.46 + 0.10 * j - 0.05 * land, -0.70, 0.8, -1, 0.3)
			wrist(T, "L", 0.1, 0.1, 0.9)
		end
		c.m.aimWand, c.m.wandLag = Vector3.new(0.15, 1, -0.3) * k + Vector3.new(0, 0.3, -1) * (1 - k), 0.05
		T.nrx += 0.06 * k
		T.jaw = max(T.jaw, 0.45 * k)
		glow(T, k, 1)
		T.stiff = 2.1
	end
	function A.kiss(T, c) -- brings it up, a kiss on the handle, and holds it out again to look at it
		A.idle(T, c)
		local t = c.at
		local k, out = pulse(t, 0, 0.5, 1.05, 1.5), pulse(t, 1.05, 1.5, 2.0, 2.6)
		if c.m.chin then touch(T, c.m, "R", k, c.m.chin + Vector3.new(0.10, -0.50, -0.32), 0.6, -1, 0.1) end
		to(T, "R", out, -0.20, -0.42, -1.10, 0.5, -1, 0.3)
		wrist(T, "R", 0.1 * k, 0.1, 0.85)
		c.m.aimWand, c.m.wandLag = Vector3.new(-1, 0.25, -0.15) * max(k, out) + Vector3.new(0, 0.3, -1) * (1 - max(k, out)), 0.07
		T.nrx -= 0.16 * k - 0.05 * out
		T.crx -= 0.06 * k
		T.lid -= 1.5 * pulse(t, 0.45, 0.6, 0.95, 1.1)
		if out > 0.3 then T.glanceY, T.glanceP = 0.05, -0.18 end
		glow(T, max(out, 0.4 * k), 0.6)
	end
	function A.pocket(T, c) -- looks left, looks right, and it is gone inside the coat; two pats on the place
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0.45, 0.95, 1.35, 1.7)
		local pat = pulse(t, 1.35, 1.7, 2.3, 2.8)
		to(T, "R", max(k, pat), -0.50, -0.46, -0.60 - 0.09 * abs(sin(t * 8)) * pat, 0.7, -1, 0.2)
		wrist(T, "R", 0.1, 0.05, lerp(0.85, 0.15, pat))
		c.m.aimWand, c.m.wandLag = Vector3.new(-0.5, -1, 0.1) * k + Vector3.new(0, 0.2, -1) * (1 - k), 0.06
		if t < 1.2 then T.glanceY, T.glanceP = (if t < 0.5 then 0.75 else -0.75), 0 end
		T.shR += 0.08 * k
		T.shL += 0.08 * k
		T.crx -= 0.07 * k
		T.nrz += 0.08 * pat
		T.smR += 0.9 * max(pat, 0.3 * k)
		T.smL += 0.35 * pat
		T.brR += 0.7 * pat
	end
	function A.doff(T, c) -- the old courtesy: the wand to the brow, held a breath, down and out, with a bend of the back
		A.idle(T, c)
		local t = c.at
		local k, out = pulse(t, 0, 0.45, 0.85, 1.2), pulse(t, 0.85, 1.25, 1.6, 2.3)
		to(T, "R", k, 0.32, 0.14, -0.50, 0.9, -0.4, 0.2)
		to(T, "R", out, 0.42, -0.72, -0.85, 0.8, -0.8, 0.3)
		wrist(T, "R", 0.05, 0.1 + 0.4 * out, 0.85)
		c.m.aimWand, c.m.wandLag = Vector3.new(-0.35, 1, -0.2) * k + Vector3.new(0.7, -0.2, -0.8) * out + Vector3.new(0, 0.3, -1) * max(0, 1 - k - out), 0.06
		T.hrx -= 0.12 * out
		T.crx -= 0.16 * out - 0.05 * k
		T.nrx -= 0.12 * out
		T.hz += 0.10 * out
		glow(T, 0.6 * max(k, out), 0.3)
	end
	function A.weigh(T, c) -- not quite sure: up and down on the open palm, the head on one side, then a shrug that says it will do
		A.idle(T, c)
		local t = c.at
		local k, sh = pulse(t, 0, 0.45, 1.5, 1.9), pulse(t, 1.5, 1.8, 2.1, 2.6)
		local b = sin(t * 7.5) * pulse(t, 0.3, 0.5, 1.2, 1.5)
		to(T, "R", max(k, sh), -0.10, -0.74 + 0.10 * b + 0.10 * sh, -0.95, 0.4, -1, 0.5)
		wrist(T, "R", 0.1, 1.05 * max(k, sh), 0.45)
		c.m.aimWand, c.m.wandLag = Vector3.new(-0.9, 0.05 + 0.2 * b, -0.45), 0.08
		if not c.leftBusy then
			to(T, "L", sh, 0.12, -0.90, -0.72, 0.4, -1, 0.6)
			wrist(T, "L", 0.05, 1.1 * sh, 0.12)
		end
		T.shR += 0.17 * sh
		T.shL += 0.17 * sh
		T.nrz += 0.15 * max(k, sh) * c.m.side
		if k > 0.3 then T.glanceY, T.glanceP = 0, -0.6 end
		T.brR += 0.7 * sh + 0.3 * k
		T.brL += 0.5 * sh - 0.2 * k
		T.smR -= 0.3 * sh
		T.smL -= 0.3 * sh
	end
	function A.nod(T, c) -- one good one, one after it, and the brows go up first
		A.idle(T, c)
		local t = c.at
		local n = pulse(t, 0.10, 0.27, 0.30, 0.52) + 0.62 * pulse(t, 0.52, 0.68, 0.71, 0.95)
		local up = pulse(t, 0, 0.08, 0.10, 0.22)
		T.nrx += 0.12 * up - 0.46 * n
		T.crx -= 0.07 * n
		T.hz -= 0.02 * n
		T.lid -= 0.5 * n
		T.brR += 0.6 * pulse(t, 0, 0.1, 0.7, 1.2)
		T.brL += 0.6 * pulse(t, 0, 0.1, 0.7, 1.2)
		T.smR += 0.35 * pulse(t, 0.2, 0.5, 1.1, 1.6)
		T.smL += 0.35 * pulse(t, 0.2, 0.5, 1.1, 1.6)
		T.stiff = 1.6
	end
	function A.shake(T, c) -- no: three turns, each smaller; the eyes stay on you, the shoulders go a little with it
		A.idle(T, c)
		local t = c.at
		local k = ss(0, 0.12, t) * (1 - ss(1.15, 1.6, t))
		local w = sin(t * 9.6) * k * (1 - 0.35 * min(1, t / 1.3))
		T.nry += 0.62 * w
		T.nrz += 0.06 * sin(t * 9.6 - 0.8) * k
		T.nrx -= 0.10 * k
		T.cry += 0.09 * sin(t * 9.6 - 0.5) * k
		T.brR -= 0.35 * k
		T.brL -= 0.35 * k
		T.btR += 0.4 * k
		T.btL += 0.4 * k
		T.lid -= 0.35 * k
		T.smR -= 0.35 * k
		T.smL -= 0.35 * k
		T.stiff = 1.6
	end
	function A.shade(T, c) -- a hand up against the light, a little to the side, never on the face
		A.idle(T, c)
		local t = c.at
		local up = pulse(t, 0.05, 0.3, 1.0, 1.7)
		local s = if c.rightBusy or c.carrying then "L" else "R"
		local e = if s == "R" then 1 else -1
		if not (s == "L" and c.leftBusy) then
			to(T, s, up, 0.10, 0.54, -0.98, 0.6, -0.8, 0.2)
			T["ax" .. s] += 0.30 * sin(3.14 * up) -- up past his ear, not across his eyes
			wrist(T, s, 0.1 * up, 0.75 * up, 0.08)
		end
		T.nry += 0.2 * e * up
		T.nrx -= 0.10 * up
		T.lid -= 0.62 * up + 0.2 * pulse(t, 1.4, 1.6, 1.9, 2.4)
		T.brR -= 0.5 * up
		T.brL -= 0.5 * up
	end
	function A.peer(T, c) -- leans in to see better, hands to himself
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.55, 6.2, 6.9)
		T.hrx -= 0.12 * k
		T.crx -= 0.24 * k
		T.hz += 0.1 * k
		T.nrz += 0.08 * sin(t * 0.9) * k
		T.lid -= 0.3 * k
		T.brR += 0.4 * k
		if not (c.rightBusy or c.leftBusy or c.carrying) and F.slim(c.s.girth) and c.m.person ~= "nib" then -- his arms are too short for it
			local b = (c.s.girth and c.s.girth.b and c.s.girth.b[5] or 0.4) + 0.20 -- in the small of his own back, not out behind him
			local round_ = 0.50 * sin(math.pi * k) -- round his own hips, not through them
			to(T, "R", k, -0.46 + round_, -1.12, b, 1, 0.1, 0.35)
			to(T, "L", k, -0.40 + round_, -1.20, b - 0.03, 1, 0.1, 0.35)
			wrist(T, "R", 0.1, 0.1, 0.45)
			wrist(T, "L", 0.1, 0.1, 0.45)
		end
	end
	function A.sit(T, c) -- on a real seat: he lets himself down, the hands go to his own knees, and he does not sit like a statue
		local t = c.at
		H.anims.sit(T, c)
		local m = c.m
		local lean = 0.5 + 0.5 * noise(t * 0.16, c.seed + 2) -- now upright, now with his forearms on his thighs
		T.crx -= 0.05 + 0.20 * lean
		T.hrx -= 0.04 * lean
		T.nrx += 0.16 * lean
		T.hry += 0.10 * noise(t * 0.13, c.seed + 4)
		if m.chestCF and m.kneeR then
			for _, s in { "R", "L" } do
				local kn, hp = m["knee" .. s], m["hipJ" .. s]
				local along = 0.74 + 0.10 * noise(t * 0.2, c.seed + (if s == "R" then 6 else 9))
				local p = hp:Lerp(kn, along) + Vector3.new(0, 0.30, 0)
				touch(T, m, s, sm(0.45, 0.95, m.seat or 1), m.chestCF:PointToObjectSpace(p), 0.9, -0.2, 0.6)
				wrist(T, s, 0.30, 0.05, 0.30 + 0.12 * noise(t * 0.4, c.seed + 12))
			end
		end
	end
	-- AT THE TRADING TABLE (front, 2 Jan; client/HallPose). The cloth is 3.1 high and its edge 1.3 before him; the other sits 6 studs away
	local function atcloth(T, c, k) -- k: how far his hands have come up from his knees
		A.sit(T, c)
		local t = c.at
		T.crx -= (0.20 + 0.03 * sin(t * 0.7)) * k
		to(T, "R", k, -0.30, -0.24, -1.24, 1, -0.5, 0.3)
		to(T, "L", k, -0.34, -0.24, -1.14, 1, -0.5, 0.3)
		wrist(T, "R", -0.1, -0.4, 0.2)
		wrist(T, "L", -0.1, -0.4, 0.2)
	end
	function A.tradesit(T, c) -- forearms on the cloth, a little forward, weighing what lies there
		atcloth(T, c, ss(0, 0.7, c.at))
	end
	function A.casepeer(T, c) -- bent to a glass, one hand in the other before him: behind his back they would come through a cloak
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.7, 8.6, 9.6)
		local side = sin(t * 0.55) * k
		T.hrx -= 0.20 * k
		T.crx -= 0.26 * k
		T.hz += 0.16 * k
		T.crz += 0.05 * side
		T.nrz += 0.10 * side
		T.nry += 0.12 * side
		T.lid -= 0.25 * k
		T.brR += 0.35 * k
		to(T, "R", k, -0.42, -1.00, -0.55, 1, -0.2, 0.5)
		to(T, "L", k, -0.46, -1.06, -0.50, 1, -0.2, 0.5)
		wrist(T, "R", 0.2, 0.2, 0.5)
		wrist(T, "L", 0.2, 0.2, 0.5)
	end
	function A.tradeseal(T, c) -- the seal goes down on the cloth: up, down hard, held
		atcloth(T, c, 1)
		local t = c.at
		local up, dn = pulse(t, 0, 0.22, 0.28, 0.42), pulse(t, 0.3, 0.44, 0.75, 1.1)
		to(T, "R", up, -0.1, 0.35, -1.15, 1, -0.5, 0.3)
		to(T, "R", dn, -0.3, -0.35, -1.45, 1, -0.3, 0.3)
		wrist(T, "R", 0.3 * dn, 0.2, 0.9)
		T.crx -= 0.12 * dn
		T.nrx -= 0.12 * dn
	end
	function A.tradeshake(T, c) -- half up from the stool, the hand across the table, three good shakes
		atcloth(T, c, 1)
		local t = c.at
		local k, g = pulse(t, 0, 0.55, 1.75, 2.45), pulse(t, 0.35, 0.65, 1.6, 1.85)
		local s = sin((t - 0.65) * 13) * pulse(t, 0.6, 0.75, 1.3, 1.6)
		T.hy += 0.55 * k
		T.hz -= 0.90 * k
		T.hrx -= 0.22 * k
		T.crx -= 0.22 * k
		T.nrx += 0.35 * k -- the eyes stay on the other's face
		to(T, "R", k, -0.70, 0.30 + 0.14 * s, -1.74, 0.7, -1, 0.3)
		wrist(T, "R", 0.05 + 0.2 * s, lerp(-0.4, 0.08, k), 0.15 + 0.45 * g)
		to(T, "L", k, -0.20, -0.28, -1.00, 1, -0.3, 0.3) -- the other hand bears on the cloth
		T.smR += 0.5 * k
		T.smL += 0.5 * k
	end
	function A.sitdoze(T, c) -- asleep in a chair by the fire (the old Master of the hall, front chat 2 Jan): the chin goes down, he catches himself, he goes back under
		A.sit(T, c)
		local t = c.at
		-- (characters, 2 Jan) not chin on chest any more: from above that was a hat lying on a collar and no man. Sunk back in the chair, the head rolled on to his shoulder, the face to the fire, the
		-- mouth a little open; now and then his own snore wakes him, he looks, and goes again
		local br = sin(t * 1.35)
		local up = pulse(t % 17, 14.2, 14.45, 15.3, 16.9)
		local k = ss(0.4, 2.6, t) * (1 - up)
		T.hrx += 0.10
		T.crx = 0.24 * k + 0.030 * br -- the back in the chair; the whole chest breathes
		T.nrx = 0.02 * k + 0.05 * up - 0.02 * br
		T.nrz = 0.30 * k
		T.nry = -0.30 * k
		T.lid -= 1.7 * k
		T.brR += 0.5 * up
		T.brL += 0.5 * up
		T.jaw = (0.20 + 0.10 * max(0, br)) * k
		T.noLook = true
	end
	function A.sweep(T, c) -- a birch broom, both hands: the left on top is the hinge, the right below does the work. Three long strokes across him, the chest going with them, a short one to shake it out; then a stop,
		-- both hands on the end of it, and a look round to see who is watching (client/Anim/folk_broom lays the broom between the hands)
		c.carrying = true
		A.idle(T, c)
		local t = c.at
		local rest = pulse(t % 15, 10.6, 11.3, 14.0, 14.8)
		local w = ss(0, 0.5, t) * (1 - rest)
		local u = (t % 15) * 0.62 % 1
		local go = if u < 0.55 then ss(0, 0.55, u) else 1 - ss(0.58, 1, u) -- across slowly, back quickly and light
		local x = 0.55 - 1.15 * go
		local lift = if u > 0.58 then sin((u - 0.58) / 0.42 * pi) else 0
		T.crx -= 0.20 * w
		T.hrx -= 0.07 * w
		T.cry += 0.24 * (go - 0.4) * 2 * w
		T.hry += 0.10 * (go - 0.5) * 2 * w
		T.hx += 0.07 * (0.5 - go) * 2 * w
		T.hy -= 0.05 * w
		T.nrx -= 0.10 * w -- he looks down with his eyes more than with his neck: his head stays above his collar, from behind too
		T.nry -= 0.16 * (go - 0.4) * 2 * w
		T.glanceP, T.glanceY = -0.55 * w, (if rest > 0.3 then 0.4 * sin(t * 0.9) else 0.25 * (go - 0.5))
		T.lid -= 0.2 * w
		hand(T, "L", lerp(-0.62, -0.50 - 0.05 * x, w), lerp(-0.42, -0.40, w), lerp(-0.86, -0.78, w), 0.95, -0.55, 0.25)
		hand(T, "R", lerp(-0.50, -0.20 + 0.62 * x, w), lerp(-0.72, -1.06 + 0.06 * lift, w), lerp(-0.88, -1.06 + 0.08 * abs(x), w), 0.75, -0.45, 0.5)
		wrist(T, "L", 0.1, 0.35, 0.95)
		wrist(T, "R", 0.15, 0.25, 0.95)
	end
	function A.lookback(T, c) -- over the shoulder: the eyes first, then the head, the chest a little. A neck is not an owl's
		A.idle(T, c)
		local k = pulse(c.at, 0.05, 0.5, 1.7, 2.3)
		local e = if (c.seed % 2) > 1 then 1 else -1
		T.nry += 0.55 * e * k
		T.cry += 0.32 * e * k
		T.hry += 0.12 * e * k
		if k > 0.05 then T.glanceY, T.glanceP = 0.55 * e * k, 0 end
		T.lid += 0.2 * k
		T.brR += 0.3 * k
		T.brL += 0.3 * k
	end
	function A.bow(T, c)
		if c.s.attr("Guard") then return A.salute(T, c) end
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0.1, 0.65, 0.95, 1.7)
		local who = c.m.person
		local deep = if who == "crake" then 0.45 elseif who == "thief" then 0.35 elseif who == "granny" then 0.4 elseif who == "rafe" then 1.25 elseif who == "hollow" then 0.7 elseif who == "mags" then 0.6 else 1
		T.hrx -= 0.24 * k * deep
		T.crx -= 0.26 * k * deep
		T.nrx -= 0.16 * k * deep
		T.hz += 0.18 * k * deep
		if who == "crake" then T.nrx += 0.14 * k end -- he does not take his eyes off you
		if who == "granny" then T.hy -= 0.16 * k T.lunge = 0.3 * k end -- a dip of the knees, as she was taught
		if who == "rafe" then to(T, "L", k, 0.95, -0.30, 0.15, 0.6, -0.4, 0.9) end -- the free arm flung wide
		if not (c.rightBusy or c.carrying) then
			to(T, "R", k, -0.46, -0.62, -0.72, 0.6, -0.9, 0.4)
			wrist(T, "R", 0.1, 0.05, 0.15)
		end
		T.lid -= 0.6 * k
		T.smR += 0.3
		T.smL += 0.3
	end
	function A.startle(T, c) -- something went bang over there: shoulders up, half a step back, then a look at it. Not everybody jumps alike
		A.idle(T, c)
		local t, own = c.at, 0.55 + 0.45 * hash(c.seed + 3)
		local k = pulse(t, 0, 0.09, 0.28, 0.9) * own
		T.shR += 0.16 * k
		T.shL += 0.16 * k
		T.hz += 0.14 * k
		T.hy -= 0.07 * k
		T.crx += 0.06 * k
		T.nrx -= 0.10 * k
		T.lid -= 0.9 * pulse(t, 0, 0.05, 0.12, 0.3) - 0.5 * pulse(t, 0.25, 0.4, 1.0, 1.6)
		T.brR += 0.8 * pulse(t, 0.1, 0.25, 1.0, 1.6)
		T.brL += 0.8 * pulse(t, 0.1, 0.25, 1.0, 1.6)
		T.jaw = max(T.jaw, 0.25 * pulse(t, 0.1, 0.25, 0.7, 1.3))
		if own > 0.75 and not (c.rightBusy or c.carrying) and (c.m.x.azR or 0) < 0.1 then -- a hand to the chest
			to(T, "R", pulse(t, 0.12, 0.35, 0.9, 1.5), -0.46, -0.60, -0.74, 0.6, -1, 0.3)
			wrist(T, "R", 0.1, 0.05, 0.2)
		end
		T.stiff = 1.5
	end
	function A.hurt(T, c) -- a start back, the hands half up
		if c.s.attr("Guard") then return A.struck(T, c) end
		A.idle(T, c)
		local t = c.at
		local k = exp(-t * 2.2) * ss(0, 0.06, t)
		T.crx += 0.10 * k
		T.crz += 0.16 * k * c.m.side
		T.hz += 0.30 * k
		T.hy -= 0.12 * k
		T.nrx += 0.12 * k
		T.lid -= 1.1 * k
		T.btR += 0.9 * k
		T.btL += 0.9 * k
		T.smR -= k
		T.smL -= k
		T.jaw = 0.6 * k
		for _, s in { "R", "L" } do
			local behind = (c.m.x["az" .. s] or 0) > 0.1 -- hands behind the back stay there
			if not behind and not ((s == "R" and (c.rightBusy or c.carrying)) or (s == "L" and c.leftBusy)) then
				to(T, s, k, 0.0, -0.45, -0.85, 0.5, -1, 0.3)
				wrist(T, s, 0.1, -0.3 * k, 0.1)
			end
		end
		T.stiff = 1.8
	end
	return A
end
-- keeps a wrist out of the coat. p = where it wants to be, from the shoulder, in studs, the chest's own axes; sx = that shoulder's x; g = Shared/FolkGirth of that person
function F.clear(p, sx, g)
	if not g then return p end
	local h = math.clamp(-p.Y / 0.3 + 1, 1, 7)
	local i = math.min(6, floor(h))
	local q = h - i
	local function at(l) return l[i] + (l[i + 1] - l[i]) * q end
	local out = if sx < 0 then -1 else 1
	local side, front, back = at(g.s) + 0.07, -(at(g.f) + 0.15), at(g.b) + 0.13
	if p.Y > 0.45 then return p end
	local x, z = (sx + p.X) * out, p.Z
	for _ = 1, 2 do -- whichever way out is shorter counts for more: past the hip, or in front of (behind) the coat
		local dx = side - abs(x)
		local dz = if z < 0.12 then z - front else back - z
		if dx <= 0 or dz <= 0 then break end
		local wx = dz * dz / (dx * dx + dz * dz)
		if x > 0 then x += dx * wx else wx = 0 end
		z += (if z < 0.12 then -dz else dz) * (1 - wx) * math.min(1, abs(z - 0.12) / 0.1)
	end
	return Vector3.new(x * out - sx, p.Y, z)
end
-- from behind the back to the front and the other way, a hand goes round the hip, not through the man. T = targets, x = where the hand is now
function F.round(T, x, s)
	local zt, zn, xn = T["az" .. s], x["az" .. s], x["ax" .. s]
	if not zn or (zt > 0.12) == (zn > 0.12) then return end
	T["ax" .. s] = max(T["ax" .. s], 0.36)
	T["gr" .. s] = 0.2
	if xn < 0.12 then T["az" .. s] = zn end -- first out to the side
end
function F.slim(g) return not g or max(g.b[5], g.b[6]) < 0.62 end -- can he get his hands behind him at all?
return F
