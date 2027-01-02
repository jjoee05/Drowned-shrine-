--!nonstrict
-- THE GUILD HALL's own server. Owner: nights (talk/11_GUILD_HALL, step 1: grey). Runs instead of the game (init.server) where Shared/HallMode says so. Nothing of anybody's shop is loaded or written here.
-- A party: one calls the carriage, up to three more ask to come along, and he lets them in (friends need not ask). He drives off, and they all land in HIS shop.
--   Hall.press(player) the carriage door      Hall.ask(player, leader)      Hall.answer(leader, player)      Hall.party(player) → { leader, members, asks } | nil
local Shared = game:GetService("ReplicatedStorage").Shared
local Prompt = require(Shared.Prompt)
local State = require("./State")
local Maps = require("./Maps")
local Players = require("./Players")
local Gate = require("./LoadGate")
local Cast = require("./Cast")
local Link = require("./Link")
local Saves = require("./HallSaves")
local Table = require("./TradeTable")
local Cases = require("./WallCases")
local MAP = "Area_hall"
local Hall = { PARTY = 4, parties = {} :: { [Player]: any } } -- [leader] = party
local nth = 0
local seat = {} -- [player] = where he came in
local function say(to, text, tone) Cast.toast("hall_say", {}, text, tone or "info", "bell", to) end
function Hall.party(p: Player)
	for _, q in Hall.parties do if table.find(q.members, p) then return q end end
	return nil
end
local function asked(p) for _, q in Hall.parties do if q.asks[p] then return q end end return nil end
local function unask(q, p)
	local e = q.asks[p]
	q.asks[p] = nil
	if e and e.Parent then e:Destroy() end
end
local function tell() -- what the board and the client read
	local l = {}
	for leader, q in Hall.parties do
		local m = {}
		for _, p in q.members do table.insert(m, Players.uid(p)) end
		table.insert(l, { leader = Players.uid(leader), name = leader.DisplayName, members = m, going = q.going == true })
	end
	table.sort(l, function(a, b) return a.leader < b.leader end)
	State.patch({ parties = l })
end
local function friends(a, b)
	local ok, y = pcall(function() return a:IsFriendsWith(b.UserId) end)
	return ok and y == true
end
local function disband(q, why)
	for p in q.asks do unask(q, p) end
	if q.sign and q.sign.Parent then q.sign:Destroy() end
	Hall.parties[q.leader] = nil
	if why then
		local r = {}
		for _, p in q.members do if p.Parent and p ~= q.leader then table.insert(r, p) end end
		if #r > 0 then say(r, why) end
	end
	tell()
end
local function enter(q, p)
	unask(q, p)
	table.insert(q.members, p)
	say(q.members, `{p.DisplayName} is coming along. {#q.members} of {Hall.PARTY}.`, "good")
	tell()
end
local function sign(q) -- hangs on the leader: the others ask him
	local root = Players.root(q.leader)
	if not root or (q.sign and q.sign.Parent == root) then return end
	if q.sign and q.sign.Parent then q.sign:Destroy() end
	q.sign = Prompt.make(root, { name = "Party", action = "Ask to come along", object = q.leader.DisplayName .. "'s shop", dist = 9 }, function(p) Hall.ask(p, q.leader) end)
end
function Hall.ask(p: Player, leader: Player)
	local q = Hall.parties[leader]
	if not q or q.going or p == leader or Hall.party(p) or not Players.root(p) then return false end
	if #q.members >= Hall.PARTY then say({ p }, "That carriage is full.") return false end
	if friends(leader, p) then enter(q, p) return true end
	local old = asked(p)
	if old == q then return false end
	if old then unask(old, p) end
	q.asks[p] = Prompt.make(Players.root(p) :: any, { name = "Asks", action = "Take along", object = p.DisplayName, dist = 14 }, function(by) Hall.answer(by, p) end)
	say({ leader }, `{p.DisplayName} asks to come to your shop.`)
	say({ p }, `You asked {leader.DisplayName}.`)
	return true
end
function Hall.answer(leader: Player, p: Player)
	local q = Hall.parties[leader]
	if not q or q.going or not q.asks[p] then return false end
	if #q.members >= Hall.PARTY or not p.Parent then unask(q, p) return false end
	enter(q, p)
	return true
end
function Hall.leave(p: Player)
	local q = Hall.party(p)
	if not q or q.going then return end
	if q.leader == p then return disband(q, `{p.DisplayName} has sent the carriage away.`) end
	table.remove(q.members, table.find(q.members, p))
	say(q.members, `{p.DisplayName} stays here.`)
	tell()
end
-- everybody's own save is open while he is here (server/HallSaves), and given back before he goes: his shop could not open it otherwise
local function unpack_(p)
	if not p.Parent or not Players.info(p) then return end
	if Saves.open(p) then Cases.refresh()
	elseif p.Parent and not Saves.saveOf(Players.uid(p)) then say({ p }, "Your things are not here yet: you can look about, but not trade.") end
