--!nonstrict
-- The Walking Wood, the part you see and feel. Owner: night. Rules and truth: server/Missions/wood. Aiming, pressing and carrying: Missions/_point.
--   trees you never catch moving, only having moved · a flash that roots one, and the light in its roots running out · the heartwood coming out of the seam under your wand · your own heart when one stands behind you
local Still = require("./_wood_still")
local Point = require("./_point")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local WARM = Color3.fromHex("#ffb45e")
return function(C)
	local Draw = C.Draw
	local trees, byActor, heart = {}, {}, nil
	local dark = Still.gutter(C)
	local pull = { k = 0, show = 0, v = 0, core = nil }
	local phase = "follow"
	local function lampOn(t)
		if t.lamp then return end
		t.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Shadows = 24, 0, false
		l.Parent = t.lamp
		t.light = l
	end
	local function setUp(a)
		local t = { a = a, scale = a:GetAttribute("Scale") or 0.75, small = a:GetAttribute("Small") == true, lean = 0, wob = 0, caught = a:GetAttribute("Caught") or 0, cf = a.CFrame, seed = (a:GetAttribute("Seed") or 1) % 97, hit = 0 }
		t.h = Still.hold(C, a, { r = if t.small then 1 else 2.4, h = 33 * t.scale, pose = function(cf, _, now)
			-- frozen in the middle of a step: the trunk leans the way it was going, one side of the roots off the ground
			local side = if t.foot then 1 else -1
			local tilt = t.lean * (if t.small then 0.26 else 0.03)
			local w = if t.small and t.wob > 0.01 then math.sin(now * 17) * 0.1 * t.wob else 0
			w += t.hit * math.sin(now * 42) * 0.03 -- struck: it shivers from the roots up
			t.cf = cf * CF(0, tilt * (if t.small then 1.2 else 2), 0) * CFrame.Angles(-tilt * 0.7, 0, side * tilt + w)
			return t.cf
		end })
		if not t.small then t.block = C:part({ Size = V3(3.6 * t.scale + 0.3, 14, 3.6 * t.scale + 0.3), Transparency = 1 }) end -- solid, on your own screen only
		table.insert(trees, t)
		byActor[a] = t
		if a:GetAttribute("Seam") then heart = t end
	end
	C:on("wo_begin", function(d) for _, a in d.trees do if a and not byActor[a] then setUp(a) end end end)
	local rootHint = false
	local thumpT = 0
	C:frame(function(dt, now)
		local me = C:me()
		local mine = me and me.Position or V3(0, 1e4, 0)
		local behind = 99
		for _, t in trees do
			if not t.a.Parent then
				if t.block then t.block.CanCollide = false end
				if t.light then t.light.Brightness = 0 end
				continue
			end
			local h = t.h
			if not h.seen then
				t.lean += ((if h.step then 1 else 0) - t.lean) * math.min(1, dt * 6)
				if h.moved > 2.4 then h.moved, t.foot = 0, not t.foot end
			end
			t.hit = math.max(0, t.hit - dt * 1.6)
			local c = t.a:GetAttribute("Caught") or 0
			if c ~= t.caught then t.caught, t.wob = c, 1 end
			t.wob = math.max(0, t.wob - dt * 0.22)
			local left = (t.a:GetAttribute("Rooted") or 0) - now
			if t.a:GetAttribute("Seam") then -- the honest light breathes, and it lights the ground
				lampOn(t)
				local b = 0.5 + 0.5 * math.sin(now * 1.35 + 0.35 * math.sin(now * 0.47))
				local g = 0.25 + 0.95 * b + 0.5 * pull.show
				local q = math.floor(g * 40) / 40
				if q ~= t.lastGlow then
					t.lastGlow = q
					t.a:SetAttribute("Glow", q)
				end
				t.lamp.CFrame = t.cf * CF(0.4 * t.scale, 6 * t.scale, -3.4 * t.scale)
				t.light.Color, t.light.Brightness, t.light.Range = WARM, 0.6 + 2.1 * b + 2 * pull.show, 18 + 10 * b
			elseif left > 0 then -- held by the roots: light in the ground that runs out, and stutters at the end
				lampOn(t)
				t.lit = true
				local k = math.min(1, left / 5)
				if left < 1.6 then k *= 0.55 + 0.45 * math.sin(now * 26) end
				t.lamp.CFrame = CF(t.cf.Position + V3(0, 1.1, 0))
				t.light.Color, t.light.Range, t.light.Brightness = t.rootColor or WARM, 13, 2.6 * k
			elseif t.lit then
				t.lit = false
				t.light.Brightness = 0
				C:sound("creak", t.cf.Position, { pitch = 0.6, vol = 0.8 })
			end
			if h.dist < 34 and now > (t.eyeT or 0) then -- they watch you back
				t.eyeT = now + 0.25
				t.a:SetAttribute("LookAt", (C:eye()))
			end
			if h.dist < 45 and not t.small and now > (t.leafT or now + t.seed % 5) then
				t.leafT = now + 5 + (t.seed * 3.1) % 6
				C:fx("leafburst", t.cf * CF(0, 20 * t.scale, 0), { n = 3, size = 0.6, color = "#b9bab0" })
			elseif not t.leafT then t.leafT = now + t.seed % 6 end
			local away = ((t.cf.Position - mine) * FLAT).Magnitude
			if t.block then
				t.block.CFrame = CF(t.cf.Position + V3(0, 7, 0))
				t.block.CanCollide = away > 2.6 * t.scale + 1.4
				if t ~= heart and not h.seen and left <= 0 and away < behind then behind = away end
			end
		end
		-- one stands behind you: your own heart says so before anything else does
		if behind < 17 and now > thumpT and (phase ~= "done") then
			local k = 1 - behind / 17
			thumpT = now + 0.95 - 0.5 * k
			C:sound("bench_thump", nil, { vol = 0.3 + 0.5 * k, pitch = 0.55 })
			C:rumble(0.15 + 0.4 * k, 0, 0.08)
			if not rootHint and behind < 12 then
				rootHint = true
				C:hint("Cast", "Turn round. Flash it")
				C:after(5, function() C:hint(nil) end)
			end
		end
	end)
	-- the light sings very quietly, so that it can be found by ear
	C:every(3.7, function() if heart and heart.a.Parent and heart.a:GetAttribute("Seam") and heart.h.dist < 110 then C:sound("wisp", heart.cf.Position + V3(0, 5, 0), { vol = 0.5, pitch = 0.8, rolloff = 110 }) end end)

	-- ── the press ──
	local P
	P = Point(C, { reach = 62, hold = true, wide = 4, pick = function(t)
		if t.kind == "heart" then return phase == "heart" and 1.6 or false end
		if t.kind == "lump" then return 1.4 end
		local x = t.actor and byActor[t.actor]
		return x ~= nil and (x.a:GetAttribute("Rooted") or 0) - C:now() < 1.5 -- one that is held already is not in the way
	end, feel = function(t, own, color, at, _)
		if not t then return end
		if t.kind == "lump" then return end
		if t.kind == "heart" then
			local eye, look = C:eye()
			local to = if own then P.tip() else at + V3(0, 0, 6)
			local s = Draw.stroke(at, to, 0.09, WARM, { trans = 0.15 }) -- a thread of light from the seam to your wand
			Draw.fade(s, 0.28)
			C:sound("wisp", at, { pitch = 0.75 + 0.6 * pull.k, vol = 0.8 })
			C:sound("creak_soft", at, { pitch = 0.7 + math.random() * 0.2, vol = 0.8 })
			C:fx("embers", CF(at, at + (eye - at)), { small = true, size = 0.5, time = 0.3 })
			pull.v += 1.5
			if own then
				C:shake(0.04, 0.1)
				C:rumble(0.25, 0.2, 0.08)
			end
			return
		end
		local x = byActor[t.actor]
		if not x then return end
		x.hit, x.rootColor = 1, Draw.color(color)
		lampOn(x)
		x.lamp.CFrame = CF(x.cf.Position + V3(0, 5, 0))
		x.light.Color, x.light.Range, x.light.Brightness = Draw.color(color), 30, 7
		C:fx("castHit", CFrame.lookAt(at, C:eye()), { color = color, power = 0.5 })
		C:fx("ringPulse", CF(x.cf.Position + V3(0, 0.3, 0)), { color = color, size = 1.2 })
		C:fx("leafburst", CF(x.cf.Position + V3(0, 18 * x.scale, 0)), { n = 12, size = 1, color = "#b9bab0" })
		C:sound("bolt_wood", at, { pitch = 0.7 })
		C:sound("tree_groan", at, { pitch = 1.25 + math.random() * 0.2, vol = 0.7 })
		if own then
			C:shake(0.1, 0.18)
			C:rumble(0.45, 0.5, 0.12)
		end
	end, sure = function(d)
		for _, i in d.also or {} do
			local q = P.targets["t" .. i]
			local x = q and byActor[q.actor]
			if x then
				x.hit, x.rootColor = 0.7, Draw.color(d.color)
				C:fx("castHit", CF(x.cf.Position + V3(0, 5, 0)), { color = d.color, power = 0.2 })
			end
		end
		if d.trick == "burn" then C:fx("embers", CF(d.at - V3(0, 4, 0)), { size = 2, time = 4 }) end
	end })
	P.lifted = function(_, own) if own then C:hint(nil) end end

	-- ── the heartwood ──
	C:on("wo_open", function(d)
		phase = "heart"
		pull.core = d.core
		C:drive(d.core, function(t)
			local h = heart
			if not h then return nil end
			local k = math.max(0, pull.show)
			return h.cf * CF(0.35 * h.scale + math.sin(t * 31) * 0.02 * math.min(1, pull.v), (5.2 + 0.25 * math.sin(t * 1.7)) * h.scale, -(0.4 + 4.4 * k) * h.scale) * CFrame.Angles(0, 0, math.rad(82))
		end)
		if not C.late then C:after(0.6, function() if pull.k < 0.05 then C:hint("Cast", "Hold. Draw it out") C.taught = false end end) end
		C:shake(0.1, 0.8)
	end)
	C:on("wo_pull", function(d)
		pull.k = d.k
		if d.back then
			C:sound("wood_crack", heart and heart.cf.Position, { pitch = 0.8 })
			pull.v = 0
		end
	end)
	C:frame(function(dt)
		pull.v = math.max(0, pull.v - dt * 4)
		pull.show += (pull.k * (1 + 0.05 * pull.v) - pull.show) * math.min(1, dt * 9)
	end)
	C:on("wo_out", function(d)
		phase, pull.k = "home", 0
		C:hint(nil)
		C:shake(0.35, 0.6)
		C:rumble(0.8, 0.7, 0.3)
		local at = d.actor and d.actor.Position or C:eye()
		C:fx("castHit", CF(at + V3(0, 5, 0)), { color = "#ffb45e", power = 1 })
		C:sound("sparkle", at, { vol = 0.8, pitch = 0.8 })
	end)
	-- each piece is a lantern of its own
	C:frame(function(_, t)
		for id, q in P.targets do
			if q.kind == "lump" and q.actor and q.actor.Parent then
				local a = P.things[id]
				local at = a and a.cf and a.cf.Position or q.actor.Position
				if not q.mem.lamp then
					q.mem.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
					local l = Instance.new("PointLight")
					l.Color, l.Range, l.Shadows = WARM, 13, false
					l.Parent = q.mem.lamp
					q.mem.l = l
				end
				q.mem.lamp.CFrame = CF(at + V3(0, 0.6, 0))
				q.mem.l.Brightness = 1.5 + 0.35 * math.sin(t * 2.3 + #id)
			end
		end
	end)
	C:on("wo_grab", function(d)
		dark.flash(0.35)
		C:shake(0.55, 0.5)
		C:rumble(0.9, 0.7, 0.35)
		C:sound("creak", d.at, { pitch = 0.5, vol = 1 })
		C:sound("whoosh", d.at, { pitch = 0.7 })
	end)
	C:on("wo_seen", function() C:sound("step_grass", nil, { vol = 0.3, pitch = 1.8 }) end)
	C:on("wo_home", function() phase = "done" C:hint(nil) end)
end
