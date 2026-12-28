--!nonstrict
-- The Dragon, the part you see and feel. Owner: night. Rules and truth: server/Missions/dragon. Casting, warding and dodging are client/Combat's; the last beat is Missions/_point.
--   breath that follows its teeth · lanes of fire you can read on a small screen · the light in its chest, and a note that says now · the plate coming off in heavy pieces · one strand, drawn out of it like thread
local Point = require("./_point")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
return function(C)
	local Draw = C.Draw
	local kind, tint, color = "cinder", Color3.fromHex("#ff7a2a"), "#ff7a2a"
	C:on("dr_type", function(d)
		kind, color, tint = d.type, d.color, Color3.fromHex(d.color)
	end)
	local function glow(at, range, bright, col)
		local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(at) })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = col or tint, range, bright
		l.Parent = p
		return p, l
	end
	-- where a bone of an actor is now; `rest` (seen from its feet) when it is not drawn
	local function bone(actor, name, rest)
		local rig = actor and C:rig(actor)
		local cf = rig and rig:boneCF(name)
		return cf or (actor and actor.Parent and actor.CFrame * CF(rest or V3(0, 12, 0))) or CF(0, -500, 0)
	end


	-- ───────── breath: a carrier at its teeth pulls the jet along ─────────
	C:on("dr_breath", function(d)
		if typeof(d.actor) ~= "Instance" then return end
		local nozzle = C:part({ Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = bone(d.actor, "Mouth", V3(0, 24, -36)) })
		local lit, dead = false, false
		C:fx("embers", nozzle, { color = d.type ~= "cinder" and color or nil, time = math.max(0.2, d.t - C:now()), size = 2 }) -- breathing in
		local stop
		stop = C:frame(function(_, t)
			local m = bone(d.actor, "Mouth", V3(0, 24, -36))
			local down = if d.air then V3(0, -0.85, 0) elseif d.small then V3(0, -0.05, 0) else V3(0, -0.3, 0)
			nozzle.CFrame = CFrame.lookAt(m.Position, m.Position + d.dir * FLAT + down)
			if t >= d.t and not lit then
				lit = true
				C:fx(if d.type == "cinder" then "breathFire" else "breathStorm", nozzle, { time = d.time, size = if d.small then 1.6 else 3.4, color = if d.type == "pale" then color else nil })
				local r = C:me()
				local k = r and math.clamp(1 - (r.Position - m.Position).Magnitude / 90, 0, 1) or 0
				C:shake(0.1 + 0.35 * k, d.time)
				C:rumble(0.2 + 0.6 * k, 0.4 * k, math.min(1, d.time))
			end
			if t > d.t + d.time + 0.6 and not dead then
				dead = true
				stop()
				nozzle:Destroy()
			end
		end)
	end)

	-- ───────── lanes ─────────
	local lanes = {}
	local function dropLane(id)
		local l = lanes[id]
		if not l then return end
		lanes[id] = nil
		for _, h in l.fires do h() end
		for _, p in l.edge do Draw.fade(p, 0.6) end
	end
	C:keep(function() for id in lanes do dropLane(id) end end)
	C:on("dr_lane", function(d)
		local l = { fires = {}, edge = {}, till = C:now() + d.time }
		lanes[d.id] = l
		local side = V3(-d.dir.Z, 0, d.dir.X)
		local fire = d.type == "cinder"
		local n = math.max(2, math.floor(d.len / 7))
		for i = 0, n - 1 do
			local at = Draw.ground(d.from + d.dir * (i + 0.5) * d.len / n + side * (if i % 2 == 0 then 1.6 else -1.6) + V3(0, 3, 0), 6, 22)
			C:after(i * 0.03, function()
				if lanes[d.id] ~= l then return end
				local FX = require("../FX")
				local h = FX.play(if fire then "fire" else "sparkle", CF(at), { time = d.time, size = if fire then 2.6 else 1.6, color = if fire then nil else color })
				if h then table.insert(l.fires, function() h.stop() end) end
			end)
		end
		for _, s in { 1, -1 } do -- where it is safe to stand must be plain on a small screen
			local a = d.from + side * s * d.width / 2
			for i = 0, 5 do
				local g1, g2 = Draw.ground(a + d.dir * d.len * i / 6, 6, 22), Draw.ground(a + d.dir * d.len * (i + 1) / 6, 6, 22)
				table.insert(l.edge, Draw.stroke(g1 + V3(0, 0.1, 0), g2 + V3(0, 0.1, 0), 0.24, tint, { trans = 0.25 }))
			end
		end
		C:after(d.time, function() if lanes[d.id] == l then dropLane(d.id) end end)
	end)
	C:on("dr_lanes_out", function() for id in table.clone(lanes) do dropLane(id) end end)
	C:on("dr_wind", function(d)
		C:fx("dust", CF(d.at), { size = 3 })
		C:shake(0.35, 0.6)
		C:rumble(0.7, 0.4, 0.25)
	end)
	C:on("dr_strike", function(d)
		local wait = math.max(0, d.t - C:now())
		for i = 0, 3 do -- the hair on the ground stands up first
			C:after(wait * i / 4, function() C:fx("sparkle", CF(d.at + V3(0, 0.6, 0)), { color = color, small = true, size = 1 + i * 0.4 }) end)
		end
		C:after(wait, function()
			C:fx("lightning", CF(d.at + V3(0, if d.rod then 15 else 0, 0)), { color = color, size = if d.small then 0.6 else 1.4 })
			C:sound("thunder", d.at, { vol = if d.small then 0.4 else 1, pitch = 1.1 })
			local r = C:me()
			local k = r and math.clamp(1 - (r.Position - d.at).Magnitude / 70, 0, 1) or 0
			C:shake(0.08 + 0.45 * k, 0.5)
			C:rumble(0.7 * k, 0.5 * k, 0.2)
		end)
	end)

	-- ── the light in its chest, and the plate over it ──
	local WOUND = V3(3.66, 12.9, -9.55)
	local open = nil
	local wp, wl = glow(V3(0, -400, 0), 20, 0)
	C:on("dr_plate", function(d)
		if d.half then
			local cf = bone(d.actor, "Wound", WOUND)
			C:fx("dust", CF(cf.Position), { size = 1.6 })
			C:fx("woodchips", CF(cf.Position), { size = 1.5, color = "#4a453f" })
			C:shake(0.3, 0.4)
			C:rumble(0.6, 0.5, 0.2)
			return
		end
		if d.gone then
			open = { actor = d.actor, till = math.huge, soft = true }
			local cf = bone(d.actor, "Wound", WOUND)
			C:sound("hit_stone", cf.Position, { pitch = 0.5 })
			C:fx("dust", CF(cf.Position), { size = 2 })
			for i = 1, 6 do -- it comes off in pieces, and they are heavy
				local p = C:part({ Size = V3(1.5 + i % 3 * 0.5, 0.35, 1.2 + i % 2 * 0.7), Color = Color3.fromHex("#4a453f"), Material = Enum.Material.Slate, CastShadow = true })
				p:SetAttribute("Skin", "boulder")
				local v, w, t0 = cf.RightVector * (5 + i) + V3(math.sin(i * 2) * 4, 5 + i % 3 * 3, math.cos(i * 2) * 4), V3(i, i * 0.7, 3), C:now()
				local floor = Draw.ground(cf.Position + V3(0, 1, 0), 0, 30).Y + 0.2
				local stop
				stop = C:frame(function(_, t)
					local k = t - t0
					local at = cf.Position + v * k - V3(0, 30 * k * k, 0)
					local down = at.Y <= floor
					p.CFrame = CF(at.X, math.max(at.Y, floor), at.Z) * (if down then CFrame.Angles(0, i, 0) else CFrame.Angles(w.X * k, w.Y * k, w.Z * k))
					if down then
						stop()
						C:fx("dust", p.CFrame, {})
						C:sound("hit_stone", at, { vol = 0.5, pitch = 0.8 + i * 0.06 })
					end
				end)
			end
			return
		end
		open = { actor = d.actor, till = C:now() + d.time }
		C:sound("tell_bolt", nil, { pitch = 1.5, vol = 0.7 }) -- now
		if (C.told or 0) < 2 then
			C.told = (C.told or 0) + 1
			C:hint("Cast", "Hit the light in its chest")
			C:after(2.6, function() C:hint(nil) end)
		end
	end)
	C:frame(function(_, t)
		if not open then return end
		if t > open.till or typeof(open.actor) ~= "Instance" or not open.actor.Parent then
			open = nil
			wl.Brightness = 0
			return
		end
		wp.CFrame = bone(open.actor, "Wound", WOUND) * CF(1.6, 0, 0)
		wl.Brightness = if open.soft then 0.9 + 0.5 * math.sin(t * 2) else 2.2 + 1.4 * math.sin(t * 9)
		if not open.soft and t - (open.s or 0) > 0.5 then
			open.s = t
			C:fx("sparkle", wp.CFrame, { color = "#ffe2a8", size = 1.4 })
		end
	end)

	-- ── the heart ──
	local P, pull, show, home = nil, 0, 0, nil
	local parts = {}
	local function strand(a, b, k, t)
		local function at(x) return a:Lerp(b, x) + V3(math.sin(x * 9 + t * 1.3) * 0.5, -math.sin(x * math.pi) * 0.8 + math.sin(x * 7 - t) * 0.25, math.cos(x * 8 + t) * 0.45) * math.sin(x * math.pi) end
		for i = 1, 18 do
			if not parts[i] then
				parts[i] = Draw.stroke(Vector3.zero, V3(0, 0, 1), 0.1, tint, { trans = 1 })
				C:keep(function() Draw.free(parts[i]) end)
			end
			local x0, x1 = (i - 1) / 18, i / 18
			if x0 < k then
				Draw.setStroke(parts[i], at(x0), at(math.min(k, x1)), 0.1 + 0.05 * math.sin(t * 4 - i * 0.6))
				parts[i].Transparency = 0.05
			else parts[i].Transparency = 1 end
		end
	end
	C:on("dr_heart", function(d)
		if P then return end
		home = d.actor
		P = Point(C, { reach = 34, hold = true, wide = 8, feel = function(_, own, _, at)
			C:sound("wisp", at, { pitch = 0.6 + 0.8 * pull, vol = 0.9 })
			C:sound("bench_thump", at, { pitch = 0.45, vol = 0.9 })
			C:fx("embers", CF(at), { small = true, color = color, size = 0.8 })
			if own then
				C:shake(0.07, 0.12)
				C:rumble(0.5, 0.3, 0.1)
			end
		end })
		P.posOf.heart = function() return bone(d.actor, "Wound", WOUND).Position end
		C:hint("Cast", "Get close. Hold, and draw it out")
		C.taught = false
	end)
	C:on("dr_pull", function(d) pull = d.k end)
	C:frame(function(dt, t)
		if not home then return end
		show += (pull - show) * math.min(1, dt * 8)
		if show > 0.01 and home.Parent then
			local r = C:me()
			local to = if P then P.tip() elseif r then r.Position else home.Position
			strand(bone(home, "Wound", WOUND).Position, to, show, t)
			wl.Brightness = 1.4 + 2.4 * (0.5 + 0.5 * math.sin(t * (3 + 5 * show)))
		end
	end)
	C:on("dr_end", function(d)
		C:hint(nil)
		if P then P.on = false end
		C:shake(0.4, 0.8)
		C:rumble(0.8, 0.8, 0.5)
		local cf = bone(d.actor, "Wound", WOUND)
		C:fx("castHit", CF(cf.Position), { color = color, power = 1 })
		C:sound("levelup", nil, { vol = 0.6 })
		C:after(2.2, function() -- it winds itself up in your hand
			home = nil
			for _, p in parts do Draw.fade(p, 1.2) end
			table.clear(parts)
			open = nil
			wl.Brightness = 0
		end)
	end)
end
