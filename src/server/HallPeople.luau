--!nonstrict
-- LOOKING AT SOMEBODY IN THE GUILD HALL: who he is, what he has made, and what you could do together. Owner: hands. The page is UI/Person, the yes-or-no slip UI/Ask (client/PeopleView).
--   People.start(o)   o = { saveOf(uid), rank(uid) → n, name, sit(a, b) → bool two people to a free table, hall = server/Hall, duel = server/HallDuel, free(player) → bool }
-- Everything two people do together is asked first and agreed to: nobody is ever sat down, driven off or fought without his own yes.
-- Net "Person" → client: a view { uid, name, rank, rankName, shop = { stage, day, n = wands made }?, wand?, can = { trade, duel, join, teach }, bond = "apprentice"|"master"?, teach = "takes"|"learns"|"part"?, join = "ask"|"invite"|"along" }      client → (uid, "look"|"trade"|"duel"|"join"|"teach")
-- Net "Slip" → client: { id, title, text, yes, no, seconds } | { id, gone = true }          client → (id, bool)
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Prompt = require(Shared.Prompt)
local Players = require("./Players")
local Cast = require("./Cast")
local Teach = require(Shared.Teach)
local People: any = { SECONDS = 18, NEAR = 16 }
local O: any = nil
local open: { [number]: any } = {} -- slip → { from, to, kind, till, yes, no }
local told: { [any]: { [Player]: number } } = {} -- party → who has been announced to its owner
local quiet: { [string]: number } = {} -- from:to:kind → not again before
local serial = 0
local pressed: { [Player]: number } = {}
local acting: { [Player]: number } = {}
local function say(p, text, tone) Cast.toast("hall_say", {}, text, tone or "info", "bell", { p }) end
local function slip(from: Player, to: Player, kind: string, words, yes, no)
	serial += 1
	local id = serial
	open[id] = { from = from, to = to, kind = kind, till = os.clock() + People.SECONDS, yes = yes, no = no }
	Net.fire(to, "Slip", { id = id, title = words[1], text = words[2], yes = words[3], no = words[4] or "Not now", seconds = People.SECONDS - 1 })
	return id
end
local function waiting(to: Player): boolean for _, a in open do if a.to == to then return true end end return false end
local function close(id, a, yes)
	open[id] = nil
	if not a.from.Parent or not a.to.Parent then return end
	if yes then a.yes() else
		quiet[`{a.from.UserId}:{a.to.UserId}:{a.kind}`] = os.clock() + 60 -- a no is a no for a while
		if a.no then a.no() else say(a.from, `{a.to.DisplayName} would rather not just now.`) end
	end
