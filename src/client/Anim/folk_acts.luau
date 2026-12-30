--!nonstrict
-- THE HANDS OF REAL PEOPLE. Owner: characters. Used by _human for everybody with a body of their own (client/SkinRig). Same rules: write targets, the springs do the rest.
-- The rule: at rest, hands rest. A hand moves for a reason you could name, and comes back by itself: every gesture here has a LIFE (seconds). When it is over the person talks on if his voice is
-- still going, or just stands. No caller has to remember to end anything (that was the fault: "wave" and "point" went on for minutes).
-- Units: x outwards from that shoulder, y from the shoulder, z forward negative; 1.59 = a whole arm. On these bodies: belt -1.25, breastbone -0.4, lips +0.5, eyes +0.8; the far shoulder is x = -1.1.
local Swish = require("./day_swish")
local F = {}
local sin, max, abs, exp, floor = math.sin, math.max, math.abs, math.exp, math.floor
-- not in the list: goes on for as long as somebody wants it (work, sit, down, doze, fiddle, hold: those have a reason all the time)
F.life = {
	wave = 1.5, point = 1.85, lift = 2.75, take = 3.1, flick = 1.5, swish = 14, offer = 7, warm = 4.4, breathe = 2.9, think = 3.6, laugh = 2.3, angry = 2.6, nervous = 5.5, shade = 2, peer = 7,
	nod = 1.6, shake = 2, startle = 1.7, bow = 2, hurt = 2.2, cast = 1.5, lookback = 3.4, puddle = 3.6,
}
F.fidgets = { "crane", "toes", "cuff", "crane", "rub" }
-- WHO GOES FIRST (30 Dec: "the animations look terrible": the hand started, the chest came after it and the eyes last of all). A person looks, turns, reaches: eyes at once, the head a tenth of a
-- second later, the chest after it, then the arm, the wrist and the fingers last. LAG = how late a target reaches its spring (seconds); it also takes the jolt out of every start and stop.
F.LAG = {
	hx = 0.03, hy = 0.03, hz = 0.03, hrx = 0.03, hry = 0.03, hrz = 0.03, crx = 0.04, cry = 0.04, crz = 0.04, nrx = 0.03, nry = 0.03, nrz = 0.05, shR = 0.05, shL = 0.05,
	axR = 0.07, ayR = 0.07, azR = 0.07, axL = 0.07, ayL = 0.07, azL = 0.07, pxR = 0.05, pyR = 0.05, pzR = 0.05, pxL = 0.05, pyL = 0.05, pzL = 0.05,
	wrR = 0.12, twR = 0.12, wyR = 0.12, wrL = 0.12, twL = 0.12, wyL = 0.12, grR = 0.13, grL = 0.13,
}
F.LEAD = { take = 0, hurt = 0, startle = 0, shade = 0, flick = 0, talk = 0, idle = 0, walk = 0, run = 0, cast = 0 } -- every other movement starts in the eyes this long before the body: 0.14
F.EYES = { -- where the eyes go as it begins, until the body has its own idea: yaw, pitch, how long
	take = { 0.05, -0.42, 0.95 }, offer = { -0.10, -0.40, 0.6 }, think = { -0.35, 0.18, 0.5 }, warm = { 0, -0.5, 1.2 }, cuff = { 0.2, -0.5, 1 }, lift = { -0.1, -0.15, 0.6 }, nervous = { 0.1, -0.5, 0.5 }, angry = { 0, -0.03, 1 }, peer = { 0, -0.3, 2 },
}
-- HE HAS A WEIGHT. When the feet stop the body runs on, comes back and is still; the arms swing after it. When he sets off he leans into it. vel = the root's own speed, forward is -Z. Returns how far the body is ahead of its feet
function F.weight(m, vel, dt)
	local q = m.mass
	if not q then
		q = { p = 0, v = 0, a = 0, was = vel.Z, sp = 0 }
		m.mass = q
	end
	local a = math.clamp((q.was - vel.Z) / max(dt, 1 / 240), -14, 14) -- + faster forward, - slower
	q.was = vel.Z
	q.a += (a - q.a) * (1 - exp(-dt / 0.07)) -- the server's small jerks are not his
	local push = if q.a < 0 then -q.a * 0.95 else q.a * 0.30
	if abs(q.a) < 1.2 then push *= abs(q.a) / 1.2 end
	local left = math.min(dt, 0.1)
	while left > 0 do
		local h = math.min(left, 1 / 90)
		q.v += (push - 36 * q.p - 6.2 * q.v) * h -- one run on, one small sway back
		q.p += q.v * h
		left -= h
	end
	q.p = math.clamp(q.p, -0.12, 0.30)
	return q.p
