--!nonstrict
-- THE SAVINGS JAR ON THE COUNTER: what we have of what the next thing costs, as coins in a glass. Pure. Owner: day. Client: client/DayJar. Model: art/models/day_jar.mjs. The goal itself: Shared/DayGoal.
--   Jar.level(coins, goal) → 0..10 layers (never 0 while there is a coin, never 10 until it is enough)      Jar.count(gain) → how many coins are seen flying      Jar.fly(from, to, u, seed) → CFrame
--   Jar.cap(t) → 0..1 how far the cloth is up, t = seconds since the first coin set out, n = how many
local V3, CF = Vector3.new, CFrame.new
local sin, floor, clamp, max, min, pi = math.sin, math.floor, math.clamp, math.max, math.min, math.pi
local Jar = { SIZE = 1.35, EACH = 0.09, WAY = 0.62, MOUTH = 0.80 }
local function h(n) local x = sin(n * 127.1 + 311.7) * 43758.5453 return x - floor(x) end
function Jar.level(coins: number, goal: any?): number
	if not goal or not goal.cost or goal.cost <= 0 then return if coins > 0 then 10 else 0 end
	if coins >= goal.cost then return 10 end
	if coins <= 0 then return 0 end
	return clamp(floor(10 * coins / goal.cost), 1, 9)
end
function Jar.count(gain: number): number return clamp(floor(1.5 + gain ^ 0.62), 1, 14) end
function Jar.fly(from: Vector3, to: Vector3, u: number, seed: number): CFrame -- thrown from the hand: up, over, and in
	u = clamp(u, 0, 1)
	local side = V3(h(seed) - 0.5, 0, h(seed + 1) - 0.5) * 0.5
	local top = 1.1 + 0.6 * h(seed + 2)
	local e = u ^ 0.92
	local p = from:Lerp(to, e) + V3(0, 4 * top * u * (1 - u), 0) + side * sin(u * pi)
	return CF(p) * CFrame.Angles(seed + u * (9 + 8 * h(seed + 3)), seed * 2, u * 7 * (h(seed + 4) - 0.5))
end
function Jar.cap(t: number, n: number): number
	local long = Jar.WAY + (n - 1) * Jar.EACH
	return clamp((t - Jar.WAY + 0.28) / 0.2, 0, 1) * (1 - clamp((t - long - 0.1) / 0.3, 0, 1))
end
-- IT IS BOUGHT: the jar goes over on its side, and everything we saved runs out over the counter. x = seconds since the press. Space: Jar.way's (+X = the way it falls)
Jar.TIP = 1.7 -- the server waits this long before the new cart's film begins
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
function Jar.tilt(x: number): number -- 0 upright .. 1 lying: slow to start, over with a thump, and it rocks
	local over = clamp((x - 0.12) / 0.42, 0, 1)
	return over * over * (1 + (if x > 0.54 then -0.10 * math.exp(-(x - 0.54) * 5) * math.abs(sin((x - 0.54) * 13)) else 0))
end
function Jar.way(at: Vector3, customer: CFrame): (CFrame, number) -- it falls along the counter, past the cushion: never over the edge. And which side of that way we stand on (1 = +Z)
	local r, to = customer.RightVector, customer.Position - at
	if r:Dot(to) < 0 then r = -r end
	local side = to - r * r:Dot(to)
	local d = r + (if side.Magnitude > 0.1 then side.Unit else side) * 0.03
	local way = CF(at) * CFrame.Angles(0, math.atan2(-d.Z, d.X), 0)
	return way, if (way:Inverse() * customer.Position).Z > 0 then -1 else 1
end
function Jar.over(at: CFrame, way: CFrame, us: number, x: number, rise: number): (CFrame, CFrame) -- the jar, and its cloth lid: that pops off and comes to lie on our side of the coins. rise = how high the thing is that its mouth lands on (a cushion), over the counter
	local S, k = Jar.SIZE, Jar.tilt(x)
	local body = way * CF(0.29 * S, 0, 0) * CFrame.Angles(0, 0, -(1.52 - math.asin(clamp(rise / (0.8 * S), 0, 0.7))) * k) * CF(-0.29 * S, 0, 0) * (way:Inverse() * at)
	local off = clamp((x - 0.3) / 0.42, 0, 1)
	local lid = body * CF(0, 0.8 * S, 0)
	if off <= 0 then return body, lid end
	local rest = way * CF(1.95, 0.17 * S, 0.84 * us) * CFrame.Angles(0, 1.1, 0) * CFrame.Angles(0.07, 0, 0)
	local go = lid:Lerp(rest, off * (2 - off))
	return body, CF(0, 0.55 * off * (1 - off), 0) * go
end
function Jar.left(x: number): number return 1 - sm(0.42, 1.25, x) end -- how much is still in it
Jar.POUR = 46
local function lie(i, slide, us)
	local a = (h(i * 1.7) - 0.5) * 1.7 -- a fan, away from the mouth
	local far = 0.35 + 1.25 * h(i * 2.3) ^ 0.8
	return 1.25 + math.cos(a) * far * slide, (math.sin(a) * far * 0.42 + 0.16 * far) * slide * us
end
function Jar.rest(i: number, us: number): (number, number) return lie(i, 1, us) end -- where coin i ends, to ask what lies under it
function Jar.pour(i: number, x: number, us: number, rise: number, ground: number): CFrame? -- where coin i is; nil = still in the jar. ground = what it ends on, over the counter
	local born = 0.40 + 0.85 * (i / Jar.POUR) ^ 0.9
	local t = x - born
	if t < 0 then return nil end
	local slide = 1 - math.exp(-t * 4.6)
	local px, pz = lie(i, slide, us)
	local y = max(rise + (ground - rise) * slide, rise + 0.30 - 5.5 * t * t) + 0.10 * math.exp(-t * 4) * math.abs(sin(t * 15)) * (if t > 0.23 then 1 else 0)
	local flat = math.exp(-t * 3.2) -- it lands on its edge, spins, and lies down
	return CF(px, y + 0.02 + 0.011 * (i % 4), pz) * CFrame.Angles(0, h(i) * 6.28 + 14 * (1 - flat), 0) * CFrame.Angles(0, 0, pi / 2 - flat * (1.2 * h(i + 9) + 0.3 * sin(t * 22)))
end
return Jar
