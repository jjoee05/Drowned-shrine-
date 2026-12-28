--!nonstrict
-- 2 THE WALKING WOOD. Thirteen trees, says the sign. Follow the one with the light in its seam to its heartwood; it only walks when nobody looks, and so do all the others. There are fourteen.  Owner: missions.
-- Trees (actors): heart = the one with the warm, breathing seam · walker ×11: creep up and hem you in (stand still too long among three and the wood folds you up and puts you back); stare one down and it loses its nerve ·
--   small = not good at this · wrong = one tree more than there was: no creak, two tells that agree, and from Path3 on a seam of its own, steady and cold, that leads the other way. One honest walker (the twin) has one of the same tells.
-- Lay a hand on a tree (only you are told what you feel), then chalk it if you are sure. Right: gone, like a breath let out. Wrong: it chalks you back.
-- Cues: wood_begin wood_seen(small) wood_room wood_near wood_fold wood_touch wood_chalk wood_gone gutter wood_breath wood_me wood_open       Inputs: hands {on}  letgo {}
-- The two with lights walk backwards, to see whether you are coming: the seam is on their front.
-- Actor attributes the client draws by: Seam "warm"|"cold", Tells "frost,float,bare", Chalk, Caught, Small, Scale
local Kit = require("./_kit")
local Eyes = require("./_wood_eyes")
local Actor = Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local MODEL, TALL = "walking_tree", 33 -- every tree in here is the same pale kind, so at first glance nothing is odd. Anims: rooted creep frozen offer
local TUNE = {
	range = 80, lead = 8.5, creep = 6.2, fill = 9, ring = 6.5, close = 11.5, crowd = 3, squeeze = 0.13, ease = 0.4, nerve = 1.15, shy = 8, fold = 14, touch = 20, reach = 5,
	near = 25, breath = 4.6, fillUp = 0.17, spill = 0.07,
}
local T: any = {
	goals = {
		find = "Thirteen trees, says the sign. Find the one with a light in its seam",
		follow = "It only walks when nobody looks. So do the rest. Follow the light",
		stuck = "It won't move while it's being watched. Look at something else. Not for long",
		two = "Two lights. One of them breathes",
		heart = "It has come home. Lay both hands on the seam",
		breathe = "Hold while the light swells. Let go as it fades",
		run = "You took the lot. Get to the lantern. Don't stop among them",
		leave = "Back to the lantern. They've made room for you",
	},
	sign = "THE WALKING WOOD. 13 TREES. Somebody has counted twice, and underlined it.",
	sign_after = "THE WALKING WOOD. 13 TREES. It's right again.",
	feel_honest = { "Rough and warm. It creaks, very quietly, like somebody shifting their weight.", "Warm under the bark. It's trying not to sway.", "Warm. Something in there ticks, slowly. It misses a tick when you press." },
	feel_twin = "Ice about the roots, and warm above it. It creaks. It has only been standing in the beck.",
	feel_heart = "Warm as a loaf. It breathes out when you do.",
	feel_wrong = { "Cold all the way in. You wait for the creak. You go on waiting.", "Smooth, where your palm is. No creak. It has the look of bark.", "Cold. Nothing ticks. You have the feeling it's listening for yours." },
	feel_small = "It's holding its breath. It hasn't any breath. It's doing it anyway.",
	small1 = "The small one has been caught on one root. It's wobbling.",
	small2 = "The small one again. It's pretending to be further away.",
	small3 = "The small one is holding two leaves in front of its eyes. It thinks that's how it works.",
	chalk_right = "A sound like a breath let out. There's a chalk cross, hanging in the air, and then that goes too.",
	chalk_under = "Where it stood the ground is dry, and two bootprints are pressed into it, side by side. Wiped at the edges.",
	chalk_wrong = "It was a tree. It's offended. You turn round, and there's a chalk cross on your back.",
	chalk_heart = "You've chalked the light itself. It goes and stands facing the other way for a bit.",
	fold = "The wood closes like a book, and puts you back where it found you.",
	touch = "Something lays its hand on your shoulder. It hasn't creaked once.",
	gutter = "The lamps gutter.",
	two = "There's another light now, further off. It's very steady.",
	lured = "The light goes out. There's only you here, and one tree.",
	count = "They've all come to see. Count them. It ought to be thirteen.",
	flinch = "Too long. It flinches.",
	offer = "The seam opens. There's a piece of light in there the size of a loaf, and the tree is holding it out to you. There's a good deal more behind it.",
	offer_take = "Take the piece it's holding out",
	offer_lot = "Reach past, and take the lot",
	taken = "Still warm. The seam closes by itself, and something overhead lets go of one leaf.",
	taken_lot = "It doesn't make a noise. All the others do.",
	small_home = "The small one is standing by the lantern. It seems to think it's coming.",
	best_given = "Given a piece of its light", best_count = "Given its light, and counted right", best_lot = "Took the lot, and ran",
	award_chalk = "Can Count To Thirteen", award_back = "Chalked By A Tree", award_small = "Was Followed Home",
}
Kit.Lines.text.wood = T
local function reward(M)
	local d = M.data
	local m = { birch = 1 + math.floor((d.stop or 0) / 2) }
	if d.took == "gift" then m.heartwood = 2 + (if (d.care or 0) > 0.72 then 1 else 0) elseif d.took == "lot" then m.heartwood = 5 end
	if d.counted then
		m.resin = 1
		if d.took then m.heartwood += 1 end
	end
	return { success = d.took ~= nil, materials = m, best = d.took and M:line(if d.took == "lot" then "best_lot" elseif d.counted then "best_count" else "best_given") or nil }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local stops = {}
	for i = 1, 6 do stops[i] = M:marker("Path" .. i).Position end
	local heartAt = M:marker("Heart").Position
	stops[7] = heartAt
	local exit = M:marker("Exit").Position
	d.stop, d.phase, d.squeeze, d.chalkWrong = 0, "follow", {}, 0

	-- ── the trees ──
	local trees, order = {}, M:shuffle({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 })
	local function take(near) -- the free marker nearest to a point
		local best, bd = 1, math.huge
		for k, i in order do
			local dd = ((M:marker("Tree" .. i).Position - near) * FLAT).Magnitude
			if dd < bd then best, bd = k, dd end
		end
		return M:marker("Tree" .. table.remove(order, best))
	end
	local pairs2 = M:pick({ { "frost", "float" }, { "frost", "bare" }, { "float", "bare" } })
	local function plant(kind, cf, tells)
		local scale = if kind == "small" then 0.17 elseif kind == "heart" then 0.78 else M:rand(0.66, 0.84)
		local a = M:actor(MODEL, CFrame.new(M:ground(cf.Position)) * cf.Rotation, { Look = { scale = scale, groups = if kind == "heart" then { seam = "on" } else nil }, Anim = "rooted", Scale = scale, Tells = table.concat(tells or {}, ","), Small = kind == "small" or nil, Seam = kind == "heart" and "warm" or nil }, nil, "tree")
		local t = { a = a, kind = kind, tells = tells or {}, r = if kind == "small" then 1 else 3, h = TALL * scale, stare = 0, shy = 0, walked = 0, seen = true, bold = M:rand(0.85, 1.15) }
		table.insert(trees, t)
		return t
	end
	local heart = plant("heart", take(stops[1]))
	local small = plant("small", take(M:marker("Arrive1").Position))
	local wrong = plant("wrong", take(stops[3]), pairs2)
	local twin = plant("walker", take(stops[2]), { M:pick(pairs2) })
	if twin.tells[1] ~= "frost" then twin.tells[1] = "frost" twin.a:SetAttribute("Tells", "frost") end -- the beck explains frost; nothing innocent explains floating
	while #order > 0 do plant("walker", take(heartAt)) end
	d.trees, d.wrong, d.heart, d.small = trees, wrong, heart, small
	local list = {}
	for i, t in trees do list[i] = t.a end
	local signAt = M:ground(M:marker("Arrive1").Position + Kit.unit((stops[1] - M:marker("Arrive1").Position) * FLAT) * 11 + V3(4, 0, 0))
	local sign = M:actor("signpost", Kit.face(signAt, M:marker("Arrive1").Position - signAt), { Look = { scale = 0.8 } })
	M:keep("wood_begin", { trees = list, sign = signAt, face = Kit.unit((M:marker("Arrive1").Position - signAt) * FLAT), text = "THE WALKING WOOD\n13 TREES" })
	M:prompt(CFrame.new(signAt + V3(0, 3, 0)), { action = "Read the sign", object = "It has been counted", dist = 8 }, function() M:toast(if d.counted then "sign_after" else "sign", "info") end)
	M:goal("find")

	-- ── hands and chalk ──
	local function tellOnly(p, key) Kit.Net.fire(p, "Toast", { text = M:line(key), tone = "info" }) end -- only the hand on the bark knows
	local function kindle(t, seam) -- a seam lit or put out
		t.a:SetAttribute("Seam", seam)
		t.a:SetAttribute("Look", game:GetService("HttpService"):JSONEncode({ scale = t.a:GetAttribute("Scale"), groups = { seam = if seam then "on" else "off" } }))
	end
	local function gone(t)
		local i = table.find(trees, t)
		if i then table.remove(trees, i) end
		t.dead = true
		t.h1.destroy()
		t.a:Destroy()
	end
	local function chalk(t, p)
		if t.dead or d.took then return end
		M:sound("chalk", t.a.Position)
		if t.kind == "wrong" then
			local at = t.a.Position
			d.counted = true
			M:cue("wood_gone", { at = at, scale = t.a:GetAttribute("Scale") })
			M:sound("wisp", at, { pitch = 0.5 })
			gone(t)
			M:toast("chalk_right", "good")
			M:flag("woodCounted", (M.flags.woodCounted or 0) + 1)
			M:award(p, M:line("award_chalk"))
			for _, w in trees do w.shy = os.clock() + 12 end
			if d.phase == "follow" then M:goal("follow") end
			M:wait(3.5)
			M:toast("chalk_under", "info")
			return
		end
		t.a:SetAttribute("Chalk", true)
		d.chalkWrong += 1
		if t.kind == "heart" then
			t.wait = os.clock() + 9
			M:toast("chalk_heart", "bad")
			return
		end
		t.shy = 0
		d.cross = os.clock() + 14 -- offended: more of them come, and quicker
		M:wait(1.1)
		M:toast("chalk_wrong", "bad")
		M:cueTo(p, "wood_chalk", {})
		M:sound("chalk", M:pos(p), { pitch = 1.3 })
		if d.chalkWrong == 1 then M:award(p, M:line("award_back")) end
	end
	for _, t in trees do
		t.h1 = M:prompt(t.a, { action = "Lay a hand on it", object = "A tree", hold = 0.5, dist = if t.kind == "small" then 5 else 7 }, function(p)
			if t.dead or t.busy then return end
			if t.felt then
				chalk(t, p)
				return
			end
			t.felt = true
			tellOnly(p, "feel_" .. (if t == twin then "twin" elseif t.kind == "walker" then "honest" else t.kind))
			if t.kind ~= "wrong" then M:sound("creak_soft", t.a.Position) else t.angry = os.clock() + 7 end
			local pr = t.h1.prompt
			pr.ActionText, pr.ObjectText, pr.HoldDuration = "Chalk it", "One tree too many", 1
			M:wait(10)
			if t.dead or d.phase ~= "follow" and t.kind == "heart" then return end
			t.felt = false
			pr.ActionText, pr.ObjectText, pr.HoldDuration = "Lay a hand on it", "A tree", 0.5
		end)
	end

	-- ── how they walk ──
	local creakT, caught, stuckT, t0 = 0, 0, 0, os.clock()
	local function go(t, to, speed, dt)
		local from = t.a.Position
		local push = Vector3.zero
		for _, o in trees do
			local v = (from - o.a.Position) * FLAT
			if o ~= t and v.Magnitude < 4.5 and v.Magnitude > 0.01 then push += v.Unit * (4.5 - v.Magnitude) end
		end
		local face = if t.a:GetAttribute("Seam") and M:nearest(from) then M:feet((M:nearest(from))) else nil
		local left = M:step(t.a, to + push * 2, speed, dt, { turn = 5, look = face })
		local s = ((t.a.Position - from) * FLAT).Magnitude
		t.walked += s
		t.moving = s > 0.05
		if t.moving then
			t.movedAt = os.clock()
			M:anim(t.a, "creep")
		end
		if t.kind ~= "wrong" and t.walked > (if t.kind == "small" then 2.5 else 6) and os.clock() - creakT > 0.22 then
			t.walked, creakT = 0, os.clock()
			M:sound(if t.kind == "small" then "step_grass" else "creak", t.a.Position, { vol = 0.55, pitch = if t.kind == "small" then 1.6 else M:rand(0.6, 0.85) })
		end
		return left
	end
	local function lost(p, key, dmg) -- the wood has had you
		M:cueTo(p, "wood_" .. key, {})
		M:hurt(p, dmg * (1 - easy * 0.2), M:pos(p), { noward = true, sure = true })
	end
	local lure = nil
	local function wrongStep(t, dt, now)
		local pos = t.a.Position
		local p, pd = M:nearest(pos)
		if not p then return end
		if t.angry and now > t.angry and d.phase ~= "gone" then -- it has been handled, or followed: it comes
			if t.a:GetAttribute("Seam") then
				kindle(t, nil)
				M:toast("lured", "bad")
			end
			t.hunt = t.hunt or p
			if not table.find(M:up(), t.hunt) then t.hunt = p end
			go(t, M:feet(t.hunt), 8.5 - easy, dt)
			if ((t.a.Position - M:feet(t.hunt)) * FLAT).Magnitude < TUNE.reach then
				lost(t.hunt, "touch", TUNE.touch)
				M:toast("touch", "bad")
				M:sound("sting_hushed", pos, { vol = 0.6 })
				d.touched = (d.touched or 0) + 1
				if d.breather == t.hunt then M:hold(d.breather, false) d.breather = nil end
				t.angry, t.hunt, t.calm = nil, nil, now + 22
				t.shy = now + 10
			end
			return
		end
		if t.shy > now then
			go(t, pos + Kit.unit((pos - M:feet(p)) * FLAT) * 20, 10, dt)
			return
		end
		if d.phase == "heart" then
			go(t, heartAt + Kit.unit((pos - heartAt) * FLAT) * 13, 7, dt)
			return
		end
		if d.stop >= 3 and now > (t.calm or 0) then -- its own light, going the other way
			if not t.a:GetAttribute("Seam") then
				kindle(t, "cold")
				if not d.two then
					d.two = true
					M:toast("two", "info")
					M:goal("two")
				end
				local best, bs = nil, -math.huge
				for _, f in M:markers("Forage", 8) do
					local s = ((f.Position - (stops[d.stop + 1] or heartAt)) * FLAT).Magnitude - ((f.Position - pos) * FLAT).Magnitude * 0.8
					if s > bs then best, bs = f.Position, s end
				end
				lure = best
			end
			if pd > 60 then go(t, M:feet(p) + Kit.unit((pos - M:feet(p)) * FLAT) * 26, 12, dt)
			elseif pd < TUNE.near and lure then
				if go(t, lure, TUNE.lead, dt) < 3 and pd < 18 then t.angry = now + 1.5 end
			end
			return
		end
		-- before that it is only there, a little nearer than the others
		if pd > 24 then go(t, M:feet(p) + Kit.unit((pos - M:feet(p)) * FLAT) * 20, 9, dt) end
	end
	local function heartStep(t, dt, now)
		if d.phase ~= "follow" or now < (t.wait or 0) then return end
		local to = stops[d.stop + 1]
		if not to then return end
		if d.lead then
			if go(t, to, (TUNE.lead + easy) * (1 + 0.35 * (M:count() - 1)), dt) < 1.5 then
				d.stop += 1
				d.lead = false
				t.wait = now + 1
				if d.stop == 1 then M:goal("follow") end
			end
			return
		end
		local _, pd = M:nearest(t.a.Position)
		if pd < TUNE.near + 6 then d.lead = true end
	end
	local function walkerStep(t, dt, now, target, extra)
		local pos = t.a.Position
		if d.phase == "heart" then
			go(t, heartAt + Kit.unit((pos - heartAt) * FLAT) * (15 + (t.bold - 1) * 10), 9, dt)
			return
		end
		local p, pd = M:nearest(pos)
		if not p then return end
		local out = Kit.unit((pos - M:feet(p)) * FLAT)
		if t.shy > now then
			go(t, pos + out * 12, 5, dt)
		elseif d.phase == "leave" then -- an avenue
			local side = V3(-(exit - heartAt).Unit.Z, 0, (exit - heartAt).Unit.X)
			if pd < 14 then go(t, pos + out * 12, 9, dt) elseif pd > 40 then go(t, M:feet(p) + side * (if t.bold > 1 then 15 else -15) + (exit - heartAt).Unit * 20, 9, dt) end
		elseif target then
			local h = M:feet(target)
			local o = Kit.unit((pos - h) * FLAT)
			if ((pos - h) * FLAT).Magnitude > TUNE.ring then go(t, h + o * TUNE.ring, (TUNE.creep + extra) * t.bold * (1 - easy * 0.12), dt) end
		elseif pd > 42 then go(t, M:feet(p) + out * 30, TUNE.fill, dt) end -- the wood keeps you company
	end
	local function smallStep(t, dt)
		local p, pd = M:nearest(t.a.Position)
		if not p then return end
		local behind = M:feet(p) - (M:look(p) * FLAT) * 7
		if pd > 8 then go(t, behind, if pd > 40 then 16 else 10, dt) end
	end
	local function tick(dt)
		local now = os.clock()
		local ups = M:up()
		-- whom does each walker want? the nearest few to every person come closer
		local want = {}
		local cross = (d.cross or 0) > now or d.took == "lot"
		local each = math.max(2, (if #ups <= 2 then 3 elseif #ups == 3 then 2 else 1) + (if d.stop >= 4 then 1 else 0) + (if cross then 1 else 0))
		if d.stop >= 1 and d.phase ~= "leave" and d.phase ~= "heart" then
			for _, p in ups do
				local l = {}
				for _, t in trees do
					if t.kind == "walker" and t.shy < now and not want[t] then table.insert(l, { t, ((t.a.Position - M:feet(p)) * FLAT).Magnitude }) end
				end
				table.sort(l, function(a, b) return a[2] < b[2] end)
				for i = 1, math.min(each, #l) do if l[i][2] < 60 then want[l[i][1]] = p end end
			end
		end
		for _, t in table.clone(trees) do
			if t.dead then continue end
			local by, bd = Eyes.anyone(M, t.a.Position, t.r, t.h, TUNE.range)
			if by and t.kind == "heart" and #ups > 2 then -- three or four pairs of eyes are nearly everywhere: the light only minds being looked AT (every screen holds it still by itself)
				local at = false
				for _, p in ups do if Eyes.sees(M, p, t.a.Position, t.r, t.h, TUNE.range) and Eyes.gaze(M, p, t.a.Position + V3(0, 5, 0)) > 0.88 then at = true end end
				if not at then by = nil end
			end
			if by then
				if not t.seen then
					t.seen = true
					if t.a:GetAttribute("Anim") == "creep" then M:anim(t.a, "frozen") end
					if t.kind == "small" and t.moving and bd < 26 and now - (d.smallT or -9) > 6 then
						d.smallT = now
						caught += 1
						t.a:SetAttribute("Caught", caught)
						M:cue("wood_seen", { n = caught })
						if caught <= 3 then M:toast("small" .. caught, "info") end
					end
				end
				t.moving = false
				if bd < 24 and Eyes.gaze(M, by, t.a.Position + V3(0, 5, 0)) > 0.8 then t.stare += dt else t.stare = math.max(0, t.stare - dt) end
				if t.stare > TUNE.nerve and t.kind ~= "heart" and t.kind ~= "small" then
					t.stare = 0
					t.shy = math.max(t.shy, now + TUNE.shy)
					if t.kind == "wrong" and t.hunt then t.angry, t.hunt, t.calm = nil, nil, now + 15 end
				end
				continue
			end
			t.seen, t.stare = false, 0
			if t.movedAt and now - t.movedAt > 5 and t.a:GetAttribute("Anim") ~= "rooted" then M:anim(t.a, "rooted") end
			t.moving = false
			local k = if d.dark then 2 else 1
			if t.kind == "heart" then heartStep(t, dt * k, now) elseif t.kind == "small" then smallStep(t, dt * k) elseif t.kind == "wrong" then wrongStep(t, dt * k, now) else walkerStep(t, dt * k, now, want[t], if cross then 2.5 else 0) end
		end
		-- elbow room
		for _, p in ups do
			local n, me = 0, M:feet(p)
			for _, t in trees do if t.kind == "walker" and t.shy < now and ((t.a.Position - me) * FLAT).Magnitude < TUNE.close then n += 1 end end
			local s: number = d.squeeze[p] or 0
			local tight = d.phase ~= "heart" and d.phase ~= "leave" and n >= TUNE.crowd
			local add: number = if tight then dt * TUNE.squeeze * (math.min(n, TUNE.crowd + 2) - TUNE.crowd + 1) * (1 - easy * 0.2) else -dt * TUNE.ease
			s = math.clamp(s + add, 0, 1)
			if s ~= (d.squeeze[p] or 0) then
				if s >= 1 then
					s = 0
					d.folds = (d.folds or 0) + 1
					lost(p, "fold", TUNE.fold)
					for _, t in trees do if t.kind == "walker" then t.shy = now + TUNE.shy end end
					M:toast("fold", "bad")
					local back = if d.phase == "run" then stops[6] else stops[math.max(1, d.stop - 1)]
					M:sound("tree_groan", M:pos(p))
					M:warp(p, Kit.face(M:ground(back + V3(M:rand(-2, 2), 0, M:rand(-2, 2))), heart.a.Position - back))
				end
				d.squeeze[p] = s
				M:cueTo(p, "wood_room", { k = s, n = n })
			end
			-- the one that makes no sound can only be felt
			if not wrong.dead and wrong.angry and wrong.hunt == p then
				local wd = ((wrong.a.Position - me) * FLAT).Magnitude
				if wd < 26 and now - (d.heartT or 0) > 0.35 + wd / 26 then
					d.heartT = now
					M:cueTo(p, "wood_near", { k = 1 - wd / 26 })
				end
			end
		end
		-- a kind word if everybody is staring at the light
		if d.phase == "follow" and heart.seen and select(2, M:nearest(heart.a.Position)) < TUNE.near + 6 then stuckT += dt else stuckT = math.max(0, stuckT - dt * 2) end
		if stuckT > 9 then
			stuckT = -6
			M:goal("stuck")
			M:spawn(function()
				M:wait(6)
				if d.phase == "follow" then M:goal(if d.two and not d.counted then "two" else "follow") end
			end)
		end
	end
	M:every(0.1, tick)
	-- the lamps: a warning, then a second and a bit in which nobody sees anything
	M:spawn(function()
		M:waitFor(function() return d.stop >= 2 end)
		while d.phase == "follow" do
			M:toast("gutter", "bad")
			Eyes.gutter(M, 1.7, 1.15, function(on)
				if not on then return end
				local p = M:up()[1] and M:pick(M:up())
				if p and not wrong.dead and not wrong.angry and d.phase == "follow" then -- when the light comes back it is simply there, in front of you
					local dir = Kit.unit(M:look(p) * FLAT)
					Actor.move(wrong.a, Kit.face(M:ground(M:feet(p) + dir * 11), -dir), 0)
					d.scares = (d.scares or 0) + 1
					wrong.shy = os.clock() + 6
				end
			end)
			M:wait(M:rand(30, 42) + easy * 6)
		end
	end)

	-- ── to the dell ──
	while d.stop < 7 do
		M:wait(0.2)
		if d.stop == 0 and M.goalKey == "find" and os.clock() - t0 > 14 then M:goal("follow") end
	end
	d.phase = "heart"
	heart.a:SetAttribute("Home", true)
	heart.h1.destroy()
	M:anim(heart.a, "rooted")
	M:goal("heart")
	M:sound("tree_groan", heartAt)
	M:waitFor(function() local _, pd = M:nearest(heartAt) return pd < 30 end, 90)
	M:spawn(function()
		M:wait(4)
		if not d.counted then M:toast("count", "info") end
	end)
	if not wrong.dead then wrong.angry = nil end

	-- ── breathing with it ──
	local start = workspace:GetServerTimeNow() + 1
	d.k, d.on, d.good, d.bad = 0, false, 0, 0
	M:keep("wood_breath", { actor = heart.a, t0 = start, period = TUNE.breath })
	local function light(t) return 0.5 - 0.5 * math.cos((t - start) / TUNE.breath * 2 * math.pi) end
	local function off(p)
		if d.breather ~= p then return end
		d.breather, d.on = nil, false
		M:hold(p, false)
		M:cueTo(p, "wood_me", { on = false })
	end
	local front = Kit.unit(((M:nearest(heartAt) and M:feet((M:nearest(heartAt)))) or exit) - heartAt)
	local lay = M:prompt(CFrame.new(heart.a.Position + V3(0, 3, 0)), { action = "Lay both hands on the seam", object = "It's holding still for you", hold = 0.4, dist = 9 }, function(p)
		if d.breather or d.k >= 1 then return end
		d.breather = p
		front = Kit.unit(heart.a.CFrame.LookVector * FLAT, front) -- the seam is on its front
		local at = M:ground(heart.a.Position + front * 4.2)
		M:hold(p, true, CFrame.lookAt(at + V3(0, 3, 0), V3(heart.a.Position.X, at.Y + 3, heart.a.Position.Z)))
		M:cueTo(p, "wood_me", { on = true })
		M:goal("breathe")
	end)
	M:on("hands", function(p, v) if p == d.breather then d.on = v.on == true end end)
	M:on("letgo", off)
	local idle, flinchT = 0, 0
	while d.k < 1 do
		local dt = M:wait(0.1)
		local now = workspace:GetServerTimeNow()
		local p = d.breather
		if p and (not M:isUp(p) or not table.find(M:players(), p)) then off(p) d.breather = nil p = nil end
		lay.enable(p == nil)
		if p then
			idle = 0
			local rising = math.sin((now - start) / TUNE.breath * 2 * math.pi) > -0.12 -- a little grace at the turn
			if d.on and rising then
				d.k = math.min(1, d.k + dt * TUNE.fillUp * (1 + easy * 0.2))
				d.good += dt
			elseif d.on then
				d.k = math.max(0, d.k - dt * TUNE.spill)
				d.bad += dt
				if light(now) < 0.45 and os.clock() - flinchT > 5 then
					flinchT = os.clock()
					M:toast("flinch", "info")
					M:sound("creak", heartAt)
				end
			end
		else idle += dt end
		M:bars({ { label = "Heartwood", value = d.k, max = 1, color = "#ffb45e" } })
		if idle > 60 then d.k = 1 end -- it gives up waiting and holds the thing out anyway
	end
	d.care = if d.good + d.bad > 0 then d.good / (d.good + d.bad) else 0
	lay.destroy()
	M:bars({})
	M:keep("wood_breath", nil)
	M:cue("wood_open", { actor = heart.a })
	M:anim(heart.a, "offer")
	M:sound("heal", heartAt)
	local taker = d.breather or M:nearest(heartAt)
	if d.breather then off(d.breather) end
	local c = "gift"
	if taker then c = M:choice(taker, { speaker = "narrator", key = "offer", choices = { { id = "gift", text = M:line("offer_take") }, { id = "lot", text = M:line("offer_lot") } } }, { timeout = 28, default = "gift" }) end
	d.took = c
	M.prize = reward(M)
	M:fx("heal", CFrame.new(heart.a.Position + V3(0, 4, 0)))
	M:spawn(function() M:wait(2.5) M:anim(heart.a, "rooted") end)
	if c == "lot" then
		M:ally("wood", "wronged")
		kindle(heart, nil)
		M:toast("taken_lot", "bad")
		M:sound("tree_groan", heartAt, { vol = 1, pitch = 0.7 })
		M:goal("run")
		d.phase = "run"
		for _, t in trees do t.shy = os.clock() + 3 end
		local tt = 0
		while tt < 45 do -- like M:home, with the wood behind you
			tt += M:wait(0.25)
			local far = 0
			for _, p in M:up() do if ((M:pos(p) - exit) * FLAT).Magnitude > 16 then far += 1 end end
			if far == 0 then break end
		end
	else
		M:ally("wood", "kind")
		M:toast("taken", "good")
		d.phase = "leave"
		M:home(45)
		if ((small.a.Position - exit) * FLAT).Magnitude < 60 then
			M:flag("sapling", true) -- Pip finds it outside the baker's
			M:toast("small_home", "good")
			local p = M:nearest(exit)
			if p then M:award(p, M:line("award_small")) end
			M:wait(1.5)
		end
	end
	M.prize = reward(M)
	return M.prize
end
return Kit.mission({ id = "wood", area = "Area_wood", minutes = 6, combat = false, play = play, finish = reward })
