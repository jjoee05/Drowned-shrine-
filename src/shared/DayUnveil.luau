--!nonstrict
-- A NEW CART IS SEEN FOR THE FIRST TIME: when each lamp wakes, where the camera is, who has come to look. Pure. Owner: day. Client: client/Story films.NewCart. Server: server/Game newCart. Strip: tools/day_unveil
-- Until 30 Dec this was a black screen with the cart's name on it. Now: dusk, and something big and dark under the trees. The moth that shows you the way goes from lantern to lantern, and each one wakes as it
-- comes. The neighbours have come to see. The last one is lit, the eyes go back over their shoulders, and there it stands.
-- All places in the cart's own space: its marker, -Z = the front, towards the road, +X = to the right of whoever serves.
--   U.order(lamps: {Vector3}) → the same, in the order the moth takes them      U.new(lamps, aspect) → u      u.wake[i] seconds · u.all (everything burns) · u.long
--   U.shot(u, t) → CFrame, fov      U.moth(u, t) → where it is going      U.glow(u, i, t) → 0..3 (it flares up and settles; 1 = as the map has it)      U.crowd = { { x, z, turn, when it says something, how } }
local V3 = Vector3.new
local sin, exp, clamp, max, min = math.sin, math.exp, math.clamp, math.max, math.min
local U = {}
U.DARK = 2.6 -- seconds behind the black, while one cart goes and the other comes
U.FIRST, U.BETWEEN, U.STAY = 2.1, 2.7, 4.4
U.crowd = {
	{ x = -5.4, z = -10.6, turn = -0.30, at = 0.25, anim = "laugh" }, { x = -3.7, z = -11.7, turn = -0.16, at = 0.9, anim = "nod" }, { x = 4.0, z = -11.8, turn = 0.16, at = 0.5, anim = "wave" },
	{ x = 5.5, z = -10.6, turn = 0.32, at = 0.1, anim = "lift" }, { x = 7.2, z = -9.4, turn = 0.5, at = 1.2, anim = "laugh" },
}
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * u * (u * (u * 6 - 15) + 10) end
function U.order(lamps) -- the hanging lantern on the road's side first, on along the front, and in to the back
	local l = table.clone(lamps)
	table.sort(l, function(a, b) return a.Z * 1.0 - a.X * 0.55 < b.Z * 1.0 - b.X * 0.55 end)
	return l
end
function U.new(lamps, aspect: number?)
	local u = { lamps = lamps, n = #lamps, wake = {}, aspect = aspect or 1.78 }
	local mid = V3(0, 0, 0)
	for _, p in lamps do mid += p / #lamps end
	u.mid = V3(mid.X, 4.6, mid.Z)
	for i = 1, u.n do u.wake[i] = U.FIRST + U.BETWEEN * (if u.n > 1 then ((i - 1) / (u.n - 1)) ^ 0.86 else 0) end -- quicker and quicker
	u.all = (u.wake[u.n] or U.FIRST) + 0.45
	u.long = u.all + U.STAY
	return u
end
function U.moth(u, t)
	for i = 1, u.n do if t < u.wake[i] + 0.12 then return u.lamps[i] + V3(0.05, -0.1, -0.55), i end end
	return nil, u.n
end
function U.glow(u, i, t)
	local x = t - u.wake[i]
	if x <= 0 then return 0 end
	local full = 1 + 1.1 * min(1, 3 / u.n) * (1 - sm(u.long - 1.6, u.long - 0.1, t)) -- tonight they burn as they never will again; by the end it is the light you will have every day
	return full * min(1, x * 7) * (1 + 0.55 * exp(-x * 5)) * (1 - 0.35 * exp(-x * 2.2) * (0.5 + 0.5 * sin(x * 31))) -- it catches, gutters, and stands
end
function U.shot(u, t)
	local far = max(1, 1.5 / u.aspect)
	local a, z = u.lamps[1], u.lamps[u.n]
	local s = if a.X >= u.mid.X then 1 else -1
	-- low in the wet leaves, by the wheel: you see only how big it is
	local p0, l0 = V3(u.mid.X + s * 1.0, 1.5, -7.6), V3(u.mid.X - s * 2.4, 4.9, -1.5)
	-- close to the first lantern, under it
	local p1, l1 = a + V3(s * 1.5, -1.5, -4.6), a + V3(-s * 0.3, -0.15, 0)
	-- along with the moth
	local along = sm(u.wake[1] + 0.35, max(u.wake[1] + 0.9, u.all - 0.1), t)
	local p2, l2 = V3(z.X * 0.5 + a.X * 0.5 + s * 1.2, 5.1, min(a.Z, -4) - 5.6 * min(1.08, far)), z:Lerp(a, 0.35)
	-- and back, over the shoulders of whoever has come
	local p3, l3 = V3(u.mid.X + s * 0.6, 5.9, -16.2 * far), V3(u.mid.X, 5.5, -2)
	local near, back = sm(0.1, U.FIRST - 0.05, t), sm(u.all - 0.5, u.all + 1.9, t)
	local creep = clamp((t - u.all) / U.STAY, 0, 1.2)
	p3 += V3(-s * 1.1 * creep, 0.25 * creep, 0.9 * creep)
	local p = p0:Lerp(p1, near):Lerp(p2, along):Lerp(p3, back)
	local l = l0:Lerp(l1, near):Lerp(l2, along):Lerp(l3, back)
	local hand = V3(0.03 * sin(t * 1.3) + 0.015 * sin(t * 3.1), 0.025 * sin(t * 1.7 + 1), 0)
	local narrow = 6 * (far - 1) * (1 - back) -- a narrow screen: a wider eye, not a step back into the neighbours
	return CFrame.lookAt(p + hand, l + hand * 0.5), narrow * 2 + (46 - 6 * near) + 6 * along + 5 * back
end
return U
