--!strict
-- SIXTY FRAMES. Owner: characters (speed, 31 Dec: Jamie played at a steady 45 and wants a comfortable 60). Pure numbers; client/Speed does it.
-- Why it stood at 45: the old watcher in client/LaneLight called a picture slow under 37 frames and smooth over 54. At 45 it was neither, so nothing was ever given back.
-- level 0 = everything, 5 = as light as it goes. Each step takes away what is missed least. lamps = lamps that throw shadows, folk = how far away people still throw one, fine = how far away a person still has fingers, single brow hairs and a face that moves
local Plan = {}
export type Level = { lamps: number, folk: number, fine: number, puffs: number }
Plan.levels = {
	[0] = { lamps = 4, folk = 42, fine = 30, puffs = 1 },
	{ lamps = 3, folk = 34, fine = 26, puffs = 1 },
	{ lamps = 2, folk = 26, fine = 22, puffs = 0.75 },
	{ lamps = 1, folk = 18, fine = 18, puffs = 0.5 },
	{ lamps = 1, folk = 10, fine = 14, puffs = 0.35 },
	{ lamps = 0, folk = 0, fine = 12, puffs = 0.25 },
} :: { [number]: Level }
Plan.LAST = 5
Plan.SLOW = 1 / 57 -- on average over a second; a screen of 60 gives 1/60
Plan.GOOD = 1 / 59
-- The watcher. s = { level, t, n, slow, good, first, hold }. Feed it every frame; it answers true when the level has changed.
function Plan.new(start: number?): any return { level = start or 0, floor = 0, t = 0, n = 0, slow = 0, good = 0, hold = 3, base = nil, stuck = false } end
function Plan.rest(s: any, seconds: number) s.hold, s.t, s.n, s.slow, s.good = math.max(s.hold, seconds), 0, 0, 0, 0 end -- a map is being put up: that is not the picture's fault
function Plan.feed(s: any, dt: number): boolean
	if s.hold > 0 then
		s.hold -= dt
		return false
	end
	if dt > 0.25 then return false end
	s.t, s.n = s.t + dt, s.n + 1
	if s.t < 1 then return false end
	local avg = s.t / s.n
	s.avg, s.t, s.n = avg, 0, 0
	if avg > Plan.SLOW then s.slow, s.good = s.slow + 1, 0 elseif avg < Plan.GOOD then s.slow, s.good = 0, s.good + 1 else s.slow, s.good = math.max(0, s.slow - 1), 0 end
	if s.slow >= (if avg > 1 / 45 then 1 else 2) and not s.stuck then
		s.base = s.base or avg
		if s.level >= Plan.LAST then
			-- everything given and it helped by less than a twelfth: this machine is held at 30 by itself (battery, screen). Then let it at least look good
			if avg > s.base * 0.92 then
				s.level, s.stuck, s.slow = 1, true, 0
				return true
			end
			s.slow = 0
			return false
		end
		s.level, s.slow, s.good, s.hold = s.level + 1, 0, 0, 1
		s.floor = s.back and s.level or s.floor -- it came back once and was slow again: from now on it stays down
		return true
	end
	if s.good >= 40 and s.level > s.floor then -- forty smooth seconds: one step back
		s.level, s.good, s.back, s.hold = s.level - 1, 0, true, 1
		return true
	end
	return false
end
-- WHO THROWS A SHADOW (Shared/LightPlan, solid). Until 31 Dec nearly every part did, so nearly the whole lane was drawn twice and more. What nobody would miss: what lies flat on the ground, crumbs, and small things far from where you work.
-- big, small = longest and shortest side; tall = how high it stands in the world; over = how far its top is above the ground; away = how far from the nearest place where somebody stands and works
-- shapes that ARE the ground: litter, moss, paving, joints. The dearest of all in the forest, and a shadow of them nobody has ever seen
local GROUND = { "^floor_", "^cover_", "^surf_foot", "^town_flags", "^town_joint", "^town_drift", "^grass_", "_moss", "_leaf_" }
function Plan.ground(shape: string): boolean
	for _, p in GROUND do if string.find(shape, p) then return true end end
	return false
end
function Plan.casts(big: number, small: number, tall: number, over: number, away: number): boolean
	if away < 0 then return big > 3 and tall > 0.3 end -- a night area: one walks and fights everywhere
	if over < 0.45 then return false end -- paving, puddle beds, leaves, joints
	if tall < 0.14 and over < 1.2 then return false end
	if away > 14 and tall < big * 0.2 and over < 3 then return false end -- flat, and on uneven ground
	if away > 80 then return big > 10 end
	if away > 45 then return big > 6 end
	return big > 1.6 or (away < 12 and big > 0.7)
end
return Plan
