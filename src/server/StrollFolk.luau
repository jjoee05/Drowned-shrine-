--!nonstrict
-- WHO ONE MEETS ON A WALK. Owner: nights. Nobody out there wants anything: Grumbold waves from his end of the bridge, she grazes by the pool until you come too near, the wood stands a little differently each time you look away.
--   Folk.start(id, api) → { step = fn(dt), stop = fn() } | nil      api = { marker(name), markers(name, n), ground(v), people() → { HumanoidRootPart… }, flags, day, sound(name, at, o) }
-- server/Stroll calls step about twelve times a second while somebody is there. Creatures only come once the night they belong to has been done well at least once: until then the place is empty.
local Shared = game:GetService("ReplicatedStorage").Shared
local Actor = require(Shared.Actor)
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local Folk = {}
local function face(at, to) -- standing at a point, looking along a direction
	local d = to * FLAT
	return if d.Magnitude > 0.01 then CFrame.lookAt(at, at + d) else CF(at)
end
local function nearest(people, at)
	local best, bd = nil, math.huge
	for _, r in people do
		local d = ((r.Position - at) * FLAT).Magnitude
		if d < bd then best, bd = r, d end
	end
	return best, bd
end
local function pick(list, day) return list[(day or 1) % #list + 1] end
local who = {}

who.bridge = function(A)
	local near, far = A.marker("BridgeA"), A.marker("BridgeB")
	if not near or not far then return nil end
	local over = ((far.Position - near.Position) * FLAT).Unit
	local home = A.ground(far.Position + over * 6 + V3(0, 6, 0))
	local t = Actor.spawn("troll", face(home, -over), { Anim = "sit", Mood = if A.was("troll") then "calm" else "happy", Hold = "none" }, nil, "grumbold")
	local mode, since, said = "sit", 0, 0
	local sore = A.was("troll")
	local HELLO = if sore then { "OH. IT'S YOU.", "I've got eight left. I counted them." } else {
		"I PUT THE BRIDGE BACK! There were bits left over. I expect they were spare.", "YOU! You came back! Nobody comes back!", "Is it throwing day? It's not throwing day. Sit with me.", "I kept the cup. I keep it under the hat.", "I counted to nine. Then you came. That's all the numbers I had." }
	local CLOSE = if sore then { "I'm not holding my hand out this time.", "Margaret says I shouldn't talk to you." } else { "The bridge likes you. It told me. It creaks.", "I had a sheep. It went home. That's fine. It had a home.", "You smell of wood shavings. That's a good smell.", "Don't look down. I looked down once. It was just me, upside down." }
	return { { t }, function(dt)
		since += dt
		local r, d = nearest(A.people(), home)
		t:SetAttribute("LookAt", if r and d < 90 then r.Position + V3(0, 1.5, 0) else nil)
		if mode == "sit" and r and d < 120 and said == 0 then
			mode, since, said = "wave", 0, 1
			Actor.anim(t, "wave")
			Actor.say(t, pick(HELLO, A.day))
		elseif mode == "wave" and since > 5 then
			mode, since = "sit", 0
			Actor.anim(t, "sit")
		elseif mode == "sit" and said == 1 and r and d < 26 and since > 3 then
			said = 2
			Actor.say(t, pick(CLOSE, A.day))
		end
	end }
end

who.glade = function(A) -- she grazes on the far side of the water; too near, and she is between the trees and gone
	local pool, arrive = A.marker("Pool"), A.marker("Arrive1")
	if not pool or not arrive or A.was("unicorn") then return nil end -- whoever cut her mane does not see her again
	local to = ((pool.Position - arrive.Position) * FLAT).Unit
	local side = V3(-to.Z, 0, to.X) * (if (A.day or 1) % 2 == 0 then 1 else -1)
	local at = A.ground(pool.Position + to * 36 + side * 14 + V3(0, 8, 0))
	local u = Actor.spawn("unicorn", face(at, side - to * 0.4), { Anim = "graze", Trust = 0.6 }, nil, "unicorn")
	local mode, since, v = "graze", 0, 0
	return { { u }, function(dt)
		since += dt
		if not u.Parent then return end
		local r, d = nearest(A.people(), u.Position)
		if mode == "graze" then
			if r and d < 46 then
				mode, since = "look", 0
				Actor.anim(u, "idle")
				u:SetAttribute("LookAt", r.Position + V3(0, 2, 0))
				A.sound("unicorn_snort", u.Position, { vol = 0.5 })
			end
		elseif mode == "look" then
			if r then u:SetAttribute("LookAt", r.Position + V3(0, 2, 0)) end
			if not r or d > 60 then
				mode, since = "graze", 0
				u:SetAttribute("LookAt", nil)
				Actor.anim(u, "graze")
			elseif d < 21 then
				mode, since = "go", 0
				u:SetAttribute("LookAt", nil)
				Actor.anim(u, "walk")
			end
		elseif mode == "go" then
			v = math.min(13, v + dt * 6)
			local away = ((to * 1.2 + side * 0.5) * FLAT).Unit
			local np = u.Position + away * v * dt
			if since % 0.25 < dt then np = V3(np.X, A.ground(np + V3(0, 6, 0)).Y, np.Z) end
			local look = u.CFrame.LookVector:Lerp(away, math.min(1, dt * 3))
			Actor.move(u, face(np, look), v)
			if since > 6 then u:Destroy() end
		end
	end }
end

who.cliffs = function(A) -- high up, round and round the top, and now and then it calls
	local nest = A.marker("Nest") or A.marker("Arrive1")
	local arrive = A.marker("Arrive1")
	if not nest then return nil end
	-- the seven fires up the cliff: pits where we lit them. They burn (client/Missions/stroll), unless the bird went home in a jar: then they are cold and nothing flies
	local pits = {}
	local catch = A.marker("Catch")
	local list = A.markers("Shelter", 6)
	if catch and arrive then table.insert(list, 1, CFrame.new(arrive.Position:Lerp(catch.Position, 0.6))) end
	for i, cf in list do
		local g = A.ground(cf.Position)
		table.insert(pits, Actor.spawn("real_firepit", CFrame.new(if math.abs(g.Y - cf.Position.Y) < 6 then g else cf.Position) * CFrame.Angles(0, i * 1.3, 0), { Look = { scale = 1.05 } }, nil, "beacon" .. i))
	end
	if A.was("phoenix") then return { pits, function() end } end
	local mid = V3(nest.Position.X, math.min(nest.Position.Y + 12, arrive.Position.Y + 130), nest.Position.Z + 70)
	local R, a, t = 74, (A.day or 1) * 1.3, 0
	local function at(q) return mid + V3(math.cos(q) * R, 7 * math.sin(q * 2), math.sin(q) * R * 0.8) end
	local b = Actor.spawn("phoenix", CFrame.lookAt(at(a), at(a + 0.05)), { Look = { scale = 2.2, groups = { form = "reborn" } }, Anim = "glide", Heat = 1 }, nil, "phoenix")
	local call = 9
	table.insert(pits, b)
	return { pits, function(dt)
		t += dt
		a += dt * 17 / R
		local p, n = at(a), at(a + 0.06)
		Actor.move(b, CFrame.lookAt(p, n) * CFrame.Angles(0, 0, 0.3), 17)
		call -= dt
		if call <= 0 then
			call = 26 + (t % 9)
			A.sound("phoenix_cry", p, { vol = 0.7 })
		end
	end }
end

who.church = function(A) -- it swims its old round, blind and in no hurry
	local pts = {}
	for i, cf in A.markers("Serpent", 8) do pts[i] = V3(cf.Position.X, cf.Position.Y + 0.6, cf.Position.Z) end
	if #pts < 3 then return nil end
	local len, seg = 0, {}
	for i, p in pts do
		local q = pts[i % #pts + 1]
		seg[i] = { p, q, (q - p).Magnitude }
		len += seg[i][3]
	end
	local function at(s)
		s %= len
		for _, g in seg do
			if s <= g[3] then return g[1]:Lerp(g[2], s / math.max(0.01, g[3])) end
			s -= g[3]
		end
		return pts[1]
	end
	local s = (A.day or 1) * 37 % len
	local a = Actor.spawn("serpent", CFrame.lookAt(at(s), at(s + 2)), { Anim = "swim", Depth = 1.2, Mood = "calm" }, nil, "serpent")
	local dir = (at(s + 2) - at(s)).Unit
	return { { a }, function(dt)
		s += dt * 7
		local d = at(s + 6) - at(s)
		if d.Magnitude > 0.1 then dir = dir:Lerp(d.Unit, math.min(1, dt * 1.6)) end
		Actor.move(a, CFrame.lookAt(at(s), at(s) + dir), 7)
	end }
end

who.wood = function(A) -- count them going in
	local spots = A.markers("Tree", 14)
	if #spots < 6 then return nil end
	local trees, list, free = {}, {}, {}
	for i, cf in spots do
		if (i * 5 + (A.day or 1)) % 14 < 6 then
			local at = A.ground(cf.Position + V3(0, 6, 0))
			local scale = 0.45 + (i * 0.618 % 1) * 0.14
			local a = Actor.spawn("night_tree", CF(at) * CFrame.Angles(0, i * 2.1, 0), { Look = { scale = scale }, Anim = "rooted", Scale = scale }, nil, "tree" .. i)
			table.insert(trees, { a = a, wait = 4 + i % 5 })
			table.insert(list, a)
		else table.insert(free, cf.Position) end
	end
	local function seen(at) -- does anybody see this spot?
		for _, r in A.people() do
			local d = (at - r.Position) * FLAT
			if d.Magnitude < 16 then return true end
			if d.Magnitude < 150 and d.Unit:Dot((r.CFrame.LookVector * FLAT).Unit) > 0.35 then return true end
		end
		return false
	end
	return { list, function(dt)
		for i, t in trees do
			t.wait -= dt
			if t.wait <= 0 and t.a.Parent then
				t.wait = 1.2
				local r, d = nearest(A.people(), t.a.Position)
				if r and not seen(t.a.Position) then
					if d > 34 and #free > 0 and (i + math.floor(d)) % 3 == 0 then -- to another of its places, if that is out of sight as well
						local k = (i * 3 + math.floor(d)) % #free + 1
						if not seen(free[k]) then
							local old = t.a.Position
							local at = A.ground(free[k] + V3(0, 6, 0))
							free[k] = old
							Actor.move(t.a, face(at, r.Position - at), 0)
							t.wait = 9
						end
					else -- or it only turns round, to look at you
						Actor.move(t.a, face(t.a.Position, r.Position - t.a.Position), 0)
						t.wait = 4
					end
				end
			end
		end
	end }
end

who.oak = function(A) -- she has moved in with the cart
	local rail = A.marker("OwlRail")
	if not rail then return nil end
	local o = Actor.spawn("owl", rail, { Anim = "idle" }, nil, "owl")
	local hoot, near_ = 6, false
	return { { o }, function(dt)
		local r, d = nearest(A.people(), rail.Position)
		o:SetAttribute("LookAt", if r then r.Position + V3(0, 1.6, 0) else nil)
		hoot -= dt
		if hoot <= 0 or (d < 8 and not near_) then
			hoot = 17
			near_ = d < 8
			Actor.anim(o, "hoot")
			A.sound("owl", rail.Position, { vol = 0.8 })
			task.delay(2.2, function() if o.Parent then Actor.anim(o, "idle") end end)
		end
	end }
end

who.dragon = function(A) -- asleep. One does not wake it: one goes and looks
	local lair = A.marker("Lair")
	if not lair or A.was("dragon") then return nil end
	local kind = A.flags.dragonType or "cinder"
	local a = Actor.spawn("dragon", lair, { Look = { groups = { type = kind, wound = "plate" } }, Anim = "sleep", Mood = "calm" }, nil, "dragon")
	local snore = 3
	return { { a }, function(dt)
		snore -= dt
		if snore <= 0 then
			snore = 7.5
			A.sound("dragon_breath", lair.Position, { vol = 0.5, pitch = 0.6 })
		end
	end }
end

function Folk.start(id, A)
	local log = A.flags.missions and A.flags.missions[id]
	if not who[id] or not log or (log.n or 0) < 1 then return nil end
	A.was = A.was or function(name) return (A.flags.allies or {})[name] == "wronged" end -- how it ended: client and server read the same book
	local r = who[id](A)
	if not r then return nil end
	return { actors = r[1], step = r[2], stop = function() for _, a in r[1] do if a.Parent then a:Destroy() end end end }
end
return Folk
