--!nonstrict
-- THE QUIET FORAGE: any area. Fill the bag, find small things, stand still for the wildlife, and one odd thing a visit: look, doubt, check, decide. Nothing here can hurt you.  Owner: missions.
-- The odd thing is honest about four times in nine. flags.oddNote = { id, wrong = was it wrong, right = did you judge it right, day }; a wrong thing left alone comes back to the lantern with you: flags.followed = day.
-- Also the commission night (ctx.want): one of the spots then holds what the order needs.
-- Cues: fo_begin fo_pick fo_find fo_odd {id, wrong, actor, at, extra} fo_odd_gone fo_animal       Night decides when it is over (dawn, or the lantern): most evenings end in finish().
local Kit = require("./_kit")
local Eyes = require("./_wood_eyes")
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Balance)
local Items = require(Shared.Items)
local Road = require(Shared.Road)
local W = require("./_forage_words")
local Actor = Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
-- how a material looks lying about, and what you do about it
local LIES = {
	twig = { "branch_real", 0.6, "Gather twigs", "A thicket" }, ash = { "log_real", 0.45, "Take a length", "Fallen ash" }, oak = { "log_real", 0.6, "Take a length", "Windfall oak" }, birch = { "log_real", 0.42, "Take a length", "Peeling birch" },
	willow = { "reeds_real", 0.7, "Cut a bundle", "Willow shoots" }, yew = { "log_real", 0.4, "Take a length", "A yew limb" }, stormpine = { "log_real", 0.55, "Take a length", "Struck pine" }, emberwood = { "log_real", 0.5, "Take a length", "Charred, and not sorry" },
	ghostwood = { "log_real", 0.4, "Feel for it", "Something pale" }, heartwood = { "stump_real", 0.6, "Take a warm piece", "A stump, still warm" }, feather = { "still_feather", 0.9, "Pick up a feather", "Under a roost" }, resin = { "stump_real", 0.7, "Scrape some resin", "A weeping stump" },
	whisker = { "nest", 0.32, "Look in the nest", "Something bristly" }, serpent = { "nest", 0.32, "Look in the nest", "Something that never dries" }, unicorn_taken = { "nest", 0.32, "Look in the nest", "A long pale hair" },
	dragon_cinder = { "nest", 0.32, "Look in the nest", "Something hot" }, dragon_tempest = { "nest", 0.32, "Look in the nest", "Something that crackles" }, dragon_pale = { "nest", 0.32, "Look in the nest", "Something colourless" },
	moonwater = { "lily_pads", 0.8, "Dip the bottle", "The moon, in a puddle" }, brass = { "real_bucket", 0.9, "Sort through it", "Somebody's old bucket" }, rope = { "real_rope", 1.4, "Coil it up", "A good length of rope" },
}
Kit.Lines.text.forage = W.lines

local function reward(M)
	local d = M.data
	local mats = {}
	if d.judged == true then mats.resin = 1 mats[if d.wrong then "moonwater" else "feather"] = 1 end
	return { success = (d.n or 0) > 0 or d.judged == true, materials = mats, best = if d.judged and d.wrong then M:line("best_odd") elseif (d.n or 0) >= 6 then M:line("best_bag") else nil }
