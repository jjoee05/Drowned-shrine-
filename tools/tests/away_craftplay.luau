--!nocheck
-- lune run tools/tests/away_craftplay : robots play all the hand games of the bench (Shared/CraftPlay) on every bench, with a stick and with a finger, well and badly. Owner: people chat.
local fs, luau, R, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde"), require("@lune/process")
local Bots = require("./play_bots")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local Play, Walk = load("CraftPlay"), load("CraftWalk")
Bots.Play = Play
local fails = 0
local function check(ok, m) if not ok then fails += 1 if fails < 30 then print("FAIL " .. m) end end end
local map = serde.decode("json", fs.readFile("build/maps/" .. (require("@lune/process").env.PLACE or "Workroom") .. ".json"))
local mk = {}
for _, k in map.markers do mk[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local walk = Walk.new(mk.Origin, mk.WandRest, 4)
for i = 1, 6 do local a = mk.Origin * (Play.wick(i) * 4) check((a - mk["Wick" .. i].Position).Magnitude < 0.6, "wick " .. i .. " is somewhere else in the room") end
local function fine(cf) for _, v in { cf:GetComponents() } do if v ~= v or math.abs(v) > 1e6 then return false end end return true end
local cores = { "none", "feather", "whisker", "unicorn_given", "serpent", "phoenix", "dragon_cinder" }
local only = process.args[1]
local rows = {}
local function play(kind, level, skill, how, core, seed, fps)
	local g = Play.new(kind, { walk = walk, level = level, core = core or "phoenix", seed = seed, color = "#ff8a3c", skill = 0, assist = 0 })
	Play.show(walk, { props = {}, flames = {} }, g:picture()) -- it is looked at before it has begun
	local bot = Bots.new(skill, how, seed)
	local dt, n, last = 1 / (fps or 60), 0, nil
	while not g.done and g.t < 75 do
		local evs = g:step(dt, bot(g, dt))
		for _, e in evs do check(type(e.kind) == "string", "an event without a name") end
		n += 1
		check(g:progress() >= -0.001 and g:progress() <= 1.001, kind .. ": progress " .. g:progress())
		if n % 9 == 0 then
			local o = Play.show(walk, { props = {}, flames = {} }, g:picture())
			check(fine(o.cam) and fine(o.props.wand.cf), kind .. ": the picture is broken")
			for s, h in { r = o.right or false, l = o.left or false } do
				if h then
					check(fine(h.wrist), kind .. ": a hand is nowhere")
					for b, c in h.pose do check(fine(c), `{kind}: {s} {b} is broken`) end
					if last and last[s] then local d = (last[s] - h.wrist.Position).Magnitude / 4 check(d < 3, `{kind}: hand {s} jumps {d}`) end
				end
			end
			check(#o.extra < 260, kind .. ": too many pieces, " .. #o.extra)
			for _, e in o.extra do check(fine(e.cf) and (e.k == "model" or e.size.X == e.size.X), kind .. ": a piece is broken") end
			last = { r = o.right and o.right.wrist.Position, l = o.left and o.left.wrist.Position }
		end
	end
	check(g.done, `{kind} level {level} {how}: never ended`)
	local s = g:score()
	check(s >= 0 and s <= 1, kind .. " scores " .. tostring(s))
	return s, g.t, g
end
local CORE = { catch = { "none", "feather" }, tug = { "whisker", "whisker_given" }, weave = { "unicorn_given", "unicorn_taken" }, charm = { "serpent" }, rebirth = { "phoenix" }, heart = { "dragon_cinder", "dragon_tempest", "dragon_pale_given" } }
for _, kind in { "carve", "catch", "tug", "weave", "charm", "rebirth", "heart", "dip", "amber", "spiral", "brand", "collar", "silver", "candles", "birds", "surge", "mend", "stitch", "grow", "cups", "stars" } do
	local cores = CORE[kind] or cores
	if only and only ~= kind then continue end
	for _, how in { "stick", "finger" } do
		local line = string.format("%-8s %-6s", kind, how)
		for _, level in { 1, 4, 8 } do
			for _, skill in { 1, 0.6, 0 } do
				local a, t, n = 0, 0, 0
				for i = 1, 4 do
					local s, sec = play(kind, level, skill, how, cores[(i - 1) % #cores + 1], i * 13 + level, if i % 2 == 0 then 30 else 60)
					a += s t += sec n += 1
				end
				line ..= string.format("  %d/%.1f %.2f %4.1fs", level, skill, a / n, t / n)
				rows[kind .. how .. level .. skill] = a / n
				if skill == 1 then check(a / n > 0.72, `{kind} {how} level {level}: a good player gets {a / n}`) check(t / n < 34, `{kind} {how} level {level}: takes {t / n} s`) end
			end
		end
		check(rows[kind .. how .. 8 .. 1] > rows[kind .. how .. 8 .. 0] - 0.02, `{kind} {how}: skill makes no difference`)
		print(line)
	end
	do -- a finger: the place under it on the screen is the place the hand goes to
		local g = Play.new(kind, { walk = walk, level = 3, core = "feather", seed = 3 })
		local a = 16 / 9
		for _, q in { { 0.3, 0.2 }, { -0.4, -0.1 }, { 0, 0 } } do
			local w = g.plane.o + g.plane.x * q[1] + g.plane.y * q[2]
			local l = g.cam:PointToObjectSpace(w)
			local h = math.tan(math.rad(g.fov) / 2) * -l.Z
			local u, v = g:screen(0.5 + l.X / h / a / 2, 0.5 - l.Y / h / 2, a)
			check(math.abs(u - q[1]) + math.abs(v - q[2]) < 0.01, `{kind}: a finger at {q[1]},{q[2]} lands at {u},{v}`)
		end
	end
	-- nobody plays: it ends all the same
	local g = Play.new(kind, { walk = walk, level = 3, core = "feather", seed = 3 })
	while not g.done and g.t < 80 do g:step(1 / 20, {}) end
	check(g.done or kind == "candles" or kind == "catch" or kind == "charm" or kind == "carve", kind .. ": waits for ever for a player who has gone")
end
-- what comes when
if not only then
	local seen = {}
	for level = 1, 8 do for _, core in cores do for _, handle in { "bare", "cord", "resin", "brass", "carved" } do for _, rune in { "none", "mending", "spark", "needle", "clover", "leaf", "grin", "moon", "crown" } do
		for j = 1, 3 do for _, id in { "carve", "core", "bind", "flick" } do
			local k = Play.pick(id, level, { jobId = "j" .. level .. j, core = core, handle = handle, rune = rune }, {})
			seen[k] = true
			check(Play.KIND[k] ~= nil, "no such game: " .. tostring(k))
			check((Play.BENCH[k] or 1) <= level or k == "surge" and rune == "crown", k .. " came too early, at bench " .. level)
		end end
	end end end end
	for k in Play.KIND do check(seen[k], k .. " never comes") end
	check(Play.level({ stage = 1, upgrades = { cart2 = true } }) == 2 and Play.level({ stage = 6 }) == 8 and Play.level({ demo = { i = 5 }, phase = "Demo", stage = 1 }) == 5, "levels")
end
print(if fails == 0 then "away_craftplay: all good" else "away_craftplay: " .. fails .. " failures")
if fails > 0 then process.exit(1) end
