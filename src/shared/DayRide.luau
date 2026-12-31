--!nonstrict
-- THE RIDE TO TOWN: our own wagon with a horse before it, down the forest road, and into the Lane as it is seen from the driver's bench. Pure. Owner: day. Client: client/Story toTown. Strip: tools/day_ride
-- Until 31 Dec the wagon rolled away by itself (nobody pulled it), then a black screen said "Lantern Lane", and you stood in a shop.
--   R.road(points) → r      R.lane(points) → r      r:at(s) → place, direction      (points = Vector3s along the middle of the way, on the ground)
--   R.onRoad(r, t) / R.inLane(r, t) → { wagon (CFrame of its middle, on the ground, front = +X), horse (CFrame, front = -Z), speed, roll (how far the wheels have turned, studs), cam (CFrame), fov }
--   R.ROAD, R.LANE seconds      after it the shop itself is seen for the first time: Shared/DayUnveil
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, exp, clamp, max, min, abs = math.sin, math.exp, math.clamp, math.max, math.min, math.abs
local R = { ROAD = 6.3, LANE = 6.3, HORSE = 10.7, SCALE = 0.93, CUT = 3.35 }
R.__index = R
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * u * (u * (u * 6 - 15) + 10) end
local function flat(v) return V3(v.X, 0, v.Z) end
function R.way(points)
	local r = setmetatable({ p = {}, s = {}, long = 0 } :: any, R)
	local all = points
	points = {}
	for _, p in all do if #points == 0 or (p - points[#points]).Magnitude > 0.05 then table.insert(points, p) end end -- the same place twice has no direction
	if #points < 2 then points = { all[1], all[1] + Vector3.new(1, 0, 0) } end
	local n = #points
	for i = 1, n - 1 do
		local a, b, c, d = points[max(1, i - 1)], points[i], points[i + 1], points[min(n, i + 2)]
		for k = 0, 23 do
			local u = k / 24
			table.insert(r.p, (b * 2 + (c - a) * u + (a * 2 - b * 5 + c * 4 - d) * (u * u) + (b * 3 - a - c * 3 + d) * (u * u * u)) * 0.5)
		end
	end
	table.insert(r.p, points[n])
	r.s[1] = 0
	for i = 2, #r.p do
		r.long += (r.p[i] - r.p[i - 1]).Magnitude
		r.s[i] = r.long
	end
	return r
