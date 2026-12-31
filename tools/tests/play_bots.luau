--!nocheck
-- robots that play Shared/CraftPlay. bot(game, dt, skill 0..1, how) → inp. how = "stick" | "finger". Used by away_craftplay and tools/play_film
local R = require("@lune/roblox")
local V2, V3 = R.Vector2.new, R.Vector3.new
local B = {}
local function toPlane(g, p) local d = p - g.plane.o return V2(d:Dot(g.plane.x), d:Dot(g.plane.y)) end
local function eyePlane(g, p) local _, q = g:off(p) return q end
function B.new(skill, how, seed)
	local s = seed or 1
	local function rnd() s = (s * 48271 + 11) % 2147483647 return s / 2147483647 end
	local m = { cool = 0.4 }
	local function steer(g, inp, want, from) -- a stick pushed towards a place, or a finger put there
		if how == "finger" then inp.u, inp.v = want.X, want.Y inp.down = true return end
		local d = want - (from or g.goal)
		local k = if d.Magnitude > 0.35 then d.Unit elseif d.Magnitude > 0.02 then d / 0.35 else V2(0, 0)
		inp.sx, inp.sy = k.X, k.Y
	end
	return function(g, dt)
		local inp = {}
		m.cool -= dt
		m.jit = m.jit or V2(0, 0)
		if rnd() < dt * 3 then m.jit = V2(rnd() - 0.5, rnd() - 0.5) * 2 * (1 - skill) end
		local react = 0.1 + 0.25 * (1 - skill)
		if g.kind == "catch" then
			if g.phase == "catch" then
				local want = toPlane(g, g.Q + g.QV * 0.05) + m.jit * 0.7
				local d = want - g.at
				if g.way == "shy" and how ~= "finger" then local k = math.min(1, d.Magnitude) inp.sx, inp.sy = d.X * 0.16 * k, d.Y * 0.16 * k
				elseif g.way == "shy" then inp.u, inp.v = g.at.X + d.X * dt * 1.2, g.at.Y + d.Y * dt * 1.2
				else steer(g, inp, want) end
				if m.cool < 0 and (g.Q - g.H).Magnitude < g:reach() * (0.7 + 1.6 * (1 - skill) * rnd()) then
					if how == "finger" then inp.tap = true else inp.press = true end
					m.cool = 0.6
				end
			elseif g.phase == "feed" then
				m.stop = if g.state == "calm" or skill > 0.9 and g.state == "warn" and g.beat < g.calm + g.warnFor - 0.03 then 0 elseif skill > 0.9 then 9 else (m.stop or 0) + dt
				local push = if m.stop > react then 0 else 1
				if how == "finger" then inp.u, inp.v, inp.down = 0, if push > 0 then -1.2 else 0, push > 0 if push > 0 and not m.was then inp.v = 0 end m.was = push > 0
				else inp.sy, inp.sx = -push, -g.lean * 1.4 end
			elseif g.phase == "cap" and not g.capAt then
				local u = g.tp - 1.0
				if u > g.rise - 0.02 + (rnd() - 0.5) * 0.3 * (1 - skill) and m.cool < 0 then if how == "finger" then inp.tap = true else inp.press = true end m.cool = 0.4 end
			end
		elseif g.kind == "carve" then
			m.to = m.to or -1.5
			if math.abs(g.at.X - m.to) < 0.12 then m.to = -m.to end
			local v = 0.78 + 0.3 * (1 - skill) + m.jit.X * 0.3
			if g.prompt and string.find(g.prompt, "knot") and m.cool < 0 then m.cool = 0.5 if how == "finger" then inp.tap = true else inp.press = true end end
			if how == "finger" then m.x = (m.x or g.at.X) + math.sign(m.to - (m.x or 0)) * 1.1 * dt inp.u, inp.v, inp.down = m.x, 0, true if math.abs(m.x - m.to) > 0.2 then m.f = nil end
			else inp.sx = math.sign(m.to - g.at.X) * math.min(1, v) ^ 2.5 end
			if skill < 0.3 and rnd() < 0.7 then inp.sx = 0 end
		elseif g.kind == "dip" then
			local want = 0.42 - ({ -0.34, -0.12, 0.1 })[g.i]
			local go = g.t > 0.6 and g.state ~= "up" and g.state ~= "draw" and -g.h < want - 0.02 + m.jit.X * 0.35
			if how == "finger" then inp.u, inp.v, inp.down = 0, 0, go else inp.sy = if go then -1 else 0 end
			if g.state == "draw" then -- pulls until it nearly tears; a poor one just yanks
				m.pull = math.clamp(((0.8 + m.jit.Y * 0.6) * (g.bears or 0.8) - 0.4) / 0.95, 0, 1)
				if skill < 0.3 then m.pull = 1 end
				if how == "finger" then m.fy = (m.fy or -1) + m.pull / 0.8 * dt inp.u, inp.v, inp.down = 0, m.fy, true else inp.sy = 0.12 + 0.88 * m.pull end
			else m.pull, m.fy = 0, nil end
		elseif g.kind == "brand" then
			if g.phase == "heat" then
				if g.heat < 0.86 + m.jit.X * 0.2 and m.cool < 0 then inp.press = true m.cool = 0.24 end
			elseif g.phase == "aim" then
				local w = g.wob or V2(0, 0)
				steer(g, inp, -w * skill)
				if g.tp > 1 and (g.at + w).Magnitude < 0.05 + 0.25 * (1 - skill) and m.cool < 0 then inp.press = true m.cool = 0.5 end
			elseif g.phase == "burn" and g.burn > 0.98 + m.jit.X * 0.35 and m.cool < 0 then inp.press = true m.cool = 0.5 end
		elseif g.kind == "collar" then
			local b = g.near
			if b then
				local want = V2(b.z, -(b.a - math.rad(36)) * 0.17) + m.jit * 0.16
				if how == "finger" then
					if m.cool < 0 then inp.u, inp.v, inp.tap, inp.down = want.X, want.Y, true, true m.cool = 0.45 else inp.u, inp.v = m.u or want.X, m.v or want.Y end
					m.u, m.v = inp.u, inp.v
				else
					local d = want - g.at
					local k = if d.Magnitude > 0.1 then d.Unit else d / 0.1
					inp.sx, inp.sy = k.X, k.Y
					if (d.Magnitude < 0.05 or rnd() < dt * 2.5 * (1 - skill)) and m.cool < 0 and (skill < 0.9 or not g.lastBlow or g.t + 0.075 - g.lastBlow > g:beatTime() * 3.4 or ((g.t + 0.075 - g.lastBlow) / g:beatTime() + 0.08) % 1 < 0.16 and g.t - g.lastBlow > 0.3) then inp.press = true m.cool = 0.3 + react end
				end
			end
		elseif g.kind == "silver" then
			local _, q = g:where(g.s)
			local left = q.s + q.l - g.s
			local want = if left < 0.35 then 0.45 + 0.7 * (1 - skill) * (1 + m.jit.X) else 1.6
			local push = math.clamp((want - g.v) * 2, -1, 1)
			local d = q.d * push + m.jit * 0.3
			if how == "finger" then inp.u, inp.v, inp.down = d.X, -d.Y, true else inp.sx, inp.sy = d.X, -d.Y end
		elseif g.kind == "tug" then
			m.p = m.p or 0
			local want = 0.7 + m.jit.X * 0.2 - (if g.twitch > 0 and g.twitch < 0.62 - react * 0.6 then 0.35 * skill + 0.05 else 0) + 0.3 * (1 - skill)
			if how == "finger" then inp.u, inp.v, inp.down = -0.55 * want * 1.5 * (if m.was then 1 else 0), 0.83 * want * 1.5 * (if m.was then 1 else 0), true m.was = true else inp.sx, inp.sy = -0.45 * want, 0.9 * want end
		elseif g.kind == "weave" then
			if not g.phase then
				local when = g.at0 + (g.i - 1) * g.beat + (rnd() - 0.5) * 0.5 * (1 - skill)
				if g.t >= when and m.done ~= g.i then
					m.done = g.i
					local s_ = g.turn[g.i] * (if rnd() < 0.25 * (1 - skill) then -1 else 1)
					if how == "finger" then inp.u, inp.v, inp.tap, inp.down = s_, 0, true, true else inp.sx = s_ end
				elseif how == "finger" then inp.u, inp.v = 0, 0 end
			end
		elseif g.kind == "charm" then
			if not g.phase then local p = V2(g.head.X - g.plane.o.X, g.head.Y - g.plane.o.Y) + m.jit * 1.3 steer(g, inp, p) end
		elseif g.kind == "rebirth" then
			local best, by = nil, 9
			for _, q in g.fall or {} do if not q.ash and q.y < by and q.y < 1.0 and q.y > -1.3 then best, by = q, q.y end end
			if best then steer(g, inp, toPlane(g, best.p) + m.jit * 0.8) elseif how == "finger" then inp.u, inp.v, inp.down = g.at.X, g.at.Y, true end
		elseif g.kind == "heart" then
			local at = g.beats[g.i]
			if at and not g.phase and g.t > 1 and m.done ~= g.i and g.t >= at + (rnd() - 0.45) * 0.6 * (1 - skill) then m.done = g.i if how == "finger" then inp.tap, inp.u, inp.v = true, 0, 0 else inp.press = true end end
		elseif g.kind == "amber" then
			if g.spark and g.spark.near and rnd() < 0.25 * skill then if how == "finger" then inp.tap = true else inp.press = true end end
			local v = math.clamp((g.phi or 0) * 1.6 * (0.35 + 0.65 * skill) + m.jit.X * 0.9, -1, 1)
			if how == "finger" then inp.u, inp.v, inp.down = 0, v / 2.2, true else inp.sy = v end
		elseif g.kind == "spiral" then steer(g, inp, V2(g:line(g.s) + m.jit.X * 0.15, 0)) if not inp.u then inp.sx = math.clamp(inp.sx * 5, -1, 1) end
		elseif g.kind == "grow" then
			if g.want then steer(g, inp, eyePlane(g, g.want.p) + m.jit * 1.1) end
		elseif g.kind == "mend" or g.kind == "stitch" or g.kind == "cups" or g.kind == "stars" then
			local target, r, hold = nil, 0.3, false
			if g.kind == "mend" then
				if g.hold then target = eyePlane(g, g.cup) hold = true else for _, q in g.left do if not q.home then target = eyePlane(g, q.p) break end end end
			elseif g.kind == "stitch" then if g.i <= g.n then target = eyePlane(g, g:hole(g.i)) r = 0.12 + 0.3 * (1 - skill) end
			elseif g.kind == "cups" then
				if g.phase == "pick" then m.cup = m.cup or (if rnd() < 0.34 + 0.66 * skill then g.coin else 1 + math.floor(rnd() * 2.99)) target = eyePlane(g, g:spot(m.cup) + R.Vector3.new(0, 0.3, 0)) else m.cup = nil end
			elseif g.phase == "draw" then
				if m.k ~= g.k or m.wr ~= g.wrong then
					m.k, m.wr = g.k, g.wrong
					m.star = if rnd() < 0.4 * (1 - skill) then 1 + math.floor(rnd() * 7.99) else g.seq[g.k]
				end
				target = eyePlane(g, g:star(m.star))
			end
			if target then
				target += m.jit * 0.3
				if hold and how ~= "finger" then local d = target - g.at inp.sx, inp.sy = math.clamp(d.X * (0.3 + 9 * (1 - skill)), -0.2 - 0.8 * (1 - skill), 0.2 + 0.8 * (1 - skill)), math.clamp(d.Y * 0.3, -0.2, 0.2)
				elseif hold then local d = target - g.at local k = math.min(1, (2.2 + 9 * (1 - skill)) * dt / math.max(d.Magnitude, 0.01)) inp.u, inp.v, inp.down = (m.hx or g.at.X) + d.X * k, (m.hy or g.at.Y) + d.Y * k, true m.hx, m.hy = inp.u, inp.v
				else
					m.hx, m.hy = nil, nil
					steer(g, inp, target)
					if m.cool < 0 and (g.at - target).Magnitude < r then
						if how == "finger" then inp.tap = true else inp.press = true end
						m.cool = 0.4 + react
					end
				end
			end
		else
			local target, go = nil, true
			if g.phase == "wake" then if g.tp > 1.1 and not g.wokeAt then if how == "finger" then inp.tap, inp.u, inp.v = true, g.at.X, g.at.Y else inp.press = true end end return inp end
			if g.kind == "candles" then
				for i, x in g.set do if not g.lit[x] then target = eyePlane(g, g.plane.o * 0 + (function() local P = B.Play return P.wick(x) end)()) break end end
			elseif g.kind == "birds" then
				local b = g.birds[1]
				if b and b.at and b.t > 0.7 then target = eyePlane(g, b.at) end
			else
				target = eyePlane(g, g:orb())
				go = g.phase == "loose" and g.tp > 0.6
			end
			if target then
				target += m.jit * (if g.kind == "surge" then 1.3 else 0.6)
				local from = if g.kind == "surge" then g.at else nil
				if how == "finger" then inp.u, inp.v, inp.down = target.X, target.Y, true else steer(g, inp, target, from) end
				if go and m.cool < 0 and (g.at - target).Magnitude < 0.35 and g:charge() > 0.75 - 0.5 * (1 - skill) * rnd() then
					if how == "finger" then inp.tap = true else inp.press = true end
					m.cool = 0.35
				end
			end
		end
		return inp
	end
end
return B