end
local function pack(who)
	local n = 0
	for _, p in who do
		Table.rise(p)
		n += 1
		task.spawn(function() pcall(Saves.close, p) n -= 1 end)
	end
	local t = 0
	while n > 0 and t < 30 do t += task.wait(0.1) end
end
local function drive(q)
	q.going = true
	for p in q.asks do unask(q, p) end
	if q.sign and q.sign.Parent then q.sign:Destroy() end
	tell()
	local who = table.clone(q.members)
	Gate.cover(`{q.leader.DisplayName}'s shop`, "Mind the step.", who)
	pack(who)
	local code = Link.shop(q.leader)
	local ok, why = false, "no server"
	if code then ok, why = Link.send(code, who, q.leader) end
	local left = {}
	for _, p in who do if p.Parent then table.insert(left, p) end end
	if not ok then
		warn("[Hall] the carriage did not leave: " .. tostring(why))
		Gate.lift(left)
		for _, p in left do task.spawn(unpack_, p) end
		if #left > 0 then say(left, "The carriage did not come. Try again in a moment.", "bad") end
		if Hall.parties[q.leader] == q then disband(q) end
		return false
	end
	task.delay(25, function()
		local r = {}
		for _, p in left do if p.Parent then table.insert(r, p) end end
		for _, p in r do task.spawn(unpack_, p) end
		if #r > 0 then Gate.lift(r) say(r, "The carriage left without you. Call another.", "bad") end
		if Hall.parties[q.leader] == q then disband(q) end
	end)
	return true
end
function Hall.press(p: Player)
	local q = Hall.party(p)
	if not q then
		local a = asked(p)
		if a then unask(a, p) end
		q = { leader = p, members = { p }, asks = {} }
		Hall.parties[p] = q
		sign(q)
		say({ p }, "Your carriage is at the door. Press again to drive off, alone or with up to three others.")
		tell()
	elseif q.going then return
	elseif q.leader == p then return drive(q)
	else Hall.leave(p) end
end
local function arrive(i) return Maps.marker("Arrive" .. (i - 1) % 12 + 1, MAP) or CFrame.new() end
function Hall.start()
	Players.home = function(p)
		if not seat[p] then nth += 1 seat[p] = nth end
		return arrive(seat[p]), MAP
	end
	Players.left:Connect(function(p)
		seat[p] = nil
		Table.rise(p)
		Cases.drop(p)
		task.spawn(Saves.close, p)
		for _, q in Hall.parties do if q.asks[p] then unask(q, p) end end
		local q = Hall.party(p)
		if q and q.going then return end
		if q then Hall.leave(p) end
	end)
	State.patch({ phase = "Hall", stage = 1, day = 0, parties = {} })
	task.spawn(function()
		local map = Maps.load(MAP)
		if not map then return warn("[Hall] there is no hall") end
		local door = Maps.markerPart("Carriage", MAP)
		if door then Prompt.make(door, { name = "Carriage", action = "The carriage", object = "To a shop", dist = 10 }, Hall.press) end
		for i = 1, 3 do
			for _, k in { "A", "B" } do
				local m = Maps.markerPart("Trade" .. i .. k, MAP)
				if m then Prompt.make(m, { name = "Seat", action = "Sit down to trade", object = "Trading table", dist = 6 }, function(p)
					local q = Hall.party(p)
					if q and q.going then return end
					if not Saves.saveOf(Players.uid(p)) then return say({ p }, "Your things are not here yet. Try again in a moment.") end
					if not Table.sit(p, i, m.Position) then say({ p }, "There are two at this table already.") end
				end) end
			end
		end
		local function marks(name, n) local r = {} for i = 1, n do local m = Maps.markerPart(name .. i, MAP) if m then table.insert(r, m) end end return r end
		Cases.place(marks("Case", 12), marks("Plinth", 3))
		Players.world = true
		task.wait(1)
		Gate.settle({ MAP })
		Gate.lift()
	end)
	Table.saveOf, Table.write, Table.note = Saves.saveOf, Saves.write, function() Cases.refresh() end
	Cases.saveOf = Saves.saveOf
	Cases.keep = function(uid, id) return Saves.change(uid, function(d) d.case = id end) end
	local function come(p)
		Cases.take(p)
		task.spawn(unpack_, p)
	end
	for _, p in Players.list() do come(p) end
	Players.joined:Connect(function(p)
		come(p)
		task.spawn(function()
			local t = 0
			while p.Parent and not (Players.root(p) and Players.world) and t < 45 do t += task.wait(0.2) end
			if not p.Parent then return end
			Gate.settle({ MAP }, { p })
			Gate.lift({ p })
		end)
	end)
	task.spawn(function()
		while true do
			Link.keep(#Players.list())
			for _ = 1, 20 do
				task.wait(1)
				for _, q in Hall.parties do if not q.going then sign(q) end end -- a new body needs its sign again
			end
		end
	end)
	game:BindToClose(Link.drop)
end
return Hall
