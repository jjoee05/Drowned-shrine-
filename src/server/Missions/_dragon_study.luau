--!nonstrict
-- Dragon hunt, night 2: it sleeps. Learn the element, the old wound, the bad wing, take a shed scale. It stirs with every noise. Owner: dragon.
local Kit = require("./_kit")
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local Track = require("./_dragon_track")
local Study = {}
-- where to stand, seen from the dragon (x right, −z ahead)
Study.points = {
	{ id = "throat", off = V3(-11, 0, -22), action = "Hold up the lantern", object = "Its throat, and what's in it" },
	{ id = "wound", off = V3(12, 0, -9), action = "Count the scales", object = "One of these doesn't match" },
	{ id = "wing", off = V3(-15, 0, 4), action = "Look along the wing", object = "The folded wing" },
	{ id = "scale", off = V3(14, 0, 8), action = "Ease the scale out", object = "A loose scale" },
}
local function count(hunt)
	local n = 0
	for _ in hunt.learned do n += 1 end
	return n
end
local function pay(M, hunt, done)
	local n = count(hunt)
	return { success = false, progress = if done then "study" else nil, materials = { ghostwood = if done then 2 else math.min(1, n), emberwood = if done then 2 else 0 }, best = if done then M:line("best_study") else nil }
end
-- the walk up is behind us: start at the cave, and leave a way back to the lantern
function Study.camp(M)
	local cave = M:marker("Cave")
	local seen = {}
	local function bring(p, i)
		seen[p] = true
		local side = ((i - 1) % 4 - 1.5) * 3
		M:warp(p, Kit.face(M:ground((cave * CFrame.new(side, 3, 0)).Position), cave.LookVector))
	end
	for i, p in M:players() do bring(p, i) end
	M:every(1, function() for i, p in M:players() do if not seen[p] then bring(p, i) end end end)
	M:prompt(CFrame.new(M:ground((cave * CFrame.new(5, 3, 6)).Position) + V3(0, 2.5, 0)), { action = "Go back down", object = "The path to the lantern", hold = 1.2, dist = 8 }, function(p) M:warp(p, M:marker("Exit") * CFrame.new(0, 0, -5)) end)
	return cave
