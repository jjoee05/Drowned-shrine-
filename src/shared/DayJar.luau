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
return Jar