end
function F.relay(m, T, dt) -- targets on their way to the springs
	local q = m.relay
	if not q then
		q = {}
		m.relay = q
	end
	for n, lag in F.LAG do
		local t = T[n]
		if t then
			local a = q[n] or t
			a += (t - a) * (1 - exp(-dt / lag / (if (T.stiff or 1) > 1.3 then 0.6 else 1)))
			q[n], T[n] = a, a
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
	local A = {}
	-- ── standing ───────────────────────────────────────────────────────────────────────────────────────────
	function A.idle(T, c)
		local m, w, way, seed = c.m, c.m.weight, c.m.way, c.seed
		-- the weight on one leg: that hip out and up, the other knee loose, the shoulders level it out
		local g = (if way then way.abd - 0.03 else 0.07)
		local sway = c.P.sway
		T.hx, T.hrz, T.crz, T.nrz = 0.19 * w * sway, 0.085 * w, -0.10 * w, 0.035 * w
		T.hry, T.cry, T.hy = 0.09 * w, -0.07 * w, T.hy - 0.045
		T.hx += 0.018 * noise(c.t * 0.55, seed) -- nobody is a post
		T.hz += 0.016 * noise(c.t * 0.47, seed + 3)
		T.crx += (if way then way.lean * 0.8 else 0)
		T.shR, T.shL = -0.02, -0.02
		hang(T, "R", 0.0 + 0.04 * w, g + 0.03 * max(0, w), 0.2 + 0.06 * hash(seed), c)
		hang(T, "L", 0.0 - 0.04 * w, g + 0.03 * max(0, -w), 0.2 + 0.06 * hash(seed + 1), c)
		T.grR, T.grL = 0.42, 0.38
		local busy = c.rightBusy or c.leftBusy
		if c.carrying then -- something of his own in the right hand: held low, in front of him
			hand(T, "R", -0.04, -1.12, -0.62, 0.4, -0.4, 1)
			wrist(T, "R", 0.1, 0.15, 0.85)
		elseif not busy and (c.s.speed or 0) < 0.4 then
			-- how he likes to stand: arms down; one hand over the other below the belt; hands behind his back. A habit, changed now and then as he shifts his weight
			local q = 0.62 * hash(seed * 1.7 + 4) + 0.38 * hash(m.stood or 0)
			if c.tone == "shy" or c.tone == "sad" then q = 0.7 end
			if q > 0.60 and (q < 0.88 or not F.slim(c.s.girth)) then
				hand(T, "R", -0.47, -1.30, -0.66, 0.7, -0.2, 0.7)
				hand(T, "L", -0.40, -1.36, -0.56, 0.7, -0.2, 0.7)
				wrist(T, "R", 0.1, 0.1, 0.35)
				wrist(T, "L", 0.1, 0.1, 0.45)
			elseif q >= 0.88 then
				hand(T, "R", -0.40, -1.24, 0.70, 0.9, 0, 0.5)
				hand(T, "L", -0.32, -1.32, 0.66, 0.9, 0, 0.5)
			end
		end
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
		function(T, s, k, b) to(T, s, k, 0.06, -0.92 + 0.06 * b, -0.80 - 0.04 * b, 0.3, -1, 0.5) wrist(T, s, 0.1 * b, 0.95 * k, 0.14) end, -- an open hand: "you see"
		function(T, s, k, b) to(T, s, k, -0.12, -0.84 + 0.09 * b, -0.82, 0.35, -1, 0.4) wrist(T, s, 0.12 * b, 0.25 * k, lerp(0.4, 0.75, k)) end, -- beating time: exactly
		function(T, s, k, b) to(T, s, k, -0.44, -0.52, -0.66 - 0.02 * b, 0.6, -1, 0.3) wrist(T, s, 0.1, 0.05 * k, 0.22) end, -- a hand on the chest: "me"
		function(T, s, k, b) for _, h in { "R", "L" } do to(T, h, k, 0.0, -0.90 + 0.05 * b, -0.82, 0.35, -1, 0.5) wrist(T, h, 0.08 * b, 0.5 * k, 0.18) end end, -- both: a size or a weight
		function(T, s, k, b) to(T, s, k, 0.26, -1.0 + 0.05 * b, -0.62, 0.45, -1, 0.6) wrist(T, s, 0, 0.6 * k, 0.3, 0.12 * b) end, -- "over there"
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
	function A.talk(T, c)
		A.idle(T, c)
		local m, t, e = c.m, c.at, c.P.energy
		local v = m.voice
		if not v then return end
		local pick = PICK[m.tone or ""] or ANY
		local ph = t * 0.34 + c.seed * 0.37
		local i, f = floor(ph), ph % 1
		local k = if hash(i + 11) < pick[3] then 0 else pulse(f, 0.05, 0.25, 0.68, 0.92) * pick[2] * (0.75 + 0.25 * hash(i + 3))
		k *= m.said or 0 -- comes in with the voice, goes with it
		local s = if hash(i) > 0.7 then "L" else "R"
		if c.rightBusy or c.carrying then s = "L" end
		local n = pick[1][1 + floor(hash(i + 0.5) * #pick[1] * 0.999)]
		if (n == 4 or n == 6) and (c.rightBusy or c.leftBusy or c.carrying) then n = 1 end
		if k > 0.01 and not (s == "L" and c.leftBusy) then TALK[n](T, s, k, math.clamp((m.loud or 0) * 1.5 - 0.4, -0.3, 1)) end
		T.crx -= 0.03 * k * e
		T.cry += (if s == "L" then -0.05 else 0.05) * k * e
	end
	-- what the voice does to the face and the head, whatever the body is busy with (called for every movement)
	function F.speak(T, c)
		local m, t = c.m, c.t
		local v = m.voice
		m.said = lerp(m.said or 0, if v then 1 else 0, 1 - exp(-c.dt * (if v then 7 else 5)))
		m.loud = lerp(m.loud or 0, v or 0, 1 - exp(-c.dt * 9))
		if m.said < 0.02 then return end
		local w, l, tone = m.said, m.loud, m.tone
		if v then T.jaw = max(T.jaw, 0.04 + 0.92 * v) end
		T.nrx += (0.04 * noise(t * 1.7, c.seed) - 0.05 * l) * w
		T.nry += 0.07 * noise(t * 0.8, c.seed + 1) * w
		T.nrz += 0.06 * noise(t * 0.6, c.seed + 2) * w
		T.brR += (0.40 * l + 0.2 * noise(t * 0.9, c.seed + 3)) * w
		T.brL += (0.40 * l + 0.15 * noise(t * 1.1, c.seed + 4)) * w
		if tone == "happy" then
			T.smR += 0.6 * w
			T.smL += 0.6 * w
			T.hy += 0.012 * l
		elseif tone == "cross" then
			mood(T, "angry", 0.75 * w)
			T.nrx -= 0.10 * l * w
			T.hz -= 0.03 * w
		elseif tone == "shy" then
			mood(T, "nervous", 0.4 * w)
			T.nrx -= 0.12 * w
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
	function A.wave(T, c) -- a small one: a hand up beside the shoulder, twice to and fro
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.3, 0.9, 1.3)
		local s = if c.rightBusy or c.carrying then "L" else "R"
		if s == "L" and c.leftBusy then k = 0 end
		to(T, s, k, 0.20 + 0.06 * sin(t * 11) * k, -0.02, -0.58, 0.5, -1, 0.3)
		wrist(T, s, 0, 0.95 * k, 0.1, 0.3 * sin(t * 11 - 1) * k)
		T.nrx += 0.05 * k
		T.brR += 0.5 * k
		T.brL += 0.5 * k
		T.smR += 0.6
		T.smL += 0.6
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
		local out, back, low = ss(0.10, 0.60, t), ss(0.82, 1.5, t), ss(2.4, 3.0, t)
		local lean = ss(0.02, 0.5, t)
		local up = sin(3.14159 * out) * (1 - back) -- over the edge of the counter, not through it
		to(T, "R", out, lerp(-0.14, -0.40, back), lerp(-0.72, -0.62, back) - 0.5 * low + 0.10 * up, lerp(-1.18, -0.80, back) + 0.16 * low, 0.35, -1, 0.5)
		wrist(T, "R", 0.1 + 0.12 * back, lerp(0.8, 0.45, back) * out, if t < 0.60 then lerp(0.25, 0.04, out) else 0.8)
		if not c.leftBusy then
			local l = back * (1 - low)
			to(T, "L", l, -0.36, -0.72, -0.80, 0.4, -1, 0.5)
			wrist(T, "L", 0.1, 0.9 * l, 0.3)
		end
		T.crx -= 0.13 * lean * (1 - back)
		T.cry += 0.12 * lean * (1 - back) -- that shoulder comes forward with the arm
		T.hz -= 0.12 * lean * (1 - back)
		T.nrx -= 0.16 * back * (1 - low)
		if back > 0.1 and low < 0.6 then T.glanceP, T.glanceY = -0.55, 0 end
		T.brR += 0.45 * out * (1 - low)
		T.brL += 0.45 * out * (1 - low)
		T.smR += 0.5 * back
		T.smL += 0.5 * back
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
	function A.warm(T, c) -- palms to the fire, then rubbed
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.6, 3.7, 4.35)
		local rub = pulse(t, 1.9, 2.2, 3.3, 3.7)
		local r = 0.05 * sin(t * 15) * rub
		for _, s in { "R", "L" } do
			if not ((s == "R" and (c.rightBusy or c.carrying)) or (s == "L" and c.leftBusy)) then
				local e = if s == "R" then 1 else -1
				to(T, s, k, lerp(-0.22, -0.52, rub), lerp(-0.86, -0.92, rub), lerp(-1.0, -0.84, rub) + r * e, 0.4, -1, 0.5)
				wrist(T, s, 0.2 * k * (1 - rub), lerp(-0.35, 0.05, rub) * k, 0.12)
			end
		end
		T.crx -= 0.08 * k
		T.nrx -= 0.04 * k
		T.smR += 0.3 * k
		T.smL += 0.3 * k
	end
	function A.breathe(T, c) -- blows into his hands: before the mouth, never over the eyes
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.5, 2.0, 2.7)
		local blow = pulse(t, 0.8, 1.0, 1.6, 1.9)
		for _, s in { "R", "L" } do
			if not ((s == "R" and (c.rightBusy or c.carrying)) or (s == "L" and c.leftBusy)) then
				to(T, s, k, -0.46, -0.30, -0.70, 0.5, -1, 0.2)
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
		if c.rightBusy or c.leftBusy or c.carrying then k = 0 end
		to(T, "L", k, -0.62, -0.92, -0.72, 0.8, -0.8, 0.4)
		wrist(T, "L", 0.1, 0.2 * k, 0.4)
		to(T, "R", k, -0.50, -0.14, -0.72, 0.35, -1, 0)
		wrist(T, "R", 0.1 * k, 0.15 * k, 0.62)
		T.nrz += 0.09 * k
		T.nry += 0.06 * k
		if k > 0.2 then T.glanceP, T.glanceY = 0.22, -0.35 + 0.3 * noise(t * 0.45, c.seed) end
		T.brR += 0.45 * k
		T.brL -= 0.2 * k
	end
	function A.laugh(T, c)
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.3, 1.6, 2.25)
		local ha = abs(sin(t * 8.6)) * (0.65 + 0.35 * noise(t * 0.8, c.seed))
		T.crx += (0.05 + 0.04 * ha) * k
		T.nrx += (0.10 + 0.06 * ha) * k
		T.shR += 0.06 * ha * k
		T.shL += 0.06 * ha * k
		T.jaw = (0.3 + 0.4 * ha) * k
		T.smR += 1.1 * k
		T.smL += 1.1 * k
		T.lid -= 0.65 * k
		T.brR += 0.4 * k
		T.brL += 0.4 * k
		if not c.leftBusy then
			to(T, "L", k * 0.95, -0.46, -0.98, -0.74, 0.6, -0.8, 0.4) -- a hand on his belly
			wrist(T, "L", 0.1, 0.05, 0.2)
		end
	end
	function A.angry(T, c) -- a fist on the counter side of things, three short beats of the hand
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.3, 2.0, 2.55)
		local jab = max(0, sin(t * 9)) * k
		mood(T, "angry", 1)
		T.crx -= 0.07 * k
		T.hz -= 0.05 * k
		local s = if c.rightBusy or c.carrying then "L" else "R"
		if not (s == "L" and c.leftBusy) then
			to(T, s, k, -0.08, -0.70 + 0.10 * jab, -0.95 - 0.06 * jab, 0.4, -1, 0.4)
			wrist(T, s, -0.2 * jab, 0.2 * k, 0.7)
		end
		T.nrx -= 0.08 * jab
		if not c.m.voice then T.jaw = 0.15 * k end
	end
	function A.nervous(T, c) -- wrings his hands, low, and looks about
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0, 0.5, 4.7, 5.4)
		mood(T, "nervous", 0.9)
		T.shR += 0.08 * k
		T.shL += 0.08 * k
		local r = 0.03 * sin(t * 6)
		if not (c.rightBusy or c.leftBusy or c.carrying) then
			to(T, "R", k, -0.50, -1.06 + r, -0.78, 0.6, -0.7, 0.5)
			to(T, "L", k, -0.46, -1.12 - r, -0.72, 0.6, -0.7, 0.5)
			wrist(T, "R", r * 3, 0.1 + r * 5, 0.6)
			wrist(T, "L", -r * 3, 0.2, 0.45)
		end
		local d = floor(t * 1.2 + c.seed)
		if hash(d) > 0.55 then T.glanceY = (hash(d + 0.3) - 0.5) * 1.5 end
	end
	function A.shade(T, c) -- a hand up against the light, a little to the side, never on the face
		A.idle(T, c)
		local t = c.at
		local up = pulse(t, 0.05, 0.3, 1.0, 1.7)
		local s = if c.rightBusy or c.carrying then "L" else "R"
		local e = if s == "R" then 1 else -1
		if not (s == "L" and c.leftBusy) then
			to(T, s, up, 0.04, 0.50, -0.98, 0.6, -0.8, 0.2)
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
		if not (c.rightBusy or c.leftBusy or c.carrying) and F.slim(c.s.girth) then
			to(T, "R", k, -0.40, -1.20, 0.74, 0.9, 0, 0.5)
			to(T, "L", k, -0.32, -1.28, 0.70, 0.9, 0, 0.5)
		end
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
		A.idle(T, c)
		local t = c.at
		local k = pulse(t, 0.1, 0.65, 0.95, 1.7)
		T.hrx -= 0.24 * k
		T.crx -= 0.26 * k
		T.nrx -= 0.16 * k
		T.hz += 0.18 * k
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
