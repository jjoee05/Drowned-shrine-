--!nonstrict
-- THE COLLECTOR COMES BY COACH. Where it is at any moment: out of the fog, up to the pitch, the door, and away again when he has got what he came for. Nobody drives it. Pure. Owner: day.
-- Server: server/DayCoach. Client: client/DayCoach. Model: art/models/day_coach.mjs (front = +X). Strip: tools/day_coachshot
--   Coach.way(points, customer) → w      points = along the middle of the road, left to right; customer = where one stands at the counter
--   Coach.at(w, t) → { coach (CFrame), horse (CFrame), speed, roll } t = seconds since it set out      Coach.leave(w, x) → the same, x = seconds since it left      Coach.STOP = when it stands
--   Coach.door(t, board, go) → 0..1 open      Coach.inside / Coach.step (in the coach's own space: where he sits, where his foot comes down)
local Ride = require("./DayRide")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, exp, clamp, max, min = math.sin, math.exp, math.clamp, math.max, math.min
local Coach = { FAR = 64, V = 8.6, BRAKE = 3.6, HORSE = 7.9, SHORT = 17 }
Coach.STOP = (Coach.FAR - Coach.V * Coach.BRAKE / 2) / Coach.V + Coach.BRAKE
Coach.AWAY = 14 -- seconds until the fog has it
Coach.inside, Coach.step = CF(-0.18, 1.85, 0.75) * A(0, math.pi, 0), V3(-0.18, 0, 3.0)
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
function Coach.way(points, customer: Vector3)
	local way = Ride.way(points)
	local best, d = 0, 1e9
	for s = 0, way.long, 0.5 do
		local p = way:at(s)
		local e = math.abs(p.X - (customer.X - Coach.SHORT))
		if e < d then best, d = s, e end
	end
	return { way = way, stop = best }
end
local function pose(w, s, v, t)
	local a, b = w.way:at(s + 2.5), w.way:at(s - 2)
	local f = V3((a - b).X, 0, (a - b).Z).Unit
	local k = min(1, v / 5)
	local rough = 0.5 * sin(s * 0.9) + 0.3 * sin(s * 2.1 + 1) + 0.2 * sin(s * 4.3)
	local mid = a:Lerp(b, 0.55)
	local coach = CFrame.fromMatrix(mid + V3(0, 0.03 + 0.03 * rough * k, 0), f, V3(0, 1, 0)) * A(0.018 * sin(s * 0.8 + 1) * k, 0, 0.012 * rough * k) -- it hangs on long springs: it rolls like a boat
	local h, hd = w.way:at(s + Coach.HORSE)
	return { coach = coach, horse = CFrame.lookAt(h, h + hd), speed = v, roll = s }
end
function Coach.at(w, t: number)
	t = max(t, -6) -- before it is due it waits in the fog. (A clock that is far off would put it so many miles away that both axles are in one and the same place: no direction)
	local T0 = Coach.STOP - Coach.BRAKE
	local s, v
	if t < T0 then s, v = Coach.V * t, Coach.V
	elseif t < Coach.STOP then local x = t - T0 s, v = Coach.V * T0 + Coach.V * x - 0.5 * Coach.V / Coach.BRAKE * x * x, Coach.V * (1 - x / Coach.BRAKE)
	else s, v = Coach.FAR, 0 end
	local q = pose(w, w.stop - Coach.FAR + s, v, t)
	if v == 0 then local x = t - Coach.STOP q.coach *= A(0, 0, 0.022 * exp(-x * 1.7) * sin(x * 6)) end -- it bows when it stops
	return q
end
function Coach.leave(w, x: number)
	x = clamp(x, 0, 60)
	local up = 3.4
	local v = Coach.V * min(1, x / up)
	local s = if x < up then 0.5 * Coach.V / up * x * x else Coach.V * (x - up / 2)
	return pose(w, w.stop + s, v, x)
end
function Coach.sink(x: number): number return 0.05 * exp(-x * 2.4) * sin(x * 9) end -- a man steps out of it, or in: the springs say so
function Coach.door(t: number, board: number?, go: number?): number
	local k = sm(Coach.STOP + 0.45, Coach.STOP + 1.35, t) * (1 - sm(Coach.STOP + 4.6, Coach.STOP + 5.6, t))
	if board then k = max(k, sm(board, board + 0.9, t) * (if go then 1 - sm(go - 0.9, go - 0.1, t) else 1)) end
	return k
end
return Coach
