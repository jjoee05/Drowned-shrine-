--!nonstrict
-- The way round the drowned church: a ring of canals, a position on it is one number (studs along the ring). Two gates can close it. Pure maths. Owner: missions (church).
-- local W = Loop.new(points)   W.len   W.at(s) → pos, dir   W.near(v) → s, distance   W.route(a, b, shut {s,…}) → signed distance, or nil when a gate is in the way both ways
-- W.step(s, by, shut) → s, blocked
local FLAT = Vector3.new(1, 0, 1)
local Loop = {}
function Loop.new(pts)
	local n, acc, len = #pts, {}, 0
	for i = 1, n do
		acc[i] = len
		len += ((pts[i % n + 1] - pts[i]) * FLAT).Magnitude
	end
	local W = { len = len }
	function W.at(s)
		s %= len
		for i = n, 1, -1 do
			if s >= acc[i] then
				local a, b = pts[i], pts[i % n + 1]
				local d = (b - a) * FLAT
				return a + d.Unit * (s - acc[i]), d.Unit
			end
		end
		return pts[1], Vector3.zAxis
	end
	function W.near(v)
		local best, bd = 0, math.huge
		for i = 1, n do
			local a, b = pts[i], pts[i % n + 1]
			local d = (b - a) * FLAT
			local l = d.Magnitude
			local t = math.clamp(((v - a) * FLAT):Dot(d) / (l * l), 0, 1)
			local e = ((v - a - d * t) * FLAT).Magnitude
			if e < bd then best, bd = acc[i] + l * t, e end
		end
		return best, bd
	end
	local function clear(a, by, shut)
		for _, g in shut do
			local f = if by >= 0 then (g - a) % len else (a - g) % len
			if f <= math.abs(by) then return false end
		end
		return true
	end
	function W.route(a, b, shut)
		local f = (b - a) % len
		local x, y = f, f - len
		if math.abs(y) < math.abs(x) then x, y = y, x end
		if clear(a, x, shut) then return x end
		if clear(a, y, shut) then return y end
		return nil
	end
	function W.step(s, by, shut)
		if by ~= 0 and not clear(s, by + (if by > 0 then 2 else -2), shut) then return s, true end
		return (s + by) % len, false
	end
	function W.between(s, a, b) return (s - a) % len < (b - a) % len end
	return W
end
return Loop
