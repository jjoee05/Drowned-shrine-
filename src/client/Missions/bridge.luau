--!nonstrict
-- The Bridge Troll, the part you see and feel. Owner: night. Rules and truth: server/Missions/bridge. Aiming, pressing and carrying: Missions/_point.
--   a rock that hums as it comes, its shadow growing on the ground where it will land · the thump in your hand when you stop it dead · dust, ropes and a very pleased face when it goes home
local Point = require("./_point")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
return function(C)
	local Draw = C.Draw
	local rocks = {}
	local P
	local troll = nil
	P = Point(C, { reach = 62, hold = true, wide = 5, hang = 6.5, low = 0.4, pick = function(t)
		if t.kind == "gift" then return 1.5 end
		local full = #P.held >= P.wand().lift
		if t.kind == "troll" then return if #P.held > 0 and C:aimingAt(P.at(t)) > 0.9 then 5 else false end
		if full then return false end
		local p = P.wand()
		return if p.wide > 0 then 2.4 elseif p.neat then 1.5 else 1.8
	end, nothing = function() C:sound("flick", nil, { vol = 0.3 }) end, feel = function(t, own, color, at)
		if not t then return end
		if t.kind == "rock" then
			C:fx("castHit", CFrame.lookAt(at, C:eye()), { color = color, power = 0.35 })
			C:sound("bolt_hit", at, { pitch = 0.8 })
			if own then
				C:shake(0.16, 0.2)
				C:rumble(0.6, 0.5, 0.12)
			end
		elseif t.kind == "troll" then
			C:sound("cast_big", nil, { pitch = 1.1, vol = 0.8 })
			if own then
				C:gesture("castbig", 1.4)
				C:shake(0.12, 0.2)
				C:rumble(0.7, 0.4, 0.14)
			end
		end
	end, sure = function(d, own, _)
		if d.caught ~= nil and own then
			if d.caught then C:sound("parry", nil, { vol = 0.6 }) end
			if not C.threw then C:hint("Cast", "Now at the troll") end
		end
		if d.throw and own then
			C.threw = true
			C:hint(nil)
		end
	end })
	local function fall(r, t) -- where a rock is, by the same sum as the server's
		local slow = if r.heavy then 1 + 0.5 * (1 - math.max(0, r.left or 1)) else 1
		r.k = math.max(r.k or 0, math.clamp((t - r.t0) / (r.time * slow), 0, 1))
		return r.from:Lerp(r.to, r.k) + V3(0, 4 * r.up * r.k * (1 - r.k), 0)
	end
	C:on("br_rock", function(d)
		local r = { id = d.id, actor = d.actor, from = d.from, to = d.to, t0 = d.t0, time = d.time, up = d.up, r = d.r, big = d.big, heavy = d.big, left = 1, state = "air", spin = V3(math.random() * 3 - 1.5, math.random() * 2, math.random() * 3 - 1.5), rot = CFrame.Angles(math.random() * 6, math.random() * 6, 0) }
		rocks[d.id] = r
		r.warn = Draw.warn("ring", { at = d.to, r = d.r, color = "#2a2420" })
		C:drive(d.actor, function(t)
			local a = P.things[d.id]
			if a and a.cf and (r.state == "held" or a.by) then return a.cf * r.rot end
			return r.cf
		end)
		P.posOf[d.id] = function() return if r.state == "air" or r.state == "back" then r.pos else nil end
		if not C.sawRock then
			C.sawRock = true
			C:hint("Cast", "Point at the rock. Catch it")
		end
	end)
	C:on("br_heavy", function(d)
		local r = rocks[d.id]
		if r then r.left = d.left end
		if r and r.pos then C:sound("creak", r.pos, { pitch = 0.5, vol = 0.9 }) end
	end)
	C:on("pt_lift", function(d)
		local r = rocks[d.id]
		if not r then return end
		r.state = "held"
		if r.warn then r.warn.stop() r.warn = nil end
		local a = P.things[d.id]
		if a and r.pos then -- it stops from the speed it had
			a.cf = CF(r.pos)
			a.vel = (r.to - r.from).Unit * 26
		end
	end)
	C:on("br_land", function(d)
		local r = rocks[d.id]
		if not r then return end
		r.state = "ground"
		r.cf = CF(d.at) * CFrame.Angles(0, r.spin.Y * 9, 0)
		r.pos = nil
		if r.warn then r.warn.hit() r.warn = nil end
		local me = C:me()
		local k = me and math.clamp(1.2 - (me.Position - d.at).Magnitude / 45, 0, 1) or 0
		C:shake((if d.big then 0.9 else 0.4) * k, 0.4)
		C:rumble(k, k * 0.6, 0.2)
	end)
	C:on("pt_free", function(d)
		local r = rocks[d.id]
		if r then r.state, r.cf, r.pos = "ground", d.to, nil end
	end)
	C:on("br_back", function(d)
		local r = rocks[d.id]
		if not r then return end
		local a = P.things[d.id]
		if a then
			local i = table.find(P.held, d.id)
			if i then
				table.remove(P.held, i)
				if a.cf then d.from = a.cf.Position end
			end
			a.by, a.rest = nil, nil
		end
		r.state, r.k, r.heavy = "back", 0, nil
		r.from, r.to, r.t0, r.time, r.up, r.trick = d.from, d.to, C:now(), math.max(0.3, d.t0 + d.time - C:now()), d.up / 4, d.trick
		r.spin *= 4
		r.pos = d.from
	end)
	C:frame(function(dt, t)
		for id, r in rocks do
			if not r.actor.Parent then
				if r.warn then r.warn.stop() end
				rocks[id], P.posOf[id] = nil, nil
				continue
			end
			if r.state == "air" or r.state == "back" then
				r.pos = fall(r, t)
				r.rot *= CFrame.Angles(r.spin.X * dt, r.spin.Y * dt, r.spin.Z * dt)
				r.cf = CF(r.pos) * r.rot
				if r.warn then r.warn.set(r.k) end
				if r.state == "air" and r.k > 0.55 and not r.hum then -- it says when
					r.hum = true
					C:sound("bolt_pass", r.pos, { pitch = if r.big then 0.4 else 0.6, vol = 1 })
				end
				if r.state == "back" and t > (r.puff or 0) then
					r.puff = t + 0.07
					C:fx(if r.trick == "burn" then "embers" else "dust", CF(r.pos), { small = true, size = 0.5, time = 0.2 })
				end
			end
		end
	end)
	C:keep(function() for _, r in rocks do if r.warn then r.warn.stop() end end end)
	-- ── he takes it well ──
	local span, sway = nil, { a = 0, v = 0 }
	C:on("br_hit", function(d)
		local k = if d.big then 1 else 0.45
		C:shake(0.3 * k, 0.35)
		C:rumble(0.7 * k, 0.5 * k, 0.16)
		C:fx("woodchips", CF(d.at), { size = 1.5 })
		C:sound("hit_stone", d.at, { pitch = 0.75 })
		if d.trick == "burn" then C:fx("fire", CF(d.at), { size = 1.5, time = 0.8 }) end
		if d.again then C:after(0.4, function()
			C:fx("dust", CF(d.at - V3(0, 5, 0)), { size = 1.5 })
			C:sound("hit_stone", d.at, { pitch = 1.1 })
			C:shake(0.12, 0.2)
		end) end
		sway.v += 2.2 * k
	end)
	C:on("br_sit", function() -- the whole bridge jumps
		sway.v += 7
		C:shake(0.8, 1.1)
		C:rumble(1, 1, 0.5)
		for i = 1, 3 do C:after(i * 0.25, function() C:sound("creak", nil, { pitch = 0.6 + i * 0.1, vol = 0.7 }) end) end
	end)
	C:frame(function(dt)
		dt = math.min(dt, 0.05)
		if math.abs(sway.v) + math.abs(sway.a) < 0.004 then return end
		span = span or C:turnGroup("BridgeSpan") or { set = function() end, n = 0 }
		sway.v += (-sway.a * 60 - sway.v * 2.6) * dt
		sway.a += sway.v * dt
		if math.abs(sway.v) + math.abs(sway.a) < 0.006 then sway.a, sway.v = 0, 0 end
		if span.n > 0 then span.set(CF(0, sway.a, 0)) end
	end)
	-- the gifts have a little light, so that they can be seen from across a river
	C:frame(function(_, t)
		for _, q in P.targets do
			if q.kind == "gift" and q.actor and q.actor.Parent then
				if not q.mem.lamp then
					q.mem.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
					local l = Instance.new("PointLight")
					l.Color, l.Range, l.Shadows = Color3.fromHex("#c9e29a"), 14, false
					l.Parent = q.mem.lamp
					q.mem.l = l
					C:fx("sparkle", CF(P.at(q)), { size = 1.5 })
				end
				q.mem.lamp.CFrame = CF(P.at(q))
				q.mem.l.Brightness = 1.8 + 0.5 * math.sin(t * 3)
			end
		end
	end)
end
