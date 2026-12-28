--!nonstrict
-- Who is looking at what. Shared by wood, bridge and forage: things that only move when nobody sees them. Owner: missions (wood).
-- The clients report where they look ten times a second (Combat checks the numbers); here the cone is worked out again on the server, so nobody can hold a tree still with the back of their head.
-- What stands in between is ignored on purpose: behind a trunk counts as seen, which is the kinder mistake.
--   Eyes.sees(M, player, feet, r, h, range?) → bool, distance      r, h = how wide and tall the thing is      M.data.dark = true: the lamps are out, nobody sees anything
--   Eyes.anyone(M, feet, r, h, range?) → player | nil, distance     Eyes.gaze(M, player, at) → cosine between the middle of the view and the point
--   Eyes.gutter(M, warn, dark, fn?)      every lantern gutters: a warning, then the dark, then light again. fn(true) when it goes dark, fn(false) after
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local Eyes = {}
local rad, atan2, clamp = math.rad, math.atan2, math.clamp
function Eyes.sees(M, p, feet, r, h, range)
	local eye = M:pos(p) + V3(0, 2, 0)
	local v = feet - eye
	local d = (v * FLAT).Magnitude
	if M.data.dark or not M:isUp(p) or d > (range or 85) then return false, d end
	local dir, fov = M:look(p)
	local pitch = math.asin(clamp(dir.Y, -1, 1))
	-- up and down: does the thing, feet to top, reach into the picture?
	local low, high = atan2(v.Y, math.max(d, 0.5)), atan2(v.Y + h, math.max(d, 0.5))
	if low > pitch + rad(39) or high < pitch - rad(39) then return false, d end
	local f = dir * FLAT
	if f.Magnitude < 0.05 then return d < 6, d end -- straight up or down: only what is at your toes
	local wide = rad(fov / 2) / math.max(0.45, math.cos(pitch)) + atan2(r, math.max(d, 0.1)) + rad(2.5) -- a little grace for the last report being a tenth of a second old
	return math.acos(clamp(f.Unit:Dot((v * FLAT).Unit), -1, 1)) < wide, d
end
function Eyes.anyone(M, feet, r, h, range)
	local best, bd = nil, math.huge
	for _, p in M:up() do
		local on, d = Eyes.sees(M, p, feet, r, h, range)
		if on and d < bd then best, bd = p, d end
	end
	return best, bd
end
function Eyes.gaze(M, p, at)
	local dir = M:look(p)
	local v = at - (M:pos(p) + V3(0, 2, 0))
	return if v.Magnitude > 0.1 then dir:Dot(v.Unit) else 1
end
function Eyes.gutter(M, warn, dark, fn)
	M:cue("gutter", { t = workspace:GetServerTimeNow() + warn, time = dark })
	M:sound("match_light", nil, { pitch = 0.6, vol = 0.5 })
	M:wait(warn)
	M.data.dark = true
	if fn then fn(true) end
	M:wait(dark)
	M.data.dark = nil
	if fn then fn(false) end
end
return Eyes