end
local function play(M)
	local d = M.data
	d.n = 0
	local area = M.ctx.map and M.ctx.map.Name or "Area_oak"
	local low, high = {}, M:marker("Arrive1").Position.Y + 62 -- a quiet evening does not go up a cliff
	for _, m in M:markers("Forage", 8) do if m.Position.Y < high then table.insert(low, m) end end
	if #low == 0 then low[1] = M:marker("Arrive1") end
	local n0 = #low
	while #low < 8 do -- the ground between
		local a, b = low[#low % n0 + 1].Position, M:marker("Arrive1").Position
		table.insert(low, CFrame.new(M:ground(a:Lerp(b, M:rand(0.15, 0.7)) + V3(M:rand(-9, 9), 5, M:rand(-9, 9)))))
	end
	local spots = M:shuffle(low)
	do -- the first thing lies where one cannot miss it: a few steps in, on the way one is looking (2 Jan: one came out into an empty wood)
		local door = M:marker("Arrive1")
		local v = (door.LookVector * FLAT).Unit
		local side = if M:rand() < 0.5 then 4 else -4
		if M:has("Cart") then side = if ((M:marker("Cart").Position - door.Position) * FLAT):Dot(V3(-v.Z, 0, v.X)) > 0 then -4 else 4 end -- beside the cart, not behind it
		for _, far in { 17, 11, 7 } do -- (not over an edge, and not in the water)
			local g = M:ground(door.Position + v * far + V3(-v.Z, 0, v.X) * side + V3(0, 6, 0), 20, 40)
			if math.abs(g.Y - door.Position.Y) < 3 then spots[1] = CFrame.new(g) break end
		end
	end
	local list = Balance.forage[area] or Balance.forage.Area_oak
	local S = require("../State").data
	local function roll() return Road.pick(list, S.flags.road, S.stage, M:rand()) end -- what our road grows, more often
	local arrive = M:marker("Arrive1").Position
	local home = M:marker("Exit").Position
	M:goal("find")
	M:keep("fo_begin", { area = area, wind = Kit.unit(V3(M:rand(-1, 1), 0, M:rand(-1, 1))) })

	-- ── what lies about: five or six patches, each good for two or three ──
	local open = 0
	local pickSaid = 0
	local total = 0
	local function count() M:bars({ { label = "Gathered", value = d.n, max = total, color = "#c9a25a" } }) end -- how much there is, and how much of it one has
	local function patch(cf, mat, times)
		local look = LIES[mat] or LIES.twig
		local at = M:ground(cf.Position)
		local a = M:actor(look[1], CFrame.new(at) * CFrame.Angles(0, M:rand(0, 6.28), 0), { Look = { scale = look[2] } }, nil, "patch")
		open += 1
		local left = times
		total += times
		local h
		h = M:prompt(CFrame.new(at + V3(0, 2, 0)), { action = look[3], object = look[4], hold = 0.7, dist = 9 }, function(p)
			if left <= 0 or h.busy then return end
			if not M:give(mat, 1, p) then return end -- the bag says so itself
			left -= 1
			d.n += 1
			M:cue("fo_pick", { at = at + V3(0, 1, 0), actor = a, left = left })
			M:sound("step_grass", at, { pitch = 1.2 })
			pickSaid += 1
			if pickSaid == 3 then M:toast("odd_hint", "info") elseif pickSaid % 4 == 1 then M:toast("pick", "info") end
			count()
			if left <= 0 then
				h.destroy()
				open -= 1
				M:wait(0.5)
				if look[1] ~= "stump_real" then a:Destroy() end
			end
			if d.n == 5 then M:goal("more") end
		end)
	end
	local want = M.ctx.want
	if want and not (Items.materials[want] and want ~= "none") then want = nil end
	for i = 1, 5 do patch(spots[i], if want and i == 1 then want else roll(), if want and i == 1 then 1 else M:int(2, 3)) end

	count()

	-- ── two small discoveries ──
	local finds = M:shuffle(W.finds)
	for i = 1, 2 do
		local f, base = finds[i], spots[5 + i]
		local at = M:ground(base.Position)
		M:actor(f.model, CFrame.new(at) * CFrame.Angles(0, M:rand(0, 6.28), 0), { Look = { scale = f.scale } }, nil, "find")
		M:prompt(CFrame.new(at + V3(0, 2, 0)), { action = f.action, object = f.object, hold = 0.4, dist = 8, once = true }, function(p)
			d.found = (d.found or 0) + 1
			M.ctx.toast(f.text, "info")
			M:cue("fo_find", { at = at + V3(0, 1, 0) })
			M:sound("paper", at)
			if f.mat then
				M:wait(1.2)
				M:give(f.mat, 1, p)
			end
		end)
	end

	-- ── wildlife: come near quietly, stand still, and it comes to you ──
	local function animal(kind, cf)
		local at = M:ground(cf.Position + V3(M:rand(-9, 9), 4, M:rand(-9, 9)))
		local a = M:actor(kind, CFrame.new(at) * CFrame.Angles(0, M:rand(0, 6.28), 0), { Look = { scale = 1.15 } }, nil, kind)
		M:cue("fo_animal", { actor = a, kind = kind })
		M:keep("fo_animal_" .. kind, { actor = a, kind = kind })
		local calm, state, wander, next = 0, "about", at, 0
		M:every(0.1, function(dt)
			if not a.Parent then return false end
			local p, pd = M:nearest(a.Position)
			if state == "gone" then
				return false
			elseif state == "given" then
				if M:step(a, wander, 5, dt) < 0.5 then
					M:cue("fo_animal_off", { actor = a, kind = kind })
					M:wait(1.5)
					a:Destroy()
					state = "gone"
					return false
				end
				return true
			end
			if p and pd < 16 and M:speed(p) > 7.5 and state ~= "near" or p and pd < 7 and M:speed(p) > 4 then
				state = "gone"
				M:toast(kind .. "_gone", "info")
				M:sound(kind, a.Position)
				a:SetAttribute("Flee", true)
				M:cue("fo_animal_off", { actor = a, kind = kind, from = M:pos(p) })
				M:wait(1.8)
				a:Destroy()
				return false
			end
			if p and pd < 17 and M:speed(p) < 0.6 then calm += dt else calm = math.max(0, calm - dt * 0.5) end
			if calm > 2.2 and p then
				if state ~= "near" then
					state = "near"
					M:toast(kind .. "_near", "info")
				end
				a:SetAttribute("LookAt", M:pos(p) + V3(0, 1.5, 0))
				if pd > 3.6 then M:step(a, M:feet(p), 2.4, dt) elseif calm > 5 then
					state = "given"
					d.friend = (d.friend or 0) + 1
					M:toast(kind .. "_gift", "good")
					M:sound("coin", a.Position, { vol = 0.5 })
					M:give(if kind == "crow" then "brass" else "feather", 1, p)
					if kind == "crow" then M:award(p, M:line("award_still")) end
					wander = M:ground(a.Position + Kit.unit((a.Position - M:feet(p)) * FLAT) * 18 + V3(0, 4, 0))
				end
				return true
			end
			if state == "near" then state = "about" end
			next -= dt
			if next < 0 then
				next = M:rand(2, 5)
				wander = M:ground(at + V3(M:rand(-6, 6), 4, M:rand(-6, 6)))
			end
			M:step(a, wander, 2.2, dt)
			return true
		end)
	end
	animal("crow", spots[M:int(1, 4)])
	animal("rat", spots[M:int(5, 7)])

	-- ── the odd thing ──
	local seen = table.clone(M.flags.oddSeen or {})
	local pool = {}
	for _, o in W.odd do if not table.find(seen, o.id) then table.insert(pool, o) end end
	if #pool == 0 then
		seen = {}
		pool = W.odd
	end
	local o = M:pick(pool)
	table.insert(seen, o.id)
	M:flag("oddSeen", seen)
	local wrong = M:rand() < 0.56
	d.odd, d.wrong = o, wrong
	local oat = M:ground(spots[8].Position)
	local face = Kit.face(oat, arrive - oat)
	local attrs: any = { Look = { scale = o.scale }, OddId = o.id }
	if o.id == "coach" then
		attrs.Look = { groups = { body = "tall", outfit = "coat", cloak = "long", head = "long", nose = "button", hair = "short", beard = "none", hat = "wide", extra = "satchel" }, colors = { outfit = "#4a4f57", cloak = "#3a3f47", hat = "#33373e" } }
		attrs.Tells = "StillChest" -- both hold their breath: one of them will have to let it go
	elseif o.id == "lantern" then
		attrs.Look = { groups = { body = "stout", outfit = "coat", cloak = "short", head = "square", nose = "big", hair = "short", beard = "short", hat = "cap", extra = "none" }, colors = { outfit = "#574734", cloak = "#3f4630", hat = "#33291d" } }
		attrs.Holding = "lantern_hand"
	elseif o.id == "cat" then attrs.Anim = "sit" end
	local thing = M:actor(o.model, face, attrs, nil, "odd")
	local extra: any = nil
	if o.id == "boots" then extra = M:actor("shoe", face * CFrame.new(1.1, 0, 0.1), { Look = { scale = o.scale } }) end
	d.thing = thing
	M:keep("fo_odd", { id = o.id, wrong = wrong, actor = thing, at = oat, face = face.LookVector, extra = extra })
	local shown = 0 -- how the thing behaves while nobody is asking it anything
	local late = {}
	M:every(0.1, function(dt)
		if not thing.Parent or d.over then return false end
		local p, pd = M:nearest(thing.Position)
		if not p then return true end
		if o.id == "scarecrow" then
			if wrong then
				if not Eyes.anyone(M, thing.Position, 1.6, 7, 90) and pd < 70 then Actor.move(thing, Kit.face(thing.Position, M:feet(p) - thing.Position), 0) end
			else -- the wind has it: it turns whether you watch or not
				shown += dt
				Actor.move(thing, face * CFrame.Angles(0, math.sin(shown * 0.5) * 0.9, 0), 0)
			end
		elseif o.id == "coach" and not wrong and pd < 22 then
			shown += dt
			local out = shown % 11 > 9.4 -- ninepence says he can hold it. He nearly can't
			if out ~= (thing:GetAttribute("Tells") == "") then thing:SetAttribute("Tells", if out then "" else "StillChest") end
		elseif o.id == "lantern" then
			if wrong then -- does what you do, a moment after you do it
				table.insert(late, { t = os.clock(), v = (M:pos(p) - (d.lastP == p and d.lastAt or M:pos(p))) * FLAT })
				d.lastP, d.lastAt = p, M:pos(p)
				local toMe = Kit.unit((M:feet(p) - thing.Position) * FLAT)
				while late[1] and os.clock() - late[1].t > 0.6 do
					local v = table.remove(late, 1).v
					if v.Magnitude < 4 then
						local mirrored = v - toMe * 2 * v:Dot(toMe) -- as in a glass
						local to = thing.Position + mirrored
						if ((to - oat) * FLAT).Magnitude < 16 then Actor.move(thing, Kit.face(M:ground(to), toMe), mirrored.Magnitude / math.max(dt, 0.05)) end
					end
				end
				M:anim(thing, if M:speed(p) > 1 then "walk" else "idle")
			else
				shown += dt
				local to = M:ground(oat + face.RightVector * math.sin(shown * 0.16) * 13)
				M:anim(thing, "walk")
				M:step(thing, to, 3, dt)
			end
		elseif o.id == "stool" and wrong and not extra and d.looked and not Eyes.anyone(M, thing.Position, 2.5, 2, 90) then
			extra = M:actor("real_stool", face * CFrame.new(3.4, 0, 0.6), { Look = { scale = o.scale } }) -- there are two stools. You have one stool
			d.extra = extra
		elseif o.id == "cat" and wrong then
			thing:SetAttribute("LookAt", M:pos(p) + V3(0, 1.5, 0)) -- and does not once look away
		end
		return true
	end)
	local reach = CFrame.new(oat + V3(0, 2.4, 0))
	local h
	local function decide(p)
		local c = M:choice(p, { speaker = "narrator", key = "ask", choices = { { id = "leave", text = M:line("leave_it") }, { id = "write", text = M:line("write") } } }, { timeout = 40, default = "wait" })
		if d.judged ~= nil or c == "wait" then return end
		h.destroy()
		d.judged = (c == "write") == wrong
		M:flag("oddNote", { id = o.id, wrong = wrong, right = d.judged, day = M.ctx.day })
		M:sound(if c == "write" then "quill" else "step_grass", oat)
		if c == "write" and wrong then
			d.over = true
			M:cue("fo_odd_gone", { at = oat, id = o.id })
			M:keep("fo_odd", nil)
			M:wait(0.6)
			thing:Destroy()
			if extra then extra:Destroy() end
			M:toast("right_odd", "good")
			M:award(p, M:line("award_eye"))
		elseif c == "write" then
			M:toast("wrong_honest", "info")
			M:award(p, M:line("award_brack", { thing = o.thing }))
		elseif wrong then
			M:toast("wrong_odd", "info")
			d.follows = true
		else M:toast("right_honest", "good") end
	end
	local stage = 1
	h = M:prompt(reach, { action = "Look closer", object = o.object, hold = 0.4, dist = if o.model == "customer" then 11 else 9 }, function(p)
		if h.busy or d.judged ~= nil then return end
		h.busy = true
		if stage == 1 then
			d.looked = true
			M.ctx.toast(o.glance, "info")
			stage = 2
			h.prompt.ActionText, h.prompt.HoldDuration = o.check, 0.9
		elseif stage == 2 then
			M:cue("fo_check", { id = o.id, by = p.UserId, wrong = wrong })
			if o.id == "cat" and not wrong then M:anim(thing, "purr") elseif o.model == "customer" and o.id == "lantern" then M:anim(thing, "wave") end
			M:wait(0.7)
			M.ctx.toast(if wrong then o.odd else o.honest, "info")
			stage = 3
			M:wait(2)
			h.prompt.ActionText, h.prompt.HoldDuration = "Decide", 0.2
		else decide(p) end
		h.busy = false
	end)
	-- left alone, it does not stay behind
	M:spawn(function()
		while not d.over do
			M:wait(0.3)
			if wrong and d.judged ~= true and (d.follows or d.n >= 4 or M:left() < 100) and not d.came then
				local p, pd = M:nearest(home)
				if p and pd < 45 and not Eyes.anyone(M, home, 6, 6, 120) and not Eyes.anyone(M, thing.Position, 2, 6, 120) then
					d.came = true
					d.over = true
					local at = M:ground(home + Kit.unit((arrive - home) * FLAT) * 7 + V3(0, 4, 0))
					Actor.move(thing, Kit.face(at, M:feet(p) - at), 0)
					if extra then Actor.move(extra, thing.CFrame * CFrame.new(1.4, 0, 0), 0) end
					M:flag("followed", M.ctx.day)
					if h.alive then h.destroy() end
					M:keep("fo_odd", { id = o.id, wrong = true, actor = thing, at = at, face = thing.CFrame.LookVector, extra = extra, came = true })
				end
			end
			if d.came and not d.cameSaid then
				local by = Eyes.anyone(M, thing.Position, 1.5, 6, 60)
				if by then
					d.cameSaid = true
					M:cueTo(by, "fo_came", {})
					M:toast("followed", "bad")
				end
				return
			end
		end
	end)

	-- ── enough? ──
	M:waitFor(function() return open <= 0 and (d.judged ~= nil or d.came) end)
	M.prize = reward(M)
	M:goal("full")
	M:home(60)
	if d.came and not d.cameSaid then M:toast("followed_late", "info") end
	return reward(M)
end
return Kit.mission({ id = "forage", area = "Area_oak", minutes = 5, combat = false, play = play, finish = reward })