end
function Study.play(M, hunt)
	local d, kind, K = M.data, hunt.type, M.data.K
	local learned = hunt.learned
	local cave = Study.camp(M)
	local lair = M:marker("Lair")
	local beast = M:actor("dragon", lair, { Look = { groups = { type = kind, wound = "plate" } }, Anim = "sleep" }, nil, "dragon")
	d.stir, d.wakes = 0.05, 0
	local awake, frozen, fooled = false, false, 0
	-- loose gold and old bones: every step there rings
	local loose = {}
	for i, o in { V3(-20, 0, -14), V3(21, 0, -20), V3(4, 0, -44), V3(-7, 0, -36) } do loose[i] = { at = M:ground((lair * CFrame.new(o)).Position + V3(0, 3, 0)), r = if kind == "pale" then 9 else 6 } end
	M:keep("dr_lair", { loose = loose, actor = beast, type = kind })
	M:goal("enter")
	M:toast("asleep", "info")
	local pile = Track.stones(M, function(at)
		if (at - lair.Position).Magnitude > 130 then return end
		if frozen then fooled = os.clock() elseif (at - lair.Position).Magnitude < 40 then d.stir += 0.14 end
	end)
	pile(M:ground((cave * CFrame.new(-6, 3, -6)).Position))
	for i = 1, 3, 2 do pile(M:marker("Rock" .. i).Position) end

	local function loud(p)
		local at = M:feet(p)
		local dist = ((at - lair.Position) * FLAT).Magnitude
		local n = M:noise(p)
		for _, l in loose do if ((at - l.at) * FLAT).Magnitude < l.r then n *= if kind == "pale" then 2 else 1.5 end end
		return n * Kit.clamp01(1.25 - dist / 85), dist
	end
	local quiet = 1 - d.mercy * 0.12
	M:every(0.1, function(dt)
		if awake then return end
		local worst, who = 0, nil
		for _, p in M:up() do
			local n = loud(p)
			if n > worst then worst, who = n, p end
		end
		d.stir = Kit.clamp01(d.stir + (math.max(0, worst - 0.26) * 0.42 * K.stir * quiet - 0.05) * dt)
		d.loudest = who
		d.now = worst
	end)
	M:every(0.25, function()
		if not awake then
			M:cue("dr_stir", { k = d.stir, n = d.now or 0, frozen = frozen })
			M:bars({ { label = "It's stirring", value = d.stir, max = 1, color = if d.stir > 0.6 then "#b0402c" else "#dcb884" } })
		end
	end)
	-- its breath: heat, sparks, or a cold sweep of listening
	M:spawn(function()
		while true do
			task.wait(M:rand(7, 9))
			if awake or frozen then continue end
			if kind == "cinder" then
				local dir = (lair.LookVector * FLAT + lair.RightVector * M:rand(-0.7, 0.7)).Unit
				local at = M:ground((lair * CFrame.new(0, 4, -24)).Position)
				M:cue("dr_breath", { actor = beast, type = kind, t = workspace:GetServerTimeNow() + 1.5, time = 0.9, small = true, dir = dir })
				Combat.slam({ at = at, dir = dir, len = 34, width = 8, shape = "line", time = 1.5, dmg = 11, noward = true, kind = "fire", color = K.color })
			elseif kind == "tempest" then
				for _ = 1, 2 do
					local l = M:pick(loose)
					local at = M:ground(l.at + V3(M:rand(-5, 5), 3, M:rand(-5, 5)))
					Combat.slam({ at = at, r = 5, time = 1.3, dmg = 11, noward = true, kind = "strike", color = K.color })
					M:cue("dr_strike", { at = at, t = workspace:GetServerTimeNow() + 1.3, small = true })
				end
			end
		end
	end)
	-- the four things to learn
	local hs = {}
	for i, s in Study.points do
		if learned[s.id] then continue end
		local at = M:ground((lair * CFrame.new(s.off)).Position + V3(0, 3, 0))
		hs[i] = M:prompt(CFrame.new(at + V3(0, 3, 0)), { action = s.action, object = s.object, hold = 2, dist = 8 }, function(p)
			if awake or learned[s.id] then return end
			if M:noise(p) > 0.3 then
				d.stir += 0.06
				M:toast("noisy_study", "info")
				return
			end
			learned[s.id] = true
			d.save()
			hs[i].enable(false)
			M:toast(if s.id == "throat" then kind .. "_throat" else "learn_" .. s.id, "good")
			M:cue("dr_sign", { id = s.id, at = at + V3(0, 3, 0), by = p.UserId })
			M:sound("ui_clue", at)
			d.stir += if s.id == "scale" then 0.22 else 0.08
		end)
	end
	M:keep("dr_points", { list = Study.points, cf = lair })
	local function enough() return learned.wound and count(hunt) >= 3 end

	-- a lid lifts: whoever moves is noticed
	local function closeCall()
		frozen = true
		local before = M.goalKey
		M:goal("freeze")
		M:toast("stirs", "bad")
		M:anim(beast, if kind == "pale" then "listen" else "idle")
		beast:SetAttribute("Mood", "calm")
		M:sound("dragon_growl", lair.Position)
		M:keep("dr_freeze", { t = workspace:GetServerTimeNow() + 1.1, time = 3.2 })
		local since = os.clock()
		task.wait(1.1)
		local t, caught = 0, false
		while t < 3.2 and d.stir < 1 do
			t += task.wait(0.1)
			for _, p in M:up() do
				local n, dist = loud(p)
				if n > 0.14 and dist < 95 and fooled < since then
					d.stir += 0.16 * K.stir * quiet * 0.8
					caught = true
				end
			end
		end
		M:keep("dr_freeze", nil)
		frozen = false
		if d.stir >= 1 then return end
		if fooled > since then
			M:toast("stone_fools", "good")
			d.stir *= 0.4
		elseif not caught then
			M:toast("settles", "good")
			d.stir *= 0.55
		end
		M:anim(beast, "sleep")
		beast:SetAttribute("Mood", nil)
		M:goal(before, { n = math.min(3, count(hunt)) })
	end
	local function wake()
		awake = true
		d.wakes += 1
		if d.loudest and d.loudest.Parent then M:award(d.loudest, M:line("award_loud")) end
		M:bars({})
		M:cue("dr_stir", { k = 0, n = 0, off = true })
		M:goal("run")
		M:toast(if d.wakes >= 2 then "woke_last" else "woke", "bad")
		M:anim(beast, "wake")
		M:cue("shake", { k = 0.5, time = 1.5 })
		M:sound("dragon_roar", lair.Position)
		task.wait(3.2)
		local t0 = os.clock()
		local mouth = (lair * CFrame.new(0, 0, -30)).Position
		while os.clock() - t0 < 22 do
			local p = M:nearest(mouth)
			if not p or (M:feet(p) - cave.Position).Magnitude < 46 then break end
			local dir = Kit.unit((M:feet(p) - mouth) * FLAT, lair.LookVector)
			beast:SetAttribute("Aim", M:pos(p))
			Actor.anim(beast, "breathe")
			M:cue("dr_breath", { actor = beast, type = kind, t = workspace:GetServerTimeNow() + 1.35, time = 2.2, dir = dir })
			M:sound(K.breath, mouth)
			Combat.slam({ at = M:ground(mouth), dir = dir, len = math.min(110, (M:feet(p) - mouth).Magnitude + 14), width = 9, shape = "line", time = 1.35, dmg = 18, push = 18, kind = "fire", color = K.color })
			task.wait(4.7)
		end
	end
	local nextCall = os.clock() + M:rand(16, 22)
	while not enough() do
		task.wait(0.1)
		local n = count(hunt)
		local near = false
		for _, p in M:up() do if ((M:pos(p) - lair.Position) * FLAT).Magnitude < 75 then near = true end end
		if not near then nextCall = math.max(nextCall, os.clock() + 7) end
		local g = if n >= 3 then "study_wound" elseif near or n > 0 then "study" else "enter"
		if M.goalKey ~= g or d.said ~= n then
			d.said = n
			M:goal(g, { n = n })
		end
		if d.stir >= 1 then
			wake()
			if d.wakes >= 2 then
				task.wait(2)
				return if enough() then Study.done(M, hunt) else pay(M, hunt, false)
			end
			M:anim(beast, "sleep")
			beast:SetAttribute("Mood", nil)
			M:toast("sleeps_again", "good")
			d.stir, awake = 0.25, false
			nextCall = os.clock() + 14
		elseif near and (os.clock() > nextCall or d.stir > 0.72) then
			closeCall()
			nextCall = os.clock() + M:rand(15, 24)
		end
	end
	return Study.done(M, hunt, cave, function() return d.stir >= 1 and not awake and wake() end)
end
function Study.done(M, hunt, cave, watch)
	hunt.stage = 3
	M.data.save()
	M:toast("need_" .. hunt.type, "good")
	M.prize = pay(M, hunt, true)
	if cave then
		M:goal("slip")
		local t = 0
		while t < 45 do
			t += task.wait(0.2)
			watch()
			local far = 0
			for _, p in M:up() do if ((M:pos(p) - cave.Position) * FLAT).Magnitude > 40 then far += 1 end end
			if far == 0 then break end
		end
	end
	task.wait(3)
	return M.prize
end
function Study.finish(M, hunt) return pay(M, hunt, false) end
return Study
