--!nonstrict
-- Dragon hunt, night 1: the burnt farm, six prints up the pass, two times wings overhead, the cave. Owner: dragon.
local Kit = require("./_kit")
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local Track = {}

local function pay(M, hunt, done)
	local n = 0
	for _ in hunt.signs do n += 1 end
	return { success = false, progress = if done then "track" else nil, materials = { emberwood = if done then 2 else 1, stormpine = if n >= 5 then 1 else 0, ghostwood = if done then 1 else 0 }, best = if done then M:line("best_track") else nil }
end
-- a stone is thrown: works in every night; heard(at) is told when it lands
function Track.stones(M, heard)
	local have, last = {}, {}
	local function tell(p) M:cueTo(p, "dr_stones", { n = have[p] or 0 }) end
	local function pile(at)
		return M:prompt(CFrame.new(at + V3(0, 1.5, 0)), { action = "Pocket some stones", object = "Good throwing stones", hold = 0.4, dist = 9 }, function(p)
			if (have[p] or 0) >= 3 then return end
			have[p] = 3
			tell(p)
			M:toast("took_stones", "info")
			M:sound("hit_stone", at, { vol = 0.4 })
		end)
	end
	M:on("stone", function(p, v)
		local t = os.clock()
		if (have[p] or 0) <= 0 or not M:isUp(p) or M:isHeld(p) or not Combat.finite(v.d) or v.d.Magnitude < 0.5 or t - (last[p] or -9) < 0.6 then return end
		last[p] = t
		have[p] -= 1
		tell(p)
		local from, vel, g = M:pos(p) + V3(0, 1.6, 0), v.d.Unit * 52 + V3(0, 9, 0), 62
		local pos, k = from, 0
		local floor = M:ground(from).Y
		while k < 3 do -- where it comes down
			k += 0.05
			local np = from + vel * k - V3(0, g * k * k / 2, 0)
			local wall = Combat.wallBetween(pos, np)
			if wall then pos = wall break end
			pos = np
			if vel.Y - g * k < 0 and k % 0.15 < 0.05 then floor = M:ground(pos, 14, 60).Y end
			if pos.Y <= floor then pos = V3(pos.X, floor, pos.Z) break end
		end
		M:cue("dr_stone", { from = from, v = vel, g = g, t0 = workspace:GetServerTimeNow(), time = k })
		task.delay(k, function()
			if M.over then return end
			M:sound("hit_stone", pos)
			M:fx("dust", CFrame.new(pos), { size = 0.5 })
			heard(pos, p)
		end)
	end)
	return pile, function(p, n) have[p] = n tell(p) end
end

