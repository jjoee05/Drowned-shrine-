--!nocheck
-- ../bin/lune run tools/tests/craft_lessons : the games of day two and three. Somebody who has never played does exactly what the hand of light shows (Shared/CraftLesson, L.NEW), a quarter of a second late, with a finger and with a stick,
-- on the market cart's bench: every one of them gets done, and well. And the bellows: no steady hand, slow or quick, is left standing at the fire. Owner: craft. Made after tools/tests/hands_lesson
local process, fs, serde, R = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local luau = require("@lune/luau")
local cache, env = {}, nil
local function load(n) n = string.gsub(n, "^%./", "") if cache[n] == nil then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = env })() end return cache[n] end
env = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, Color3 = R.Color3, require = load, math = math, table = table, string = string }
local Walk, Play, L = load("CraftWalk"), load("CraftPlay"), load("CraftLesson")
local m = {}
for _, k in serde.decode("json", fs.readFile("build/maps/Workcart.json")).markers do m[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local walk = Walk.new(m.Origin, m.WandRest, 4)
local n, bad = 0, 0
local function ok(v, t) n += 1 if not v then bad += 1 print("FAIL " .. t) end end
local function onPlane(g, p, asp) local u, v = L.project(g, p, asp) return g:screen(u, v, asp) end
local function play(kind, touch, seed, delay, asp)
	local g = Play.new(kind, { walk = walk, level = if table.find({ "rebirth", "heart", "spiral", "silver", "surge" }, kind) then 6 else 2, core = if kind == "heart" then "dragon_pale" elseif kind == "catch" then (if seed % 2 == 0 then "none" else "feather") else "none", rune = "none", handle = "cord", assist = 1, skill = 0, seed = seed, wood = "ash", color = "#ffb45a" })
	local tag = `{kind} {if touch then "finger" else "stick"} {seed}`
	local t, seen, q, late, held, lines = 0, {}, nil, {}, 0, 0
	local u0, v0, was = nil, nil, nil
	local pressed, V0 = -9, nil
	while not g.done and t < 70 do
		local now = L.of(g, not touch)
		table.insert(late, now or false)
		local see = if #late > delay * 60 then table.remove(late, 1) else false -- nobody is quicker than his eyes
		if now then
			ok(now.say and now.touch and #now.say < 64 and #now.touch < 64, tag .. ": too many words")
			local u, v, front = L.project(g, now.b or now.a, asp)
			if now.how ~= "slide" and (u < 0 or u > 1 or v < 0 or v > 1 or not front) then lines += 1 end
			if not seen[now.key] then seen[now.key] = t end
		end
		local inp = { sx = 0, sy = 0 }
		if touch then inp = { down = false } end
		if see then
			if see.key ~= was then was, held = see.key, 0 V0 = see.a end
			held += 1 / 60
			if see.how == "slide" then
				local to = if see.way < 0 then see.b else see.a
				if touch then
					local d = to - see.at
					local p = if d.Magnitude > 0.02 then see.at + d.Unit * math.min(d.Magnitude, if see.quick then 0.5 else 0.22) else to -- the finger goes before the chisel
					local a, b = onPlane(g, p, asp)
					inp = { u = a, v = b, down = true }
				else inp.sx = see.way * (if see.quick then 1 else 0.7) end
			elseif see.how == "drag" then
				if touch then
					local k = if see.hold then 1 else math.min(1, (held % 2.4) / 1.6)
					local a, b = onPlane(g, see.a:Lerp(see.b, k), asp)
					inp = { u = a, v = b, down = (held % 2.4) < 2.3 or see.hold == true }
				else inp.sy = if see.b.Y < see.a.Y then -1 else 0.6 end
			elseif see.how == "go" then
				if touch then
					local a, b = onPlane(g, see.b, asp)
					inp = { u = a, v = b, down = true, tap = see.now ~= false and t - pressed > 0.7 }
					if inp.tap then pressed = t end
				else
					local d = see.b - see.a
					local x, y = d.X, d.Y
					local l = math.sqrt(x * x + y * y) * (if kind == "collar" then 4 else 1) -- a small thing is a small thing: he pushes as he sees it
					if l > 0.05 then local m, q = math.min(1, if l < 0.8 then l * 0.6 else l * 1.2), math.sqrt(x * x + y * y) inp.sx, inp.sy = x / q * m, y / q * m end -- nobody rushes the last bit
				end
			elseif see.how == "flick" then
				if see.now then inp.sx = if see.b.X < see.a.X then -1 else 1 end
			elseif see.how == "pull" then
				if touch then
					local k = if see.hold then 1 else math.min(1, held / 0.5)
					local a, b = onPlane(g, see.a:Lerp(see.b, k), asp)
					inp = { u = a, v = b, down = true }
				else local d = see.b - see.a inp.sx, inp.sy = d.X, if d.X == 0 then (if d.Y > 0 then 1 else -1) * math.min(1, d.Magnitude / 0.45) else d.Y end
			elseif see.how == "lead" then
				local d = see.b - see.a
				local l = math.sqrt(d.X * d.X + d.Y * d.Y)
				if touch then
					local k = if see.slow then math.min(1, held * 0.35) else 1
					local a, b = onPlane(g, if see.slow then V0:Lerp(see.b, k) else see.b, asp)
					inp = { u = a, v = b, down = true }
				elseif l > 0.05 then local m = math.min(if see.slow then 0.45 else 1, l * (if kind == "surge" then 0.6 else 1.2)) -- with the wild one he does not throw the stick about: it does that itself
				   inp.sx, inp.sy = d.X / l * m, d.Y / l * m end
			elseif see.how == "press" and not see.off then
				if touch then local a, b = onPlane(g, see.a, asp) inp = { u = a, v = b, down = true } end
				if see.now and t - pressed > 0.5 then pressed = t if touch then inp.tap = true else inp.press = true end end
			elseif see.off and not see.now then -- hold on until it says so
				if touch then local a, b = onPlane(g, see.a, asp) inp = { u = a, v = b, down = true } else inp.sy = -1 end
			end
		end
		g:step(1 / 60, inp)
		t += 1 / 60
	end
	ok(g.done and t < 50, `{tag}: not finished after {math.floor(t)} s`)
	ok(g:score() >= 0.55, `{tag}: {g:score()} for somebody who did as he was told`)
	ok(lines < 12, `{tag}: the hand points off the screen, {lines} times`)
	ok(next(seen) ~= nil, tag .. ": never shown anything")
	return t, g:score()
end

local KINDS = { "tug", "weave", "brand", "amber", "birds", "grow", "mend", "stitch", "collar", "charm", "rebirth", "heart", "spiral", "silver", "surge" } -- the stars are for the head: the light shows only the first
for k in L.NEW do ok(k == "stars" or table.find(KINDS, k) ~= nil, "nobody tries the lesson of " .. k) end
for _, kind in KINDS do
	ok(L.NEW[kind] == true, kind .. " is not shown")
	for _, touch in { true, false } do
		local T, S, worst, c = 0, 0, 1, 0
		for seed = 1, 12 do
			local t, s = play(kind, touch, seed, 0.25, if touch then 844 / 390 else 16 / 9)
			T += t S += s c += 1 worst = math.min(worst, s)
		end
		print(string.format("%-8s %-6s %4.1f s, score %.2f, worst %.2f", kind, if touch then "finger" else "stick", T / c, S / c, worst))
	end
end
do -- the word after a game that did not go well: short, for every one of the first games, and never an error on a game cut short
	for _, kind in { "carve", "catch", "dip", "candles", "brand", "tug", "weave", "heart", "amber", "charm", "mend", "stars", "birds", "collar", "silver", "spiral", "surge", "stitch", "grow", "cups", "rebirth" } do
		local g = Play.new(kind, { walk = walk, level = 4, core = if kind == "rebirth" then "phoenix" elseif kind == "heart" then "dragon_pale" else "feather", rune = "spark", handle = "cord", assist = 0, skill = 0, seed = 1 })
		for _ = 1, 400 do g:step(1 / 60, { sx = 0, sy = 0 }) end
		local w = L.why(g, 0.2)
		ok(w == nil or #w < 44, kind .. ": too many words afterwards")
		ok(L.why(g, 0.95) == nil, kind .. ": nothing to say when it went well")
	end
end
for _, hz in { 2, 2.5, 3, 4, 6 } do
	for seed = 1, 6 do
		local g = Play.new("brand", { walk = walk, level = 2, core = "feather", rune = "spark", handle = "cord", assist = 0, skill = 0, seed = seed })
		local t, nx = 0, 0
		while g.phase == "heat" and t < 30 do
			local i = {}
			if t >= nx then i.press = true nx += 1 / hz end
			g:step(1 / 60, i)
			t += 1 / 60
		end
		ok(t < 12, `bellows, {hz} presses a second: {math.floor(t)} s at the fire`)
	end
end
local WHO = { "does nothing", "only presses", "only pushes up" }
-- nobody is kept: whoever finds out nothing at all, or only presses, or only pushes, comes to the end of every game
for _, kind in { "carve", "catch", "dip", "candles", "tug", "weave", "brand", "birds", "amber", "cups", "grow", "mend", "stitch", "stars", "collar", "charm", "rebirth", "heart", "spiral", "silver", "surge" } do
	for how = 1, 3 do
		local g = Play.new(kind, { walk = walk, level = 4, core = if kind == "rebirth" then "phoenix" elseif kind == "heart" then "dragon_pale" elseif kind == "charm" then "serpent" else "feather", rune = "spark", handle = "cord", assist = 0, skill = 0, seed = how })
		local t, k = 0, 0
		while not g.done and t < 90 do
			k += 1
			g:step(1 / 60, { sx = 0, sy = if how == 3 then 1 else 0, press = how == 2 and k % 15 == 0 or nil })
			t += 1 / 60
		end
		ok(g.done and t < 75, kind .. ": whoever " .. WHO[how] .. " is kept for " .. math.floor(t) .. " s")
	end
end
print(if bad == 0 then `craft_lessons: all good, {n} checks` else `craft_lessons: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
