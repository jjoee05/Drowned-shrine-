--!nocheck
-- lune run tools/tests/night_hall [how many]   THE GUILD HALL, in and out (talk/11 step 1): real server code in several pretend servers, joined by a pretend TeleportService and MemoryStore.
-- A shop with two → the hall → one calls the carriage, the other asks, is let in → both land in the first one's shop. Then the hall with N people, full parties, people who leave half way, and Roblox refusing.
local Mock, Bots, process = require("./mock"), require("./core_bots"), require("@lune/process")
local N = tonumber(process.args[1]) or 12
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("  FAIL " .. msg) end end
local mem, now = {}, 1000 -- shared by all servers
local servers, codes, trips, refuse, serial = {}, {}, {}, 0, 0
local store = {}
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in v do r[k] = copy(x) end return r end
local function memory(w)
	local s = w.env.game:GetService("MemoryStoreService")
	local function map(name)
		mem[name] = mem[name] or {}
		local m = mem[name]
		return {
			GetAsync = function(_, k) return copy(m[k]) end,
			SetAsync = function(_, k, v, ttl) assert(type(k) == "string" and ttl and ttl > 0, "key and time") m[k] = copy(v) return true end,
			UpdateAsync = function(_, k, fn, ttl) assert(ttl) local v = fn(copy(m[k])) if v ~= nil then m[k] = copy(v) end return v end,
			RemoveAsync = function(_, k) m[k] = nil end,
			GetRangeAsync = function(_, _, c) assert(c <= 100) local r = {} for k, v in m do table.insert(r, { key = k, value = copy(v) }) end table.sort(r, function(a, b) return a.key < b.key end) return r end,
		}
	end
	rawset(s, "GetHashMap", function(_, name) return map(name) end)
	rawset(s, "GetSortedMap", function(_, name) return map(name) end)
	local t = w.env.game:GetService("TeleportService")
	rawset(t, "ReserveServer", function() serial += 1 codes["code" .. serial] = "srv" .. serial return "code" .. serial, "srv" .. serial end)
	rawset(t, "TeleportAsync", function(_, _, who, o)
		if refuse > 0 then refuse -= 1 error("teleport refused (mock)", 0) end
		assert(#who > 0 and codes[o.ReservedServerAccessCode], "nowhere to go")
		for _, p in who do table.insert(trips, { id = p.UserId, name = p.DisplayName, to = codes[o.ReservedServerAccessCode] }) w.env.task.delay(1, function() w.leave(p) end) end
	end)
end
local function server(id, modules, job)
	local w = Mock.new({ seed = 5, job = job, store = store, modules = modules, quiet = true })
	w.env.game._p.PrivateServerId = id
	w.env.game:GetService("Players")._p.MaxPlayers = 12
	memory(w)
	local make = w.env.Instance.new
	w.env.Instance.new = function(class, parent) return if class == "TeleportOptions" then {} else make(class, parent) end
	w.boot()
	servers[id] = w
	return w
end
local function problems(w, what) for _, q in w.problems do if not string.find(q, 'refused') and not string.find(q, 'Link]') and not string.find(q, 'HallDoor]') and not string.find(q, 'did not leave') then check(false, what .. ': ' .. tostring(q)) end end end
local function till(w, fn, cap) local t = 0 while not fn() and t < cap do w.run(0.5) t += 0.5 end return fn() end
local function names(list) local r = {} for _, q in list do table.insert(r, q.name) end return table.concat(r, " ") end

-- ── 1. a shop with two in it ──
local w = server("first", Bots.missions(nil, 0.85), 1)
local team = Bots.team()
Bots.add(w, team, "Ada", { skill = 0.8 })
Bots.add(w, team, "Bo", { skill = 0.8 })
local a, b = team.bots[1].player, team.bots[2].player
local D = w.require("src/server/State.luau").data
check(D.phase ~= "Hall", "a shop is a shop")
check(till(w, function() return D.phase == "Dawn" and D.day >= 2 end, 4000), "a second morning")
for _, q in team.bots do q.afk = true end
w.require("src/server/Game.luau").ready = function() end
local S = w.require("src/server/Stroll.luau")
local function go(p) local r = {} w.spawn(function() local y, e = pcall(function() r.ok, r.why = S.go(p, "hall") end) if not y then print("    " .. tostring(e)) end end) w.run(30) return r.ok, r.why end
D.upgrades.cart2, D.upgrades.cart3 = nil, nil
check(go(a) == false and #trips == 0, "not with the first cart")
D.upgrades.cart2 = true
D.flags.guildLetter = true -- nobody on the road has heard of the Guild until it writes (Hands, 2 Jan)
refuse = 9
check(go(a) == false and #trips == 0 and a.Parent ~= nil, "Roblox says no: still at home")
refuse = 0
check(go(b) == true and names(trips) == "Bo", "a helper may go alone: " .. names(trips))
local hallId = trips[1].to
Bots.add(w, team, "Cy", { skill = 0.8 }).afk = true
w.run(3)
trips = {}
check(go(a) == true and #trips == 2, "the owner takes everybody: " .. names(trips))
check(trips[1].to == hallId, "to the same hall, it had room")
local saved = false
for _, s in store do for k, v in s do if string.find(k, "shop_" .. a.UserId, 1, true) and v.data and v.data.day == D.day then saved = true end end end
check(saved, "and his shop is written down")
check(#w.env.game:GetService("Players"):GetPlayers() == 0, "nobody is left in the shop")

-- ── 2. the hall ──
mem.Halls_1[hallId].at = 1e12
local KEY = "CrookedWand_1"
store[KEY] = store[KEY] or {}
local function wand(id, name, grade) return { id = id, name = name, wood = "oak", core = "feather", rune = "none", handle = "bare", length = 11, grade = grade, tier = 1, temper = 0, aff = {}, value = 9, power = 9, maker = name } end
for i = 1, N do store[KEY]["shop_" .. 500 + i] = { data = { v = 1, day = 5, dayDone = true, stage = 1, coins = 90, rep = 50, materials = { oak = 4 }, wands = { w1 = wand("w1", "P" .. i, 20 + i) }, upgrades = {}, records = {}, flags = {}, serial = 3 } } end
local h = server(hallId, {}, 2)
local H, P = h.require("src/server/Hall.luau"), h.require("src/server/Players.luau")
local hd = h.require("src/server/State.luau").data
local ps = {}
for i = 1, N do table.insert(ps, h.join("P" .. i, 500 + i)) h.run(0.3) end
h.run(12)
check(hd.phase == "Hall", "it is the hall")
local seen = {}
for i, p in ps do
	local r = P.root(p)
	check(r ~= nil, p.Name .. " has a body")
	local k = r and `{math.round(r.Position.X)},{math.round(r.Position.Z)}`
	check(k and not seen[k], p.Name .. " has a place of his own")
	if k then seen[k] = true end
end
-- everybody's things are here; two of them trade
local HS, TT, WC = h.require("src/server/HallSaves.luau"), h.require("src/server/TradeTable.luau"), h.require("src/server/WallCases.luau")
local opened, hung = 0, 0
for _, p in ps do if HS.saveOf(P.uid(p)) then opened += 1 end if WC.shown(P.uid(p)) then hung += 1 end end
check(opened == N and hung == N, `{opened} saves open, {hung} wands on the wall`)
for _, e in WC.wall() do check(e.wand ~= nil, "no empty case") end
local M = h.require("src/server/Maps.luau")
for i, k in { "A", "B" } do
	local seat_ = M.markerPart("Trade1" .. k, "Area_hall")
	P.root(ps[i]).CFrame = seat_.CFrame + h.env.Vector3.new(0, 3, 0)
	seat_:FindFirstChild("Trade").Triggered:Fire(ps[i])
end
h.run(1)
check(TT.seated("501") == 1 and TT.seated("502") == 1, "two sit at one table")
local rev = {}
for _, p in { ps[1], ps[2] } do h.on(p, function(name, v) if name == "Trade" and type(v) == "table" then rev[p] = v.rev end end) end
h.send(ps[1], "Trade", "lay", { kind = "wand", id = "w1", n = 1 }) h.send(ps[1], "Trade", "lay", { kind = "coins", n = 30 }) h.send(ps[2], "Trade", "lay", { kind = "mat", id = "oak", n = 3 })
h.run(1.5)
h.send(ps[1], "Trade", "seal", { rev = rev[ps[1]] }) h.send(ps[2], "Trade", "seal", { rev = rev[ps[2]] })
h.run(10)
local s1, s2 = HS.saveOf("501"), HS.saveOf("502")
check(s1 and s1.coins == 60 and s1.materials.oak == 7 and s1.wands.w1 == nil, "the first gave a wand and 30, and has the oak")
local n2 = 0 for _ in s2 and s2.wands or {} do n2 += 1 end
check(s2 and s2.coins == 120 and s2.materials.oak == 1 and n2 == 2, "the second has both wands and the coins")
TT.rise(ps[1]) h.run(1)
trips = {}
local function press(p) h.spawn(function() H.press(p) end) h.run(0.5) end
press(ps[1])
check(H.party(ps[1]) and #H.party(ps[1]).members == 1, "a carriage is called")
H.ask(ps[2], ps[1])
check(H.party(ps[2]) == nil and H.party(ps[1]).asks[ps[2]] ~= nil, "a stranger has to ask")
check(H.answer(ps[2], ps[2]) == false and H.party(ps[2]) == nil, "and cannot let himself in")
check(H.answer(ps[1], ps[2]) == true and #H.party(ps[1]).members == 2, "the leader lets him in")
h.run(1)
check(#hd.parties == 1 and #hd.parties[1].members == 2, "everybody can see the party")
if N >= 7 then
	H.ask(ps[3], ps[1]) H.answer(ps[1], ps[3]) H.ask(ps[4], ps[1]) H.answer(ps[1], ps[4])
	check(H.ask(ps[5], ps[1]) == false and #H.party(ps[1]).members == 4, "four and no more")
	press(ps[4])
	check(H.party(ps[4]) == nil and #H.party(ps[1]).members == 3, "one may step out again")
	press(ps[3])
	press(ps[6]) H.ask(ps[7], ps[6]) H.answer(ps[6], ps[7])
	h.leave(ps[6]) h.run(1)
	check(H.party(ps[7]) == nil, "his leader went home: the party is over")
end
refuse = 9
press(ps[1]) h.run(40)
check(#trips == 0 and ps[1].Parent ~= nil and H.party(ps[1]) == nil, "Roblox says no: nobody is lost, and he can call again")
refuse = 0
h.run(10)
check(HS.saveOf("501") ~= nil and HS.saveOf("501").coins == 60, "and his things are back in his hands")
press(ps[1]) H.ask(ps[2], ps[1]) H.answer(ps[1], ps[2])
press(ps[1]) h.run(40)
check(#trips == 2 and trips[1].id == ps[1]._p.UserId and trips[1].to == trips[2].to, "both leave for one shop, the owner first: " .. names(trips))
local note = mem.Servers_1[trips[1].to]
check(note and note.kind == "shop" and note.host == tostring(trips[1].id), "and the new server knows whose it is")
check(store[KEY].shop_501.lock == nil and store[KEY].shop_502.lock == nil, "both saves were given back before the door")
h.run(25)
local live = #h.env.game:GetService("Players"):GetPlayers()
check(mem.Halls_1[hallId].n == live, `the hall counts {mem.Halls_1[hallId].n}, and {live} are in it`)

-- ── 3. their shop ──
local s = server(trips[1].to, Bots.missions(nil, 0.85), 3)
local sd = s.require("src/server/State.luau").data
local p1, p2 = s.join(trips[1].name, trips[1].id), nil
s.run(1.5)
p2 = s.join(trips[2].name, trips[2].id)
s.run(10)
check(sd.phase == "Title" and sd.title and sd.title.host == tostring(trips[1].id), "the shop that opens is the leader's")
check(#s.env.game:GetService("Players"):GetPlayers() == 2, "and both are in it")

check(till(s, function() return sd.title and sd.title.save ~= nil end, 40), "his shop finds his save, without waiting for the hall to die")
s.send(p1, "Begin", { new = false })
s.run(3)
check(sd.coins == 60 and sd.materials.oak == 7 and next(sd.wands) == nil, `what was traded is in his shop: {sd.coins} coins, {sd.materials.oak} oak`)

-- ── 4. a full hall, and two parties for the last seats ──
mem.Halls_1 = { full = { code = "c", n = 11, at = 1e12 } }
local L = s.require("src/server/Link.luau")
local code = nil
s.spawn(function() code = L.hall(2) end) s.run(3)
check(code ~= nil and code ~= "c", "no room for two: a new hall")
s.spawn(function() code = L.hall(1) end) s.run(3)
check(code == "c" or codes[code] ~= nil, "one more fits somewhere")
problems(h, 'hall')
problems(s, 'shop')
print(`night_hall: {n} checks, {if bad == 0 then "all good" else bad .. " BAD"}`)
process.exit(if bad == 0 then 0 else 1)
