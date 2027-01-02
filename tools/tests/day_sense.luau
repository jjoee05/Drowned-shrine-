--!nocheck
-- lune run tools/tests/day_sense [days] [seeds] : WHAT A NEW PLAYER IS TOLD, read for sense. The real server, a new save, until the first roof over our heads. Every line, note and goal:
--   no number said aloud that belongs to a table ("38 Lovely. Thank you."), no {word} left unfilled, no nil; nothing about walls, shelves or doors of ours while we have a cart; no "good morning" at dusk;
--   a cart is not "ours now" before it stands there; the map is not told about in the middle of the first evening. Owner: day
local process = require("@lune/process")
local Mock, Bots = require("./mock"), require("./core_bots")
local days, seeds = tonumber(process.args[1]) or 5, tonumber(process.args[2]) or 4
local bad, n, told = 0, 0, {}
local function fail(why, text, where) local k = why .. text if told[k] then return end told[k] = true bad += 1 print(`FAIL {why}: "{text}" ({where})`) end
local OURS = { "for the wall", "happy empty shelf", "never the shop", "our door", "your shop window", "upstairs", "your counter", "your till", "the kettle remembers" }
for seed = 1, seeds do
	local S = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	local was, bot = S.on, nil
	S.on = function(p, fn) if not bot then bot = fn end return was(p, fn) end -- the robot listens too
	Bots.add(S, team, "Ada", { skill = 0.7 })
	local D = S.require("src/server/State.luau").data
	local function read(text, who)
		if type(text) ~= "string" or text == "" then return end
		n += 1
		local where = `{who}, day {D.day}, {D.phase}, step {D.stage}, seed {seed}`
		if string.match(text, "^%d+ %u") then fail("a number in front", text, where) end
		if string.find(text, "{%a+}") or string.find(text, "%f[%w]nil%f[%W]") then fail("not filled in", text, where) end
		local low = string.lower(text)
		if string.find(low, "good morning") or string.find(low, "^morning[!%.]") then fail("morning at dusk", text, where) end
		if (D.stage or 1) <= 2 then for _, w in OURS do if string.find(low, w, 1, true) then fail("we have a cart", text, where) end end end
		if string.find(text, "We have drawn a map", 1, true) and D.day < 2 then fail("too early", text, where) end
		if string.find(text, "cart: ours now", 1, true) or string.find(text, "wagon: ours now", 1, true) then fail("it is not here yet", text, where) end
	end
	was(team.bots[1].player, function(ev, a, b)
		S.task.spawn(bot, ev, a, b)
		if ev == "State" and type(a) == "table" then
			if a.objective and a.objective ~= "\0nil" then read(a.objective, "goal") end
		elseif ev == "Dialogue" and type(a) == "table" then read(a.text, tostring(a.speaker)) for _, c in a.choices or {} do read(type(c) == "table" and c.text or c, "answer") end
		elseif ev == "Toast" then read(type(a) == "table" and a.text or a, "note") end
	end)
	while D.day <= days and S.now() < days * 2400 do S.run(0.5) end
	if D.day <= days then fail("the run stood still", "day " .. D.day, "seed " .. seed) end
end
print(if bad == 0 then `day_sense: all good, {n} things read` else `day_sense: {bad} FAILED, {n} read`)
if bad > 0 then process.exit(1) end
