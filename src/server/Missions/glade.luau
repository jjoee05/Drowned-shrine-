--!nonstrict
-- 4 THE UNICORN. Owner: night. One sentence: lay a trail of light with your wand, and lead the unicorn round to where the moon is on the water, without frightening it. (talk/night.md)
-- One button: press at the ground, a light lies there, and it comes to see. Press at a wire in the grass and the wire snaps. Run, or bang about close by, and it looks up: stand still, or it's off.
-- The one night on which the gentlest wand is the best. No bars, no copying steps, no poachers to fight, no second unicorn.
-- Cues: un_begin {actor, pool} · un_light {id, at, color, till, dir, float} · un_off {id, eaten} · un_wary {t} · un_calm · un_bolt · un_wire {id, at, shown | snapped | caught}(keep per wire) · un_water {at}(keep) · un_come {k} · un_gift      and pt_* (Missions/_point)
local Http = game:GetService("HttpService")
local Kit = require("./_kit")
local Point = require("./_point")
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = { walk = 6.2, life = 13, draw = 27, grace = 1.1, near = 7.5, loud = 24, wires = 10, edge = 25, pull = 24, bored = 130 }
local function reward(M)
	local d = M.data
	if not d.given then return { success = false, materials = { moonwater = if d.phase == "water" then 1 else 0 } } end
	local clean = (d.frights or 0) == 0
	return { success = true, materials = { unicorn_given = if clean then 2 else 1, moonwater = 2 }, best = M:line(if clean then "best_two" else "best_one") }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local pool = M:marker("Pool").Position
	-- round the pool, one way or the other, to the far shore
	local way = {}
	for i, n in M:pick({ { "Forage1", "Hide2", "Unicorn6", "Unicorn7", "Unicorn8" }, { "Forage2", "Hide1", "Unicorn3", "Unicorn2", "Unicorn1" } }) do way[i] = M:marker(n).Position end
	local start, goalAt = way[1], way[#way]
	local moon = M:ground(pool + Kit.unit((goalAt - pool) * FLAT) * ((goalAt - pool) * FLAT).Magnitude * 0.8 + V3(0, 6, 0))
	d.way = way
	local arrive = M:marker("Arrive1").Position
	local uni = M:actor("unicorn", Kit.face(M:ground(start), arrive - start), { Anim = "graze", Trust = 0.2 }, nil, "unicorn")
	d.uni, d.phase, d.frights, d.lights, d.wires, d.eaten = uni, "lead", 0, {}, {}, 0
	M:keep("un_begin", { actor = uni, pool = pool, moon = moon })
	local function here() return uni.Position end
	local function trust(k) uni:SetAttribute("Trust", math.clamp((uni:GetAttribute("Trust") or 0) + k, 0, 1)) end

	-- ── wires in the grass, on the way it will want to go ──
	local acc, len = {}, 0
	for i = 1, #way - 1 do
		acc[i] = len
		len += ((way[i + 1] - way[i]) * FLAT).Magnitude
	end
	for i = 1, TUNE.wires do
		local at, dir = (0.09 + 0.8 * (i - 0.5) / TUNE.wires) * len, nil
		for j = #way - 1, 1, -1 do
			if at >= acc[j] then
				dir = Kit.unit((way[j + 1] - way[j]) * FLAT)
				at = way[j] + dir * (at - acc[j])
				break
			end
		end
		local off = if i % 3 == 2 then M:rand(-0.8, 0.8) else M:rand(2.5, 8) * (if i % 2 == 0 then 1 else -1)
		d.wires[i] = { id = "w" .. i, at = M:ground(at + V3(-dir.Z, 0, dir.X) * off + V3(0, 6, 0)), live = true }
	end
	local P
	local function wire(w, how)
		M:keep("un_wire" .. w.id, nil)
		M:cue("un_wire", { id = w.id, at = w.at, how = how })
	end
	local count = 0
	local function putLight(p, at, pr, dir, child)
		for id, l in d.lights do if l.by == p then
			d.lights[id] = nil
			M:cue("un_off", { id = id })
		end end
		count += 1
		local id = "f" .. count
		local now = workspace:GetServerTimeNow()
		local l = { id = id, at = at, from = at, by = p, t0 = now, till = now + TUNE.life * (if pr.trick == "burn" then 2.4 else 1), draw = (TUNE.draw + 13 * pr.steady + 4 * pr.force) * (1 + 0.1 * easy), dir = dir, float = if pr.trick == "light" and not child then 11 else 0, hop = pr.trick == "jump" and not child, pr = pr }
		d.lights[id] = l
		M:cue("un_light", { id = id, at = at, color = pr.color, t0 = now, till = l.till, dir = dir, float = l.float })
		if pr.trick == "deep" then for _, w in d.wires do if w.live and (w.at - at).Magnitude < 26 then wire(w, "shown") end end end
		return l
	end
	local wary = nil -- {t, from} it has heard something, and is making up its mind
	local bolt
	local function alarm(from, sure)
		if d.phase ~= "lead" or d.bolting or d.snare then return end
		if sure then bolt(from) return end
		if wary then return end
		wary = { t = os.clock(), from = from }
		M:anim(uni, "alert")
		uni:SetAttribute("LookAt", from + V3(0, 3, 0))
		M:sound("unicorn_snort", here())
		M:cue("un_wary", { time = TUNE.grace + 0.3 * easy })
	end
	function bolt(from)
		wary = nil
		d.bolting = true
		d.frights += 1
		trust(-0.3)
		Kit.Actor.anim(uni, "startle")
		M:sound("unicorn_neigh", here())
		M:cue("un_bolt", { from = from })
		if d.frights <= 2 then M:toast("bolt" .. d.frights, "bad") end
		for id in d.lights do M:cue("un_off", { id = id }) end
		table.clear(d.lights)
		M:spawn(function()
			task.wait(0.5)
			local away = Kit.unit((here() - from) * FLAT)
			local goal = here() + away * (24 - 4 * easy)
			local c = (goal - pool) * FLAT
			if c.Magnitude > 92 then goal = pool + c.Unit * 88 elseif c.Magnitude < 34 then goal = pool + Kit.unit(c, away) * 38 end -- not into the water, not into the trees
			M:anim(uni, "bolt")
			local t0 = os.clock()
			while os.clock() - t0 < 3 do
				local dt = task.wait(0.05)
				if M:step(uni, goal, 24, dt, { turn = 9 }) < 1.5 then break end
			end
			M:anim(uni, "alert")
			task.wait(1.4)
			d.bolting = false
			M:anim(uni, "graze")
		end)
	end
	P = Point.new(M, { reach = 60, hit = function(p, t, pr)
		if t.kind == "hair" then
			if P.by[t.id] then return nil end
			d.took = (d.took or 0) + 1
			return P.lift(p, t.id) and { gift = true } or nil
		end
		local w = t.wire and d.wires[t.wire]
		if not w or not w.live then return nil end
		w.need = (w.need or 1.9) - (0.7 + 1.3 * pr.force)
		if w.need > 0 then return { left = w.need } end
		w.live = false
		P.drop(w.id)
		wire(w, "snapped")
		M:sound("rope_snap", w.at)
		d.cut = (d.cut or 0) + 1
		if d.snare == w then
			d.snare = nil
			d.freed = p
			M:toast("freed", "good")
			uni:SetAttribute("Look", Http:JSONEncode({ groups = {} }))
			Kit.Actor.anim(uni, "rise")
			trust(0.35)
			d.pause = os.clock() + 1.9
			M:goal("lead")
		elseif (w.at - here()).Magnitude < 7 then alarm(w.at) end
		return { snap = true }
	end, ground = function(p, at, pr, seq)
		if d.phase ~= "lead" then return nil end
		at = M:ground(at + V3(0, 2, 0), 6, 30)
		local dir = Kit.unit((at - M:feet(p)) * FLAT)
		if pr.stray > 0 then -- it wanders off a bit, and settles where it likes
			local a = math.sin(seq * 12.9) * math.pi
			at = M:ground(at + V3(math.cos(a), 0, math.sin(a)) * pr.stray * 16 + V3(0, 3, 0), 6, 30)
		end
		local l = putLight(p, at, pr, dir)
		d.placed = (d.placed or 0) + 1
		local bang = if pr.wide > 0 or pr.trick == "shake" then 9 elseif pr.neat then 3 else 4.5
		if (at - here()).Magnitude < bang then alarm(at, pr.wide > 0.5 and pr.steady < 0.3 and (at - here()).Magnitude < 5) end
		return { light = l.id }
	end })
	d.P = P
	for i, w in d.wires do P.put(w.id, { at = w.at, up = 0.5, r = 0.9, kind = "wire", wire = i, reach = 46 }) wire(w, nil) end
	P.spares(CFrame.new(M:ground(M:marker("Exit").Position + V3(-3, 3, 0)) + V3(0, 3, 0)))
	M:goal("lead")
	M:sound("unicorn_chime", start)

	-- ── what it thinks ──
	local hoof = 0
	local function walk(goal, speed, dt)
		local left = M:step(uni, goal, speed, dt, { turn = 4 })
		M:anim(uni, "walk")
		hoof += speed * dt
		if hoof > 4.4 then
			hoof = 0
			M:sound("hoof", here(), { vol = 0.5 })
		end
		return left
	end
	local t0, seen = os.clock(), -9
	while d.phase == "lead" do
		local dt = task.wait(0.1)
		local now, st = os.clock(), workspace:GetServerTimeNow()
		if (d.placed or 0) == 0 and now - t0 > TUNE.bored then -- nobody has anything to show it
			M:anim(uni, "walk")
			M:goal("leave")
			for _ = 1, 60 do M:step(uni, start + Kit.unit((start - pool) * FLAT) * 60, 9, task.wait(0.1)) end
			M.prize = reward(M)
			return M.prize
		end
		for id, l in d.lights do
			if l.float > 0 then l.at = M:ground(l.from + l.dir * l.float * math.min(1, (st - l.t0) / 5) + V3(0, 4, 0), 6, 30) end
			if st > l.till then
				d.lights[id] = nil
				M:cue("un_off", { id = id })
			end
		end
		if d.bolting then continue end
		-- caught by the leg
		if d.snare then
			if now - d.snareT > 26 then -- it tears itself loose
				local w = d.snare
				w.live, d.snare = false, nil
				P.drop(w.id)
				wire(w, "snapped")
				uni:SetAttribute("Look", Http:JSONEncode({ groups = {} }))
				M:goal("lead")
				bolt(here() + V3(1, 0, 0))
			end
			continue
		end
		-- who is making that noise?
		local loudest = nil
		for _, p in M:up() do
			local dist = ((M:feet(p) - here()) * FLAT).Magnitude
			local n = M:noise(p)
			if dist < TUNE.loud - 3 * easy and n > 0.6 or dist < TUNE.near and n > 0.3 or dist < 3.5 and n > 0.12 then loudest = p end
		end
		if wary then
			if now - wary.t > TUNE.grace + 0.3 * easy then
				if loudest then bolt(M:feet(loudest)) else
					wary = nil
					M:cue("un_calm", {})
					M:anim(uni, "graze")
					d.pause = now + 0.5
				end
			end
			continue
		end
		if loudest then
			alarm(M:feet(loudest))
			continue
		end
		if now < (d.pause or 0) then continue end
		-- a light!
		local best, bd = nil, math.huge
		for _, l in d.lights do
			local dist = ((l.at - here()) * FLAT).Magnitude
			if dist < l.draw and dist < bd and ((l.at - pool) * V3(0.74, 0, 1)).Magnitude > 20 then best, bd = l, dist end -- not into the dark water
		end
		if best then
			seen = now
			uni:SetAttribute("LookAt", best.at + V3(0, 1, 0))
			local before = here()
			if bd > 2.6 then walk(best.at, TUNE.walk * (1 + 0.5 * (uni:GetAttribute("Trust") or 0)), dt) else
				d.lights[best.id] = nil
				d.eaten += 1
				trust(0.12)
				M:cue("un_off", { id = best.id, eaten = true })
				M:sound("unicorn_chime", here(), { pitch = 0.9 + 0.05 * math.min(8, d.eaten) })
				M:anim(uni, "approach")
				d.pause = now + 0.7
				if best.hop then putLight(best.by, M:ground(best.at + best.dir * 10 + V3(0, 4, 0), 6, 30), best.pr, best.dir, true) end
			end
			for _, w in d.wires do -- wire. It never sees it
				if w.live and ((w.at - here()) * FLAT).Magnitude < 1.7 and (here() - before).Magnitude > 0.05 then
					d.snare, d.snareT = w, now
					d.snared = (d.snared or 0) + 1
					d.frights += 1
					trust(-0.2)
					uni:SetAttribute("Look", Http:JSONEncode({ groups = { hurt = "on" } }))
					Kit.Actor.anim(uni, "snared")
					M:sound("unicorn_neigh", here(), { pitch = 1.15 })
					w.need = 2.4
					P.set(w.id, { r = 2.6, up = 1.2, reach = 60 })
					wire(w, "caught")
					M:goal("free")
					break
				end
			end
		else
			M:anim(uni, if now - seen > 2.5 then "graze" else "idle")
		end
		if ((here() - moon) * FLAT).Magnitude < 12 then d.phase = "water" end
	end

	-- ── the water ──
	for id in d.lights do M:cue("un_off", { id = id, eaten = true }) end
	for _, w in d.wires do if w.live then P.drop(w.id) wire(w, "snapped") end end
	local edge = moon
	M:anim(uni, "walk")
	for _ = 1, 40 do if M:step(uni, edge, 7, task.wait(0.1), { turn = 5 }) < 1 then break end end
	M:anim(uni, "graze")
	uni:SetAttribute("Glow", 1.2)
	M:keep("un_water", { at = edge, pool = pool })
	M:sound("unicorn_chime", edge, { pitch = 0.6 })
	M:sound("splash", edge, { vol = 0.4 })
	M:goal("still")
	task.wait(3)
	-- it comes to you. Only while nobody stirs
	local k, w0 = 0, os.clock()
	while true do
		local dt = task.wait(0.1)
		local p, dist = M:nearest(here())
		if not p then continue end
		uni:SetAttribute("LookAt", M:pos(p) + V3(0, 1, 0))
		local stir = false
		for _, q in M:up() do if ((M:feet(q) - here()) * FLAT).Magnitude < 45 and M:noise(q) > 0.14 then stir = true end end
		if dist > 34 then
			M:anim(uni, "idle") -- come nearer, then
			if dist > 60 and os.clock() - w0 > 40 then break end
		elseif stir then M:anim(uni, "idle") else
			local flat = ((M:feet(p) - here()) * FLAT).Magnitude
			if flat > 4.6 then
				M:step(uni, M:feet(p), 4.6 + easy, dt, { turn = 3 })
				M:anim(uni, "approach")
			else k += dt end
		end
		if k > 0.6 then
			d.friend = p
			break
		end
		if os.clock() - w0 > 90 then break end
	end
	d.given = true
	M:ally("unicorn", "kind")
	M.prize = reward(M)
	Kit.Actor.anim(uni, "touch")
	M:cue("un_gift", { at = here() })
	M:toast(if d.frights == 0 then "given_two" else "given", "good")
	local n = if d.frights == 0 then 2 else 1
	local look = Kit.unit(uni.CFrame.LookVector * FLAT)
	for i = 1, n do
		local cf = CFrame.lookAt(here() + look * 2.2 + V3(0, 5.2 + i * 0.7, 0), here() + look * 9 + V3(0, 5, 0))
		local a = M:actor("core_hair", cf, { Look = { scale = 1.6 } }, nil, "hair" .. i)
		P.put("h" .. i, { actor = a, r = 1.6, kind = "hair", reach = 70 })
	end
	M:goal("take")
	M:waitFor(function() return (d.took or 0) >= n end, 14)
	task.wait(1.2)
	if d.frights == 0 and M:up()[1] then M:award(M:up()[1], M:line("award_soft")) end
	if d.freed and d.freed.Parent then M:award(d.freed, M:line("award_wire")) end
	Kit.Actor.anim(uni, "rear")
	M:sound("unicorn_neigh", here(), { pitch = 1.1 })
	task.wait(2.2)
	M:anim(uni, "bolt")
	M:spawn(function()
		local out = Kit.unit((here() - pool) * FLAT) * 60 + here()
		while true do if M:step(uni, out, 26, task.wait(0.05), { turn = 6 }) < 2 then return end end
	end)
	task.wait(1.5)
	P.dawn(pool + V3(0, 2, 0), if d.frights == 0 then "home_two" else "home")
	return M.prize
end
Kit.Lines.text.glade = {
	goals = {
		lead = "Lead it to the moonlight. It follows the lights you put down",
		free = "It's caught! Snap the wire",
		still = "Stand quite still. Let it come to you",
		take = "It's leaving you something",
		leave = "Back to the lantern",
	},
	bolt1 = "Too loud. When it looks up, stand still.",
	bolt2 = "Off again. It's quick, for something that's mostly legs.",
	freed = "It looks at the wire, and then it looks at you.",
	given = "It puts its nose in your hand. When it lifts it, there's a hair across your palm.",
	given_two = "It puts its nose in your hand, and breathes out. Two hairs. It must like you.",
	home = "The water keeps the light for a while after it's gone.",
	home_two = "It walks you halfway to the lantern. Nobody at home will believe the second half.",
	best_two = "Never once frightened it", best_one = "It let you come close",
	award_soft = "Softest Feet In Crookwick", award_wire = "Cut The Wire",
}
return Kit.mission({ id = "glade", area = "Area_glade", minutes = 6, combat = false, play = play, finish = reward })
