--!nonstrict
-- 3 THE BRIDGE TROLL. Grumbold blocks the bridge. Four ways, all true: riddles, jam, a whisker while he naps, or the ropes. Somebody very polite stands at the far end and only moves when nobody looks; Grumbold is the reason he has never got over.
-- Kept in flags.grumbold = { n = visits, way, crossed = how often the polite one got past, used = {riddle ids}, held }, flags.allies.troll = "kind" | "wronged", flags.hushedTip = { sign, day }.  Owner: missions.
-- The polite one: `s` is how far along the bridge he is, 0 far end → 1 this side. He moves by Eyes; he stops behind Grumbold as long as Grumbold is on the bridge.
-- Cues: br_begin br_snore br_ear(me) br_pull(me) br_plucked br_noticed br_watch br_passed br_gone br_drop br_splash gutter       Inputs: strain {on}  letgo {}
local Kit = require("./_kit")
local Foes = require("./_foes")
local Eyes = require("./_wood_eyes")
local State = require("../State")
local Riddles = require(game:GetService("ReplicatedStorage").Shared.Story.Riddles)
local Actor = Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = { watch = 24, walk = 0.105, sneakWalk = 0.03, snore = 4.6, wake = 0.95, clink = 0.24, lo = 0.62, hi = 0.86, strain = 0.5, slack = 0.9, doze = 60 }
Kit.Lines.text.bridge = require("./_bridge_words")

