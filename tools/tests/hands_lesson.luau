--!nocheck
-- ../bin/lune run tools/tests/hands_lesson : somebody who has never played does exactly what the hand of light shows, nothing else, with a finger and with a stick: the first wand gets made, and well. Owner: hands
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
	local g = Play.new(kind, { walk = walk, level = 1, core = if kind == "catch" then (if seed % 2 == 0 then "none" else "feather") else "none", rune = "none", handle = "cord", assist = 1, skill = 0, seed = seed, wood = "ash", color = "#ffb45a" })
	local tag = `{kind} {if touch then "finger" else "stick"} {seed}`
	local t, seen, q, late, held, lines = 0, {}, nil, {}, 0, 0
	local u0, v0, was = nil, nil, nil
	local pressed = -9
	while not g.done and t < 70 do
		local now = L.of(g)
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
			if see.key ~= was then was, held = see.key, 0 end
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
					local l = math.sqrt(x * x + y * y)
					if l > 0.05 then inp.sx, inp.sy = x / l * math.min(1, l * 1.2), y / l * math.min(1, l * 1.2) end
				end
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
for _, kind in { "carve", "catch", "dip", "candles" } do
	for _, touch in { true, false } do
		local T, S, worst, c = 0, 0, 1, 0
		for seed = 1, 12 do
			local t, s = play(kind, touch, seed, 0.25, if touch then 844 / 390 else 16 / 9)
			T += t S += s c += 1 worst = math.min(worst, s)
		end
		print(string.format("%-8s %-6s %4.1f s, score %.2f, worst %.2f", kind, if touch then "finger" else "stick", T / c, S / c, worst))
	end
end
local other = { kind = "something new", done = false } -- every game there is has its lesson now (tools/tests/craft_lessons)
ok(L.of(other) == nil, "a game it does not know is left alone")
print(if bad == 0 then `hands_lesson: all good, {n} checks` else `hands_lesson: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
