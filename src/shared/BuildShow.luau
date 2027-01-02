--!nonstrict
-- A ROOM GOES UP, the choreography (pure; tests and pictures use the same file as the game). Owner: shop.
-- Old boards come off, floors slide in, walls climb, beams and roof swing down, furniture drops the last hand's breadth, and the lamps are lit last, one after another.
--   Show.plan(units, seed) → list      units = { { pos = Vector3, size = Vector3, lamp = bool, prop = bool } … } one per thing that moves as a whole
--   Show.at(q, t) → seen 0..1, offset CFrame     where the unit is t seconds after the room began to rise; CFrame() once it has settled
--   Show.off(i, n, pos, t) → CFrame, gone         a board coming off: turn about its own middle, then the way it falls
--   Show.views[step] = { {t, eye, at, fov, cut?} … }   the camera, in shop coordinates, seconds from the start of the cutscene
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, max, min, sin, exp, pi = math.clamp, math.max, math.min, math.sin, math.exp, math.pi
local Show = {}
Show.RISE = 4.2 -- seconds from the first floorboard to the last lamp
Show.OLD = 1.5 -- how long the old boards take to be gone
Show.LENGTH = 7 -- the server gives the moment this long (Game.moveHouse)
Show.views = {
	[2] = { { 0, V3(-8, 5.6, 11), V3(-8, 4.4, 30), 62 }, { 2.4, V3(-8, 5.8, 20), V3(-8, 4.6, 40), 62 }, { 6.4, V3(-1.5, 7, 26.6), V3(-7, 3.6, 42), 66 } },
	[3] = { { 0, V3(5, 5.8, 9), V3(15, 5.2, 12.1), 62 }, { 2.4, V3(10.5, 5.8, 12), V3(20, 5.6, 12.6), 62 }, { 6.4, V3(17.4, 6.4, 11), V3(33, 7, 28), 68 } },
	-- first the wall goes, beside the counter; down into the vault; and back, when the lamp is lit in the new bay
	[4] = { { 0, V3(2, 6.4, 6.5), V3(-15, 5.4, 16.4), 64 }, { 2.2, V3(-1, 6.2, 9), V3(-17, 5.6, 16.2), 62 }, { 2.25, V3(2.4, -5.8, 16.4), V3(-6, -9, 15.6), 68, true }, { 4.1, V3(-1.8, -6.6, 17.6), V3(-9.8, -9.6, 15.2), 68 }, { 4.15, V3(-10, 5.8, 13), V3(-21, 5.2, 16.6), 66, true }, { 6.8, V3(-12.4, 5.9, 14.8), V3(-22, 5.3, 16.8), 68 } },
	-- first the ceiling opens over the customers, as one sees it from the counter; then from the gallery, down through it
	[5] = { { 0, V3(1, 5.6, 17.8), V3(0.5, 12.6, 5), 70 }, { 3.2, V3(1, 6.2, 15.4), V3(0.3, 16.6, 4), 70 }, { 3.25, V3(-9, 19.6, 18.9), V3(4, 15.4, 5), 70, true }, { 6.6, V3(-9.2, 19, 12), V3(4.4, 13.6, 3.6), 70 } },
	-- up through the open middle of the hall. Until 2 Jan the eye rose at x 18.7, where the galleries are laid: planks as big as doors came down on to the lens, and over them there was no roof (Jamie: "things oversized and walls missing")
	[6] = { { 0, V3(24, 5.6, 9.5), V3(31, 13, 32), 68 }, { 2.6, V3(24, 13, 10), V3(31, 25, 34), 70 }, { 6.4, V3(24.4, 24.5, 10.5), V3(31, 30, 34), 72 } },
}
local function rng(s) s = (s * 7919 + 104729) % 2147483647 return function(a, b) s = (s * 48271) % 2147483647 return a + (b - a) * s / 2147483647 end end
function Show.plan(units, seed)
	local r = rng(seed or 5)
	local lo, hi = math.huge, -math.huge
	for _, u in units do lo, hi = min(lo, u.pos.Y - u.size.Y / 2), max(hi, u.pos.Y + u.size.Y / 2) end
	local span = max(4, hi - lo)
	local out = {}
	for i, u in units do
		local s, h = u.size, clamp((u.pos.Y - lo) / span, 0, 1)
		local flat = s.Y < 1.3 and s.X * s.Z > 24
		local kind, d
		local near = false -- what the eye passes through or close by does not move: it is there from the first moment
		for t = 0, Show.LENGTH, 0.35 do
			local v = Show.camera(seed or 0, t)
			if v then
				local p = v.Position - u.pos
				if math.abs(p.X) < s.X / 2 + 2.5 and math.abs(p.Y) < s.Y / 2 + 2.5 and math.abs(p.Z) < s.Z / 2 + 2.5 then near = true break end
			end
		end
		if near then kind, d = "still", 0
		elseif u.lamp then kind, d = "lamp", if u.pos.Y < -2 then 0.05 + 0.1 * r(0, 1) else 0.1 + 0.32 * r(0, 1) + 0.08 * h -- one after the other from the start, so that the rest comes by their light; below ground first of all: there is no window down there
		elseif u.shell or not u.prop and (s.Y > 2.5 or not flat and min(s.X, s.Y, s.Z) < 0.5) or not u.prop and not (flat and h < 0.7) and (s.X * s.Y * s.Z) / math.max(0.05, math.min(s.X, s.Y, s.Z)) > 9 then kind, d = "still", 0 -- the shell first, and at once: roof and high walls, so that nobody ever looks out into the night
		elseif u.prop then kind, d = "prop", 0.56 + 0.1 * h + 0.16 * r(0, 1)
		elseif flat and h < 0.75 then kind, d = "floor", 0.02 + 0.3 * h + 0.07 * r(0, 1)
		elseif h > 0.72 or s.Y < 1.3 then kind, d = "beam", 0.32 + 0.26 * h + 0.08 * r(0, 1)
		else kind, d = "wall", 0.02 + 0.08 * r(0, 1) end
		out[i] = { kind = kind, delay = d * (Show.RISE - 0.8), len = if kind == "still" then 0.3 elseif kind == "lamp" then 0.55 elseif kind == "prop" then 0.5 else 0.7, tilt = r(-1, 1), side = r(-1, 1), tall = min(7, s.Y) }
	end
	for i, u in units do if u.flame then -- a flame that is a piece of its own: it is not there before the candle it stands on
		local best, bd = nil, 6
		for k, o in units do if o.lamp then local m = (o.pos - u.pos).Magnitude if m < bd then best, bd = k, m end end end
		if best then out[i].kind, out[i].len, out[i].delay = "still", 0.3, out[best].delay + out[best].len end
	end end
	return out
