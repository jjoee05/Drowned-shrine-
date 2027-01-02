--!nonstrict
-- TWO GESTURES OF THE GUILD HALL that nobody had yet: beckon (come over here) and present (this is my wand). Owner: hands. Same rules as _human: write targets, the springs do the rest. bow and wave are the ones everybody knows.
-- Loaded by client/Gestures. The times are Gestures' too: each ends by itself when the server sets the body to idle again.
local H = require("./_human")
local A, hand, wrist, ss = H.anims, H.hand, H.wrist, H.ss
local sin, pi, max = math.sin, math.pi, math.max
local function lerp(a, b, t) return a + (b - a) * t end
local function pulse(t, a, b, c, d) return ss(a, b, t) * (1 - ss(c, d, t)) end
function A.beckon(T, c) -- the arm goes out, palm up, and twice draws something invisible towards him: the elbow first, then the hand, the fingers last
	A.idle(T, c)
	local t = c.at
	local k = pulse(t, 0, 0.35, 2.05, 2.5)
	local pull = pulse(t, 0.5, 0.78, 0.86, 1.15) + pulse(t, 1.2, 1.48, 1.56, 1.95)
	local late = pulse(t, 0.58, 0.88, 0.95, 1.2) + pulse(t, 1.28, 1.58, 1.65, 2.0)
	local s = c.rightBusy and "L" or "R"
	local e = s == "R" and 1 or -1
	hand(T, s, lerp(0.05, 0.30 - 0.12 * pull, k), lerp(-1.3, -0.30 + 0.34 * pull, k), lerp(-0.1, -1.16 + 0.56 * pull, k), 0.7, -1, 0.3)
	wrist(T, s, (0.1 + 0.75 * late) * k, 2.3 * k, lerp(0.15, 0.1 + 0.7 * late, k))
	T.crx -= 0.10 * k - 0.16 * pull -- he leans out to you, and back as he pulls
	T.cry += 0.16 * e * k
	T.nrz += 0.10 * e * k + 0.05 * pull
	T.nrx += 0.10 * pull
	T.brR += 0.6 * k
	T.brL += 0.6 * k
	T.smR += 0.7 * k
	T.smL += 0.7 * k
end
function A.present(T, c) -- the wand comes up before his chest, upright, tip to the rafters; he turns it a little so that you see all of it, then lifts it once, like a glass
	A.idle(T, c)
	local t = c.at
	local k = pulse(t, 0, 0.45, 2.9, 3.4)
	local up = pulse(t, 1.75, 2.1, 2.4, 2.85)
	local turn = sin((t - 0.45) * 4.6) * pulse(t, 0.45, 0.7, 1.5, 1.75)
	hand(T, "R", lerp(0.05, -0.04 + 0.12 * up, k), lerp(-1.3, -0.48 + 0.55 * up, k), lerp(-0.1, -0.84 - 0.10 * up, k), 1, 0.3, 0) -- found by trying: with the palm like this the wand stands upright
	if c.m.real then -- a real body: the fist as in the duellist's salute, and the wand is aimed by itself (folk_acts)
		hand(T, "R", lerp(0.05, -0.30 + 0.16 * up, k), lerp(-1.3, -0.46 + 0.50 * up, k), lerp(-0.1, -0.74 - 0.08 * up, k), 0.9, -0.7, 0.4)
		wrist(T, "R", 0, 0, 0.9)
		c.m.aimWand, c.m.wandLag = Vector3.new(0.10 + 0.22 * turn, 1, -0.18 - 0.1 * up), 0.07
	else wrist(T, "R", 0.3 * k, (-1.4 + 0.45 * turn) * k, 0.9) end
	if not c.leftBusy then hand(T, "L", lerp(0.05, 0.16, k), lerp(-1.3, -1.02, k), lerp(-0.1, 0.34, k), 0.6, 0, 1) end -- the other one behind his back
	local look = pulse(t, 0.3, 0.55, 0.95, 1.2) -- at it, then at you
	T.nrx -= 0.16 * look - 0.12 * up
	T.cry += 0.08 * turn
	T.crx += 0.06 * up
	T.hy += 0.05 * up
	T.brR += 0.5 * k
	T.brL += 0.5 * k
	T.smR += 0.3 * k + 0.5 * up
	T.smL += 0.3 * k + 0.5 * up
end
return A
