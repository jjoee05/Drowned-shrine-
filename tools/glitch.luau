--!nocheck
-- lune run tools/glitch [stick|finger] [skill] [level] [kind,kind,kind,kind ...] : THE GLITCH HUNTER. Makes whole wands the way client/CraftStage does (the walk, the blend into a game, the game, the blend out, the walk on), 60 frames a second,
-- a robot at the bench, and lists everything that is not as smooth as a film: what jumps, what pops up or is gone from one frame to the next where the eye can see it, light that blinks. Owner: hands.
-- FILM="core@-1:2" writes that stretch (seconds about the start of a step's game, or "core<" about its end) at 10 frames a second to build/film/walk.json, for tools/walk_film.mjs.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local Bots = require("./tests/play_bots")
local CF, V3 = R.CFrame.new, R.Vector3.new
local env = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2 }
local cache = {}
local function load(n)
	if not cache[n] then local e = table.clone(env) e.require = function(s) return load((string.gsub(s, "^%./", ""))) end cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = e })() end
	return cache[n]
end
local Play, Walk, Life, Bones = load("CraftPlay"), load("CraftWalk"), load("HandLife"), load("HandBones")
Bots.Play = Play
local Flow = load("CraftFlow")
local how, skill, level = process.args[1] or "stick", tonumber(process.args[2] or "1"), tonumber(process.args[3] or "3")
local m = {}
for _, k in serde.decode("json", fs.readFile("build/maps/Workroom.json")).markers do m[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local COREOF = { catch = "feather", tug = "whisker", weave = "unicorn", charm = "serpent", rebirth = "phoenix", heart = "dragon" }
local TINT = { feather = "#c8a06a", whisker = "#b8c48a", unicorn = "#dfe8ff", serpent = "#4fd6b0", phoenix = "#ff8a3c", dragon = "#ff5a2a" }
local IDS = { "carve", "core", "bind", "flick" }
local NEXT = { carve = "core", core = "bind", bind = "flick" }
local wands = {}
for i = 4, #process.args do table.insert(wands, string.split(process.args[i], ",")) end
if #wands == 0 then
	local c, g, f = { "catch", "tug", "weave", "charm", "rebirth", "heart" }, { "dip", "amber", "spiral", "brand", "collar", "silver" }, { "candles", "mend", "stitch", "grow", "cups", "birds", "stars", "surge" }
	for i = 1, 8 do table.insert(wands, { "carve", c[(i - 1) % 6 + 1], g[(i - 1) % 6 + 1], f[i] }) end
end
local S, DT = 4, 1 / 60
local film, FILM = {}, process.env.FILM
local fid, fend, f0, f1
if FILM then fid, fend, f0, f1 = string.match(FILM, "^(%a+)(<?)@(-?[%d.]+):(-?[%d.]+)$") f0, f1 = tonumber(f0), tonumber(f1) end
local function flat(c) local t = { c:GetComponents() } for i, v in t do t[i] = math.round(v * 1e4) / 1e4 end return t end
local function fhand(h) if not h then return nil end local p = {} for k, c in h.pose do p[k] = flat(c) end return { wrist = flat(h.wrist), pose = p } end
local function shot(o)
	local props, extra = {}, {}
	for k, p in o.props do props[k] = { flat(p.cf), p.scale and { p.scale.X, p.scale.Y, p.scale.Z } or 1, p.show or 1, p.model } end
	for _, e in o.extra or {} do table.insert(extra, { e.k, flat(e.cf), e.size and { e.size.X, e.size.Y, e.size.Z } or 0, e.color, e.neon and 1 or 0, e.tr or 0, e.model or 0, e.metal and "metal" or e.glass and "glass" or e.skin or 0 }) end
	return { t = o.t0, cam = flat(o.cam), fov = o.fov, st = o.station, r = fhand(o.right), l = fhand(o.left), props = props, bark = o.bark, pale = o.pale, paleK = o.paleK, oil = o.oil, core = o.core, sealed = o.sealed, rune = o.rune, hot = o.runeHot,
		heat = o.heat, blow = o.blow, flames = o.flames, act = o.act, extra = extra, lamp = o.lamp and { { o.lamp.p.X, o.lamp.p.Y, o.lamp.p.Z }, o.lamp.color, o.lamp.b } or nil, nw = o.turn and 1 or nil, turn = o.turn and { flat(o.turn.cf), table.clone(o.turn.bark), o.turn.k } or nil, smoky = o.smoky, dim = o.dim }
end
local all = {} -- [what] = { n, worst, where }
local function told(what, size, where)
	if process.env.BY then what = string.match(where, "^(.-) [+-]") .. " | " .. what end
	local q = all[what]
	if not q then q = { n = 0, worst = 0, where = "" } all[what] = q end
	q.n += 1
	if size > q.worst then q.worst, q.where = size, where end
end
local function make(kinds, seed)
	local w = Walk.new(m.Origin, m.WandRest, S)
	local life = Life.new(S)
	local s = { t = 0, v = 0, haste = 1, want = 0, pace = "walk", worn = {}, stir = 9 }
	local clock, label, since, frame = 0, "open", 0, 0
	local prev, prev2 = nil, nil
	local function see(o)
		-- everything from the eye: x, y across half the picture (1 = its edge), z away from it, in wand units
		local inv = o.cam:Inverse()
		local half = math.tan(math.rad(o.fov) / 2)
		local function look(p) local q = inv * p local z = math.max(-q.Z, 0.01) return V3(q.X / z / half / 1.78, q.Y / z / half, -q.Z / S) end
		local function inside(q, more) return q.Z > 0.1 and math.abs(q.X) < 1 + (more or 0) and math.abs(q.Y) < 1 + (more or 0) end
		local now = { cam = o.cam, fov = o.fov, pts = {}, seen = {}, size = {}, lamp = o.lamp and o.lamp.b or 0, area = 0, n = #(o.extra or {}) }
		for _, side in { "right", "left" } do
			local h = o[side]
			if h then
				local hand = CF(h.wrist.Position) * h.wrist.Rotation * h.pose.Hand.Rotation
				local mir = if side == "left" then -1 else 1
				local list = { wrist = hand.Position, palm = (hand * CF(-0.1 * mir * S, 0, -0.6 * S)).Position, arm = (CF(h.wrist.Position) * h.wrist.Rotation * h.pose.Forearm.Rotation * CF(0, 0, 0.9 * S)).Position }
				for i, f in Bones do
					local c = hand
					for k = 1, 3 do
						local from = if k == 1 then f.at[1] else f.at[k] - f.at[k - 1]
						c = c * CF(from.X * mir * S, from.Y * S, from.Z * S) * h.pose[f.name .. k]
					end
					list[f.name] = c.Position
				end
				for n, p in list do now.pts[side .. " " .. n] = p end
				now.seen[side .. " hand"] = inside(look(list.wrist), -0.02) or inside(look(list.palm), -0.02) or inside(look(list.Middle), -0.02) or inside(look(list.arm), -0.02)
			end
		end
		for n, p in o.props do
			if (p.show or 1) > 0.01 then
				local at = if n == "wand" then (p.cf * CF(0, 0, -1.2 * S)).Position else p.cf.Position
				now.pts[n] = at
				if n == "wand" then now.pts["wand's tip"] = (p.cf * CF(0, 0, -2.7 * S)).Position now.pts["wand's grip"] = p.cf.Position end
				now.seen[n] = inside(look(at), 0.05)
				now.size[n] = if p.scale then p.scale.X * p.scale.Y * p.scale.Z else 1
			end
		end
		now.extra = o.extra or {}
		function now.fill(list) local sum = 0 for _, e in list do -- how much of the picture the loose things fill
			local q = look(e.cf.Position)
			if inside(q) then
				local z = e.size or V3(0.3, 0.3, 0.3) * S
				local d = { z.X, z.Y, z.Z }
				table.sort(d)
				sum += math.min(0.4, d[2] * d[3] / (q.Z * S * half) ^ 2 / 7) * (1 - (e.tr or 0)) * (if e.neon then 1.5 else 1)
			end
		end return sum end
		now.look = look
		now.inside = inside
		return now
	end
	local function judge(o)
		local now = see(o)
		local at = string.format("%s %+.2fs", label, since)
		if prev then
			for n, on in now.seen do if on and prev.seen[n] == nil then told(n .. " pops up", 1, at) end end
			for n, on in prev.seen do if on and now.seen[n] == nil then told(n .. " is gone", 1, at) end end
			for n, z in now.size do local was = prev.size[n] if was and now.seen[n] and math.abs(z - was) / math.max(was, 0.02) > 0.25 then told(n .. " changes size", math.abs(z - was) / math.max(was, 0.02), at) end end
			if math.abs(now.lamp - prev.lamp) > 0.8 then told("light blinks", math.abs(now.lamp - prev.lamp), at) end
			local fa, fb = now.fill(now.extra), now.fill(prev.extra)
			if math.abs(fa - fb) > 0.015 then told("loose things blink", math.abs(fa - fb) * 100, at) end
			if prev2 then
				-- a jump = the way of this frame is not the way of the last one
				local ca = (now.cam.Position - prev.cam.Position) - (prev.cam.Position - prev2.cam.Position)
				if ca.Magnitude / S > 0.012 then told("the eye jerks", ca.Magnitude / S, at) end
				local ta = (now.cam.LookVector - prev.cam.LookVector) - (prev.cam.LookVector - prev2.cam.LookVector)
				if ta.Magnitude > 0.006 then told("the eye turns with a jerk", ta.Magnitude, at) end
				local fa = (now.fov - prev.fov) - (prev.fov - prev2.fov)
				if math.abs(fa) > 0.35 then told("the picture zooms with a jerk", math.abs(fa), at) end
				local worst, who = {}, {}
				for n, p in now.pts do
					local x, y = prev.pts[n], prev2.pts[n]
					if x and y then
						local q = now.look(p)
						if now.inside(q, 0.1) or prev.inside(prev.look(x), 0.1) then
							local d = ((p - x) - (x - y)).Magnitude / S
							local g = string.match(n, "^(%a+) %u") and string.match(n, "^%a+") .. " fingers" or string.match(n, "^right") and "right hand" or string.match(n, "^left") and "left hand" or n
							if d > (worst[g] or 0) then worst[g] = d who[g] = n end
						end
					end
				end
				for g, d in worst do if d > 0.14 then told(g .. " jumps", d, at .. " (" .. who[g] .. ")") end end
			end
		end
		if process.env.TRACE and string.find(at, process.env.TRACE, 1, true) then
			local function v(p) return if p then string.format("%6.2f %6.2f %6.2f", p.X / S, p.Y / S, p.Z / S) else "     -      -      -" end
			print(at, "wand", v(now.pts.wand), "R", v(now.pts["right palm"]), "L", v(now.pts["left palm"]), "eye", v(now.cam.Position), "iron", v(now.pts.iron), "plume", v(now.pts.plume), s.mix and string.format("mix %.2f", s.mix.k) or "")
		end
		prev2, prev = prev, now
	end
	local function draw()
		local o = Flow.kit(w, w:at(s.t), true)
		if s.walked and s.t - s.walkedT > 1e-4 then s.stir = w:stir(s.walked, o, s.t - s.walkedT) end
		if not s.walked or s.t ~= s.walkedT then s.walked, s.walkedT = { cam = o.cam, right = o.right, left = o.left, props = table.clone(o.props) }, s.t end
		local live = s.game and s.game.live
		if live then
			o = Play.show(w, o, s.game.g:picture())
			if not s.mix and Flow.leaps(s.raw, o, S) then s.mix = { o = s.o, k = 0, len = 0.5, inside = true } end
		end
		s.raw = if live then o else nil
		if s.mix then
			s.mix.k += DT / (s.mix.len or Flow.LEN)
			if s.mix.k >= 1 then s.mix = nil else o = Flow.between(s.mix.o, o, s.mix.k, S, s.mix.inside) end
		end
		Flow.keep(s.o, o, DT)
		s.o = o
		o = table.clone(o)
		s.shine = s.shine or {}
		Flow.light(s.shine, o, DT)
		life:step(DT, o)
		local list = table.clone(o.extra or {})
		for _, q in s.worn do
			local l = w.origin:Inverse() * o.props.wand.cf
			for _, e in Play.place(w, q:worn(CF(l.Position / S) * l.Rotation)) do table.insert(list, e) end
		end
		o.extra, o.t0 = list, s.t
		return o
	end
	local function tick()
		clock += DT since += DT frame += 1
		local gap, v = s.want - s.t, 0
		local wait = s.mix ~= nil and s.mix.len == nil
		if wait then s.v = 0 end
		if gap > 0 and not wait then v = if s.pace == "walk" then math.min(1, gap * 6 + 0.1) else math.clamp(gap * 1.6, 0.25, 1.9) end
		v *= tonumber(process.env.QUICK or "1")
		s.v += (v - s.v) * math.min(1, DT * 7)
		local h = if s.pace == "walk" and not (s.game and s.game.live) then Walk.haste(s.stir or 9) else 1
		s.haste = if h < s.haste then h else s.haste + (h - s.haste) * math.min(1, DT * 5)
		s.t = math.min(s.want, s.t + s.v * s.haste * DT)
		local g = s.game
		if g and not g.live and s.t >= g.hold - 0.02 and s.o then g.live = true s.mix = { o = s.o, k = 0 } label, since = g.id .. ":" .. g.kind .. " begins", 0 s.began = clock end
		local o = draw()
		judge(o)
		if FILM and seed == 1 and frame % 6 == 0 then table.insert(film, { clock = clock, o = shot(o) }) end
	end
	local marks = {}
	tick()
	for i, id in IDS do
		local kind = kinds[i]
		local core = COREOF[kinds[2]] or "phoenix"
		local g = Play.new(kind, { walk = w, level = level, core = core, color = TINT[core], seed = 5 + seed, assist = 0 })
		local bot = Bots.new(skill, how, 3 + seed)
		s.pace = "walk"
		local hold = Play.hold(id, kind)
		s.want = hold
		s.game = { id = id, kind = kind, g = g, hold = hold }
		label, since = "walk to " .. id, 0
		while not s.game.live do tick() end
		marks[id] = clock
		while not g.done and g.t < 60 do
			local was = g.phase
			if not s.mix or s.mix.len then s.woke = if s.wokeFor == g then s.woke + DT else 0 s.wokeFor = g g:step(DT * Flow.wake(s.woke), bot(g, DT)) end
			if g.phase ~= was then label, since = id .. ":" .. kind .. " " .. tostring(g.phase), 0 end
			tick()
		end
		-- Stage.over
		s.game = nil
		if g.worn and g.done and #g:worn(CF()) > 0 then table.insert(s.worn, g) end
		s.mix = { o = s.o, k = 0 }
		s.t = math.max(s.t, math.min(Play.EXIT(id, kind), Walk.STEP[id][2]))
		s.want, s.v, s.pace = s.t, 0, "work"
		label, since = id .. ":" .. kind .. " is over", 0
		marks[id .. "<"] = clock
		s.want = math.max(s.want, Walk.STEP[id][2])
		while s.t < Walk.STEP[id][2] - 0.05 do tick() end
		if NEXT[id] then
			s.pace = "walk"
			label, since = "on from " .. id, 0
			s.want = math.max(s.want, Walk.STEP[NEXT[id]][1])
			while s.t < s.want - 0.02 do tick() end
		end
	end
	for _ = 1, 60 do tick() end
	return marks
end
for i, k in wands do
	local marks = make(k, i)
	if FILM and i == 1 then
		local c = marks[fid .. fend] or error("no such step")
		local frames = {}
		for _, q in film do if q.clock >= c + f0 and q.clock <= c + f1 then table.insert(frames, q.o) end end
		local wicks = {}
		for j = 1, 6 do local p = m["Wick" .. j].Position wicks[j] = { p.X, p.Y, p.Z } end
		fs.writeDir("build/film")
		fs.writeFile("build/film/walk.json", serde.encode("json", { fps = 10, S = S, frames = frames, events = {}, wicks = wicks, origin = { m.Origin.Position.X, m.Origin.Position.Y, m.Origin.Position.Z } }))
		print("FRAMES", #frames)
		return
	end
	print("made", table.concat(k, " "))
end
local list = {}
for what, q in all do table.insert(list, { what, q }) end
table.sort(list, function(x, y) return x[2].n > y[2].n end)
local sum = 0
for _, x in list do sum += x[2].n print(string.format("%4d x  %-34s worst %6.2f  %s", x[2].n, x[1], x[2].worst, x[2].where)) end
print("GLITCHES", sum)
if process.env.MOST and sum > tonumber(process.env.MOST) then process.exit(1) end
