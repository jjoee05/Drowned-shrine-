--!nonstrict
-- A thing that lands does not vanish: it comes apart, the pieces fly, bounce, roll over, lie down where they stop, and sink away when nobody minds any more. Owner: nights.
--   local Break = require("./_break")(C, make, put, free)      make(model, scale) → h, put(h, cf of its middle), free(h)
--   Break.burst(kind, at, push, floor)     push = which way it was going · floor = the height of the ground, or nil in the air over the river
--   Break.step(dt, t)
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, min, max, pi, rnd = math.sin, math.cos, math.min, math.max, math.pi, math.random
return function(C, make, put, free)
	local B, bits = {}, {}
	local MOST = if C.small then 26 else 64
	-- lie = how a piece likes to lie: "flat" (long things and hoops) or nil (any way up)
	local function bit(model, scale, at, vel, spin, floor, o)
		if #bits >= MOST then -- the oldest makes room
			free(bits[1].h)
			table.remove(bits, 1)
		end
		o = o or {}
		table.insert(bits, { h = make(model, scale), pos = at, vel = vel, rot = o.rot or ANG(rnd() * 6, rnd() * 6, rnd() * 6), spin = spin, floor = floor, r = o.r or 0.2, lie = o.lie, life = o.life or 6 + rnd() * 3, t0 = C:now() + (o.wait or 0), still = o.still })
	end
	local function any(k) return V3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 2 * k end
	function B.burst(kind, at, push, floor)
		push = push or Vector3.zero
		local few = C.small
		if kind == "barrel" then
			local n = if few then 6 else 10
			for i = 1, n do
				local a = i / n * 2 * pi + rnd() * 0.3
				local out = V3(cos(a), 0, sin(a))
				bit("night_stave", 1.1, at + out * 0.9, out * (9 + rnd() * 11) + push * (0.25 + rnd() * 0.5) + V3(0, 9 + rnd() * 15, 0), any(9), floor, { rot = CFrame.lookAt(Vector3.zero, -out) * ANG(0, 0, (rnd() - 0.5) * 0.5), r = 0.12, lie = "long" })
			end
			for i = 1, 2 do bit("night_hoop", 1.1, at + V3(0, i - 1.5, 0), V3(rnd() - 0.5, 0, rnd() - 0.5) * 22 + push * 0.6 + V3(0, 13 + rnd() * 9, 0), any(7), floor, { r = 0.16, lie = "flat", life = 8 }) end
		elseif kind == "rock" then
			for i = 1, if few then 4 else 8 do
				bit(if i % 2 == 0 then "night_chip_a" else "night_chip_b", ({ 0.55, 0.9, 1.4 })[1 + i % 3], at + any(0.9), any(9) + push * (0.2 + rnd() * 0.7) + V3(0, 8 + rnd() * 16, 0), any(12), floor, { r = 0.2 + 0.1 * (i % 3) })
			end
		elseif kind == "jar" or kind == "lantern" then
			for i = 1, if few then 4 else 8 do bit("night_jarbit", if i % 2 == 0 then 1.5 else 2.3, at, any(8) + push * (0.1 + rnd() * 0.5) + V3(0, 7 + rnd() * 12, 0), any(16), floor, { r = 0.06, lie = "face" }) end
			if kind == "jar" and floor then bit("night_splat", 1.25, V3(at.X, floor + 0.17, at.Z), Vector3.zero, Vector3.zero, floor, { rot = ANG(0, rnd() * 6, 0), still = true, life = 10 }) end
		elseif kind == "plank" then
			for i = 1, if few then 3 else 7 do bit("night_splinter", if i % 2 == 0 then 0.8 else 1.3, at + any(1), any(11) + push * (0.2 + rnd() * 0.6) + V3(0, 9 + rnd() * 14, 0), any(11), floor, { r = 0.08, lie = "long" }) end
		end
	end
	function B.step(dt, t)
		for i = #bits, 1, -1 do
			local b = bits[i]
			local age = t - b.t0
			if age > b.life or b.pos.Y < -400 then
				free(b.h)
				table.remove(bits, i)
				continue
			end
			if not b.still then
				b.vel += V3(0, -62 * dt, 0)
				b.pos += b.vel * dt
				local w = b.spin
				if w.Magnitude > 0.05 then b.rot = CFrame.fromAxisAngle(w.Unit, w.Magnitude * dt) * b.rot end
				local floor = b.floor and b.floor + b.r
				if floor and b.pos.Y < floor then
					b.pos = V3(b.pos.X, floor, b.pos.Z)
					local hit = -b.vel.Y
					b.vel = V3(b.vel.X * 0.55, if hit > 5 then hit * (0.22 + 0.2 * rnd()) else 0, b.vel.Z * 0.55)
					b.spin = if hit > 5 then b.spin * 0.45 + any(hit * 0.16) else b.spin * 0.3
					if hit <= 5 then
						b.still, b.since = true, t
						-- which way is down for it
						local r = b.rot
						local want = r
						if b.lie == "long" then
							local along = V3(r.UpVector.X, 0, r.UpVector.Z)
							along = if along.Magnitude > 0.05 then along.Unit else V3(1, 0, 0)
							want = CFrame.fromMatrix(Vector3.zero, along:Cross(V3(0, 1, 0)), along, V3(0, 1, 0) * (if r.LookVector.Y < 0 then 1 else 1))
						elseif b.lie == "flat" then
							local x = V3(r.RightVector.X, 0, r.RightVector.Z)
							x = if x.Magnitude > 0.05 then x.Unit else V3(1, 0, 0)
							want = CFrame.fromMatrix(Vector3.zero, x, V3(0, 1, 0), x:Cross(V3(0, 1, 0)))
						elseif b.lie == "face" then want = ANG(-pi / 2, 0, 0) end
						if b.lie == "face" then want = ANG(0, rnd() * 6, 0) * want end
						b.r0, b.want = r, want
					end
				end
			elseif b.want then
				local k = min(1, (t - b.since) / 0.22)
				b.rot = b.r0:Lerp(b.want, k * k)
				if k >= 1 then b.want = nil end
			end
			local sink = max(0, age - b.life + 1.2)
			put(b.h, CF(b.pos - V3(0, sink * sink * 0.9, 0)) * b.rot)
		end
	end
	return B
end
