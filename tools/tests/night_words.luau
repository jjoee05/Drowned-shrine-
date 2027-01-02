--!nocheck
-- lune run tools/tests/night_words [days] : a NEW save, real server, one robot: every word a player is told, in order, with the hour and the place. Read it as somebody who has never seen the game. Owner: nights.
local Mock, Bots, process = require("./mock"), require("./core_bots"), require("@lune/process")
local DAYS = tonumber(process.args[1]) or 3
local w = Mock.new({ seed = tonumber(process.args[2]) or 5, modules = Bots.missions(nil, 0.85), quiet = true })
local D, seen, last = nil, {}, ""
local SKIP = { State = true, FX = true, Sound = true }
local function words(v, t, k)
	if type(v) == "string" then if string.find(v, " ") and #v > 5 and not string.find(v, "^[%w_]+$") then table.insert(t, (if type(k) == "string" then k .. ": " else "") .. v) end
	elseif type(v) == "table" then for a, b in v do words(b, t, a) end end
	return t
end
w.tap = function(p, name, ...)
	if SKIP[name] then return end
	local t = {}
	for _, a in { ... } do words(a, t) end
	if #t == 0 then return end
	local s = name .. " | " .. table.concat(t, " / ")
	if s == last then return end
	last = s
	local where = D and D.players and D.players["1"]
	print(string.format("%s d%s %s  %s", if D then tostring(D.stage) else "-", if D then tostring(D.day) else "-", if D then tostring(D.phase) else "-", string.sub(s, 1, 330)))
end
w.boot()
D = w.require("src/server/State.luau").data
local team = Bots.team()
Bots.add(w, team, "Jo", { skill = 0.8, id = 1 })
local obj = ""
local t = 0
while t < 6000 and D.day <= DAYS do
	w.run(0.5) t += 0.5
	local o = type(D.objective) == "table" and (D.objective.text or "") or tostring(D.objective or "")
	if o ~= obj then obj = o print(`{D.stage} d{D.day} {D.phase}  GOAL | {o}`) end
end
