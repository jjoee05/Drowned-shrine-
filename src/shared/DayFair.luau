--!nonstrict
-- A FAIR DAY LOOKS LIKE ONE: four poles with ribbons round the pitch, ropes between them, cloth flags, paper lanterns with a light in them. Pure. Owner: day. Client: client/DayFair (State.dayKind == "rush").
-- Models: art/models/day_fair.mjs. Strip: tools/day_fairshot. Space: the pitch's own: its middle on the ground, -Z = the front, towards the road.
--   Fair.plan(ground: (x, z) → y, few) → { poles = { CFrame }, ropes = { { a, b, sag } }, things = { { model, rope, u, color?, size, light? } } }
--   Fair.point(rope, u, t) → where on the rope, now (it swings)      Fair.hang(plan, thing, t) → CFrame      Fair.wind(t, x) → -1..1.5
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, abs, floor, max = math.sin, math.abs, math.floor, math.max
local Fair = {}
Fair.POLES = { { -8.6, -2.6, 0.4 }, { 8.9, -2.9, 2.1 }, { -9.4, -13.4, 3.9 }, { 9.2, -13.0, 5.2 } }
Fair.COLORS = { "#7d2a2a", "#d8c8a4", "#a9772e", "#3f5a58", "#d8c8a4", "#8c4a2c" } -- cloth that has been out in the rain for some years
local TOP = 8.9
local function h(n) local x = sin(n * 127.1 + 311.7) * 43758.5453 return x - floor(x) end
function Fair.wind(t: number, x: number): number -- it comes in breaths, and it comes along the rope
	return 0.35 * sin(t * 0.37 + x * 0.05) + 0.4 * sin(t * 0.83 - x * 0.12) ^ 3 + 0.25 * sin(t * 1.9 - x * 0.3) + 0.3
end
function Fair.plan(ground, few: boolean?): any
	local p = { poles = {}, ropes = {}, things = {} }
	local tops = {}
	for i, q in Fair.POLES do
		local g = V3(q[1], ground(q[1], q[2]), q[2])
		local lean = A(0.018 * sin(i * 2.3), q[3], 0.022 * sin(i * 4.1))
		p.poles[i] = CF(g) * lean
		tops[i] = (p.poles[i] * CF(0.1, TOP - 0.1 * i, 0)).Position
	end
	-- left pole to left pole, across the front, right to right; and one across everything, corner to corner
	for _, r in { { 1, 3, 0.8, "flags" }, { 3, 4, 1.15, "lanterns" }, { 4, 2, 0.8, "flags" }, { 1, 4, 0.85, "both" } } do
		local a, b = tops[r[1]] - V3(0, if r[4] == "both" then 0.2 else 0, 0), tops[r[2]] - V3(0, if r[4] == "both" then 0.2 else 0, 0)
		table.insert(p.ropes, { a = a, b = b, sag = r[3], long = (b - a).Magnitude, seed = #p.ropes * 3.7 })
		local n = floor((b - a).Magnitude / 0.86)
		for k = 1, n - 1 do
			local s = #p.ropes * 50 + k
			local lamp = r[4] == "lanterns" and k % 4 == 2 or r[4] == "both" and k % 6 == 3
			if lamp then
				table.insert(p.things, { model = "day_paperlantern", rope = #p.ropes, u = (k + 0.3 * (h(s) - 0.5)) / n, size = 0.95 + 0.4 * h(s + 1), light = (k // 4 % 2 == 0) and not (few and r[4] == "both"), seed = s })
			elseif not (few and k % 2 == 0) then
				table.insert(p.things, { model = "day_pennant", rope = #p.ropes, u = (k + 0.5 * (h(s) - 0.5)) / n, size = 0.78 + 0.42 * h(s + 1), color = Fair.COLORS[s % #Fair.COLORS + 1], seed = s, turn = 0.7 * (h(s + 2) - 0.5), slip = 0.34 * (h(s + 3) - 0.5) })
			end
		end
	end
	return p
end
function Fair.point(r, u: number, t: number): Vector3
	local p = r.a:Lerp(r.b, u)
	local belly = 4 * u * (1 - u)
	local d = (r.b - r.a).Unit
	local w = Fair.wind(t, p.X + p.Z)
	return p - V3(0, r.sag * belly, 0) + V3(-d.Z, 0, d.X) * belly * 0.16 * w + V3(0, 0.05 * belly * sin(t * 1.3 + r.seed), 0)
end
function Fair.hang(plan, q, t: number): any
	local r = plan.ropes[q.rope]
	local at = Fair.point(r, q.u, t)
	local d = r.b - r.a
	local along = V3(d.X, 0, d.Z).Unit
	local w = Fair.wind(t - 0.12, at.X + at.Z)
	local base = CFrame.fromMatrix(at, along, V3(0, 1, 0))
	if q.model == "day_pennant" then -- light: it lifts with every breath, and flutters when it is up
		local lift = (0.3 + 0.3 * h(q.seed + 5)) * w + 0.10 * sin(t * (5.1 + 2 * h(q.seed)) + q.seed) * max(0, w)
		return base * A(lift, q.turn + 0.18 * sin(t * 1.7 + q.seed) * w, (q.slip or 0) + (0.05 + 0.05 * h(q.seed + 4)) * sin(t * (1.9 + h(q.seed)) + q.seed * 2)) -- no two were sewn on by the same hand
	end
	local slow = 0.5 * Fair.wind(t - 0.5, at.X + at.Z) -- a lantern has weight: later, and not so far
	return base * A(0.16 * slow + 0.03 * sin(t * 2.4 + q.seed), q.seed, 0.05 * sin(t * 1.9 + q.seed * 3))
end
-- the ropes themselves, as so many straight bits: { a, b } per bit
function Fair.bits(r, t: number, n: number): { any }
	local l = {}
	local a = Fair.point(r, 0, t)
	for i = 1, n do
		local b = Fair.point(r, i / n, t)
		l[i] = { a, b }
		a = b
	end
	return l
end
return Fair
