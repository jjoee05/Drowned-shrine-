--!nocheck
-- lune run tools/tests/away_wandtime [show] : one whole wand on the real bench, from "begin" to the label, by a decent player. Where do the seconds go? Jamie's list, job 5: 60 to 90 s, nothing drags. Owner: furnace chat.
-- Waits are what the player cannot shorten; a press skips a short beat. The furnace is the real ForgeShow.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local fails, cache = 0, {}
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local function load(n)
	if not cache[n] then
		local e = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance }
		e.require = function(s) return load((string.gsub(s, "^%./", ""))) end
		cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = e })()
	end
	return cache[n]
end
local Show, ForgeRig, Grip, Items = load("ForgeShow"), load("ForgeRig"), load("ForgeGrip"), require("../../src/shared/Items")
local map, bin = require("../../world/Forge")(require("../../world/lib/Kit")), R.Instance.new("Folder")
bin.Parent = map
local rig = ForgeRig.bind(map, "spark", bin)
local function make(o)
	local W = Stub.new({ w = 1920, h = 1080, device = "gamepad" })
	local show, beat, bucket
	local FV
	FV = {
		show = function(_, id, q)
			for _, r in Items.runes do if r.id == id then q.glyph = r.glyph end end
			q.grip = Grip.wand_f
			show = Show.new(rig.stage, q)
			return true
		end,
		hide = function() end, pump = function(k) return show:pump(k) end, brand = function(p) show:brand(p) end,
		beat = function(_, h, done)
			show = Show.new(rig.stage, { grip = Grip.wand_f, glyph = Items.runes[2].glyph, quench = true, metal = true })
			bucket = { at = 0 }
			beat = function() bucket = nil show = nil done() end
			return function() if show and show.act == "dunk" and not show.wet then show:plunge() elseif beat then beat() end end
		end,
		state = function() return show and { act = show.act, at = show.at, fire = show.out.coal, iron = show.ironT, melt = show.melt, metal = show.metal, sulk = show.sulk, last = show.puffT } end,
	}
	W.mods["src/client/ForgeView"] = FV
	W.mods["src/client/UI/BindView"] = W.require("src/client/UI/ForgeBind")
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", day = o.day, stage = o.stage, players = { ["1"] = { name = "Jo", coat = 1, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j1", wood = o.wood, core = o.core, design = { rune = "spark", handle = o.handle, length = 11, pattern = o.pattern }, steps = { "carve", "core", "bind", "flick" } })
	end)
	for round = 1, 2 do -- the first wand ever, then one by somebody who knows the bench
	if round == 2 then
		W.fire("CraftReveal", { wand = { id = "w1", name = "Test", wood = o.wood, core = o.core, rune = "spark", handle = o.handle, grade = 80 }, by = "Jo" })
		W.step(2)
		W.UI.close(true)
		W.step(1)
		W.fire("CraftBegin", { jobId = "j2", wood = o.wood, core = o.core, design = { rune = "spark", handle = o.handle, length = 11, pattern = o.pattern }, steps = { "carve", "core", "bind", "flick" } })
		W.step(0.1)
	end
	show, beat, bucket = nil, nil, nil
	local t, log, last, pressAt, aimed, windT, quiet, scores = 0, {}, nil, 0, nil, 0, 0, nil
	local function mark(what) if what ~= last then last = what table.insert(log, { t, what }) end end
	while t < 220 do
		local P = W.panel()
		local d = P and W.UI.current == "Bench" and P.debug()
		W.move = W.v2(0, 0)
		if d then scores = P.scores end
		if d and d.over then break end
		local V = d and d.V
		if d and d.running and V then
			quiet = 0
			local s = V.debugSim or V.sim
			if V.debugPhase then
				local phase, q = V.debugPhase()
				mark("bind: " .. (if phase == "air" and show then show.act else phase))
				if phase == "air" then
					if show and show.act == "stoke" and t - pressAt > 0.66 then pressAt = t W.press("Confirm") end
				elseif phase == "trace" or phase == "plain" then
					local g = q.pts[math.min(q.n, q.i + 5)]
					local dx, dy = g[1] - q.x, g[2] - q.y
					local l = math.max(1e-4, math.sqrt(dx * dx + dy * dy))
					W.move = W.v2(dx / l * 0.85, -dy / l * 0.85)
				end
			elseif s and s.line then
				mark("carve")
				W.move = W.v2(0, math.clamp((s:line(math.min(1, s.x + 0.02)) + 0.015 * math.sin(t * 5) - s.edge) * 9, -1, 1))
			elseif s and s.px then
				mark("core")
				W.move = W.v2(math.clamp(-s.px * 2.4 - s.vx * 0.35, -1, 1), math.clamp(-s.py * 2.4 - s.vy * 0.35, -1, 1))
				windT = if s.wind > 0 then windT + 1 else 0
				if windT == 14 then W.press("Confirm") end
			elseif s and s.beats then
				mark("flick")
				local b = s.beats[s.i]
				if b and aimed ~= s.i and s.t >= b.at - 0.02 then aimed = s.i W.press("Confirm") end
			else mark("?") end
		else
			quiet += 1 / 60
			local card = P and P.root:FindFirstChild("Teach", true)
			mark(if bucket then "bucket:" elseif card and round == 1 then "read" else "wait")
			-- reads a card for two seconds, watches a beat; presses once if nothing moves for that long
			if quiet > (o.read or 2) and not bucket then quiet = 0 W.press("Confirm") end
			if bucket then
				bucket.at += 1 / 60
				if bucket.at > 0.7 and show and show.act == "dunk" and not show.wet and not bucket.p then bucket.p = true W.press("Confirm") end
				if show and show.act == "rest" and show.at > 0.8 then beat() end
			end
		end
		W.step(1 / 60)
		if show then show:step(1 / 60) end
		t += 1 / 60
	end
	for _, e in W.errors do check(string.find(e, "Inspect map is not loaded", 1, true) ~= nil, o.name .. ": " .. e) end -- no 3D stage in this test
	table.insert(log, { t, "end" })
	local sum = { play = 0, wait = 0, watch = 0, read = 0 }
	local line = {}
	for i = 1, #log - 1 do
		local w, s = log[i][2], log[i + 1][1] - log[i][1]
		local k = if w == "wait" or w == "read" then w elseif w == "bind: stoke" or w == "bind: trace" or not string.find(w, ":") then "play" else "watch"
		sum[k] += s
		if s > 0.15 then table.insert(line, string.format("%s %.1f", w, s)) end
	end
	print(string.format("%-40s %5.1f s: playing %.1f, watching %.1f, reading %.1f, waiting %.1f", o.name .. (if round == 2 then ", again" else ""), t, sum.play, sum.watch, sum.read, sum.wait))
	if process.args[1] == "show" then print("   " .. table.concat(line, " | ")) end
	check(scores and scores.carve and scores.core and scores.bind and scores.flick, o.name .. ": a step has no score")
	check(t < 90 and t > 38, o.name .. string.format(": %.0f s, wanted 60 to 90", t))
	check(sum.wait < 0.23 * t, o.name .. string.format(": %.0f s of waiting", sum.wait))
	end
end
for _, o in {
	{ name = "first wand, twig and feather", wood = "twig", core = "feather", handle = "cord", day = 1, stage = 1 },
	{ name = "a good wand, oak and whisker", wood = "oak", core = "whisker", handle = "brass", pattern = "acorn", day = 6, stage = 3 },
	{ name = "a hard one, yew and phoenix", wood = "yew", core = "phoenix", handle = "brass", pattern = "duel", day = 12, stage = 4 },
} do
	make(o)
end
print(if fails == 0 then "away_wandtime: all good" else fails .. " failed")
if fails > 0 then process.exit(1) end