end
R.road, R.lane = R.way, R.way
function R.at(self: any, s: number): (Vector3, Vector3)
	local p, l = self.p, self.s
	if s <= 0 then local d = (p[2] - p[1]).Unit return p[1] + d * s, flat(d).Unit end
	if s >= self.long then local d = (p[#p] - p[#p - 1]).Unit return p[#p] + d * (s - self.long), flat(d).Unit end
	local lo, hi = 1, #l
	while hi - lo > 1 do local m = (lo + hi) // 2 if l[m] <= s then lo = m else hi = m end end
	local a, b = p[lo], p[hi]
	return a:Lerp(b, (s - l[lo]) / max(1e-4, l[hi] - l[lo])), flat(b - a).Unit
end
local function rig(self, s, speed, t) -- the wagon goes where the horse went, a little later; it rocks as heavy things do, and the front wheels find the holes first
	local a, d1 = self:at(s + 4.4)
	local b = self:at(s - 4.4)
	local mid, dir = (a + b) / 2, flat(a - b).Unit
	local k = min(1, speed / 5)
	local rough = 0.5 * sin(s * 0.71) + 0.3 * sin(s * 1.63 + 1) + 0.2 * sin(s * 3.1 + 2)
	local late = 0.5 * sin((s - 2.2) * 0.71) + 0.3 * sin((s - 2.2) * 1.63 + 1)
	local up = V3(0, 1, 0)
	local wagon = CFrame.fromMatrix(mid + V3(0, 0.05 + 0.035 * rough * k, 0), dir, up) * A(0.016 * late * k + 0.006 * sin(t * 1.9), 0, 0.011 * (rough - late) * k)
	local h, hd = self:at(s + R.HORSE)
	local _, ahead = self:at(s + R.HORSE + 2.5)
	hd = (hd + ahead).Unit
	local horse = CFrame.lookAt(h, h + hd)
	return wagon, horse
end
function R.onRoad(self: any, t: number)
	local v = 6.6
	local s = 6 + v * t
	local wagon, horse = rig(self, s, v, t)
	local cam, fov
	if t < R.CUT then -- 1: down in the wet leaves at the edge of the road. First the lantern between the trees, then the hooves, then the wheel, as high as you are
		local p, d = self:at(6 + 25.5)
		local side = V3(-d.Z, 0, d.X) -- not the side with the hatch and the counter
		local eye = p + side * 6.5 + V3(0, 1.5 + 0.12 * t, 0)
		local near = sm(0.2, R.CUT + 0.3, t)
		local to = horse.Position:Lerp(wagon.Position, near) + V3(0, 3.5 + 0.7 * near, 0)
		cam, fov = CFrame.lookAt(eye, to), 44 + 16 * near
	else -- 2: behind it, going away. The only light there is
		local x = t - R.CUT
		local p, d = self:at(s - 15.5 - 1.3 * x)
		local side = V3(d.Z, 0, -d.X)
		local eye = p + side * (1.6 - 0.25 * x) + V3(0, 3.4 + 0.75 * x, 0)
		cam, fov = CFrame.lookAt(eye, wagon.Position + V3(0, 4.3, 0)), 50
	end
	return { wagon = wagon, horse = horse, speed = v, roll = s, cam = cam, fov = fov }
end
-- stop = how far along the way the wagon stands when it has stopped; place = the empty pitch that is ours now
function R.inLane(self: any, t: number, stop: number, place: Vector3)
	local v0, brake, long = 7.4, 2.4, 2.6 -- rolls, then the reins
	local T = brake + long
	local s, v
	local dist = v0 * brake + v0 * long * 0.5
	if t < brake then s, v = v0 * t, v0 elseif t < T then local x = t - brake s, v = v0 * brake + v0 * x - 0.5 * v0 * x * x / long, v0 * (1 - x / long) else s, v = dist, 0 end
	local settle = if t > T then 0.02 * exp(-(t - T) * 2.6) * sin((t - T) * 9) else 0 -- everything on it goes on a little when it stops
	s += stop - dist
	local wagon, horse = rig(self, s, v, t)
	wagon *= A(0, 0, settle)
	-- the driver's bench, over the horse's ears; and when it stands, the head turns: there. That bit of ground is ours
	local bench = wagon * CF(7.4, 6.5 + 0.03 * sin(t * 5.1) * min(1, v / 5), 0.2)
	local ahead = horse.Position + horse.LookVector * 10 + V3(0, 4.6, 0)
	local turn = sm(T - 1.3, T + 1.2, t)
	local eye = bench.Position
	local to = ahead:Lerp(place, turn)
	local hand = V3(0.02 * sin(t * 1.7), 0.02 * sin(t * 2.3 + 1), 0)
	return { wagon = wagon, horse = horse, speed = v, roll = s, cam = CFrame.lookAt(eye + hand, to), fov = 62 - 6 * turn }
end
-- a bay horse is the unicorn's body without what makes it one (client/BeastRig): the horn and the light are not shown, the coat is this colour times its own white
R.COAT = { Hair = { 0.40, 0.235, 0.14 }, mane = { 0.10, 0.075, 0.065 }, Skin = { 0.30, 0.22, 0.19 }, Horn = { 0.25, 0.2, 0.17 } }
R.DARK = { Hair = { 0.085, 0.075, 0.075 }, mane = { 0.035, 0.03, 0.032 }, Skin = { 0.10, 0.085, 0.085 }, Horn = { 0.12, 0.10, 0.09 } }
R.HIDE = { "^horn", "^glow", "^hurt" }
-- the shafts are the wagon's own (piece "shafts", they lie on the ground at the camp): R.LIFT turns them up at the wagon's nose. What else ties the two together: straps over the back, the reins. { s, size, cf, color, mat }
R.LIFT = CF(6.7, 2.0, 0) * A(0, 0, 0.19) * CF(-6.7, -2.0, 0)
function R.shafts(wagon, horse, hands: Vector3?) -- hands = where the reins end, in the wagon's own space (z = half the width between them)
	hands = hands or V3(6.7, 4.9, 0.3)
	local l = {}
	local function bar(a, b, thick, color, mat)
		local d = b - a
		table.insert(l, { s = "Cylinder", size = V3(d.Magnitude, thick, thick), cf = CFrame.lookAt((a + b) / 2, b, if abs(d.Unit.Y) > 0.95 then V3(1, 0, 0) else V3(0, 1, 0)) * A(0, math.pi / 2, 0), color = color, mat = mat })
	end
	for _, s in { -1, 1 } do
		bar((horse * CF(1.12 * s, 3.3, -0.6)).Position, (horse * CF(0.42 * s, 5.02, -0.55)).Position, 0.11, "2a1c14", "Leather")
		local mouth, hand = (horse * CF(0.3 * s, 7.0, -3.5)).Position, (wagon * CF(hands.X, hands.Y, hands.Z * s)).Position
		local low = (mouth + hand) / 2 - V3(0, 0.75, 0)
		bar(mouth, low, 0.05, "2a1c14", "Leather")
		bar(low, hand, 0.05, "2a1c14", "Leather")
	end
	bar((horse * CF(-0.42, 5.02, -0.55)).Position, (horse * CF(0.42, 5.02, -0.55)).Position, 0.13, "2a1c14", "Leather")
	return l
end
-- its lamps on the way: { place in the wagon's own space, how bright, how far }
R.LAMPS = { { V3(7.6, 6.2, 1.2), 2.6, 22 }, { V3(-2.6, 5.3, -4.3), 2.2, 20 } }
-- which pieces go with it, by the name of their model; and the box in which everything belongs to the wagon (hidden where it stood while it is on the road)
R.GOES = { "wagon", "cart_wheel", "real_lantern", "room_sign" }
function R.goes(name: string): boolean for _, n in R.GOES do if string.find(name, n, 1, true) then return true end end return false end
function R.inBox(q: Vector3): boolean return abs(q.X) < 7.6 and q.Z > -4.7 and q.Z < 2.7 and q.Y > 0.35 and q.Y < 10 or q.X > 6 and q.X < 15 and abs(q.Z) < 1.9 and q.Y > 0.1 and q.Y < 3.4 end
return R