local function reward(M)
	local d = M.data
	local m = { willow = 1 }
	if d.way == "riddle" or d.way == "jam" then
		m.whisker_given = if (d.right or 0) >= 3 then 2 else 1
		m.willow = 2 + (if d.held then 1 else 0)
	elseif d.way == "sneak" then m.whisker = d.whiskers or 1
	elseif d.way == "ropes" then
		m.whisker, m.rope = 2, 2
		m.willow = nil
	end
	local best = d.way and (if d.held then "best_held" elseif d.way == "riddle" then (if (d.right or 0) >= 3 then "best_all" else "best_riddle") else "best_" .. d.way)
	return { success = d.way ~= nil, materials = m, best = best and M:line(best) or nil }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local ally = M.flags.allies and M.flags.allies.troll
	local mem = table.clone(M.flags.grumbold or { n = 0, crossed = 0, used = {} })
	mem.n += 1
	mem.used = table.clone(mem.used or {})
	d.mem, d.s, d.berries, d.right, d.wake = mem, 0, 0, 0, 0
	local function remember() M:flag("grumbold", table.clone(mem)) end
	remember()
	local A, B = M:marker("BridgeA").Position, M:marker("BridgeB").Position
	local home, bed = M:marker("TrollSpot"), M:marker("Under3")
	local over = Kit.unit((B - A) * FLAT) -- from us to him
	local side = V3(-over.Z, 0, over.X)
	local troll = M:actor("troll", home, { Anim = "block", Mood = "sad" }, nil, "grumbold")
	local sign = M:pick({ "cold", "quiet", "absent" })
	d.sign, d.troll = sign, troll
	local function deck(s) -- the walking line of the bridge, sagging in the middle
		local p = B:Lerp(A, s)
		return V3(p.X, (A.Y + B.Y) / 2 + 0.2 - 4 * 3.6 * math.clamp(s, 0, 1) * (1 - math.clamp(s, 0, 1)), p.Z)
	end
	local polite: any = M:actor("customer", Kit.face(deck(0), -over), { Look = Foes.HUSHED_LOOK, Tells = ({ cold = "FrostBreath,Gloves", quiet = "StillChest", absent = "NoShadow,LateBlink" })[sign] }, nil, "polite")
	d.polite = polite
	M:keep("br_begin", { troll = troll, polite = polite, a = A, b = B, under = bed.Position })
	local function mood(anim, m)
		if not troll.Parent then return end
		M:anim(troll, anim)
		if m then troll:SetAttribute("Mood", m) end
	end
	local function look(p) troll:SetAttribute("LookAt", p and M:pos(p) + V3(0, 1, 0) or nil) end
	local function his(key) -- one of the writer's lines
		local l = Riddles.lines[key]
		return l[M:int(1, #l)]
	end
	local function says(text, o)
		o = o or {}
		M:say("grumbold", text, { raw = true, actor = troll, anim = o.anim or "talk", mood = o.mood, wait = o.wait or 0.75 })
	end
	local function line(key, o) says(M:line(key, o and o.vars), o) end
	local function walkTo(cf, time, anim) -- he is large and he takes his time
		local from = troll.CFrame
		mood(anim or "walk")
		local t = 0
		while t < time and troll.Parent do
			t += M:wait(0.06)
			local k = math.min(1, t / time)
			k = k * k * (3 - 2 * k)
			Actor.move(troll, from:Lerp(cf, k), 6)
		end
		Actor.move(troll, cf, 0)
	end
	local seat = Kit.face(bed.Position, -over + side * 0.2)
	local function pay(way, how)
		d.way, d.phase = way, "leave"
		mem.way = way
		if d.held then mem.held = (mem.held or 0) + 1 end
		M:ally("troll", how)
		if d.told then M:flag("hushedTip", { sign = sign, day = M.ctx.day }) end
		remember()
		M.prize = reward(M)
	end

	-- ── the polite one ──
	local function passed()
		d.crossed = true
		mem.crossed = (mem.crossed or 0) + 1
		M:flag("politeCrossed", M.ctx.day)
		M:cue("br_passed", {})
		M:toast("passed", "bad")
		M:sound("sting_hushed", A, { vol = 0.7 })
		if polite then polite:Destroy() end
		polite, d.polite = nil, nil
	end
	local function politeGone()
		if not polite then return end
		M:cue("br_gone", { at = polite.Position })
		polite:Destroy()
		polite, d.polite = nil, nil
	end
	local starT = 0
	M:every(0.1, function(dt)
		if not polite then return false end
		local at = polite.Position
		local by = Eyes.anyone(M, at, 1, 5.5, 125)
		if not d.noticed then -- somebody has seen him: somebody, not the game
			local star = false
			for _, p in M:up() do
				local on = Eyes.sees(M, p, at, 1, 5.5, 105)
				if on and Eyes.gaze(M, p, at + V3(0, 3, 0)) > 0.992 then star = true end
			end
			starT = if star then starT + dt else math.max(0, starT - dt * 0.5)
			if starT > 1.3 and d.phase ~= "riddle" then
				d.noticed = true
				M:toast("noticed", "info")
				M:cue("br_noticed", {})
				M:anim(polite, "bow") -- so polite
			end
		end
		if by then return true end
		local cap, speed = 0.5, 0
		if d.phase == "watch" then cap, speed = 1, TUNE.walk * (1 - easy * 0.12) elseif d.phase == "nap" then cap, speed = 1, TUNE.sneakWalk elseif (d.want or 0) > d.s then speed = 0.05 end
		if speed > 0 then
			local to = math.min(cap, if d.phase == "watch" or d.phase == "nap" then 1 else d.want)
			if to > d.s then
				d.s = math.min(to, d.s + speed * dt * (if d.dark then 1.8 else 1))
				M:anim(polite, "idle") -- he is never seen to walk
				Actor.move(polite, Kit.face(deck(d.s), -over), 0)
			end
			if d.s >= 0.985 and (d.phase == "watch" or d.phase == "nap") then
				passed()
				return false
			end
		end
		return true
	end)

	-- ── what stands about on our side ──
	local talk, down, wakeUp
	local jamJar = function() return (State.data.materials or {}).jam or 0 end
	local picks = {}
	local function berries()
		if #picks > 0 then return end
		if d.phase == "talk" then M:goal("berries") end
		for i = 1, 4 do
			local at = M:marker("Forage" .. i).Position
			local bush = M:actor("bush_b", CFrame.new(M:ground(at)), { Look = { colors = { leaf = "#4f6b3f" } } })
			picks[i] = M:prompt(CFrame.new(at + V3(0, 2, 0)), { action = "Pick bilberries", object = "A low bush, heavily loaded", hold = 0.8, dist = 9, once = true }, function(p)
				d.berries += 1
				d.picker = p
				M:sound("step_grass", at)
				M:fx("leafburst", CFrame.new(at + V3(0, 1.5, 0)), { n = 6 })
				M:cue("br_picked", { actor = bush })
				if d.berries <= 3 then M:toast("berries" .. d.berries, if d.berries == 3 then "good" else "info") end
				if d.berries == 3 and d.phase == "talk" then M:goal("talk") end
			end)
		end
	end

	-- ── friends: he turns his back to pluck it, and somebody has to do his job meanwhile ──
	local function present(way)
		talk.enable(false)
		if d.crossed then -- he had already got over while Grumbold slept
			walkTo(home, 2, "walk")
		elseif polite then
			d.phase = "busy"
			d.told = true
			line("pluck", { anim = "offer", wait = 0.9 })
			d.s = math.max(d.s, 0.08)
			M:goal("watch")
			M:cue("br_watch", { time = TUNE.watch })
			M:spawn(walkTo, seat, 2.4)
			M:wait(1.2)
			d.phase = "watch"
			local need, t, said = TUNE.watch - easy * 3, 0, 0
			M:spawn(function()
				M:wait(M:rand(9, 12))
				if d.phase == "watch" then Eyes.gutter(M, 1.6, 0.9) end
			end)
			while t < need and polite and #M:up() > 0 do
				t += M:wait(0.1)
				M:bars({ { label = "The whisker", value = t, max = need, color = "#93ad62" } })
				local k = math.floor(t / need * 4)
				if k > said and k <= 3 then
					said = k
					M:sound("troll_voice", troll.Position)
					line("pluck" .. k, { anim = if k == 1 then "ouch" else "think", wait = 0 })
				end
			end
			M:bars({})
			d.phase = "busy"
			if polite then
				d.held = true
				politeGone()
				M:spawn(walkTo, home, 2.2)
				line("held", { anim = "happy", mood = "happy", wait = 0.8 })
				local best = M:nearest(A)
				if best then M:award(best, M:line("award_held")) end
			else
				M:spawn(walkTo, home, 2.2)
				line("passed_troll", { anim = "sad", mood = "sad", wait = 0.8 })
			end
		end
		mood("offer", "happy")
		says(his("friend"), { anim = "offer", wait = 0.8 })
		M:sound("troll_laugh", troll.Position, { vol = 0.6 })
		M:fx("heal", CFrame.new(A + V3(0, 3, 0)))
		pay(way, "kind")
		M:toast("bank", "good")
		says(his("bye"), { anim = "wave", wait = 0.4 })
		d.done = true
	end

	-- ── riddles ──
	local function riddles()
		d.phase = "riddle"
		M:goal("riddle")
		local fresh = {}
		local rng = function() return M:rand() end
		for _, r in Riddles.pick(rng, #Riddles.list) do if not table.find(mem.used, r.id) then table.insert(fresh, r) end end
		if #fresh < 3 then
			mem.used = {}
			fresh = Riddles.pick(rng, 3)
		end
		local right = 0
		for i = 1, 3 do
			local r = fresh[i]
			table.insert(mem.used, r.id)
			local cs = {}
			for k, t in r.options do cs[k] = { id = "o" .. k, text = t } end
			mood("riddle", "happy")
			local c = M:choice(nil, { speaker = "grumbold", text = r.q, actor = troll, choices = cs }, { timeout = 36, default = "none" })
			if #M:up() == 0 then return end
			if c == "o" .. r.answer then
				right += 1
				mood("happy", "happy")
				M:sound("reveal_good", A, { vol = 0.6 })
				says(r.right, { anim = "laugh", wait = 0.7 })
			else
				says(r.wrong, { anim = "think", wait = 0.7 })
				d.want = math.min(0.5, (d.want or 0) + 0.17) -- while he thinks about you, he is not thinking about the bridge
			end
			M:bars({ { label = "Riddles", value = right, max = 3, color = "#d9a648" } })
		end
		M:bars({})
		d.right = right
		remember()
		if right >= (if easy > 0 then 1 else 2) then
			if right == 3 then says(his("all_right"), { anim = "laugh", mood = "happy", wait = 0.7 }) else line("some_right", { anim = "happy", mood = "happy", wait = 0.7 }) end
			present("riddle")
		else
			if right == 0 then says(his("all_wrong"), { anim = "laugh", wait = 0.7 }) end
			line("few_right", { anim = "talk", wait = 0.4 })
			d.phase = "talk"
			M:goal("talk")
			mood("listen")
		end
	end
	local function jam(kind)
		if kind == "jar" then
			local m = State.data.materials
			if (m.jam or 0) < 1 then return end
			m.jam = if m.jam > 1 then m.jam - 1 else nil
			State.patch({ materials = m })
		end
		d.phase = "busy"
		if kind == "berries" then
			mood("happy", "happy")
			M:toast("boil", "info")
			M:fx("smoke", CFrame.new(troll.Position + V3(0, 10, 0)))
			M:wait(2.6)
			if d.picker and d.picker.Parent then M:award(d.picker, M:line("award_jam")) end
		end
		mood("take", "happy")
		M:sound("teacup", troll.Position)
		M:wait(1.2)
		troll:SetAttribute("Hold", "jam")
		says(his("jam_yes"), { anim = "eat", mood = "happy", wait = 1 })
		present("jam")
	end
	local function who()
		d.told = true
		line("who", { anim = "talk", wait = 0.8 })
		line("who_" .. sign, { anim = "sad", mood = "sad", wait = 0.85 })
		line("who_end", { anim = "point", wait = 0.5 })
		M:flag("hushedTip", { sign = sign, day = M.ctx.day })
	end

	-- ── the nap ──
	local downs, h3 = {}, nil
	local nextOut, plucker = nil, nil
	local function below(p) return M:pos(p).Y < A.Y - 7 end
	local function bobUp(p)
		M:warp(p, Kit.face(M:ground(M:marker("Catch").Position), over))
	end
	local function endNap()
		for _, h in downs do h.destroy() end
		downs = {}
		if h3 then h3.destroy() h3 = nil end
		M:keep("br_snore", nil)
		M:bars({})
		if plucker then
			M:hold(plucker, false)
			M:cueTo(plucker, "br_pull", { on = false })
			plucker = nil
		end
		for _, p in M:players() do
			M:cueTo(p, "br_ear", { off = true })
			if below(p) then bobUp(p) end
		end
	end
	function wakeUp(kindly)
		if d.phase ~= "nap" then return end
		d.phase = "busy"
		endNap()
		walkTo(home, 2.2, "startled")
		mood("listen", if kindly then "happy" else "sad")
		if not d.way then
			d.phase = "talk"
			d.quiet = 0
			M:goal("talk")
			talk.enable(true)
		end
	end
	local function nap(key)
		if d.phase ~= "talk" then return end
		d.phase = "busy"
		if key == "bye" then line("bye", { anim = "sad", wait = 0.7 }) else M:toast("doze", "info") end
		walkTo(seat, 2.8, "walk")
		mood("sleep")
		look(nil)
		d.phase, d.wake, d.whiskers = "nap", 0, d.whiskers or 0
		d.aboveSaid = false
		local t0 = workspace:GetServerTimeNow()
		M:goal("nap")
		M:toast("snore", "info")
		M:keep("br_snore", { t0 = t0, period = TUNE.snore, actor = troll })
		local function deep() return 0.5 + 0.5 * math.sin((workspace:GetServerTimeNow() - t0) / TUNE.snore * 2 * math.pi) end -- 1 = in full snore
		local top = M:ground(A + side * 10 + over * -1)
		if (top - A).Magnitude > 20 then top = A + side * 5 end
		local under = M:marker("Under1")
		downs[1] = M:prompt(CFrame.new(top + V3(0, 3, 0)), { action = "Climb down quietly", object = "The mossy way under the bridge", hold = 0.6, dist = 9 }, function(p)
			M:warp(p, CFrame.new(under.Position) * Kit.face(Vector3.zero, bed.Position - under.Position).Rotation)
			M:goal("sneak")
		end)
		downs[2] = M:prompt(CFrame.new(under.Position + V3(0, 3, 0) + (under.Position - bed.Position).Unit * 2), { action = "Climb back up", object = "The way out", hold = 0.4, dist = 8 }, function(p)
			bobUp(p)
			if (d.whiskers or 0) > 0 then d.stolen = true end
		end)
		-- his jam jars, washed, in rows, exactly where you would put your foot
		local jars = {}
		local from, to = under.Position, bed.Position
		for i = 1, 5 do
			local k = 0.2 + i * 0.12
			local at = M:ground(from:Lerp(to, k) + V3(0, 0, if i % 2 == 0 then 3.2 else -2.6) + V3(0, 3, 0))
			jars[i] = { at = at, a = M:actor("jam_jar", CFrame.new(at), { Look = { scale = 1.3 } }) }
		end
		h3 = M:prompt(CFrame.new(bed.Position + Kit.unit((from - to) * FLAT) * 5.5 + V3(0, 3, 0)), { action = "Take hold of a whisker", object = "It's as thick as your thumb", hold = 0.5, dist = 8 }, function(p)
			if plucker or d.phase ~= "nap" then return end
			plucker = p
			local at = M:ground(bed.Position + Kit.unit((from - to) * FLAT) * 5)
			M:hold(p, true, CFrame.lookAt(at + V3(0, 3, 0), V3(bed.Position.X, at.Y + 3, bed.Position.Z)))
			M:cueTo(p, "br_pull", { on = true, lo = TUNE.lo, hi = TUNE.hi })
			local k, on, was = 0, false, false
			local stop = M:on("strain", function(q, v) if q == p then on = v.on == true end end)
			local out = false
			local stop2 = M:on("letgo", function(q) if q == p then out = true end end)
			local t = 0
			while d.phase == "nap" and M:isUp(p) and p.Parent and not out and t < 25 do
				local dt = M:wait(0.05)
				t += dt
				if on then k += dt * TUNE.strain * (0.55 + k) + dt * 0.12 else
					if was then
						if k >= TUNE.lo and k <= TUNE.hi then
							d.whiskers += 1
							M:cue("br_plucked", { by = p.UserId, n = d.whiskers })
							M:sound("wand_pop", bed.Position + V3(0, 8, 0), { pitch = 1.3 })
							M:toast(if d.whiskers == 1 then "one" else "more", "good")
							d.wake += if deep() > 0.45 then 0.16 else 0.42
							break
						elseif k > 0.3 then d.wake += 0.06 end
					end
					k = math.max(0, k - dt * TUNE.slack)
				end
				was = on
				if k > 1 then -- too far: it holds, and he feels it
					M:toast("snap", "bad")
					d.wake += 0.4
					k = 0
					break
				end
				M:cueTo(p, "br_pull", { k = k })
			end
			stop()
			stop2()
			if plucker == p then
				plucker = nil
				M:hold(p, false)
				M:cueTo(p, "br_pull", { on = false })
			end
			if d.whiskers > 0 and d.phase == "nap" then M:goal("up") end
			if d.whiskers >= 2 and h3 then h3.enable(false) end
		end)
		-- ears
		local earT = 0
		M:spawn(function()
			while d.phase == "nap" do
				local dt = M:wait(0.1)
				local limit = 0.2 + 0.42 * deep() + easy * 0.06
				local loud = 0
				for _, p in M:up() do
					if below(p) then
						local n = M:noise(p)
						loud = math.max(loud, n)
						for _, j in jars do
							if not j.done and ((M:feet(p) - j.at) * FLAT).Magnitude < 1.7 then
								j.done = true
								d.wake += TUNE.clink
								M:sound("teacup", j.at)
								M:toast("clink", "bad")
								M:cue("br_clink", { at = j.at })
							end
						end
						earT += dt
						M:cueTo(p, "br_ear", { noise = n, limit = limit, wake = d.wake })
					end
				end
				d.wake = if loud > limit then d.wake + (loud - limit) * dt * TUNE.wake else math.max(0, d.wake - dt * 0.035)
				if d.wake > 0.55 then mood("sniff") elseif d.wake < 0.4 and troll:GetAttribute("Anim") == "sniff" then mood("sleep") end
				if d.crossed and not d.aboveSaid then
					d.aboveSaid = true
					M:toast("above", "bad")
				end
				if d.stolen then -- up and away with it
					local left = 0
					for _, p in M:up() do if below(p) then left += 1 end end
					if left == 0 then nextOut = "stolen" break end
				end
				if d.wake >= 1 then nextOut = "caught" break end
			end
			if d.phase ~= "nap" then return end
			if nextOut == "stolen" then
				d.phase = "busy"
				endNap()
				M:sound("troll_voice", bed.Position)
				M:wait(1.2)
				line("count", { anim = "sad", mood = "sad", wait = 0.8 })
				says(his("whisker"), { anim = "sad", wait = 0.8 })
				local p = M:nearest(A)
				if p then M:award(p, M:line("award_quiet")) end
				pay("sneak", "wronged")
				d.done = true
				return
			end
			-- caught, on his face
			local p = M:nearest(bed.Position)
			d.phase = "busy"
			if plucker then
				M:hold(plucker, false)
				M:cueTo(plucker, "br_pull", { on = false })
				plucker = nil
			end
			mood("startled", "sad")
			M:sound("troll_roar", bed.Position, { vol = 0.5, pitch = 1.3 })
			M:cue("shake", { k = 0.5, time = 0.8 })
			M:wait(0.9)
			says(his("sneak_caught"), { anim = "sad", mood = "sad", wait = 0.8 })
			local c = "sorry"
			if p then c = M:choice(p, { speaker = "narrator", key = "caught", choices = { { id = "sorry", text = M:line("caught_sorry") }, { id = "grab", text = M:line("caught_grab") } } }, { timeout = 25, default = "sorry" }) end
			if c == "grab" and p then
				d.whiskers = math.max(1, d.whiskers)
				mood("ouch")
				M:sound("wand_pop", bed.Position)
				M:wait(0.35)
				M:hurt(p, 22, bed.Position, { noward = true, sure = true })
				M:toast("grabbed", "bad")
				endNap()
				M:wait(1)
				says(his("whisker"), { anim = "sad", wait = 0.8 })
				pay("sneak", "wronged")
				d.done = true
			else
				d.phase = "nap" -- so that wakeUp takes it from here
				line("caught_sorry_say", { anim = "talk", wait = 0.7 })
				d.whiskers, d.stolen = 0, false
				nextOut = nil
				wakeUp(false)
			end
		end)
	end

	-- ── the ropes ──
	local cuts, ropes = 0, {}
	local function fall()
		d.phase = "busy"
		talk.enable(false)
		for _, h in picks do h.enable(false) end
		if #downs > 0 then endNap() end
		local onIt = troll.Position.Y > A.Y - 10
		M:cue("br_drop", { t = workspace:GetServerTimeNow() + 0.1, axis = side, hinge = B, angle = math.rad(86) })
		M:sound("rope_snap", A)
		M:sound("tree_fall", A - V3(0, 10, 0))
		M:toast("rope_fall", "bad")
		mood("fall", "sad")
		for _, p in M:up() do
			local f = M:feet(p)
			local along = (f - A):Dot(over)
			if along > 1.5 and math.abs((f - A):Dot(side)) < 6 and f.Y > A.Y - 12 then
				M:hurt(p, 24, f, { noward = true, sure = true })
				bobUp(p)
			end
		end
		politeGone()
		local river = V3(troll.Position.X, A.Y - 66, B.Z + (A.Z - B.Z) * 0.55)
		local from, t, v = troll.Position, 0, 0
		local y = from.Y
		while y > river.Y and t < 4 do
			local dt = M:wait(0.05)
			t += dt
			v += 62 * dt
			y = math.max(river.Y, y - v * dt)
			local k = math.clamp((from.Y - y) / math.max(1, from.Y - river.Y), 0, 1)
			Actor.move(troll, CFrame.new(from.X, y, from.Z + (river.Z - from.Z) * k) * CFrame.Angles(0.5 * math.sin(k * 3), 0, 0) * home.Rotation, 0)
		end
		Actor.move(troll, CFrame.new(river) * home.Rotation, 0)
		mood("stuck", "sad")
		local span = M:group("BridgeSpan")
		if span then -- it hangs down the far wall from now on (br_drop shows the way there)
			local hinge = CFrame.new(B)
			span:PivotTo(hinge * CFrame.fromAxisAngle(side, math.rad(86)) * hinge:Inverse() * span:GetPivot())
		end
		M:cue("br_splash", { at = river + V3(0, 8, 0) })
		M:sound("splash", A, { vol = 1 })
		M:cue("shake", { k = 0.6, time = 1 })
		M:wait(1.6)
		M:say("grumbold", his("ropes_cut"), { raw = true, wait = 0.8 })
		M:toast("after_fall", "bad")
		M:sound("sting_hushed", A)
		M:wait(1.8)
		M:goal("foes")
		local spots = {}
		for i, k in { 0, 9, -9, 14 } do spots[i] = Kit.face(M:ground(A - over * 3 + side * k), -over) end
		d.fought = true
		local pack = Foes.wave(M, spots, { { "hushed", 2 } }, { hp = 0.8 - easy * 0.1, rise = false })
		if Foes.waitClear(M, pack, 80) then M:toast("foes_done", "good") else
			mem.crossed = (mem.crossed or 0) + 1
			M:flag("politeCrossed", M.ctx.day)
		end
		pay("ropes", "wronged")
		M:goal("river")
		local h
		h = M:prompt(CFrame.new(A + V3(0, 3, 0)), { action = M:line("river_ask"), object = "He's a long way down", hold = 1.5, dist = 11, once = true }, function()
			M:sound("rope", A)
			M:cue("br_line", { a = A, b = river + V3(0, 14, 0) })
			mem.mended = true
			remember()
			M:wait(1.5)
			mood("wave")
			M:say("grumbold", "river_done", { wait = 0.9 })
			d.helped = true
		end)
		M:waitFor(function() return d.helped end, 28)
		h.destroy()
		d.done = true
	end
	for i = 1, 2 do
		local at = M:marker("Rope" .. i).Position
		local h
		h = M:prompt(CFrame.new(at + V3(0, 3.4, 0)), { action = "Cut the rope", object = if i == 1 then "Left-hand rope" else "Right-hand rope", hold = 1.6, dist = 7 }, function(p)
			if d.way or d.phase == "busy" or d.phase == "watch" or d.phase == "riddle" or d.asking then return end
			if cuts == 0 then
				d.asking = true
				local c = M:choice(p, { speaker = "narrator", key = "rope_ask", choices = { { id = "no", text = M:line("rope_no") }, { id = "yes", text = M:line("rope_yes") } } }, { timeout = 25, default = "no" })
				d.asking = false
				if c ~= "yes" or d.way or d.phase == "busy" then return end
			end
			cuts += 1
			h.enable(false)
			M:sound("rope_snap", at)
			M:cue("br_cut", { at = at })
			M:cue("shake", { k = 0.25, time = 0.6 })
			if cuts == 1 then
				M:goal("second")
				if d.phase ~= "nap" then line("rope1", { anim = "listen", wait = 0 }) end
			else fall() end
		end)
		ropes[i] = h
	end

	-- ── hello ──
	d.phase, d.quiet = "talk", 0
	local greeted = false
	M:goal("greet")
	local busy = false
	talk = M:prompt(CFrame.new(A + V3(0, 3, 0) + over * 1), { action = "Say good evening", object = "The bridge", dist = 13 }, function(p)
		if busy or d.way then return end
		if d.phase == "nap" then
			busy = true
			wakeUp(true)
			busy = false
			return
		end
		if d.phase ~= "talk" then return end
		busy = true
		d.phase = "menu"
		look(p)
		if not greeted then
			greeted = true
			if ally == "wronged" then line("menu_wronged", { anim = "sad", mood = "sad", wait = 0.8 }) else says(his(if ally == "kind" or mem.n > 1 then "again" else "greet"), { anim = if ally == "kind" then "wave" else "talk", mood = if ally == "kind" then "happy" else nil, wait = 0.8 }) end
			if ally ~= "wronged" then says(his("jam_ask"), { anim = "talk", wait = 0.7 }) end
		end
		local cs = {}
		local function add(id) table.insert(cs, { id = id, text = M:line("ask_" .. id) }) end
		if ally == "wronged" and not d.sorry then add("sorry") end
		add("riddle")
		if d.berries >= 3 then add("berries") elseif jamJar() > 0 then add("jam") end
		if d.noticed and not d.told then add("who") end
		add("bye")
		local c = M:choice(p, { speaker = "grumbold", key = if ally == "kind" then "menu_kind" else "menu", actor = troll, choices = cs }, { timeout = 45, default = "stay" })
		d.phase, d.quiet = "talk", 0
		if c == "sorry" then
			d.sorry = true
			line("sorry", { anim = "listen", wait = 0.8 })
			line("sorry_after", { anim = "talk", mood = "happy", wait = 0.6 })
			ally = nil
		elseif c == "riddle" then riddles()
		elseif c == "jam" then jam("jar") elseif c == "berries" then jam("berries")
		elseif c == "who" then who()
		elseif c == "bye" then nap("bye") end
		if d.phase == "talk" then
			if d.berries < 3 and jamJar() == 0 then
				if not d.hatSaid and c ~= "bye" then
					d.hatSaid = true
					line("no_jam", { anim = "talk", wait = 0.5 })
				end
				berries()
			else M:goal("talk") end
			mood(if d.phase == "talk" then "listen" else "sleep")
		end
		busy = false
	end)
	if ally == "kind" then mood("wave", "happy") elseif ally == "wronged" then mood("sad", "sad") end
	while not d.done do
		local dt = M:wait(0.2)
		if d.phase == "talk" and not busy then
			d.quiet += dt
			if d.quiet > TUNE.doze then nap("doze") end
		elseif d.phase == "nap" and d.quiet then
			d.quiet = 0
		end
	end
	for _, h in ropes do h.enable(false) end
	talk.enable(false)
	-- the far bank keeps a few willow bundles for friends
	if M.data.way == "riddle" or M.data.way == "jam" then
		mood("wave", "happy")
		for i = 5, 8 do
			local at = M:marker("Forage" .. i).Position
			M:actor("reeds", CFrame.new(M:ground(at)), { Look = { scale = 0.8 } })
			local h
			h = M:prompt(CFrame.new(at + V3(0, 2, 0)), { action = "Take a bundle", object = "Willow, labelled FOR VISITORS", hold = 0.5, dist = 9 }, function(p) if M:give("willow", 1, p) then h.destroy() end end)
		end
	end
	M.prize = reward(M)
	M:home(if M.data.way == "riddle" or M.data.way == "jam" then 45 else 25)
	return M.prize
end
return Kit.mission({ id = "bridge", area = "Area_bridge", minutes = 6, play = play, finish = reward })
