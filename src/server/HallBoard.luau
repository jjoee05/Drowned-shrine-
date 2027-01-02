--!nonstrict
-- THE BOARD in the Guild Hall, server side: whose shop is going out tonight, who asks, who is ready. Owner: hands. The parties themselves are server/Hall's (nights): this file only shows them and passes presses on.
--   Board.start(Hall)   once, with the map loaded: hangs the prompt on the marker Board, listens to Net "Board"
--   Board.view(player)  what he sees      Board.saveOf = fn(uid) → save | nil (HallRoom): the shop's size on its notice
-- Net "Board" → client: a view (below) | false = put it away.      client → ("look"), ("call"), ("ask", uid), ("take", uid), ("no", uid), ("leave"), ("ready", bool), ("go")
-- view = { mine = { uid, name, lead, going, ready, folk = { { uid, name, ready, lead } }, asks = { { uid, name } } }?, shops = { { uid, name, stage, day, n, max, folk = {names}, friend, asked, going } }, seats }
-- Nobody is sent by somebody else: the owner can only drive when everybody who sits in his carriage has said "ready", or after he has waited half a minute for them (they may get out at any time).
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Prompt = require(Shared.Prompt)
local Maps = require("./Maps")
local Players = require("./Players")
local Board: any = { saveOf = nil, rank = nil, orders = nil, WAIT = 30 }
local Hall: any = nil
local looks: { [Player]: string } = {} -- who stands at it → what he was last told
local ready: { [Player]: boolean } = {}
Board.ready = ready -- server/HallTest: the owner's stand-ins say that they are ready
local since: { [any]: number } = {} -- party → when the last one got in
local count: { [any]: number } = {}
local pals: { [string]: any } = {}
local pressed: { [Player]: number } = {}
local function friend(a: Player, b: Player): boolean -- asked once in a while, never while somebody waits for the page
	local k = `{a.UserId}:{b.UserId}`
	local e = pals[k]
	if e == nil then
		pals[k] = false
		task.spawn(function() local ok, y = pcall(function() return a:IsFriendsWith(b.UserId) end) pals[k] = ok and y == true end)
	end
	return pals[k] == true
end
local function held(q): number -- seconds until the owner may drive without the last ones
	if count[q] ~= #q.members then return Board.WAIT end -- somebody has just got in and his half minute has not begun (Board.step): the old one counted, and he was driven off at once
	return math.max(0, math.ceil(Board.WAIT - (os.clock() - (since[q] or os.clock()))))
end
local function mayGo(q): boolean
	for _, p in q.members do if p ~= q.leader and not ready[p] then return held(q) <= 0 end end
	return true
