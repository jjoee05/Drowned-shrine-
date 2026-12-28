--!nonstrict
-- WHAT THE LIGHT AND THE ROAD DO TO PEOPLE: more acting for everybody who uses _human. Owner: cast. Same rules as _human: write targets, the springs do the rest.
-- shade (a hand up against your lantern, then the eyes get used to it) · warm (both palms to the fire, turned over, rubbed) · breathe (blows into cold hands) · lookback (over the shoulder, at the dark)
-- puddle (looks down at the sky in it, shifts a foot) · peer (leans in to see better by your light) · lift (holds the thing in their hand up to the light, turns it) · doze (asleep on their feet)
-- fiddle (plays) · hold (one arm out, pushing: the lock at the end of a duel)
local H = require("./_human")
local A, hand, wrist, mood, ss = H.anims, H.hand, H.wrist, H.mood, H.ss
local sin, cos, max, abs, exp = math.sin, math.cos, math.max, math.abs, math.exp
local function lerp(a, b, t) return a + (b - a) * t end
local function pulse(t, a, b, c, d) return ss(a, b, t) * (1 - ss(c, d, t)) end

function A.shade(T, c)
	A.idle(T, c)
	local t = c.at
	local up = pulse(t, 0.05, 0.3, 1.0, 1.7) -- the hand is up before the head has finished turning away
	local s = c.rightBusy and "L" or "R"
	local e = s == "R" and 1 or -1
	if up > 0.01 and not (s == "L" and c.leftBusy) then
		hand(T, s, lerp(0, -0.3, up), lerp(-1.2, 0.82, up), -lerp(0.1, 0.74, up), 1, -0.35, 0.3)
		wrist(T, s, 0.1 * up, 1.45 * up, 0.05)
	end
	T.nry += 0.24 * e * up
	T.nrx -= 0.12 * up
	T.crx += 0.05 * up
	T.lid -= 0.62 * up + 0.2 * pulse(t, 1.4, 1.6, 1.9, 2.4) -- screwed up, then two slow blinks
	T.brR -= 0.5 * up
	T.brL -= 0.5 * up
	T.smR += 0.35 * ss(1.4, 2.2, t)
	T.smL += 0.35 * ss(1.4, 2.2, t)
end
function A.warm(T, c)
	A.idle(T, c)
	local t = c.at
	local k = ss(0, 0.6, t)
	local rub = pulse(t % 5.2, 3.1, 3.4, 4.6, 5.0)
	local r = 0.07 * sin(t * 17) * rub
	for _, s in { "R", "L" } do
		if not (s == "R" and c.rightBusy or s == "L" and c.leftBusy) then
			local e = s == "R" and 1 or -1
			hand(T, s, lerp(0, lerp(-0.2, -0.56, rub), k), lerp(-1.2, -0.42 + r * e, k), -lerp(0.1, lerp(1.0, 0.7, rub), k), 0.8, -0.8, 0.4)
			wrist(T, s, -0.55 * k * (1 - rub), lerp(1.5 + 1.4 * ss(1.7, 2.3, t % 5.2), 1.0, rub) * k, 0.02)
		end
	end
	T.shR += 0.1 * (1 - ss(1, 4, t))
	T.shL += 0.1 * (1 - ss(1, 4, t)) -- the shoulders come down as the warmth gets in
	T.crx -= 0.13 * k
	T.nrx -= 0.08 * k
	T.lid -= 0.22 * k
	T.smR += 0.4 * ss(0.8, 2, t)
	T.smL += 0.4 * ss(0.8, 2, t)
end
function A.breathe(T, c)
	A.idle(T, c)
	local t = c.at % 3.4
	local k = pulse(c.at, 0, 0.45, 60, 61)
	local blow = pulse(t, 0.9, 1.1, 1.9, 2.2)
	for _, s in { "R", "L" } do
		if not (s == "R" and c.rightBusy or s == "L" and c.leftBusy) then
			hand(T, s, -0.52 * k, lerp(-1.2, 0.34, k), -0.52 * k, 1, -1, 0.1)
			wrist(T, s, 0.5 * k, 0.9 * k, 0.45)
		end
	end
	T.shR += 0.2 * k
	T.shL += 0.2 * k
	T.crx += 0.05 * pulse(t, 0.2, 0.8, 0.9, 1.2) - 0.06 * blow
	T.nrx -= 0.16 * k
	T.lid -= 0.25 * k
	T.hx += 0.05 * sin(c.at * 3.1) -- from foot to foot
end
function A.lookback(T, c)
	A.idle(T, c)
	local t = c.at
	local k = pulse(t, 0.05, 0.4, 1.7, 2.2)
	local e = (c.seed % 1) > 0.5 and 1 or -1
	T.nry += 1.05 * e * k
	T.cry += 0.5 * e * k
	T.hry += 0.16 * e * k
	T.glanceY = 0.5 * e * k
	T.nrz -= 0.06 * e * k
	T.shR += 0.08 * k
	T.shL += 0.08 * k
	T.lid += 0.3 * k
	T.brR += 0.5 * k
	T.brL += 0.5 * k
	local back = pulse(t, 2.0, 2.3, 2.9, 3.4) -- and back to the lamp, a shade nearer to it
	T.hz -= 0.1 * back
