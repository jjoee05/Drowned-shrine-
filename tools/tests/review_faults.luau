--!nocheck
-- lune run tools/tests/review_faults     proofs of the faults in docs/reports/review.md. Each line is OPEN (still broken) or fixed; exit code 1 while any is open. Owner: reviewer.
-- Not one of the tests that must stay green: it goes green when the faults are gone.
local fs, process = require("@lune/fs"), require("@lune/process")
local Mock, Bots = require("./mock"), require("./core_bots")
local open = 0
local function fault(name, broken, detail)
	if broken then open += 1 end
	print(string.format("%-6s %s%s", if broken then "OPEN" else "fixed", name, if broken and detail then ": " .. detail else ""))
end
local function read(p) return if fs.isFile(p) then fs.readFile(p) else "" end
local function files(dir, out)
	out = out or {}
	for _, n in fs.readDir(dir) do
		local p = dir .. "/" .. n
		if fs.isDir(p) then files(p, out) elseif string.match(n, "%.luau$") and not string.find(p, "/gen/") then out[p] = fs.readFile(p) end
	end
	return out
end
local client, server = files("src/client"), files("src/server")
local function has(p) return fs.isFile(p .. ".luau") or fs.isFile(p .. "/init.luau") end
local function sorted(set) local l = {} for k in set do table.insert(l, k) end table.sort(l) return l end
-- ── what is not there ──
local gone = {}
for n in string.gmatch(string.match(read("src/client/UI/init.luau"), "local modules = (%b{})"), '= "(%w+)"') do if not has("src/client/UI/" .. n) then gone[n] = true end end
fault("panels that do not exist", next(gone) ~= nil, table.concat(sorted(gone), " "))
gone = {}
for n in string.gmatch(string.match(read("src/client/init.client.luau"), "local names = (%b{})"), '"(%w+)"') do if not has("src/client/" .. n) then gone[n] = true end end
fault("client modules on the boot list that do not exist", next(gone) ~= nil, table.concat(sorted(gone), " "))
gone = {}
for _, n in { "Ask", "UseTool", "OfferWand", "HaggleMove", "Refuse", "CallGuards", "CraftStart", "BuyUpgrade", "ChooseJob", "ReadyUp", "EquipWand" } do
	local hit = false
	for _, src in client do if string.find(src, 'send%("' .. n .. '"') then hit = true end end
	if not hit then gone[n] = true end