end
Board.may = mayGo
function Board.view(p: Player): any
	local v: any = { shops = {}, seats = Hall.PARTY, orders = Board.orders ~= nil }
	local q = Hall.party(p)
	if q then
		local m = { uid = Players.uid(q.leader), name = q.leader.DisplayName, lead = q.leader == p, going = q.going == true, ready = ready[p] == true, may = mayGo(q), wait = if mayGo(q) then nil else held(q), folk = {}, asks = {} }
		for _, x in q.members do table.insert(m.folk, { uid = Players.uid(x), name = x.DisplayName, ready = x == q.leader or ready[x] == true, lead = x == q.leader, rank = Board.rank and Board.rank(Players.uid(x)) or nil }) end
		for x in q.asks do table.insert(m.asks, { uid = Players.uid(x), name = x.DisplayName, rank = Board.rank and Board.rank(Players.uid(x)) or nil }) end
		table.sort(m.asks, function(a, b) return a.uid < b.uid end)
		v.mine = m
	end
	for leader, x in Hall.parties do
		if x ~= q then
			local s = Board.saveOf and Board.saveOf(Players.uid(leader))
			local folk = {}
			for _, y in x.members do if y ~= leader then table.insert(folk, y.DisplayName) end end
			table.insert(v.shops, { uid = Players.uid(leader), name = leader.DisplayName, stage = s and s.stage or nil, day = s and s.day or nil, n = #x.members, max = Hall.PARTY, folk = folk, friend = friend(leader, p), asked = x.asks[p] ~= nil, going = x.going == true })
		end
	end
	table.sort(v.shops, function(a, b) -- friends first, then whoever has room
		if a.friend ~= b.friend then return a.friend end
		if (a.n < a.max) ~= (b.n < b.max) then return a.n < a.max end
		return a.uid < b.uid
	end)
	return v
end
local function sig(v): string
	local t = {}
	local function walk(x) if type(x) == "table" then local ks = {} for k in x do table.insert(ks, k) end table.sort(ks, function(a, b) return tostring(a) < tostring(b) end) for _, k in ks do table.insert(t, tostring(k)) walk(x[k]) end else table.insert(t, tostring(x)) end end
	walk(v)
	return table.concat(t, "|")
end
local function tell(p: Player, force)
	local v = Board.view(p)
	local s = sig(v)
	if force or looks[p] ~= s then
		looks[p] = s
		Net.fire(p, "Board", v)
	end
end
function Board.shut(p: Player) looks[p] = nil Net.fire(p, "Board", false) end -- he is led away from it: the page closes and stays closed
function Board.step() -- twice a second: whoever stands at it sees what has changed
	for _, q in Hall.parties do
		if count[q] ~= #q.members then count[q], since[q] = #q.members, os.clock() end
	end
	for q in count do if Hall.parties[q.leader] ~= q then count[q], since[q] = nil, nil end end
	for p in ready do if not p.Parent or not Hall.party(p) then ready[p] = nil end end
	for p in looks do if p.Parent then tell(p) else looks[p], pressed[p] = nil, nil end end
end
local function who(uid): Player? return type(uid) == "string" and #uid < 24 and Players.byUid(uid) or nil end
local act: { [string]: (Player, any) -> () } = {
	orders = function(p) if Board.orders then Board.orders(p) end end, -- the Clerk's three cards (server/CommissionDesk)
	look = function(p, on) if on == false then looks[p] = nil end end,
	call = function(p) if not Hall.party(p) then ready[p] = nil Hall.press(p) end end,
	ask = function(p, uid) local l = who(uid) if l then ready[p] = nil Hall.ask(p, l) end end,
	take = function(p, uid) local x = who(uid) if x then ready[x] = nil Hall.answer(p, x) end end,
	no = function(p, uid)
		local x, q = who(uid), Hall.parties[p]
		if not x or not q or not q.asks[x] then return end
		if q.asks[x].Parent then q.asks[x]:Destroy() end
		q.asks[x] = nil
	end,
	leave = function(p) ready[p] = nil Hall.leave(p) end,
	ready = function(p, on) local q = Hall.party(p) if q and not q.going and q.leader ~= p then ready[p] = on == true or nil end end,
	go = function(p)
		local q = Hall.party(p)
		if q and q.leader == p and not q.going and mayGo(q) then Hall.press(p) end -- the door does the same: it drives
	end,
}
function Board.start(hall)
	Hall = hall
	Net.on("Board", function(p, a, d)
		local f = act[a]
		local t = os.clock()
		if not f or (a ~= "look" and t - (pressed[p] or -9) < 0.15) then return end
		pressed[p] = t
		task.spawn(function() -- driving off takes a while
			f(p, d)
			if p.Parent and looks[p] then tell(p) end
		end)
		if looks[p] then tell(p) end
	end)
	local m = Maps.markerPart("Board", "Area_hall")
	if m then Prompt.make(m, { name = "Board", action = "Read the board", object = "Who needs a hand", dist = 10 }, function(p) tell(p, true) end) end
	task.spawn(function() while true do task.wait(0.5) Board.step() end end)
end
return Board