end
function A.puddle(T, c)
	A.idle(T, c)
	local t = c.at
	local k = pulse(t, 0.1, 0.6, 2.8, 3.4)
	T.nrx -= 0.42 * k
	T.crx -= 0.12 * k
	T.glanceP = -0.5 * k
	T.nrz += 0.12 * k * sin(t * 0.8)
	T.hx += 0.08 * pulse(t, 1.4, 1.8, 2.6, 3.2)
	T.brR += 0.3 * k
	T.smR += 0.3 * k
	T.smL += 0.3 * k
end
function A.peer(T, c)
	A.idle(T, c)
	local t = c.at
	local k = ss(0, 0.55, t)
	T.hrx -= 0.14 * k
	T.crx -= 0.26 * k
	T.hz += 0.1 * k
	T.nrx -= 0.04 * k
	T.nrz += 0.1 * sin(t * 0.9) * k
	T.lid -= 0.3 * k
	T.brR += 0.5 * k
	T.brL -= 0.25 * k
	if not c.rightBusy then
		hand(T, "R", -0.05, lerp(-1.2, -0.62, k), -lerp(0.1, 0.72, k), 0.7, -0.6, 0.6) -- one hand on the edge of the counter
		wrist(T, "R", -0.3 * k, 0.2, 0.2)
	end
	if not c.leftBusy then
		hand(T, "L", 0.1 * k, lerp(-1.4, -0.86, k), 0.42 * k, 0.6, 0.1, 1) -- the other behind the back: looking, not touching
	end
end
function A.lift(T, c)
	A.idle(T, c)
	local t = c.at
	local k = pulse(t, 0, 0.5, 30, 31)
	local roll = sin(t * 1.3) * ss(0.5, 1, t)
	hand(T, "R", lerp(-0.2, 0.2, k), lerp(-0.7, 1.12, k) + 0.03 * sin(t * 1.9), -lerp(0.5, 1.0, k), 0.9, -0.6, 0.2)
	wrist(T, "R", 0.35 * k, 0.3 + 0.55 * roll, 0.75)
	T.nrx += 0.2 * k
	T.nrz += 0.09 * roll
	T.crx += 0.05 * k
	T.glanceP = 0.3 * k
	T.lid -= 0.2 * k * (0.5 + 0.5 * roll)
	T.brR += 0.55 * k
	T.brL += 0.4 * k
end
function A.doze(T, c)
	A.idle(T, c)
	local t = c.at
	local k = ss(0, 1.6, t)
	local br = sin(t * 1.5)
	local catch = pulse(t % 6.5, 5.2, 5.4, 5.5, 6.1) -- nods, catches himself, goes back under
	T.nrx -= (0.62 + 0.05 * br) * k * (1 - catch)
	T.nrz += 0.16 * k * (1 - catch)
	T.crx -= (0.16 - 0.03 * br) * k
	T.shR -= 0.08 * k
	T.shL -= 0.08 * k
	T.hx += 0.05 * sin(t * 0.7) * k
	T.lid -= 1.2 * k * (1 - catch)
	T.brR += 0.5 * catch
	T.brL += 0.5 * catch
end
function A.fiddle(T, c)
	A.idle(T, c)
	local t = c.at
	local k = ss(0, 0.4, t)
	local bow = sin(t * 7.5)
	hand(T, "L", -0.05 + 0.02 * sin(t * 13), lerp(-1.2, 0.3, k), -0.9 * k, 0.9, -1, 0.1)
	wrist(T, "L", 0.2, 1.7 * k, 0.6)
	hand(T, "R", lerp(0, -0.12, k) + 0.24 * bow * k, lerp(-1.2, 0.16, k) - 0.14 * bow * k, -0.78 * k, 1, -0.4, 0.2)
	wrist(T, "R", 0.2, 0.4 + 0.2 * bow, 0.6)
	T.nrz += 0.3 * k
	T.nry += 0.24 * k
	T.crz += 0.05 * sin(t * 3.75)
	T.hy -= 0.05 * abs(sin(t * 3.75)) * k
	T.lid -= 0.5 * k
	T.smR += 0.5
	T.smL += 0.5
end
function A.hold(T, c)
	A.idle(T, c)
	local t = c.at
	local k = ss(0, 0.25, t)
	local shake = 0.02 * sin(t * 31) + 0.015 * sin(t * 47)
	local ay = c.aimYaw
	hand(T, "R", -0.24 * k - ay * 0.6 * k + shake, lerp(-0.45, 0.02, k) + shake, -lerp(0.6, 1.46, k), 0.8, -0.4, 0.4)
	wrist(T, "R", -0.2 * k, 0.2, 0.95)
	hand(T, "L", lerp(0.4, -0.02, k), lerp(-1.1, -0.2, k) + shake, -0.98 * k, 0.8, -0.6, 0.3) -- the other hand comes up to steady it
	wrist(T, "L", 0.1, 0.8, 0.5)
	T.cry += 0.3 * k + ay * 0.4
	T.crx -= 0.2 * k
	T.hrx -= 0.1 * k
	T.hz -= 0.2 * k
	T.hy -= 0.14 * k
	mood(T, "angry", 0.8)
	T.jaw += 0.25 * k
	T.fight = true
end
return A