function Track.play(M, hunt)
	local d, kind, K = M.data, hunt.type, M.data.K
	local signs = hunt.signs
	local function sign(id, key, at, p)
		if signs[id] then return false end
		signs[id] = true
		d.save()
		M:toast(key, "info")
		M:cue("dr_sign", { id = id, at = at, by = p and p.UserId })
		M:sound("ui_clue", at)
		return true
	end
	-- ── the farm ──
	local farm = M:marker("Farm")
	local pen = if M:has("Pen") then M:marker("Pen").Position else M:ground(farm.Position + V3(-26, 4, -10))
	local away = Kit.unit((pen - M:marker("Cave").Position) * FLAT) -- they face away from the mountain
	local flock, found = {}, 0
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local at = M:ground(pen + V3(math.cos(a) * 3.4, 4, math.sin(a) * 2.8) * (if i == 1 then 0.2 else 1))
		flock[i] = { a = M:actor("sheep", Kit.face(at, away + V3(M:rand(-0.3, 0.3), 0, M:rand(-0.3, 0.3))), { Look = { scale = if i == 1 then 1.12 else M:rand(0.85, 1) } }, nil, "sheep"), home = at, i = i }
	end
	local ewe = flock[1]
	M:keep("dr_flock", { list = { flock[1].a, flock[2].a, flock[3].a, flock[4].a, flock[5].a } })
	M:every(0.08, function(dt)
		for _, s in flock do
			local p, dist = M:nearest(s.a.Position)
			if p and dist < 15 and M:noise(p) > 0.55 and not s.calm and (s.run or 0) < os.clock() - 2 then
				s.run = os.clock()
				s.to = M:ground(pen + Kit.unit((s.a.Position - M:feet(p)) * FLAT, away) * M:rand(8, 14) + V3(0, 4, 0))
				if s == ewe and not s.told then
					s.told = true
					M:toast("bolt", "bad")
				end
			end
			if s.to then
				s.a:SetAttribute("Scared", true)
				if M:step(s.a, s.to, 12, dt, { turn = 9 }) < 1 then
					s.to = nil
					s.back = os.clock() + M:rand(2, 4)
				end
			elseif s.back and os.clock() > s.back and not s.calm then
				if M:step(s.a, s.home, 5, dt) < 0.6 then
					s.back = nil
					s.a:SetAttribute("Scared", nil)
				end
			elseif s.a:GetAttribute("Speed") ~= 0 then Actor.move(s.a, Kit.face(s.a.Position, away, away), 0) end
		end
	end)
	M:goal("farm", { n = 0 })
	M:toast("flock", "info")
	local prompts = {}
	local function clue(id, at, o, check)
		if signs[id] then found += 1 return end
		prompts[id] = M:prompt(at, o, function(p)
			if signs[id] or (check and not check(p)) then return end
			prompts[id].enable(false)
			if sign(id, kind .. "_" .. id, M:pos(p), p) then
				found += 1
				M:goal("farm", { n = found })
			end
		end)
	end
	local function spot(n, off) return CFrame.new((if M:has(n) then M:marker(n).Position else M:ground(farm.Position + off)) + V3(0, 2.5, 0)) end
	clue("ewe", ewe.a, { action = "Calm the old ewe", object = "She has seen it", hold = 1.2, dist = 8 }, function(p)
		if M:noise(p) > 0.4 or ewe.to then
			ewe.run, ewe.to = os.clock(), M:ground(pen - away * 0 + V3(M:rand(-10, 10), 4, M:rand(-10, 10)))
			return false
		end
		ewe.calm = true
		M:sound("cat_purr", ewe.a.Position, { pitch = 0.6, vol = 0.4 })
		return true
	end)
	clue("cart", spot("Cart", V3(-16, 4, 6)), { action = "Look over the cart", object = "What's left of it", hold = 0.6, dist = 10 })
	clue("trough", spot("Trough", V3(14, 4, -8)), { action = "Look in the trough", object = "Pump and trough", hold = 0.6, dist = 10 })
	M:waitFor(function() return found >= 3 end, 80)
	for _, h in prompts do h.destroy() end

	-- ── wings overhead: each kind hunts by something else ──
	local flown = 0
	local function overhead(from, to)
		flown += 1
		M:goal(M.goalKey, { n = d.at or 0 })
		M:toast("wings", "bad")
		M:sound("dragon_wing", to, { vol = 1 })
		local up = V3(0, 58, 0)
		local a, b = to + (to - from).Unit * 190 + up * 1.4, from - (to - from).Unit * 150 + up * 1.2
		local len, speed, t = (b - a).Magnitude, 46, 0
		local beast = M:actor("dragon", CFrame.lookAt(a, b), { Look = { groups = { type = kind, wound = "plate" } }, Anim = "glide", Flying = true }, nil, "dragon")
		M:cue("dr_over", { time = len / speed, type = kind })
		local seen, nextT, moved = 0, 2.2, {}
		while t < len / speed do
			local dt = task.wait(0.05)
			t += dt
			local k = t * speed / len
			Actor.move(beast, CFrame.lookAt(a:Lerp(b, k) - V3(0, math.sin(k * math.pi) * 26, 0), b), speed)
			if t > nextT and k < 0.8 then
				nextT += if kind == "tempest" then 1.25 else 0.4
				for _, p in M:up() do
					local bad = if kind == "cinder" then M:speed(p) > 2.5 elseif kind == "tempest" then true else M:noise(p) > 0.42
					if bad and (moved[p] or -9) < t - 2.4 or (kind == "tempest") then
						moved[p] = t
						local at = M:ground(M:feet(p))
						if kind ~= "tempest" or seen == 0 then M:toast(kind .. "_seen", "bad") end
						if kind ~= "tempest" then seen += 1 else seen = math.max(seen, 1) end
						if kind == "cinder" then
							Combat.slam({ at = at - Kit.unit((b - a) * FLAT) * 16, dir = b - a, len = 32, width = 7, shape = "line", time = 1.35, dmg = 15, noward = true, kind = "fire", color = K.color })
						elseif kind == "tempest" then
							Combat.slam({ at = at, r = 5, time = 1.15, dmg = 13, kind = "strike", color = K.color, onHit = function() d.zapped = true end })
							M:cue("dr_strike", { at = at, t = workspace:GetServerTimeNow() + 1.15 })
						else
							Combat.slam({ at = at, r = 7, time = 1.4, dmg = 16, push = 24, kind = "swoop", color = K.color })
						end
					end
				end
			end
		end
		beast:Destroy()
		if (kind == "tempest" and not d.zapped) or (kind ~= "tempest" and seen == 0) then M:toast(kind .. "_missed", "good") end
		d.zapped = nil
	end

	-- ── six prints ──
	local tracks = M:markers("Track", 6)
	local cave = M:marker("Cave")
	M:keep("dr_prints", { list = tracks, type = kind })
	for i, cf in tracks do
		local id = "print" .. i
		if signs[id] then continue end
		d.at = i - 1
		M:goal("track", { n = i - 1 })
		M:keep("dr_next", { i = i, at = cf.Position })
		local got = false
		local h = M:prompt(CFrame.new(cf.Position + V3(0, 1.5, 0)), { action = "Kneel and look", object = "A very large footprint", hold = 0.9, dist = 9 }, function(p)
			if got then return end
			got = true
			local key = kind .. "_" .. id
			if M:line(key) == "" then key = id end
			sign(id, key, cf.Position, p)
		end)
		M:waitFor(function() return got end, 95)
		h.destroy()
		if not got then -- nobody looked; the way is still the way
			signs[id] = signs[id] or false
			if M:waitFor(function() return got end, 0.1) then break end
		end
		if i == 2 or i == 4 then
			task.wait(3)
			overhead(M:marker("Track1").Position, cave.Position)
		end
	end
	for k, v in signs do if v == false then signs[k] = nil end end
	M:keep("dr_next", { i = 7, at = cave.Position })
	-- ── the cave ──
	M:goal("cave")
	local lair = M:marker("Lair")
	M:actor("dragon", lair, { Look = { groups = { type = kind, wound = "plate" } }, Anim = "sleep" }, nil, "dragon")
	local out = if M:has("Look") then M:marker("Look").Position else M:ground(cave.Position + V3(0, 4, -56))
	if not M:waitFor(function()
		local p, dist = M:nearest(out)
		return p and dist < 13
	end, 150) then return pay(M, hunt, false) end
	M:sound("dragon_growl", lair.Position, { pitch = 0.7 })
	M:cue("look", { at = lair.Position + V3(0, 12, 0), time = 2.2 })
	M:toast("tracked", "good")
	hunt.stage = 2
	d.save()
	M.prize = pay(M, hunt, true)
	task.wait(4)
	M:home(45)
	return M.prize
end
function Track.finish(M, hunt) return pay(M, hunt, false) end
return Track