end
fault("requests no client code ever sends", next(gone) ~= nil, table.concat(sorted(gone), " "))
gone = {}
for _, id in { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon", "forage", "finale" } do if not has("src/server/Missions/" .. id) then gone[id] = true end end
fault("night missions that do not exist", next(gone) ~= nil, table.concat(sorted(gone), " "))
-- ── words ──
local Dialogue, Toasts, Jobs = require("../../src/shared/Story/Dialogue"), require("../../src/shared/Story/Toasts"), require("../../src/shared/Story/Jobs")
local Certificate = require("../../src/shared/Story/Certificate")
gone = {}
for _, src in server do for id in string.gmatch(src, 'Cast%.scene%("([%w_]+)"') do if not Dialogue.scenes[id] then gone[id] = true end end end
fault("scenes that are played but not written", next(gone) ~= nil, table.concat(sorted(gone), " "))
gone = {}
for ch = 1, 6 do
	local n = 0
	for _, b in Dialogue.beats do if b.chapter == ch then n += 1 end end
	if n == 0 then gone["chapter" .. ch] = true end
end
fault("chapters without a single story beat", next(gone) ~= nil, table.concat(sorted(gone), " "))
gone = {}
for _, id in { "wood", "bridge", "glade", "church", "cliffs", "dragon", "raid", "finale" } do if not Jobs[id] then gone[id] = true end end
fault("jobs with no title or words (the board prints the bare id)", next(gone) ~= nil, table.concat(sorted(gone), " "))
gone = {}
for ch = 1, 6 do
	local n = 0
	for _, r in Certificate.remarks do if r.chapter == ch then n += 1 end end
	if n == 0 then gone["chapter" .. ch] = true end
end
fault("chapters in which Hollow writes no remark", next(gone) ~= nil, table.concat(sorted(gone), " "))
local function count(pattern, known)
	local all, miss = {}, {}
	for _, src in server do for k in string.gmatch(src, pattern) do all[k] = true if not known[k] then miss[k] = true end end end
	return #sorted(miss), #sorted(all)
end
local a, b = count('Cast%.bark%("([%w_]+)"', Dialogue.barks)
fault("remarks still using the programmer's stand-in line", a > 0, `{a} of {b}`)
a, b = count('Cast%.toast%("([%w_]+)"', Toasts.list)
fault("notes still using the programmer's stand-in line", a > 0, `{a} of {b}`)
-- ── pictures and sounds ──
local Sounds = require("../../src/shared/gen/Sounds")
gone = {}
local audio = client["src/client/Audio.luau"]
for _, set in { client, server } do for _, src in set do
	for _, pat in { 'Net%.all%("Sound", "([%w_]+)"', 'M:sound%("([%w_]+)"', 'C:sound%("([%w_]+)"', 'Me%.sound%("([%w_]+)"' } do
		for n in string.gmatch(src, pat) do if not Sounds.regions[n] and not (Sounds.variants or {})[n] and not string.find(audio, '[%s{,]' .. n .. ' = { "') then gone[n] = true end end
	end
end end
fault("sounds that are played but have neither a recording nor a stand-in", next(gone) ~= nil, table.concat(sorted(gone), " "))
local len = 0
for _, r in Sounds.regions do len += r.len or 0 end
fault("every sound in the game is silent", len == 0, "all regions in gen/Sounds.luau are 0 seconds long and there are no files: the audio was never built")
local Models = require("../../src/shared/gen/Models")
local models = (Models :: any).models or Models
local standins = client["src/client/StandIns.luau"] or ""
gone = {}
for _, m in { "apprentice", "customer", "hollow", "brack", "pip", "tansy", "cat", "bark_wight", "saw", "hands_right", "hands_left" } do if not (models :: any)[m] and not string.find(standins, "[%s{]" .. m .. " =") and not (m == "apprentice" and standins ~= "") then gone[m] = true end end
fault("people and things with neither a model nor a stand-in (invisible)", next(gone) ~= nil, table.concat(sorted(gone), " "))
gone = {}
for _, m in { "apprentice", "hollow", "brack", "pip", "tansy", "cat", "bark_wight" } do if not has("src/client/Anim/" .. m) and (models :: any)[m] then gone[m] = true end end
fault("people and creatures that would stand like statues", next(gone) ~= nil, table.concat(sorted(gone), " "))
-- ── runs ──
local function world(n, o)
	o = o or {}
	local w = Mock.new({ seed = o.seed or 1, modules = if o.real then nil else Bots.missions(nil, 1), quiet = true })
	w.boot()
	local team = Bots.team()
	for i = 1, n do Bots.add(w, team, ({ "Ada", "Barnaby", "Cressida", "Dudley" })[i], { skill = 0.72 }) end
	return w, team, w.require("src/server/State.luau").data
end
do -- nobody ready at closing time
	local w, team, D = world(1)
	w.runUntil(function() return D.phase == "Closing" end, 3600)
	team.bots[1].afk = true
	local ok = w.runUntil(function() return D.phase ~= "Closing" end, 3600)
	fault("closing never ends while nobody presses ready", not ok, `still {D.phase} after an hour, countdown shows {D.countdown and math.floor(D.countdown.at - w.env.workspace:GetServerTimeNow() + 0.5)} s`)
end
do -- the board without the real missions
	local w, team, D = world(1, { real = true })
	local State = w.require("src/server/State.luau")
	w.runUntil(function() return D.phase == "Closing" end, 3600)
	State.patch({ stage = 6, chapter = 6 })
	w.require("src/server/Maps.luau").load("Shop6")
	local ok = w.runUntil(function() return D.flags.dragonDone ~= nil end, 3600)
	local miss = D.flags.missions and D.flags.missions.dragon
	fault("the dragon counts as beaten although there is no dragon", ok and not has("src/server/Missions/dragon"), miss and `won {miss.n} of {miss.tries}` or "")
	local t = w.now()
	local fin = w.runUntil(function() return D.phase == "Ending" end, 7200)
	fault("the finale is won without being played", fin and not has("src/server/Missions/finale"), "Finale to Ending with no fight")
end
do -- late at night
	local w, team, D = world(2)
	w.runUntil(function() return D.day >= 2 and D.phase == "Night" and D.mission ~= nil end, 7200)
	local E = w.require("src/server/Economy.luau")
	local WM = w.require("src/shared/WandMath.luau")
	for i = 1, 4 do E.addWand(WM.make({ id = "spare" .. i, wood = "ash", core = "feather", rune = "spark", handle = "bare", length = 11, scores = { carve = 0.8, core = 0.8, bind = 0.8, flick = 0.8 }, maker = "test", roll = 0.5 })) end
	local late = Bots.add(w, team, "Late", { id = 9001 })
	w.run(8)
	local me = D.players["9001"]
	fault("a player who joins at night gets no wand although four are spare", me ~= nil and me.wandId == nil and D.mission ~= nil, "fights with the bare-hand numbers")
end
do -- coins paid, then the server closes before the move
	local w, team, D = world(1)
	w.runUntil(function() return D.phase == "Closing" end, 3600)
	team.bots[1].afk = true
	local E, S = w.require("src/server/Economy.luau"), w.require("src/server/Save.luau")
	w.require("src/server/State.luau").patch({ coins = 70 })
	E.buy(team.bots[1].player, "stage")
	local d = E.collect()
	fault("a shop paid for but not yet built is not in the save", d.coins < 60 and d.stage == 1 and not d.pendingStage, `saved: {d.coins} coins, still shop {d.stage}`)
end
do -- a raid on the shop, with the real kit and foes (the robots only stand there)
	local w, team, D = world(2)
	w.runUntil(function() return D.phase == "Closing" end, 3600)
	local State, WM = w.require("src/server/State.luau"), w.require("src/shared/WandMath.luau")
	State.patch({ stage = 4, chapter = 4, coins = 200 })
	w.require("src/server/Maps.luau").load("Shop4")
	local wand = WM.make({ id = "bad", wood = "ash", core = "feather", rune = "spark", handle = "bare", length = 11, scores = { carve = 0.8, core = 0.8, bind = 0.8, flick = 0.8 }, maker = "test", roll = 0.5 })
	table.insert(D.flags.grudges, { kind = "raid", day = D.day, wand = wand, name = "Mr Test" })
	local ok = w.runUntil(function() return D.flags.raids == 1 end, 1800)
	fault("a raid on the shop hangs or errors", not ok or #w.problems > 0, w.problems[1] and string.sub(w.problems[1], 1, 300) or "never finished")
end
do -- creatures in the ending
	local g = read("src/server/Game.luau")
	fault("the ending looks for the creatures in the wrong place", string.find(g, "unicorn = f.unicorn", 1, true) ~= nil and string.find(read("src/server/Missions/_kit.luau"), 'self:flag("allies"', 1, true) ~= nil, "missions write flags.allies.unicorn, the ending reads flags.unicorn")
end
do -- close-up stages
	local boot = read("src/server/init.server.luau")
	local i = read("src/server/InspectStage.luau")
	fault("bench, furnace and inspection stage are copied before the meshes arrive", string.find(i, "function InspectStage.init", 1, true) ~= nil and not string.find(i, "Meshes.wait", 1, true), "they keep their placeholder blocks")
end
print(`{open} open`)
process.exit(if open > 0 then 1 else 0)
