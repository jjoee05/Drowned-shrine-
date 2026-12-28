--!nocheck
-- lune run tools/tests/away_odd : the shop goes wrong. The fairness list of ANOMALY.md 6, thousands of days; then the real server module and the real client view on the real maps. Owner: shop.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local bad, said = 0, {}
local function check(ok, m) if not ok and not said[m] then said[m] = true bad += 1 print("FAIL " .. m) end end
local Odd = require("../../src/shared/ShopOdd")
local s = 1
local function rng() s = (s * 48271) % 2147483647 return s / 2147483647 end
local SIGNS = { "cold", "quiet", "absent", "ash", "false" }
local days, quiet, two, truth, could, uses = 0, 0, 0, 0, 0, {}
for stage = 1, 6 do
	local recent = {}
	for day = 1, 3000 do
		local cases, have, tonight = {}, {}, {}
		for i = 1, 4 + math.floor(stage / 2) do cases[i] = { guilty = i > 1 and rng() < 0.3, sign = SIGNS[1 + math.floor(rng() * 5)] } end
		for _, q in Odd.list do have[q.id] = true end
		if rng() < 0.3 then tonight[({ "raid", "robbery", "curse" })[1 + math.floor(rng() * 3)]] = true end
		local since = { S4 = day - 1, S1 = day - 2 }
		local ev = Odd.plan(rng, { day = day, stage = stage, cases = cases, tonight = tonight, since = since, recent = recent, have = have })
		if day <= 2 then check(#ev == 0, "something is wrong on the first two days") continue end
		days += 1
		if #ev == 0 then quiet += 1 elseif #ev == 2 then two += 1 end
		check(#ev <= (if stage >= 5 then 2 else 1), "too many at once in shop " .. stage)
		if #ev == 2 then check(Odd.byId[ev[1].id].room ~= Odd.byId[ev[2].id].room, "two in one room") end
		for _, e in ev do
			local q = Odd.byId[e.id]
			uses[e.id] = (uses[e.id] or 0) + 1
			check(e.id ~= "S15", "the lamps outside the finale")
			check(q.stage <= stage, e.id .. " before its shop")
			check(e.id ~= "S4", "a thing that was only put up yesterday has changed")
			check((table.find(recent, e.id) or 9) > (if stage < 3 then 1 else 3), "the same thing again within three times")
			check(e.at >= 2 and e.at <= #cases, "it is about the first customer, or about nobody")
			could += 1
			if not e.harmless then
				truth += 1
				if e.night then check(tonight[e.night] and (q.night == e.night or q.night == "any"), e.id .. " warns of trouble that is not coming")
				else check(cases[e.at].guilty and cases[e.at].sign == e.mark and q.means[e.mark], e.id .. " accuses an honest customer") end
			end
			table.insert(recent, 1, e.id)
			while #recent > 3 do table.remove(recent) end
		end
	end
end
check(quiet / days > 0.45 and quiet / days < 0.56, `about half the days should be quiet: {quiet / days}`)
check(truth / could > 0.25 and truth / could < 0.65, `true signs: {truth / could}`)
for _, q in Odd.list do check((uses[q.id] or 0) > 50 or q.id == "S4" or q.once, q.id .. " hardly ever happens") end
check(#Odd.plan(rng, { day = 9, stage = 6, cases = { {}, {}, {} }, have = {} }) == 0, "it changes things that are not there")
local fin = Odd.plan(rng, { day = 20, stage = 6, finale = true, cases = { {}, {}, {} }, have = { S15 = true } })
check(#fin == 1 and fin[1].id == "S15" and fin[1].night == "finale", "the lamps on the last day")
-- chalk
local g = Odd.new({ { id = "S1", at = 2, mark = "absent", on = true, since = 1 }, { id = "S13", at = 2, night = "curse", on = true, since = 1 } })
check(Odd.chalk(g, "S2") == "wrong" and g.chalk == 2, "a wrong ring costs a piece")
check(Odd.chalk(g, "S1") == "right" and g.rings.S1 == "absent" and Odd.chalk(g, "S1") == "again" and g.chalk == 1, "a right ring, once")
check(Odd.chalk(g, "S13") == "right" and g.rings.S13 == "night" and Odd.chalk(g, "S3") == "empty", "three pieces a day")
check(Odd.bold({ since = 2 }, 2) == 1 and Odd.bold({ since = 2 }, 3) == 2 and Odd.bold({ since = 2 }, 9) == 3, "bolder with every customer")
local V = R.Vector3.new
check(Odd.sees(V(0, 5, 0), V(0, 0, 1), V(1, 5, 10)) and not Odd.sees(V(0, 5, 0), V(0, 0, 1), V(1, 5, -10)) and not Odd.sees(V(0, 5, 0), V(0, 0, 1), V(12, 5, 1)), "looking")
-- the two modules on the real shop
local Kit = require("../../world/lib/Kit")
require("../../world/lib/shop_lib").init(Kit)
local One = require("../../world/lib/shop_one")
local function signal() local x = { l = {} } function x:Connect(f) table.insert(x.l, f) end function x:Fire(...) for _, f in x.l do f(...) end end return x end
local function world(stage)
	local w = { data = { phase = "Dawn", day = 9, stage = stage, upgrades = { cat_basket = true }, flags = { grudges = { { kind = "robbery", day = 10 } }, oddSince = {} } }, changed = signal(), toasts = {}, prompts = {}, made = {}, players = {} }
	w.map = One.build(Kit.new("Shop" .. stage, 3), stage)
	w.before = {}
	for _, d in w.map:GetDescendants() do if d:IsA("BasePart") then w.before[d] = { d.CFrame, d.Transparency } elseif d:IsA("Light") then w.before[d] = { nil, nil, d.Brightness, d.Enabled } end end
	local NIL = {}
	local State = { data = w.data, changed = w.changed, NIL = NIL, patch = function(p) for k, v in p do w.data[k] = if v == NIL then nil else v end w.changed:Fire(p) end }
	local Customers = { today = {} }
	w.State, w.Customers = State, Customers
	local wsp = { FindFirstChild = function(_, k) return if k == "Shop" .. stage then w.map else nil end }
	w.wsp = wsp
	local base = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, workspace = wsp, warn = function(m) check(false, "warning: " .. tostring(m)) end, Random = { new = function() return { NextNumber = function() return rng() end } end },
		task = { defer = function(f) f() end, spawn = function() end, wait = function() end },
		Instance = { new = function(c) local i = R.Instance.new(c) table.insert(w.made, i) return setmetatable({}, { __index = function(_, k) if k == "Destroy" then return function() w.gone = (w.gone or 0) + 1 end end return i[k] end, __newindex = function(_, k, v) if k ~= "Parent" then i[k] = v end end }) end } }
	local mods = { ShopOdd = Odd, Prompt = { make = function(_, o, fn) table.insert(w.prompts, { o = o, fn = fn }) return { SetAttribute = function() end } end } }
	base.game = { GetService = function(_, n) return if n == "Players" then { GetPlayers = function() return w.players end } elseif n == "RunService" then { RenderStepped = signal() } else { WaitForChild = function() return mods end } end }
	local names = { ["./State"] = State, ["./Cast"] = { shop = function() return "Shop" .. stage end, toast = function(k, v, tx) table.insert(w.toasts, k .. ": " .. tostring(tx)) end }, ["./Customers"] = Customers, ["./Maps"] = { marker = function(n) local d = w.map:FindFirstChild(n, true) return d and d.CFrame end }, ["./ClientState"] = { data = w.data, changed = w.changed } }
	base.require = function(m) return if type(m) == "string" then names[m] else m end
	base.script = { Parent = { FindFirstChild = function() return nil end } }
	w.S = luau.load(fs.readFile("src/server/ShopOdds.luau"), { debugName = "ShopOdds", environment = table.clone(base) })()
	w.C = luau.load(string.gsub(string.gsub(fs.readFile("src/client/ShopOddView.luau"), "p%.Parent = f\n", "\n"), "f%.Parent = workspace", ""), { debugName = "ShopOddView", environment = table.clone(base) })()
	w.S.start() w.C.init() w.C.start()
	return w
end
-- what only the client knows: the double behind the glass, and one more in the street
do
	local w = world(5)
	local c = R.CFrame.new(V(34, 0, 22), V(37, 1, 25))
	local f = w.C.flipX(c)
	check((f.Position - V(40.7, 0, 22)).Magnitude < 0.01 and math.abs(f.XVector:Cross(f.YVector):Dot(f.ZVector) - 1) < 1e-3 and f.LookVector.X < 0 and math.abs(f.LookVector.Z - c.LookVector.Z) < 1e-3, "the mirror turns people inside out")
	for i = 1, 3 do w.C.step(1 / 30) end
	local n = #w.made
	w.State.patch({ odd = { on = { S11 = 2 }, rings = {} } })
	w.wsp.CurrentCamera = { CFrame = R.CFrame.new(V(5, 5, 9)) }
	w.C.step(1 / 30)
	check(#w.made - n == 9, "nobody in the street, seen from inside")
	w.wsp.CurrentCamera = { CFrame = R.CFrame.new(V(5, 5, -9)) }
	w.C.step(1 / 30)
	check((w.gone or 0) == 1, "he is still there when you step out and count")
end
local function player(x, y, z, lx, lz) local cf = R.CFrame.new(V(x, y, z), V(lx, y, lz)) return { DisplayName = "Jo", Character = { FindFirstChild = function() return { Position = cf.Position, CFrame = cf } end } } end
local function changedParts(w) local n = 0 for d, q in w.before do if q[1] and ((d.CFrame.Position - q[1].Position).Magnitude > 1e-3 or (d.CFrame.LookVector - q[1].LookVector).Magnitude > 1e-3 or math.abs(d.Transparency - q[2]) > 1e-3) or q[3] and (math.abs(d.Brightness - q[3]) > 1e-3 or d.Enabled ~= q[4]) then n += 1 end end return n end
for _, q in Odd.list do
	local stage = math.max(3, q.stage)
	local w = world(stage)
	for _ = 1, 3 do w.C.step(1 / 30) end
	local base = changedParts(w)
	check(base == 0, `{q.id}: the shop is not as built before anything happened ({base})`)
	local mark = nil
	if q.means then mark = next(q.means) end
	w.Customers.today = { { id = "a" }, { id = "b", guilty = mark ~= nil, sign = mark }, { id = "c" } }
	local real = Odd.plan
	Odd.plan = function(_, ctx) check(ctx.have[q.id], q.id .. ": the server cannot find it") return { { id = q.id, at = 2, mark = mark, night = if q.night == "any" then "robbery" else q.night or (q.once and "finale" or nil) } } end
	w.State.patch({ phase = "Day" })
	Odd.plan = real
	check(#w.prompts > 5, "nothing can be ringed")
	local _, _, spots = w.S.debug()
	local at = spots[q.id]
	w.players = { player(at.X, at.Y - 2, at.Z - 9, at.X, at.Z) } -- somebody is looking straight at it
	w.S.tick()
	w.State.patch({ customer = { id = "a" } })
	w.S.tick()
	check(not (w.data.odd.on or {})[q.id], q.id .. " changed in front of a player")
	w.players = { player(at.X, at.Y - 2, at.Z - 9, at.X, at.Z - 40) } -- and now he turns away
	w.S.tick()
	check(w.data.odd.on[q.id] == 1, q.id .. " did not change when nobody was looking")
	for _ = 1, 40 do w.C.step(1 / 30) end
	check(changedParts(w) > 0 or q.id == "S8" or q.id == "S5" or q.id == "S11", q.id .. ": nothing to be seen in the shop")
	w.State.patch({ customer = { id = "b" } })
	check(w.data.odd.on[q.id] == 2, q.id .. " does not get bolder")
	w.S.ring(w.players[1], q.id)
	check(w.S.last.what == "right" and w.data.odd.on[q.id] == nil and w.data.odd.rings[q.id] ~= nil, q.id .. ": the ring did not put it right")
	if q.night == "robbery" or q.night == "any" then check(w.data.flags.grudges[1].soft == true, q.id .. ": tonight is no softer") end
	for _ = 1, 40 do w.C.step(1 / 30) end
	check(changedParts(w) == 0, `{q.id}: {changedParts(w)} parts were not put back`)
	check(#w.made > 20, q.id .. ": no chalk ring")
	w.State.patch({ phase = "Closing" })
	check(w.data.odd == nil and w.S.debug() == nil, "the day does not end")
end
-- lune run tools/tests/away_odd full : the whole server with robot players from shop 3 to shop 6, the things standing where the real shop has them (needs "ShopOdds" in init.server's list)
if process.args[1] == "full" then
	local Mock, Bots = require("./mock"), require("./core_bots")
	local where = {}
	do
		local w = world(6)
		w.State.patch({ phase = "Day" })
		local _, _, spots = w.S.debug()
		where = table.clone(spots)
	end
	local all = { days = 0, on = 0, right = 0, wrong = 0, harmless = 0, lookedAt = 0 }
	for seed = 1, 3 do
		local w = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.9), quiet = true })
		w.boot()
		local team = Bots.team()
		for i = 1, 2 do Bots.add(w, team, "Bot" .. i, { skill = 0.7 }) end
		local State, S = w.require("src/server/State.luau"), w.require("src/server/ShopOdds.luau")
		for stage = 3, 6 do
			local m = w.workspace:FindFirstChild("Shop" .. stage, true) or w.env.game:GetService("ServerStorage"):FindFirstChild("Shop" .. stage, true)
			check(m ~= nil, "the test world has no shop " .. stage)
			for id, at in where do if Odd.byId[id].stage <= stage and m then
				local name = ({ S1 = "Odd_Stool1", S2 = "Odd_PriceBoard", S3 = "Odd_Lantern1", S4 = "Odd_Portrait", S6 = "Odd_Box6", S7 = "Odd_Floorboard", S9 = "Odd_Clock", S10 = "Odd_Records", S12 = "Toggle_Wrong_S12", S13 = "Toggle_Wrong_S13", S14 = "Odd_Skeleton" })[id]
				local g = w.env.Instance.new("Model")
				g.Name = name
				local part = w.env.Instance.new("Part")
				part.CFrame, part.Parent, g.Parent = R.CFrame.new(at), g, m
			end end
		end
		w.runUntil(function() return State.data.phase == "Dawn" end, 600)
		State.patch({ stage = 3, coins = 400 })
		local phase, was, last
		while w.now() < 1000 + 4 * 3600 and not (State.data.day > 9) do
			w.run(1)
			local D = State.data
			if math.floor(w.now()) % 6 == 0 then for _, p in w.players do -- people turn about; robots do not
				local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r then r.CFrame = R.CFrame.new(r.CFrame.Position) * R.CFrame.Angles(0, rng() * 6.28, 0) end
			end end
			local g = S.debug()
			if g and g ~= last then last = g all.planned = (all.planned or 0) + #g.events end
			if D.phase ~= phase then
				phase = D.phase
				if phase == "Day" then all.days += 1 was = {} end
				if phase == "Closing" and D.stage < 6 and D.day % 2 == 0 then State.patch({ coins = 9000 }) end
			end
			if phase == "Day" and D.odd then
				for id in D.odd.on or {} do
					if not was[id] then
						was[id] = true
						all.on += 1
						if all.on % 2 == 0 then
							S.ring(w.players[1] or { DisplayName = "Bot" }, id)
							all[S.last.what] = (all[S.last.what] or 0) + 1
							S.ring({ DisplayName = "Bot" }, "S2")
						end
					end
				end
			end
		end
		for _, x in w.problems do check(false, "full: " .. string.sub(tostring(type(x) == "table" and (x.text or x[1] or x.msg) or x), 1, 160)) end
	end
	print(string.format("full: %d days, %d planned, %d changes seen, right %d, harmless %d", all.days, all.planned or 0, all.on, all.right, all.harmless))
	check(all.on >= 3, "hardly anything ever changes in a real day")
end
print(string.format("quiet days %.0f%%, true signs %.0f%% of changes, two at once on %d days", quiet / days * 100, truth / could * 100, two))
print(if bad == 0 then "away_odd: all good" else bad .. " failed")
process.exit(if bad == 0 then 0 else 1)
