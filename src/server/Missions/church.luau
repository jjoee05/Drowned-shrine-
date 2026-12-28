--!nonstrict
-- 5 THE DROWNED BELL. St Bride's-under-Water. The serpent is blind down here: it feels ripples and it hears bells, nothing else. Dry stone is safe, still water is safe, hurry is not.  Owner: missions.
-- Miss Glim (gone fifteen years, and flat) sings four notes; the bell she means answers with a shimmer. Ring them in her order and it lays its chin on the altar: draw the thing out of its throat (KIND).
-- Or ring the bell past the altar, which is inside the flood gates, and drop both gates behind it: prise off scales while the hinges last (GREEDY), or change your mind and haul one up.
-- WRONG: after the second bell another voice joins in, nearer and lovelier, with the last two bells changed round. She is in tune. She stands where the water is over your head. Nothing ripples round her.
--   Flick water at a singer to see; a finger to the lips to decide. Left alone she spoils the ending; shush the right one and it is the better night. Shush Miss Glim and you deserve what you hear.
-- Cues: ch_begin ch_sing ch_flick ch_echo ch_gone ch_rope ch_stroke ch_judge ch_swing ch_toll ch_still ch_heat ch_strike ch_bite ch_gates ch_reach ch_letgo ch_touch ch_pass gutter     Inputs: pull {t,side}  letgo {}  reach {on}
local Kit = require("./_kit")
local Eyes = require("./_wood_eyes")
local Loop = require("./_church_loop")
local Actor = Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
Kit.Lines.text.church = require("./_church_words")
local TUNE = {
	quiet = 0.3, fill = 0.42, cool = 0.2, deep = 1.35, close = 2.6, -- how fast ripples add up: walking about 9 s, running 3.5 s
	bite = 28, r = 5.5, reach = 25, warn = 1.35, rest = 7,
	rise = 0.3, fall = 0.22, slack = 0.26, hum = 6, humMore = 4.5,
	touch = 12, prise = 0.17, hinge = 0.014, draw = 6,
}
local GLIM = { groups = { body = "tall", outfit = "dress", cloak = "none", head = "round", nose = "button", hair = "bun", beard = "none", hat = "none", extra = "scarf" }, colors = { skin = "#b7c6c4", outfit = "#4d6b6c", hair = "#6f7f80", trim = "#93a9a5", eyes = "#dfeee9" } }
local function reward(M)
	local d = M.data
	local m = {}
	if (d.n or 0) >= 1 then m.moonwater = 1 end
	if (d.tolls or 0) >= 2 then m.brass = 1 end
	local best
	if d.way == "kind" then
		m.serpent = if d.startled then 1 elseif d.left then 1 elseif d.spotted then 3 else 2
		m.moonwater = 2
		m.yew = if d.spotted then 2 else 1
		best = M:line(if d.startled then "best_kind" elseif d.left then "best_left" elseif d.spotted then "best_flat" else "best_left")
	elseif d.way == "free" then
		m.serpent, m.moonwater = 1, 2
		best = M:line("best_free")
	elseif d.way == "greedy" then
		m.serpent = d.scales
		best = M:line("best_greedy", { n = d.scales })
	end
	return { success = d.way ~= nil, materials = m, best = best }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local function clock() return workspace:GetServerTimeNow() end
	d.phase, d.n, d.tolls, d.scales, d.bites, d.heat, d.wrongs = "wade", 0, 0, 0, 0, {}, 0
	local exit = M:marker("Exit").Position
	local pts = {}
	for i, cf in M:markers("Serpent", 8) do pts[i] = V3(cf.Position.X, cf.Position.Y + 0.6, cf.Position.Z) end -- on the water
	local W = Loop.new(pts)
	local level = pts[1].Y
	local altar = M:marker("Altar").Position
	local altarS = W.near(altar - V3(0, 0, 17))
	local order = M:shuffle({ 1, 2, 3, 4 })
	d.order = order
	d.echo = { order[1], order[2], order[4], order[3] }

	-- ── what stands in here ──
	local bells = {}
	for i, cf in M:markers("Bell", 4) do
		local a = M:actor("church_bell", cf * CFrame.new(0, 0, 1), { Anim = "rest" }, nil, "bell")
		bells[i] = { i = i, cf = cf, a = a, s = (W.near(cf.Position)), hum = 0, amp = 0 }
	end
	local gates, levers = {}, {}
	for i = 1, 2 do
		local cf = M:marker("Lever" .. i)
		gates[i] = { s = (W.near(M:marker("Gate" .. i).Position)), shut = false, group = M:group("Gate" .. i) }
		levers[i] = M:actor("lever", cf, { Anim = "rest" }, nil, "lever")
	end
	d.gates, d.bells = gates, bells
	for i, p in { { -23.6, 6 }, { 23.8, 18 }, { -23.6, -52 }, { 23.8, -26 }, { -23.6, 34 } } do -- stone people, up to their waists
		local o = M:marker("Bell1").Position - V3(-25.4, 0.6, 20)
		M:actor("statue_angel", CFrame.new(o + V3(p[1], -2, p[2])) * CFrame.Angles(0, math.rad(if p[1] < 0 then -90 else 90) + M:rand(-0.3, 0.3), 0), { Look = { scale = M:rand(0.72, 0.86) } }, nil, "statue")
	end
	local start = W.near(altar - V3(0, 0, 17))
	local sp, sd = W.at(start)
	local S: any = { s = start, dir = 1, mode = "roam", cool = os.clock() + 8, depth = 6, look = sd, a = M:actor("serpent", CFrame.lookAt(sp, sp + sd), { Anim = "swim", Depth = 6 }, nil, "serpent") }
	d.serpent = S
	local glimAt = altar + V3(4, 0, 21)
	local glim: any = M:actor("customer", Kit.face(V3(glimAt.X, level - 2, glimAt.Z), V3(0, 0, 1)), { Look = GLIM, Anim = "idle", Mood = "tired", Tells = "FrostBreath", Sings = "flat" }, nil, "singer")
	local echo: any = nil
	d.glim = glim
	local plaque = M:marker("Bell1").Position + V3(34.6, 2.4, 24.6)
	M:keep("ch_begin", { bells = { bells[1].a, bells[2].a, bells[3].a, bells[4].a }, levers = levers, serpent = S.a, glim = glim, level = level, plaque = plaque, text = "RING WHAT YOU ARE SUNG\nMiss P. Glim, soprano\nA quarter-tone flat, and much loved", stones = M:markers("Dry", 6) })
	M:prompt(CFrame.new(plaque - V3(0, 2, 0)), { action = "Read the plaque", object = "St Bride's-under-Water", dist = 9 }, function()
		M:toast(if d.read then "plaque2" else "plaque", "info")
		d.read = true
	end)
	M:goal("wade")

	local function shutList()
		local l = {}
		for _, g in gates do if g.shut then table.insert(l, g.s) end end
		return l
	end
	local function inCell() return W.between(S.s, gates[1].s, gates[2].s) end -- the water behind the altar
	local function wet(p) return M:feet(p).Y < level - 0.7 and M:pos(p).Z < bells[1].cf.Position.Z + 27 end
	local release: any = function() end -- filled in below: takes hands off ropes and out of mouths

	-- ── the bite ──
	local function strike(pick, quick)
		S.mode = "strike"
		M:spawn(function()
			local at = pick()
			if at then S.a:SetAttribute("LookAt", at + V3(0, 2, 0)) end
			M:sound("serpent_hiss", S.a.Position, { vol = 0.9 })
			if not S.up then
				M:anim(S.a, "surface")
				M:sound("splash", S.a.Position, { pitch = 0.6 })
				M:wait(1.4)
			else M:wait(0.3) end
			at = pick()
			if at and S.mode == "strike" then
				local root = S.a.Position
				local v = (at - root) * FLAT
				local to = V3(root.X, level, root.Z) + (if v.Magnitude > TUNE.reach then v.Unit * TUNE.reach else v)
				local warn = TUNE.warn + 0.12 * easy - (if quick then 0.2 else 0)
				S.a:SetAttribute("Aim", to + V3(0, 0.6, 0))
				S.a:SetAttribute("LookAt", nil)
				M:cue("ch_strike", { at = to, r = TUNE.r, t = clock() + warn, from = clock() })
				M:wait(warn - 0.72)
				Actor.anim(S.a, "lunge")
				M:wait(0.72)
				M:cue("ch_bite", { at = to })
				M:sound("splash", to, { vol = 1, pitch = 0.5 })
				M:sound("slam", to, { vol = 0.6 })
				for _, p in M:up() do
					if ((M:pos(p) - to) * FLAT).Magnitude < TUNE.r then
						local got = M:hurt(p, TUNE.bite * (1 - 0.15 * easy), root, { noward = true })
						if got == "hit" then
							d.bites += 1
							release(p)
							M:push(p, Kit.unit((M:pos(p) - root) * FLAT) * 34 + V3(0, 8, 0), 0.3)
							M:toast("bite", "bad")
						end
					end
				end
				for p in d.heat do d.heat[p] = math.min(d.heat[p], 0.35) end
				M:wait(1.1)
			end
			S.a:SetAttribute("Aim", nil)
			S.cool = os.clock() + TUNE.rest * (if #M:up() > 2 then 0.65 else 1) + easy * 2
			if S.mode ~= "strike" then return end
			S.up = false
			if S.ring then S.mode = "go" else
				S.mode = "roam"
				M:anim(S.a, "swim")
			end
		end)
	end
	local function swim(to, speed, dt) -- → distance left along the water, blocked
		local way = W.route(S.s, to, shutList())
		if not way then -- as far as the bars
			local f = (to - S.s) % W.len
			way = if f < W.len / 2 then f else f - W.len
		end
		if math.abs(way) < 0.5 then return 0, false end
		S.dir = if way > 0 then 1 else -1
		local by = S.dir * math.min(math.abs(way), speed * dt)
		local s, blocked = W.step(S.s, by, shutList())
		S.s = s
		S.speed = if blocked then 0 else speed
		M:anim(S.a, "swim")
		return math.abs(way) - math.abs(by), blocked
	end
	local function place(dt)
		local p, dir = W.at(S.s)
		S.depth += ((S.want or 3) - S.depth) * math.min(1, dt * 1.6)
		if math.abs((S.a:GetAttribute("Depth") or 0) - S.depth) > 0.05 then S.a:SetAttribute("Depth", S.depth) end
		local want = S.face or dir * S.dir
		S.look = Kit.unit(S.look:Lerp(want, math.min(1, dt * 3)), want)
		local at = S.a.Position
		at = at:Lerp(p, math.min(1, dt * 6))
		Actor.move(S.a, CFrame.lookAt(V3(at.X, level, at.Z), V3(at.X, level, at.Z) + S.look), S.speed or 0)
	end

	-- ── ropes ──
	local ringers = {} -- [player] = { bell, a, st, n, loud }
	d.ringers = ringers
	local tollFn
	local function offRope(p)
		local r = ringers[p]
		if not r then return end
		ringers[p] = nil
		r.bell.by = nil
		if M:root(p) then M:hold(p, false) end
		M:cueTo(p, "ch_rope", { on = false })
		r.bell.h.enable(true)
	end
	local function nextStroke(p, r, from)
		r.n += 1
		r.st = { i = r.n, t = from + 0.85 + 0.6 * math.min(1, r.a), side = if r.n % 2 == 1 then 1 else 2 }
		M:cueTo(p, "ch_stroke", { i = r.st.i, t = r.st.t, side = r.st.side, a = r.a })
	end
	local function judge(p, r, q, lifted)
		local st, b = r.st, r.bell
		if q > 0 then r.a = math.min(1.2, r.a + TUNE.rise * (0.35 + 0.75 * q)) else r.a = math.max(0, r.a - TUNE.fall) end
		r.miss = if q > 0 then 0 else (r.miss or 0) + 1
		M:cueTo(p, "ch_judge", { i = st.i, q = q, a = r.a, lifted = lifted })
		M:cue("ch_swing", { i = b.i, a = r.a, t = st.t, dir = if st.side == 1 then 1 else -1 })
		if q > 0 then M:sound("rope_heave", b.a.Position, { vol = 0.4 }) else M:sound("creak", b.a.Position, { vol = 0.5 }) end
		if r.a >= 1 and q > 0.25 then
			r.loud += 1
			tollFn(b, p, r.loud)
		end
		if r.loud >= 3 or r.miss >= 4 then
			if r.miss >= 4 then M:toast("dropped", "info") end
			M:spawn(function() M:wait(0.5) offRope(p) end)
			r.st = nil
			return
		end
		nextStroke(p, r, math.max(st.t, clock() - 0.2))
	end
	M:on("pull", function(p, v)
		local r = ringers[p]
		if not r or not r.st or type(v.t) ~= "number" or v.t ~= v.t then return end
		local now, st = clock(), r.st
		local t = math.clamp(v.t, now - 0.3, now + 0.05) -- when the button went down, give or take the wire
		local err = t - st.t
		if err < -0.55 then return end -- that was for nothing at all
		if err < -0.3 and r.a > 0.7 and not r.lift then -- holds on far too early: a tower bell weighs more than you do
			r.lift = true
			local at = M:root(p).CFrame
			M:hold(p, true, at + V3(0, 4.5, 0))
			M:toast("lifted", "info")
			M:award(p, M:line("award_up"))
			M:spawn(function()
				M:wait(1.1)
				if ringers[p] == r then M:hold(p, true, at) end
			end)
			judge(p, r, 0, true)
			return
		end
		judge(p, r, if v.side ~= st.side then 0 else Kit.clamp01(1 - (math.abs(err) - 0.05 - 0.02 * easy) / (TUNE.slack + 0.03 * easy)))
	end)
	M:on("letgo", function(p) release(p) end)
	-- a bell that has been rung hums, and what hums can be found
	function tollFn(b, p, loud)
		local now = os.clock()
		local again = b.hum > now
		b.hum = now + TUNE.hum + TUNE.humMore * loud
		b.still.enable(true)
		d.tolls += 1
		M:sound("bell_tower", b.a.Position, { pitch = 0.62 + 0.13 * b.i, vol = 0.7 + 0.15 * loud, rolloff = 260 })
		M:cue("ch_toll", { i = b.i, loud = loud })
		if d.phase == "wade" then d.phase = "bells" end
		if d.tolls == 1 then M:toast("first_toll", "info") end
		local angry = false
		if loud == 1 and d.phase == "bells" and d.n < 4 then
			if order[d.n + 1] == b.i then
				d.n += 1
				if d.tolls > 1 then M:toast("right", "good") end
				M:goal(if d.n == 4 then "altar" elseif echo then "two" else "bells")
			elseif d.n == 0 or b.i ~= order[d.n] or not again or (echo and d.echo[d.n + 1] == b.i) then -- ringing on while it hums only keeps it there
				angry = true
				d.wrongs += 1
				if echo and d.echo[d.n + 1] == b.i then
					d.fooled = (d.fooled or 0) + 1
					M:toast("wrong_echo", "bad")
				else M:toast("wrong", "bad") end
			end
		end
		S.ring = { b = b, loud = loud, angry = angry or (S.ring ~= nil and S.ring.b == b and S.ring.angry) }
		if S.mode == "roam" or S.mode == "hunt" or S.mode == "listen" and (W.near(b.cf.Position) - S.s) % W.len > 1 or S.mode == "go" then
			S.mode = "go"
			S.up = false
		end
	end
	for i, b in bells do
		b.h = M:prompt(b.cf * CFrame.new(0, 2.4, -0.8), { action = "Take the rope", object = ({ "The bell by the door", "The bell by the pulpit", "The bell in the choir", "The bell past the altar" })[i], hold = 0.25, dist = 8 }, function(p)
			if b.by or ringers[p] then return end
			b.by = p
			b.h.enable(false)
			local r = { bell = b, a = if b.hum > os.clock() then 0.75 else 0, n = 0, loud = 0 }
			ringers[p] = r
			local at = b.cf * CFrame.new(0, 3, -2.1)
			M:hold(p, true, CFrame.lookAt(at.Position, V3(b.a.Position.X, at.Position.Y, b.a.Position.Z)))
			M:cueTo(p, "ch_rope", { on = true, i = i })
			if not d.rung then
				d.rung = true
				M:goal("ring")
			end
			nextStroke(p, r, clock() + 0.7)
		end)
		b.still = M:prompt(b.cf * CFrame.new(0, 4.6, 0.4), { action = "Still the bell", object = "It's humming", hold = 0.7, dist = 8, name = "Still" }, function()
			if b.by or b.hum < os.clock() then return end
			b.hum = 0
			b.still.enable(false)
			M:cue("ch_still", { i = i })
			M:toast("stilled", "info")
		end)
		b.still.enable(false)
	end

	-- ── gates ──
	local function gate(i, shut)
		local g = gates[i]
		g.shut = shut
		g.moved = os.clock()
		M:keep("ch_gates", { shut = { gates[1].shut, gates[2].shut }, i = i, t = clock() })
		M:sound(if shut then "gate" else "chain", M:marker("Gate" .. i).Position, { vol = 0.9 })
		if g.group then
			M:spawn(function()
				M:wait(if shut then 0.7 else 1.5)
				if g.shut ~= shut or (g.group:GetAttribute("Down") == true) == shut then return end
				g.group:SetAttribute("Down", shut)
				for _, p in g.group:GetDescendants() do if p:IsA("BasePart") then p.CFrame += V3(0, if shut then -9 else 9, 0) end end
			end)
		end
	end
	local function setLevers()
		for i, g in gates do
			local pr = g.h.prompt
			pr.ActionText, pr.HoldDuration = if g.shut then "Haul the gate up" else "Drop the gate", if g.shut then 1.4 else 0.35
		end
	end
	for i, g in gates do
		g.h = M:prompt(M:marker("Lever" .. i) * CFrame.new(0, 3, 0), { action = "Drop the gate", object = if i == 1 then "Left-hand gate" else "Right-hand gate", hold = 0.35, dist = 8 }, function(p)
			if g.moved and os.clock() - g.moved < 1.5 or d.phase == "calm" or d.phase == "burst" then return end
			d.by = p
			gate(i, not g.shut)
			M:toast(if g.shut then "gate" else "gate_up", "info")
			setLevers()
		end)
	end

	-- ── the ones who sing ──
	local function sing(a, notes, flat, vol)
		local t0 = clock() + 0.3
		M:cue("ch_sing", { a = a, notes = notes, t = t0, gap = 0.95, flat = flat, vol = vol })
		M:anim(a, if flat then "talk" else "offer") -- the lovely one holds out her hands. Her mouth is a little open, and stays so
		M:wait(0.95 * #notes + 0.6)
		if a.Parent then M:anim(a, "idle") end
	end
	local function hushEcho(p)
		if not echo or d.spotted then return end
		d.spotted = true
		local at, a = echo.Position, echo
		echo = nil
		d.echoA = nil
		M:cue("ch_gone", { a = a, at = at })
		M:sound("hushed_die", at, { vol = 0.5, pitch = 0.7 })
		M:toast("hush_echo", "good")
		M:flag("glimHeard", true) -- Miss Glim knows somebody can tell the difference
		if p then M:award(p, M:line("award_flat")) end
		if d.phase == "bells" then M:goal("bells") end
		M:spawn(function()
			M:wait(2.4)
			for _, h in d.echoH do h.destroy() end
			a:Destroy()
			M:wait(2)
			if d.phase ~= "burst" then M:toast("hush_echo2", "good") end
		end)
	end
	local function singerPrompts(a, real)
		local hush
		local flicked = 0
		local flick = M:prompt(a, { action = "Flick water at her", object = "Singing", dist = 9 }, function(p)
			if real and glim:GetAttribute("Cross") then return end
			flicked += 1
			M:cue("ch_flick", { a = a, at = a.Position, rings = real })
			M:sound("splash", a.Position, { vol = 0.3, pitch = 1.6 })
			hush.enable(true)
			if real then
				a:SetAttribute("Mood", "angry")
				M:anim(a, "shake")
				M:toast("flick_glim", "info")
				M:spawn(function()
					M:wait(2)
					a:SetAttribute("Mood", "tired")
				end)
			else M:toast("flick_echo", "info") end
		end)
		hush = M:prompt(M:part(CFrame.new(a.Position + V3(0, 6.4, 0))), { action = "Put a finger to your lips", object = "Her", hold = 0.8, dist = 9 }, function(p)
			if not real then
				hushEcho(p)
				return
			end
			if d.sulk then return end
			d.sulk = true
			M:toast("hush_glim", "bad")
			M:award(p, M:line("award_shush"))
			M:anim(a, "angry")
			M:wait(28 - 5 * easy)
			d.sulk = nil
			M:anim(a, "idle")
			M:toast("hush_glim_back", "info")
		end)
		return { flick, hush }
	end
	singerPrompts(glim, true)
	local function moveEcho(at, look)
		Actor.move(echo, Kit.face(V3(at.X, level - 2, at.Z), look), 0) -- the same height everywhere, whatever is or isn't under her feet
		d.echoH[2].part.CFrame = CFrame.new(echo.Position + V3(0, 6.4, 0))
	end
	local function appear()
		local p = M:up()[1] and M:pick(M:up())
		if not p then return end
		local me, best, bs = M:pos(p), nil, math.huge
		for _, s in { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 } do -- over a canal, some way off, where nobody is looking
			local at = W.at(s / 10 * W.len)
			local dd = ((at - me) * FLAT).Magnitude
			local score = math.abs(dd - 30) + (if Eyes.anyone(M, at - V3(0, 2, 0), 1.5, 6, 90) then 60 else 0) + (if ((at - glim.Position) * FLAT).Magnitude < 24 then 40 else 0)
			if score < bs then best, bs = at, score end
		end
		echo = M:actor("customer", Kit.face(V3(best.X, level - 2, best.Z), me - best), { Look = GLIM, Anim = "idle", Mood = "happy", Tells = "StillChest", Sings = "true" }, nil, "singer")
		d.echoA = echo
		d.echoH = singerPrompts(echo, false)
		d.echoT = os.clock()
		M:toast("two", "info")
		M:goal("two")
	end
	M:spawn(function() -- verse after verse
		M:waitFor(function() local p = M:nearest(glim.Position) return p and M:pos(p).Z < glim.Position.Z + 84 end, 14)
		local turn = 0
		while d.phase == "wade" or d.phase == "bells" do
			turn += 1
			if echo and turn % 2 == 0 then sing(echo, d.echo, false, 1) elseif not d.sulk then sing(glim, order, true, if echo then 0.6 else 1) end
			if turn == 1 and M.goalKey == "wade" then M:goal("bells") end
			M:wait(if echo then 2.6 else 5)
			if d.n >= 2 and d.n < 4 and not echo and not d.spotted and d.phase == "bells" then
				Eyes.gutter(M, 1.6, 0.9, function(on) if on then appear() end end)
			end
		end
	end)
	local echoNext = 0
	local function echoStep(now)
		if not echo or d.phase ~= "bells" then return end
		local p, pd = M:nearest(echo.Position)
		if not p or now < echoNext then return end
		if Eyes.anyone(M, echo.Position, 1.4, 6, 90) then return end
		if pd < 9 and now - d.echoT > 14 and now > (d.touchT or 0) then
			d.touchT, echoNext = now + 26 + 14 * (d.touched or 0), now + 5
			d.touched = (d.touched or 0) + 1
			local back = M:look(p) * FLAT
			moveEcho(M:pos(p) - Kit.unit(back) * 3.4, back)
			M:cueTo(p, "ch_touch", {})
			M:hurt(p, TUNE.touch * (1 - 0.2 * easy), echo.Position, { noward = true, sure = true })
			d.heat[p] = math.min(1, (d.heat[p] or 0) + 0.5)
			release(p)
			M:toast("touch", "bad")
			M:spawn(function()
				M:wait(3)
				if echo then moveEcho(W.at((W.near(M:pos(p))) + 34), back) end
			end)
			return
		end
		echoNext = now + 3.5
		local v = (M:feet(p) - echo.Position) * FLAT
		if v.Magnitude > 60 then moveEcho(W.at((W.near(M:pos(p))) + 24), v) elseif v.Magnitude > 7.5 then moveEcho(echo.Position + v.Unit * math.min(7, v.Magnitude - 6), v) end
	end

	-- ── ten times a second ──
	local passT, sent = 0, {}
	local function hottest()
		local best, bh = nil, 0
		for _, p in M:up() do
			local h = d.heat[p] or 0
			if h > bh and (wet(p) or S.up or ringers[p]) then best, bh = p, h end
		end
		return best, bh
	end
	local function near(p) return ((M:pos(p) - S.a.Position) * FLAT).Magnitude end
	M:every(0.1, function(dt)
		local now = os.clock()
		for p in ringers do if not M:isUp(p) or not table.find(M:players(), p) then offRope(p) end end
		for p, r in ringers do if r.st and clock() > r.st.t + 0.5 then judge(p, r, 0) end end
		for _, b in bells do
			if b.hum > 0 and b.hum < now then
				b.hum = 0
				b.still.enable(false)
			end
		end
		local awake = d.phase ~= "calm" and d.phase ~= "done" and d.phase ~= "trapped"
		for _, p in M:up() do -- ripples
			local h, n, w = d.heat[p] or 0, M:noise(p), wet(p)
			local listening = S.up and near(p) < 27
			if ringers[p] then n = if listening then 0.45 else TUNE.quiet + 0.001 elseif M:isHeld(p) then n = 0 end -- nobody can ring and hide
			if awake and (w or listening or ringers[p]) and n > TUNE.quiet then
				h += dt * (n - TUNE.quiet + (if ringers[p] and not listening then 0 else 0.04)) * TUNE.fill * (if M:feet(p).Y < level - 3 then TUNE.deep else 1) * (if listening then TUNE.close else 1) * (1 - 0.15 * easy)
			else h -= dt * TUNE.cool end
			h = Kit.clamp01(h)
			d.heat[p] = h
			local s = math.floor(h * 25 + 0.5) / 25
			if sent[p] ~= s then
				sent[p] = s
				M:cueTo(p, "ch_heat", { k = s, wet = w })
			end
			if awake and S.mode ~= "strike" and not S.up and w and near(p) < 11 and now - passT > 9 and (S.speed or 0) > 1 then -- something goes by
				passT = now
				M:cueTo(p, "ch_pass", { from = S.a.Position })
				if not d.passed then
					d.passed = true
					M:toast("pass", "info")
				end
			end
		end
		echoStep(now)
		S.speed = 0
		if S.mode == "roam" then
			local p, h = hottest()
			if d.n >= 4 and d.phase == "bells" then S.mode = "altar" end
			S.want = if h > 0.5 then 0.15 elseif now % 23 < 6 then 0.4 else 3.4
			if p and h >= 1 and now > S.cool then
				S.mode, S.prey = "hunt", p
			elseif p and h > 0.5 then swim(W.near(M:pos(p)), 10, dt)
			else
				if now > (S.visitT or 0) then -- it goes to see who is there, and then goes by
					S.visitT = now + M:rand(14, 24)
					local q = M:up()[1] and M:pick(M:up())
					S.visit = q and d.phase ~= "wade" and (W.near(M:pos(q)) + S.dir * 24) % W.len or nil
				end
				local left, blocked = 0, false
				if S.visit then
					left, blocked = swim(S.visit, 8.5, dt)
					if left < 1 then S.visit = nil end
				else left, blocked = swim((S.s + S.dir * 20) % W.len, 6.5, dt) end
				if blocked then S.dir, S.visit = -S.dir, nil end
			end
		elseif S.mode == "hunt" then
			local p = S.prey
			S.want = 0.15
			if not table.find(M:up(), p) or not wet(p) and (d.heat[p] or 0) < 0.45 then S.mode, S.cool = "roam", now + 3 else
				local left, blocked = swim(W.near(M:pos(p)), if d.phase == "burst" then 21 else 19, dt)
				if left < 2 or near(p) < 15 or blocked then
					if near(p) < TUNE.reach + TUNE.r then strike(function() return table.find(M:up(), p) and M:pos(p) or nil end) else S.mode, S.cool = "roam", now + 3 end
				end
			end
		elseif S.mode == "go" then
			local r = S.ring
			S.want = 0.15
			local left, blocked = swim(r.b.s, 11 + 4.5 * r.loud, dt)
			if blocked and not W.route(S.s, r.b.s, shutList()) then
				if now - (d.knock or -30) > 15 then
					d.knock = now
					M:toast("gate_knock", "info")
					M:sound("gate", S.a.Position, { vol = 0.5, pitch = 1.3 })
				end
				if r.b.hum < now then S.mode, S.ring = "roam", nil end
			elseif left < 0.6 then
				S.mode, S.up, S.upT = "listen", true, now
				Actor.anim(S.a, "surface")
				M:sound("splash", S.a.Position, { pitch = 0.6 })
				M:sound("serpent_move", S.a.Position, {})
				S.a:SetAttribute("LookAt", r.b.a.Position + V3(0, 5, 0))
				if d.phase == "bells" and (d.listenT or 0) + 40 < now then
					d.listenT = now
					M:goal("listen")
					M:spawn(function()
						M:wait(7)
						if d.phase == "bells" and M.goalKey == "listen" then M:goal(if d.n == 4 then "altar" elseif echo then "two" else "bells") end
					end)
				end
			end
		elseif S.mode == "listen" then
			local r = S.ring
			local t = now - S.upT
			if t > 2.2 then M:anim(S.a, "listen") end
			local p, h = hottest()
			if t > 1.6 and r and r.angry then
				r.angry = false
				strike(function()
					local best, bd = r.b.cf.Position, 24
					for _, q in M:up() do if near(q) < bd then best, bd = M:pos(q), near(q) end end
					return best
				end, true)
			elseif t > 2 and p and h >= 1 and near(p) < TUNE.reach + 4 then strike(function() return table.find(M:up(), p) and M:pos(p) or nil end, true)
			elseif not r or r.b.hum < now then
				S.ring, S.up, S.mode, S.cool = nil, false, if d.n >= 4 then "altar" else "roam", now + 2.5
				S.a:SetAttribute("LookAt", nil)
				M:anim(S.a, "swim")
			end
		elseif S.mode == "altar" then
			S.want = 0.15
			for i, g in gates do
				if g.shut then
					gate(i, false)
					M:toast("gate_lift", "info")
					setLevers()
				end
			end
			if swim(altarS, 13, dt) < 0.6 then
				S.mode, d.phase = "calm", "calm"
				S.face = V3(0, 0, 1)
				M:anim(S.a, "calm")
			end
		end
		if d.phase == "bells" or d.phase == "wade" then
			if gates[1].shut and gates[2].shut and inCell() and S.mode ~= "strike" and S.mode ~= "altar" and now - math.max(gates[1].moved, gates[2].moved) > 0.8 then
				d.phase, S.mode, S.ring, S.up = "trapped", "trapped", nil, false
				S.s, S.face = altarS, V3(0, 0, 1)
				S.a:SetAttribute("LookAt", nil)
				S.a:SetAttribute("Tight", 0)
				M:anim(S.a, "trapped")
			end
		end
		place(dt)
	end)

	-- ── KIND: a hand in its mouth ──
	local reacher, on = nil, false
	release = function(p)
		offRope(p)
		if reacher == p then
			reacher, on = nil, false
			if M:root(p) then M:hold(p, false) end
			M:cueTo(p, "ch_reach", { on = false })
		end
	end
	M:on("reach", function(p, v) if p == reacher then on = v.on == true end end)
	local function kind()
		for p in ringers do offRope(p) end
		for _, b in bells do b.h.enable(false) end
		M:toast("calm", "good")
		M:goal("calm")
		M:bars({})
		if glim.Parent then Actor.move(glim, Kit.face(altar + V3(-4.5, -2.6, 9.5), V3(0, 0, -1)), 0) end
		if echo then moveEcho(altar + V3(17, 0, 2), V3(-1, 0, -0.4)) end
		local k, got, over, idle = 0, 0, 0, 0
		local spot = altar + V3(0, 0, -8.6)
		local h = M:prompt(CFrame.new(spot + V3(0, 1.6, 0)), { action = "Reach in", object = "Between the teeth", hold = 0.8, dist = 8 }, function(p)
			if reacher or got >= 1 then return end
			reacher, on, k, over = p, false, 0.3, 0
			M:hold(p, true, CFrame.lookAt(altar + V3(0, 3, -3.6), altar + V3(0, 2, -20)))
			M:cueTo(p, "ch_reach", { on = true, k = k, lo = 0.4, hi = 0.7, got = got })
			M:goal("reach")
		end)
		local t0, sang = os.clock(), false
		while got < 1 do
			local dt = M:wait(0.1)
			local p = reacher
			if p and (not M:isUp(p) or not table.find(M:players(), p)) then
				release(p)
				reacher, p = nil, nil
			end
			h.enable(p == nil)
			if not p then
				idle += dt
				if idle > 80 then
					d.left = true
					break
				end
				continue
			end
			idle = 0
			local t = os.clock() - t0
			local mid = 0.52 + 0.2 * math.sin(t * 1.15) + 0.06 * math.sin(t * 2.7) -- it swallows
			local lo, hi = mid - 0.15 - 0.02 * easy, mid + 0.15 + 0.02 * easy
			k = Kit.clamp01(k + dt * (if on then 0.62 else -0.55))
			if k >= lo and k <= hi then got = math.min(1, got + dt / TUNE.draw) end
			over = if k > hi + 0.1 then over + dt else 0
			if over > 0.3 then
				over, k = 0, 0.15
				got = math.max(0, got - 0.12)
				M:hurt(p, 7, spot, { tick = true, noward = true })
				M:toast("flinch", "bad")
				M:cue("ch_flinch", { p = p.UserId })
				M:sound("serpent_hiss", spot, { vol = 0.5, pitch = 1.3 })
			end
			M:cueTo(p, "ch_reach", { on = true, k = k, lo = lo, hi = hi, got = got })
			M:bars({ { label = "Nearly out", value = got, max = 1, color = "#8fd0c8" } })
			if got > 0.55 and not sang then
				sang = true
				if echo then
					M:cue("ch_sing", { a = echo, notes = d.echo, t = clock(), gap = 0.4, flat = false, vol = 1.3 })
					S.a:SetAttribute("Mood", "angry")
					M:sound("serpent_hiss", spot, { vol = 1 })
					M:toast("perfect", "bad")
					M:cueTo(p, "ch_letgo", { t = clock() + 1.5 + 0.25 * easy })
					M:waitFor(function() return reacher ~= p or d.spotted end, 1.5 + 0.25 * easy)
					if d.spotted then
						S.a:SetAttribute("Mood", nil)
					else
						d.startled = true
						if reacher == p then
							release(p)
							M:hurt(p, 34, spot, { noward = true, sure = true })
							M:push(p, V3(0, 10, 34), 0.35)
						end
						M:cue("ch_bite", { at = spot })
						M:sound("serpent_roar", spot)
						break
					end
				else
					M:toast("verse", "good")
					M:spawn(sing, glim, order, true, 0.8)
				end
			end
		end
		h.destroy()
		M:bars({})
		local hand = reacher
		if reacher then release(reacher) end
		d.way = "kind"
		M:ally("serpent", "kind")
		if d.startled then
			M:toast("free_poor", "bad")
			M:flag("echoLoose", M.ctx.day or 1) -- something else came out of the church that night
		elseif d.left then M:toast("left", "info") else
			if hand then M:award(hand, M:line("award_hand")) end
			M:toast("free", "good")
			M:sound("heal", spot)
			M:fx("heal", CFrame.new(spot))
		end
		M.prize = reward(M)
		M:wait(2.2)
		M:anim(S.a, "sink")
		if d.spotted and not d.left then
			M:wait(1.5)
			M:toast("last", "good")
		end
		M:spawn(function()
			M:wait(4)
			d.phase = "done"
			if d.startled and echo then
				M:wait(3)
				M:toast("follow", "bad")
				moveEcho(altar + V3(0, 0, 60), V3(0, 0, 1))
			end
		end)
	end

	-- ── GREEDY: while the hinges last ──
	local function trapped()
		M:toast("trapped", "good")
		M:goal("trapped")
		setLevers()
		M:sound("serpent_roar", S.a.Position)
		local strain, warned, out, idle = 0, false, false, 0
		local h = M:prompt(CFrame.new(altar + V3(0, 1.6, -8.6)), { action = "Prise off a scale", object = "It's looking at you", hold = 1.3, dist = 8 }, function(p)
			if out or d.phase ~= "trapped" then return end
			d.scales += 1
			d.way = "greedy"
			idle = 0
			strain += TUNE.prise * M:rand(0.8, 1.25) * (1 - 0.1 * easy)
			M:toast(if d.scales <= 3 then "prise" else "strain", "info")
			M:sound("wood_crack", altar, { pitch = 1.4 })
			M:sound("serpent_hiss", S.a.Position, { vol = 0.7, pitch = 0.8 })
			M:cue("ch_prise", { n = d.scales })
			if d.scales == 3 then M:award(p, M:line("award_scales")) end
			M:ally("serpent", "wronged")
			M.prize = reward(M)
		end)
		while true do
			local dt = M:wait(0.1)
			strain += dt * TUNE.hinge
			idle += dt
			S.a:SetAttribute("Tight", Kit.clamp01(math.floor((1 - strain) * 10) / 10))
			M:bars({ { label = "The hinges", value = math.max(0, 1 - strain), max = 1, color = "#c98a5a" } })
			if strain > 0.65 and not warned then
				warned = true
				M:toast("strain", "bad")
				M:sound("gate", altar, { pitch = 0.6, vol = 0.8 })
			end
			if not gates[1].shut or not gates[2].shut then
				out = true
				h.destroy()
				M:bars({})
				S.face = nil
				if d.scales == 0 then
					d.way = "free"
					M:ally("serpent", "kind")
					M:toast("let_go", "good")
					M.prize = reward(M)
					M:anim(S.a, "sink")
					M:wait(3)
					d.phase = "done"
					M:home(50)
					return true
				end
				strain = 1
			end
			local all = #M:up() > 0
			for _, p in M:up() do if ((M:pos(p) - exit) * FLAT).Magnitude > 16 then all = false end end
			if all and d.scales > 0 then
				h.destroy()
				M:bars({})
				return true -- it's still in there. Nobody mentions it on the way home
			end
			if strain >= 1 then break end
		end
		h.destroy()
		M:bars({})
		M:toast("burst", "bad")
		M:sound("tree_crash", altar)
		M:sound("serpent_roar", S.a.Position)
		M:cue("shake", { k = 0.6, time = 1 })
		Actor.anim(S.a, "roar")
		for i, g in gates do
			if g.shut then gate(i, false) end
			g.h.enable(false)
		end
		S.face = nil
		S.a:SetAttribute("Mood", "angry")
		d.phase = if d.scales > 0 then "burst" else "bells"
		M:wait(2.6)
		S.mode, S.cool = "roam", os.clock() + 1
		if d.scales == 0 then -- nobody took anything: it is only cross. The song still stands
			S.a:SetAttribute("Mood", nil)
			for _, g in gates do g.h.destroy() end
			M:goal(if echo then "two" else "bells")
			return false
		end
		M:goal("burst")
		local t = 0
		while t < 50 do
			t += M:wait(0.25)
			local far = 0
			for _, p in M:up() do
				if wet(p) then d.heat[p] = math.max(d.heat[p] or 0, 0.72) end -- it has your scent, or whatever it is one leaves in water
				if ((M:pos(p) - exit) * FLAT).Magnitude > 16 then far += 1 end
			end
			if far == 0 and t > 1 then break end
		end
		return true
	end

	-- ── the night ──
	local shown = -1
	while true do
		M:wait(0.1)
		if d.n ~= shown and d.phase == "bells" then
			shown = d.n
			M:bars({ { label = "The round", value = d.n, max = 4, color = "#a57c45" } })
		end
		if d.phase == "calm" then
			kind()
			M:home(50)
			break
		elseif d.phase == "trapped" then
			if trapped() then break end
			shown = -1
		end
	end
	M.prize = reward(M)
	return M.prize
end
return Kit.mission({ id = "church", area = "Area_church", minutes = 7, combat = false, play = play, finish = reward })