end
local function settle(k) -- past the mark, back, and still: weight, not elastic
	k = clamp(k, 0, 1)
	return 1 - exp(-6.2 * k) * math.cos(8.4 * k) * (1 - k)
end
function Show.at(q, t)
	local k = (t - q.delay) / q.len
	if k <= 0 then return 0, CF(0, -500, 0) end
	if k >= 1 then return 1, CF() end
	local left = 1 - settle(k)
	local seen = clamp(k * 5, 0, 1)
	if q.kind == "still" then return seen, CF()
	elseif q.kind == "floor" then return seen, CF(0, -1.6 * left, 0)
	elseif q.kind == "wall" then return seen, CF(0, -q.tall * 0.8 * left, 0)
	elseif q.kind == "beam" then return seen, CF(0, 4.6 * left, 0) * A(0, 0, 0.05 * q.tilt * left)
	elseif q.kind == "lamp" then return seen, CF(0, 0.5 * left, 0) * A(0.32 * q.tilt * left, 0, 0.32 * q.side * left) end
	return seen, CF(0, 1.9 * max(0, left), 0) * A(0.14 * q.tilt * left, 0.3 * q.side * left, 0)
end
function Show.off(i, n, t, away)
	local r = rng(i * 31 + n)
	local u = t - 0.15 - 0.6 * (i - 1) / max(1, n)
	if u <= 0 then return CF(0.03 * sin(t * 60 + i) * clamp(t * 4, 0, 1), 0, 0), CF(), false end -- it shivers first
	local v = V3(r(-2, 2), r(2, 5), r(-1, 1)) + away * r(3, 7)
	return A(u * r(-5, 5), u * r(-3, 3), u * r(-5, 5)), CF(v * u + V3(0, -32 * u * u / 2, 0)), u > 1.1
end
function Show.camera(step, t)
	local l = Show.views[step]
	if not l then return nil end
	local i = 1
	while i < #l - 1 and t >= l[i + 1][1] do i += 1 end
	local a, b = l[i], l[i + 1]
	if b[5] then return CFrame.lookAt(a[2], a[3]), a[4] end
	local k = clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
	k = if i == #l - 1 then 1 - (1 - k) ^ 2.4 elseif i == 1 then k * k * (2 - k) else k
	return CFrame.lookAt(a[2]:Lerp(b[2], k), a[3]:Lerp(b[3], k)), a[4] + (b[4] - a[4]) * k
end
return Show
