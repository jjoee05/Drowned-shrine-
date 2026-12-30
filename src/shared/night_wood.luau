--!nonstrict
-- The Walking Wood: the few numbers both sides need (pure). Owner: nights.
--   Wood.flash(p) → { sec = how long what it lights stands still, cool = seconds until the next one, half = half its width in degrees, reach = studs }       p = NightWand.of(...)
--   Wood.trail(points) → { at = fn(s) → position, direction, near = fn(position) → s, distance, total }
local Wood = {}
Wood.PIECES = 4
function Wood.flash(p)
	return {
		sec = (3.6 + 3.4 * p.force) * (if p.neat then 1.3 else 1) * (if p.trick == "deep" then 1.8 else 1),
		cool = math.max(3.2, 8.5 - 3.6 * p.force) * (if p.trick == "light" then 0.75 else 1),
		half = if p.wide > 0 then 75 else 46,
		reach = 46 + 14 * p.force,
	}
end
local FLAT = Vector3.new(1, 0, 1)
function Wood.trail(pts)
	local s = { 0 }
	for i = 2, #pts do s[i] = s[i - 1] + ((pts[i] - pts[i - 1]) * FLAT).Magnitude end
	local T = { total = s[#s] }
	function T.at(q)
		q = math.clamp(q, 0, T.total)
		for i = 2, #pts do
			if q <= s[i] or i == #pts then
				local d = (pts[i] - pts[i - 1]) * FLAT
				return pts[i - 1]:Lerp(pts[i], (q - s[i - 1]) / math.max(0.01, s[i] - s[i - 1])), d.Unit
			end
		end
	end
	function T.near(v)
		local best, bd = 0, math.huge
		for i = 2, #pts do
			local a, d = pts[i - 1], (pts[i] - pts[i - 1]) * FLAT
			local k = math.clamp(((v - a) * FLAT):Dot(d) / math.max(0.01, d:Dot(d)), 0, 1)
			local off = ((a + (pts[i] - a) * k - v) * FLAT).Magnitude
			if off < bd then best, bd = s[i - 1] + (s[i] - s[i - 1]) * k, off end
		end
		return best, bd
	end
	return T
end
return Wood
