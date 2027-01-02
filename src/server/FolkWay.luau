--!nonstrict
-- HOW PEOPLE GET PAST ONE ANOTHER. Owner: characters. Pure (no services), so tests can run it.
--   FolkWay.step(pos, dir, v, dt, others, o) → new position, speed really walked. others = { { pos, vel, soft? } } (soft = a player: go round, never be stopped by him)
--     o.mid = the place between two who go together: they pass everybody as ONE wide person, on the same side
--     o = { a, b (the piece of path he is on), room (how far he may leave it: little indoors), stuck (seconds without getting on) }
--   FolkWay.place(cf, seed, k) → where this person really stands at a mark: a little off it, not square to it. Always the same for the same person and mark
local W = {}
local FLAT = Vector3.new(1, 0, 1)
W.NEAR = 1.9 -- no closer than this, middle to middle: shoulders, not chests
W.CLEAR = 2.7 -- what people like to keep when they pass
local function hash(n)
	local x = math.sin(n * 127.1 + 311.7) * 43758.5453
	return x - math.floor(x)
end
function W.place(cf, seed, k)
	return cf * CFrame.new((hash(seed) - 0.5) * 0.9 * k, 0, (hash(seed + 5) - 0.5) * 0.7 * k) * CFrame.Angles(0, (hash(seed + 9) - 0.5) * 0.75 * k, 0)
end
function W.step(pos, dir, v, dt, others, o)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local turn, slow = 0, 1
	local free = (o.stuck or 0) > 3.5 -- a knot nobody can undo: he squeezes through after all
	if not free then
		for _, p in others do
			local r = (p.pos - pos) * FLAT
			local far = r.Magnitude
			if far > 8 or far < 1e-3 then continue end
			local rv = dir * v - p.vel * FLAT -- as he sees it
			local s2 = rv:Dot(rv)
			local t = if s2 > 0.05 then math.clamp(r:Dot(rv) / s2, 0, 1.7) else 0
			local miss = (if o.mid then (p.pos - o.mid) * FLAT else r) - rv * t
			local clear = if o.mid then W.CLEAR + 1 else W.CLEAR
			local m = miss.Magnitude
			if t > 0 and m < clear then
				local s = miss:Dot(side)
				local way = if math.abs(s) < 0.25 then -1 elseif s > 0 then -1 else 1 -- past him on the side where he is not; head on, both keep to their own left
				turn += way * (clear - m) / clear * (1.75 - t) * 1.1
			end
			local front = r:Dot(dir)
			if front > 0 and far < 4 and math.abs(r:Dot(side)) < 1.5 and not p.soft and p.vel:Dot(dir) > 0.3 then slow = math.min(slow, math.clamp((far - W.NEAR) / 1.6, 0, 1)) end -- does not tread on heels
			if far < W.NEAR + 0.3 and front > 0 then slow = math.min(slow, 0.55) end
		end
	end
	local go = dir + side * math.clamp(turn, -1.3, 1.3)
	local new = pos + go.Unit * v * slow * dt
	if not free then
		for _ = 1, 2 do
			for _, p in others do
				if not p.soft then
					local r = (new - p.pos) * FLAT
					local far = r.Magnitude
					local least = math.min(W.NEAR, ((pos - p.pos) * FLAT).Magnitude + 1.2 * dt) -- whoever is too near already moves apart, not in one jump
					if far < least and far > 1e-3 then new += r.Unit * (least - far) end
				end
			end
		end
	end
	if o.a and o.b then -- not into the hedge, not through the wall
		local ab = (o.b - o.a) * FLAT
		local l = ab.Magnitude
		if l > 0.1 then
			local u = ab / l
			local n = Vector3.new(-u.Z, 0, u.X)
			local off, was = ((new - o.a) * FLAT):Dot(n), ((pos - o.a) * FLAT):Dot(n)
			local room = math.max(o.room or 3, math.abs(was) - dt)
			if math.abs(off) > room then new -= n * (off - math.sign(off) * room) end
		end
	end
	local gone = (new - pos) * FLAT
	local most = v * 1.15 * dt
	if gone.Magnitude > most then gone = gone.Unit * most end
	return pos + gone, gone.Magnitude / math.max(dt, 1e-3)
end
return W