end
function People.view(p: Player, q: Player): any
	local uid = Players.uid(q)
	local s = O.saveOf(uid)
	local n, name = nil, nil
	if O.rank then n, name = O.rank(uid) end
	local hall = O.hall
	local mine, his = hall.party(p), hall.party(q)
	local join = nil
	if his and not his.going and not mine and #his.members < hall.PARTY then join = if his.asks[p] then "asked" else "ask"
	elseif not his and (not mine or (mine.leader == p and not mine.going and #mine.members < hall.PARTY)) then join = "invite" end
	local free = O.free(p) and O.free(q)
	local mySave, bond, teach = O.saveOf(Players.uid(p)), nil, nil
	if mySave and s and O.rank then
		local mine2 = O.rank(Players.uid(p))
		local b = Teach.of(mySave, mine2)
		if b and b.who == uid then bond, teach = b.as, "part" else teach = Teach.may(mine2, n) end
	end
	return {
		bond = bond, teach = teach,
		uid = uid, name = q.DisplayName, rank = n, rankName = name,
		shop = if s then { stage = s.stage or 1, day = s.day or 1, n = s.flags and s.flags.wandsMade or 0 } else nil,
		wand = O.shown and O.shown(uid) or nil,
		can = { trade = free and s ~= nil and O.saveOf(Players.uid(p)) ~= nil, duel = free and not (O.duel and O.duel.busy(q)), join = join ~= nil and join ~= "asked", teach = teach ~= nil }, join = join,
	}
end
local act: { [string]: (Player, Player) -> () } = {
	trade = function(p, q)
		slip(p, q, "trade", { `{p.DisplayName} wants to trade with you`, "You both see everything on the cloth. Nothing moves until you both seal it.", "To the table" }, function()
			if not (O.free(p) and O.free(q)) or not O.sit(p, q) then for _, x in { p, q } do say(x, "There is no free table just now.", "bad") end end
		end)
		say(p, `You asked {q.DisplayName} to trade.`)
	end,
	duel = function(p, q) O.duel.ask(p, q) end, -- it has a slip of its own
	teach = function(p, q)
		local v = People.view(p, q)
		local function write(new)
			serial += 1
			if O.bind(p, q, new) then return true end
			for _, x in { p, q } do say(x, "It could not be written down. Try again in a moment.", "bad") end
			return false
		end
		if v.teach == "part" then -- nobody has to ask to be free again
			if write("part") then
				say(p, `You and {q.DisplayName} have parted as friends.`)
				say(q, `{p.DisplayName} goes on alone from here. You part as friends.`)
			end
			return
		end
		local takes = v.teach == "takes"
		slip(p, q, "teach", if takes then { `{p.DisplayName} would take you on as apprentice`, "Whoever works in the other's shop is paid a quarter more.", "I'd be glad to" } else { `{q.DisplayName}, will you teach {p.DisplayName}?`, "Whoever works in the other's shop is paid a quarter more.", "Come in, then" }, function()
			if write("bind") then
				local m, a = if takes then p else q, if takes then q else p
				Cast.toast("hall_say", {}, `{m.DisplayName} has taken {a.DisplayName} on as apprentice.`, "good", "bell")
			end
		end)
		say(p, if takes then `You asked {q.DisplayName} to learn from you.` else `You asked {q.DisplayName} to teach you.`)
	end,
	join = function(p, q)
		local hall = O.hall
		local his = hall.party(q)
		if his then hall.ask(p, his.leader) return end
		slip(p, q, "join", { `{p.DisplayName} asks you along to the shop`, "You help out there for a day. Your own shop waits for you.", "Come along" }, function()
			if hall.party(q) then return say(p, `{q.DisplayName} has a seat with somebody else now.`) end
			if not hall.party(p) then hall.press(p) end
			local m = hall.party(p)
			if not m or m.leader ~= p then return end
			hall.ask(q, p)
			if m.asks[q] then hall.answer(p, q) end
		end)
		say(p, `You asked {q.DisplayName} along.`)
	end,
}
function People.press(p: Player, uid, what)
	local q = type(uid) == "string" and #uid < 24 and Players.byUid(uid) or nil
	local t = os.clock()
	if not q or q == p or type(what) ~= "string" or t - (pressed[p] or -9) < 0.25 then return end
	pressed[p] = t
	if what == "look" then return Net.fire(p, "Person", People.view(p, q)) end
	if not act[what] then return end
	local v = People.view(p, q)
	if not v.can[what] then return say(p, "Not just now.") end
	if (quiet[`{p.UserId}:{q.UserId}:{what}`] or -9) > t then return say(p, `{q.DisplayName} has said no. Leave it a while.`) end
	if what ~= "duel" and waiting(q) then return say(p, `{q.DisplayName} is being asked something already.`) end
	act[what](p, q)
end
function People.answer(p, id, yes) local a = type(id) == "number" and open[id] if a and a.to == p then close(id, a, yes == true) end end
local function mark(p: Player) -- something to press on every one of them (his own he does not see: client/PeopleView)
	local r = Players.root(p)
	if not r or r:FindFirstChild("Person") then return end
	Prompt.make(r, { name = "Person", action = "Say hello", object = p.DisplayName, dist = 9 }, function(by)
		if by ~= p then Net.fire(by, "Person", People.view(by, p)) end
	end)
end
People.mark = mark
function People.step()
	local t = os.clock()
	for id, a in open do
		if t > a.till or not a.from.Parent or not a.to.Parent then
			if a.to.Parent then Net.fire(a.to, "Slip", { id = id, gone = true }) end
			close(id, a, false)
		end
	end
	for k, x in quiet do if x < t then quiet[k] = nil end end
	for p in pressed do if not p.Parent then pressed[p] = nil end end
	for p in acting do if not p.Parent then acting[p] = nil end end
	for _, p in Players.list() do mark(p) end
	-- the party: whoever asks for a seat is announced to the owner with a slip; the small signs on people's backs (server/Hall) are not needed beside the page
	for leader, q in O.hall.parties do
		if q.sign and q.sign.Parent and q.sign.Enabled then q.sign.Enabled = false end
		told[q] = told[q] or {}
		for x, pr in q.asks do
			if pr.Parent and pr.Enabled then pr.Enabled = false end
			if not told[q][x] and not waiting(leader) then
				told[q][x] = slip(x, leader, "seat", { `{x.DisplayName} asks to come to your shop`, `{#q.members} of {O.hall.PARTY} seats are taken.`, "Yes, get in" }, function() O.hall.answer(leader, x) end, function()
					if q.asks[x] then
						if q.asks[x].Parent then q.asks[x]:Destroy() end
						q.asks[x] = nil
						say(x, `{leader.DisplayName} has no seat for you tonight.`)
					end
				end)
			end
		end
		for x, id in told[q] do
			if not q.asks[x] then -- answered at the Board meanwhile, or he has changed his mind
				told[q][x] = nil
				if open[id] then open[id] = nil if leader.Parent then Net.fire(leader, "Slip", { id = id, gone = true }) end end
			end
		end
	end
	for q in told do if O.hall.parties[q.leader] ~= q then told[q] = nil end end
end
-- THE FOUR GESTURES: everybody sees them, they end by themselves, and nobody can go on and on
People.GREET = { bow = 2, present = 3.5, wave = 1.9, beckon = 2.5 }
function People.greet(p: Player, what)
	local life = type(what) == "string" and People.GREET[what]
	local t = os.clock()
	if not life or (acting[p] or -9) > t or not Players.isUp(p) or p:GetAttribute("Anim") ~= "idle" then return false end
	local w = what == "present" and O.shown and O.shown(Players.uid(p)) or nil
	if what == "present" then
		if not w then say(p, "You have no wand in your glass yet.") return false end
		if not p:GetAttribute("Holding") then p:SetAttribute("Holding", require(Shared.Items).wandModel(w)) else w = nil end
	end
	acting[p] = t + life + 0.4
	if People.seen and p.Parent and not rawequal(p.Parent, nil) and Players.list()[1] and table.find(Players.list(), p) then task.spawn(People.seen, p, what) end -- the stand-ins of the test bow back (server/HallMates)
	p:SetAttribute("AnimT0", workspace:GetServerTimeNow())
	p:SetAttribute("Anim", what)
	task.delay(life, function()
		if not p.Parent then return end
		if p:GetAttribute("Anim") == what then p:SetAttribute("Anim", "idle") p:SetAttribute("AnimT0", workspace:GetServerTimeNow()) end
		if w and not (O.duel and O.duel.busy(p)) then p:SetAttribute("Holding", nil) end
	end)
	return true
end
function People.start(o)
	O = o
	Net.on("Greet", People.greet)
	Net.on("Person", People.press)
	Net.on("Slip", People.answer)
	task.spawn(function() while true do task.wait(0.5) People.step() end end)
end
return People
