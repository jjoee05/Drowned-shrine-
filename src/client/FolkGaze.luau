--!nonstrict
-- WHAT PEOPLE NOTICE. Owner: characters. Pure (no services), so tests can run it. Only for people with bodies of their own; whoever they look at is worked out here on each player's machine, nothing is sent.
--   the one at the counter: your face, and the wand in your hand, back and forth · those who wait: whoever speaks, whoever comes or goes, the counter, you if you are near, and now and then nothing much
--   somebody walking: where he is going · a wand that goes off: everybody near jumps, one after the other, and looks
--   Gaze.think(live, players, now) about seven times a second · Gaze.look(e, now, given) → what this one looks at · Gaze.start(e, now) → seconds since the bang reached him, or nil · Gaze.talking(inst)
local Gaze = {}
local FLAT = Vector3.new(1, 0, 1)
Gaze.OVER = { think = true, warm = true, breathe = true, lookback = true, peer = true, puddle = true, nod = true } -- what a fright interrupts
local speaker = nil
local bangs = {} -- { at, t }
local wasHurt = setmetatable({}, { __mode = "k" })
local mind = setmetatable({}, { __mode = "k" }) -- [entry] = { what, until, turn }
function Gaze.talking(inst) speaker = inst end
local function hash(n)
	local x = math.sin(n * 127.1 + 311.7) * 43758.5453
	return x - math.floor(x)
end
local function face(o) return o.cf and o.cf.Position + Vector3.new(0, (o.tallness or 5.1), 0) end
local function ahead(e, at, most) -- can he see it without turning round?
	local d = (at - e.cf.Position) * FLAT
	return d.Magnitude > 0.6 and e.cf.LookVector:Dot(d.Unit) > (most or -0.25)
end
function Gaze.think(live, players, now)
	for i = #bangs, 1, -1 do if now - bangs[i].t > 5 then table.remove(bangs, i) end end
	for inst, e in live do -- somebody is hit by his own wand
		if e.attrs then
			local hurt = e.attrs:GetAttribute("Anim") == "hurt"
			if hurt and not wasHurt[e] and e.cf then table.insert(bangs, { at = e.cf.Position, t = now, who = e }) end
			wasHurt[e] = hurt
		end
	end
	for inst, e in live do
		if not (e.cf and e.rig and e.rig.person) then continue end
		local m = mind[e]
		if not m then
			m = { turn = 0, till = 0, seed = (e.s and e.s.seed or 1) % 997 }
			mind[e] = m
		end
		m.fright = nil
		for _, b in bangs do
			local d = (b.at - e.cf.Position).Magnitude
			if b.who ~= e and d < 18 then m.fright = { t = b.t + 0.05 + d * 0.012 + 0.16 * hash(m.seed + b.t), at = b.at + Vector3.new(0, 4, 0) } end
		end
		local near, nd = nil, 16
		for _, p in players do
			local d = (p.eyes - e.cf.Position).Magnitude
			if d < nd and ahead(e, p.eyes) then near, nd = p, d end
		end
		m.near = near
		local choose = now > m.till
		if choose then
			m.turn += 1
			m.till = now + 1.1 + 2.6 * hash(m.turn * 3.7 + m.seed)
		end
		local r = hash(m.turn * 1.9 + m.seed)
		local walking = e.s and (e.s.speed or 0) > 0.8
		m.what, m.at = nil, nil
		if m.fright and now > m.fright.t + 0.2 and now < m.fright.t + 3 and ahead(e, m.fright.at, -0.6) then m.what, m.at = "bang", m.fright.at
		elseif walking then m.what = if near and nd < 9 and r < 0.35 then "you" else "way"
		elseif e.attrs and (e.attrs:GetAttribute("Wants") or e.attrs:GetAttribute("Holding")) then
			m.what = if e.attrs:GetAttribute("Wants") and near and near.wand and nd < 13 and r < 0.38 then "wand" elseif near then "you" else "about"
		elseif speaker and speaker ~= inst and live[speaker] and live[speaker].cf and (live[speaker].cf.Position - e.cf.Position).Magnitude < 22 and r < 0.8 and ahead(e, live[speaker].cf.Position, -0.4) then m.what, m.from = "speaker", live[speaker]
		else
			if r < 0.3 then -- whoever is on the move: somebody coming, somebody going
				local best, bd = nil, 26
				for _, o in live do
					if o ~= e and o.cf and o.s and (o.s.speed or 0) > 1.5 then
						local d = (o.cf.Position - e.cf.Position).Magnitude
						if d < bd and ahead(e, o.cf.Position) then best, bd = o, d end
					end
				end
				if best then m.what, m.from = "comer", best end
			end
			m.what = m.what or (if near and nd < 10 and r < 0.62 then "you" else "about")
		end
		if e.rig.mem then e.rig.mem.hears = if m.what == "speaker" and speaker and live[speaker] and live[speaker].rig and live[speaker].rig.mem then live[speaker].rig.mem.saying else nil end
	end
end
function Gaze.look(e, now, given)
	local m = mind[e]
	if not m then return given end
	local w = m.what
	if w == "bang" then return m.at elseif w == "way" then return nil end
	if w == "wand" and m.near then return m.near.hand end
	if w == "you" and m.near then return m.near.eyes end
	if (w == "speaker" or w == "comer") and m.from and m.from.cf then return face(m.from) end
	if w == "about" then return nil end
	return given
end
function Gaze.start(e, now)
	local f = mind[e] and mind[e].fright
	if not f then return nil end
	local t = now - f.t
	return if t > 0 and t < 1.7 then t else nil
end
function Gaze.what(e) return mind[e] and mind[e].what end
return Gaze
