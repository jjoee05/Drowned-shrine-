--!nonstrict
-- THE FILM OF A WAND BEING TRIED: where the camera is, and what it does. Pure. Owner: day. Client: client/DayFilm. Pictures: tools/day_film.sh
-- Clock: t = 0 is the SNAP of the wrist. Before it: the look (from -look), the wind. After it: the magic. All places in the customer's own space (feet 0, front -Z = towards whoever sells, -X = the queue).
--   Film.shot(t, q) → CFrame, fov, focus (studs to what is sharp), blur (0..1 of everything behind it)      q = { look, wind, long, aspect, tip = Vector3 (where the wand's tip is now), r, beast = somebody comes (Shared/DayBeast) and needs room, small = it is small and sits on his hand: the camera comes back in to look }
--   q.near = 1 or less: the close shot nearer to him, where something stands in its way (the client tries)
--   Film.places = the wide places to try, best first ({ side, w }): the client takes the first one with nothing between it and him
--   Film.bars(t, q) → 0..1 black bars      Film.WIND[r], Film.LOOK
-- 1 CLOSE  beside the wand, low, face behind it: drifts in.   2 THE BREATH  goes up with the wand and a little round him; at the top it all but stops.   3 THE SNAP  thrown back and wide in a third of a second.
-- 4 THE MAGIC  from the side, him small and lit, the queue behind him: rises slowly, and never quite stands still.
local V3, CF = Vector3.new, CFrame.new
local sin, cos, exp, clamp, max, min = math.sin, math.cos, math.exp, math.clamp, math.max, math.min
local Film = {}
Film.WIND = { 0.7, 0.8, 1.15, 1.4, 1.65, 1.9, 2.2 } -- the rarer it is, the longer he draws breath
Film.HOLD = { 0.5, 0.8, 2, 2.8, 4, 5.2, 6.4 }
Film.LOOK = { 0.6, 0.8, 1.15, 1.15, 1.3, 1.3, 1.4 } -- the wand is in his hand and he looks at it. A plain one is soon seen; nobody waits for a stick
Film.HIT = 0.40 -- Anim/day_swish: from the end of the wind to the snap
Film.places = { { 1, 1.6 }, { 1, 1.3 }, { 1, 1.9 }, { 1, 1.05 }, { -1, 1.75 }, { 1, 2.2 }, { -1, 1.3 }, { 1, 0.6 }, { 1, 0.15 } }
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
local function look(from, to) return CFrame.lookAt(from, to) end
function Film.shot(t, q)
	local start = -(q.wind + Film.HIT)
	local far = max(1, 1.5 / (q.aspect or 1.78)) -- a narrow screen stands further off
	local tip = q.tip or V3(0.4, 4.4, -2)
	-- hands that hold a camera
	local sway = V3(0.022 * sin(t * 1.7) + 0.012 * sin(t * 3.9), 0.018 * sin(t * 2.1 + 1), 0)
	-- the close one
	local k = sm(start - (q.look or 1.15), start + 0.3, t)
	local up = sm(start + 0.35 * q.wind, -Film.HIT, t)
	local round = 0.62 + 0.42 * up -- radians round him, from his front towards his wand side
	local dist = (4.05 - 0.5 * k + 1.45 * up * up) * far * (q.near or 1) -- it gives the wand room as it goes up
	local mid = V3(0.12, 4.62 + 0.4 * up, -0.35)
	local aim = mid:Lerp(tip, 0.16 + 0.12 * up)
	local near = V3(sin(round) * dist, 4.15 - 0.55 * up, -cos(round) * dist) + sway
	local a, fa = look(near, aim), 40 - 5 * k - 3 * up
	if t < 0 then return a, fa, (aim - near).Magnitude, 0.9 end
	-- the wide one
	local g = sm(0.2, q.long, t)
	local w = (q.side or 1) * ((q.w or 1.6) + 0.22 * g) -- his side, a little from the front, and slowly on round him
	local d2 = (6.3 + (if q.beast then 0.25 else 0) + 0.28 * (q.r or 1) - 0.5 * g) * far
	local near2 = if q.small then sm(0.9, 2.3, t) * (1 - sm(q.long - 1.1, q.long - 0.3, t)) else 0
	w, d2 = w - (q.side or 1) * 0.35 * near2, d2 * (1 - 0.40 * near2)
	local wide = V3(sin(w) * d2, 2.5 + 1.5 * g, -cos(w) * d2 - 0.2) + sway * 1.6
	local at = V3(-0.2, 4.35 + 1.05 * sm(0.2, 1.3, t), 0.45 + (if q.beast then 2 * sm(0.15, 1.2, t) else 0)) -- low, and looking up: it towers over them
	at, wide = at:Lerp(V3(-0.15, 4.55, -0.9), near2), wide:Lerp(V3(wide.X, 4.3, wide.Z), near2)
	local b, fb = look(wide, at), 60 - 5 * g
	local out = 1 - exp(-t * 9) * (1 + 9 * t) -- leaves like something thrown, and lands softly
	return a:Lerp(b, out), fa + (fb - fa) * out + 7 * exp(-t * 6) * min(1, t * 20), (at - wide).Magnitude, 0.9 - 0.6 * out
end
function Film.bars(t, q)
	local start = -(q.wind + Film.HIT) - (q.look or 1.15)
	return sm(start, start + 0.7, t) * (1 - sm(q.long - 0.7, q.long, t))
end
return Film
