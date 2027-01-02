--!nonstrict
-- THE OWNER'S TEST HALL (Jamie, 2 Jan 14:09: "Improve the next publish test mode so I can go inside the guild hall and test things better"). Owner: craft.
-- A hall of its own, reserved for him alone (server/Link: note { kind = "hall", test = his user id }; it stands in no list, so no carriage ever brings anybody else to it). All of the real hall runs in it, but its store is a table in
-- memory: his save is READ once, and nothing that happens there is ever written anywhere. Outside such a server this file does nothing at all: T.owner is nil, no card, no gifts, no stand-ins (test: tools/tests/craft_halltest).
--   T.go(player)          from his shop (server/Game.tour "hall"; Game has checked that it is the owner)        T.owner = user id | nil
--   T.store(Saves)        server/HallRoom, right after Saves.init        T.start(Room)        and when everything stands
-- Net "HallTest": client → what to do, a word of T.DO        → client { say }
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Mode = require(Shared.HallMode)
local Players = require("./Players")
local note = Mode.on and Mode.note or nil
local T: any = { owner = if type(note) == "table" and type(note.test) == "string" then note.test else nil, going = false }
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in v do r[k] = copy(x) end return r end
function T.is(p): boolean return T.owner ~= nil and Players.uid(p) == T.owner end

-- who may: the game's owner (the person, or the head of the group that owns it). A no is written down once, with the two numbers that were compared: Jamie could not find the way in, and nobody could say why
local asked: { [string]: boolean } = {}
function T.may(p): boolean return require("./Owner").is(p) end -- one question, asked in one place (server/Owner)
-- ── there ──
function T.go(p: Player, from: string?): boolean -- from = "demo": the first screen (server/Demo), where nobody has a shop and others may stand about; home leads back to it
	if T.owner or T.going then return false end
	local Gate, Link, Cast = require("./LoadGate"), require("./Link"), require("./Cast")
	if from ~= "demo" and #Players.list() > 1 then
		Cast.toast("hall_no", {}, "Somebody else is in your shop. The test hall is for you alone.", "info", "moon", { p })
		return false
	end
	T.going = true
	Gate.cover("The Guild Hall (test)", "Nothing you do there is kept.", { p })
	local Save = if from == "demo" then {} else require("./Save") :: any
	if Save.key ~= nil and Save.key == "shop_" .. Players.uid(p) then Save.write() end -- as at the hall's own door (server/HallDoor)
	local code, sent, why = Link.test(p, from), false, "no hall"
	if code then sent, why = Link.send(code, { p }) end
	if not sent then
		T.going = false
		warn("[HallTest] " .. tostring(why))
		if p.Parent then
			Gate.lift({ p })
			if from == "demo" then Net.fire(p, "Demo", { sub = "The hall would not open. Try again in a moment" }) else Cast.toast("hall_no", {}, "No carriage came. Try again in a moment.", "bad", "moon", { p }) end
		end
		return false
	end
	task.delay(25, function() T.going = false if p.Parent then Gate.lift({ p }) end end)
	return true
end

-- ── what he finds in his bag ──
T.COINS = 500
T.WANDS = { { "twig", "none", 0.2, "twig" }, { "ash", "feather", 0.5, "twins" }, { "oak", "whisker_given", 0.7, "acorn" }, { "willow", "unicorn_given", 0.8, "duel" }, { "yew", "phoenix", 0.92, "duel" }, { "emberwood", "dragon_cinder_given", 1, "duel" } } -- wood, core, how well it was made, shape: from a twig to a legend
function T.bag(data, orders) -- on a copy of his save, or on nothing
	local WandMath, Orders, Rank = require(Shared.WandMath), require(Shared.Commissions), require(Shared.GuildRank)
	local d = copy(data) or {}
	d.v = d.v or require("./Save").VERSION
	d.day, d.stage = d.day or 10, math.max(3, d.stage or 1)
	d.flags, d.wands, d.materials, d.upgrades, d.guild = d.flags or {}, d.wands or {}, d.materials or {}, d.upgrades or {}, d.guild or {}
	d.coins = math.max(T.COINS, d.coins or 0)
	d.trade, d.traded, d.pending = nil, nil, nil -- today's limits begin anew
	for i, q in T.WANDS do
		local id = "test" .. i
		d.wands[id] = WandMath.make({ id = id, wood = q[1], core = q[2], rune = if i > 1 then "spark" else "none", pattern = q[4], maker = "the test bench", scores = { carve = q[3], core = q[3], bind = q[3], flick = q[3] } })
		d.wands[id].marks = {}
	end
	for i, o in orders or Orders.orders(Orders.day(os.time())) do -- and one for each of today's orders, so that the Clerk has something to say
		local w = Orders.fitting(o, "order" .. i)
		if w then w.marks = {} d.wands[w.id] = w end
	end
	for _, id in { "ash", "oak", "birch", "willow", "yew", "feather", "whisker", "unicorn_given", "serpent" } do d.materials[id] = (d.materials[id] or 0) + 3 end
	while Rank.of(d).n < 4 do -- a Master: nothing is shut to him
		local up = Rank.lift(d)
		if not up then break end
		d.guild = up.guild
	end
	return d
end

-- ── the store that forgets ──
function T.store(Saves)
	if not T.owner then return end
	Saves.test = true
	Saves._store(function(real)
		local mem = {}
		local key = "shop_" .. T.owner
		local function seeded()
			if mem[key] then return end
			local ok, rec = false, nil
			if real then ok, rec = pcall(function() return real:GetAsync(key) end) end -- read, and never more than read
			mem[key] = { data = T.bag(if ok and type(rec) == "table" then rec.data else nil) }
			T.mine = ok and type(rec) == "table" and rec.data ~= nil
		end
		return {
			GetAsync = function(_, k) if k == key then seeded() end return copy(mem[k]) end,
			SetAsync = function(_, k, v) mem[k] = copy(v) end,
			RemoveAsync = function(_, k) mem[k] = nil end,
			UpdateAsync = function(_, k, fn)
				if k == key then seeded() end
				local new = fn(copy(mem[k]))
				if new ~= nil then mem[k] = copy(new) end
				return copy(mem[k])
			end,
			_mem = mem,
		}
	end)
end

-- ── the card ──
T.DO = {} -- word → fn(save) changes it, returns what is said; or nil = it does its work elsewhere
local function take(save, new) for _, k in { "stage", "flags", "guild" } do save[k] = new[k] end end
function T.DO.shields(s) -- on, and off again
	local lit = 0
	for i = 1, 13 do if (s.flags.makers or {})["m" .. i] then lit += 1 end end
	if lit == 13 then s.flags.makers, s.flags.fourteenth = {}, nil return "The thirteen shields are dark." end
	s.flags.makers = s.flags.makers or {}
	for i = 1, 13 do s.flags.makers["m" .. i] = s.flags.makers["m" .. i] or i end
	s.flags.fourteenth = nil -- and the one behind the grey cloth can be seen again
	return "All thirteen shields burn. Stand by the fire for ten seconds."
end
function T.DO.rank(s)
	local new, name = require(Shared.GuildRank).lift(s)
	if not new then return "Grand Master already. There is nothing above it." end
	take(s, new)
	return `You are a {name} now.`
end
function T.DO.apprentice(s) take(s, require(Shared.GuildRank).be(s, 1)) return "You are an Apprentice. A Master may take you on." end
function T.DO.master(s) take(s, require(Shared.GuildRank).be(s, 4)) return "You are a Master. You may take an Apprentice." end
function T.DO.case(s) s.case = nil return "Your case is empty. Step up to it and choose a wand." end
function T.DO.bag(s)
	local new = T.bag(s, require("./CommissionDesk").orders())
	s.coins, s.wands, s.materials, s.trade, s.traded = math.max(T.COINS, s.coins or 0), new.wands, new.materials, nil, nil
	if s.guild then s.guild.orders = nil end -- and the Clerk takes today's orders once more
	return "500 coins, wands of every kind, and one for each of the Clerk's orders."
end
function T.DO.orders(s)
	local Desk, Orders = require("./CommissionDesk"), require(Shared.Commissions)
	Desk.another()
	for i, o in Desk.orders() do
		local w = Orders.fitting(o, "order" .. i)
		if w then w.marks = {} s.wands[w.id] = w end
	end
	return "Three new orders on the board, and a wand in your bag for each."
end
-- "Show me the next thing": round the hall, one place after another, and what to try there. { the mark, where to stand from it (studs), what is said }
T.ROUND = {
	{ "Clerk", Vector3.new(-5, 0, 0), "The Clerk. Press Talk: he says something about what you have done." },
	{ "Board", Vector3.new(4.2, 0, 0), "The Board: today's three orders, and who needs a hand in his shop. Tilda has seats. Or call your own carriage: Oswin asks to come with you." },
	{ "Case", Vector3.new(0, 0, 0), "Your own glass case. Look closer, and choose which wand everybody sees." },
	{ "Table2", Vector3.new(0, 0, -6), "Wren wants to trade. Sit down opposite: he lays a wand, you lay coins or a wand. He takes a fair price and no other. Then press the seal." },
	{ "Ring", Vector3.new(0, 0, -7), "Oswin waits in the ring. Step in opposite him for a friendly duel, best of three. Ward, step aside, hit back; nobody loses anything." },
	{ "View5", Vector3.new(4, 0, 0), "Tilda walks the hall. Say hello to her, bow to her, ask her to duel or trade; her shop is on the Board: ask for a seat, then press Ready." },
	{ "Hearth", Vector3.new(0, 0, -7), "The fire. Press Light the shields, then stand here for ten seconds and look up." },
	{ "Carriage", Vector3.new(3.6, 0, 0), "The carriage to a shop. It takes you home to yours, like My game." },
}
T.nth = 0
function T.next(p): string?
	local Maps, MAP = require("./Maps"), "Area_hall"
	local Table = require("./TradeTable")
	if Table.seated(Players.uid(p)) then Table.rise(p) end
	local Duel = require("./HallDuel")
	if Duel.busy(p) then Duel.leave(p) end -- or the next round fetched him back from wherever he had gone
	require("./HallBoard").shut(p)
	for _ = 1, #T.ROUND do
		T.nth = T.nth % #T.ROUND + 1
		local q = T.ROUND[T.nth]
		local name, from = q[1], nil
		if name == "Case" then
			local i = require("./WallCases").take(p)
			local v = i and Maps.marker("View" .. i, MAP)
			name = "Case" .. tostring(i)
			from = v and v.Position
		end
		local m = Maps.marker(name, MAP)
		if m then
			local to = m.Position
			from = from or to + q[2]
			from = Vector3.new(from.X, 0, from.Z)
			Players.teleport(p, CFrame.lookAt(from, Vector3.new(to.X, 0, to.Z)), MAP)
			return q[3]
		end
	end
	return nil
end
function T.press(p, what, Saves, Room): string?
	if not T.is(p) or type(what) ~= "string" then return nil end
	if what == "next" then return T.next(p) end
	local fn = T.DO[what]
	if not fn then return nil end
	local said = nil
	local fine = Saves.change(Players.uid(p), function(s) s.flags, s.wands = s.flags or {}, s.wands or {} said = fn(s) end)
	if not fine then return "One moment: your bag is being written in. Press again." end
	if what == "shields" then p:SetAttribute("Fourteenth", nil) end
	if Room.renew then Room.renew(p) end
	return said
end
function T.home(p)
	if not T.is(p) or T.going then return end
	T.going = true
	local Gate, Link, Room = require("./LoadGate"), require("./Link"), require("./HallRoom")
	local first = note ~= nil and note.from == "demo" -- he came from the first screen: back there, to any server that shows it
	Gate.cover(if first then "The handcart" else "Your shop", "Back to where you were.", { p })
	Room.away({ p })
	local code, sent = nil, false
	if first then sent = pcall(function() game:GetService("TeleportService"):TeleportAsync(game.PlaceId, { p }) end) else
		code = Link.shop(p)
		if code then sent = Link.send(code, { p }) end
	end
	-- It did not come: at once, or Roblox took the order and then did not carry it out (TeleportInitFailed, or nothing at all). That second case left him behind the black curtain for good
	local over = false
	local function here()
		if over then return end
		over = true
		T.going = false
		if not p.Parent then return end
		Gate.lift({ p })
		Room.back({ p })
		Net.fire(p, "HallTest", { say = "The carriage did not come. Press again." })
		require("./Cast").toast("hall_say", {}, "The carriage did not come. Open TEST and press Go home again.", "bad", "bell", { p }) -- the card is shut by now: said in the hall too
	end
	if not sent then return here() end
	T.failed = function(q) if q == p then here() end end
	task.delay(25, here)
end
-- YOUR OWN carriage, when you are alone: Oswin asks for a seat, gets ready, and gets out again as you drive. A stand-in (server/HallMates) is no Player: he can never be sent to another server, whoever invited him
function T.seats(Hall, Board, mates)
	local press, asked, got, no = Hall.press, {}, {}, {}
	Hall.press = function(p)
		local q = Hall.party(p)
		if q and q.leader == p and not q.going and T.is(p) then
			for _, m in mates do if table.find(q.members, m) then Hall.leave(m) end end
		end
		return press(p)
	end
	local function step()
		for _, q in Hall.parties do
			if T.is(q.leader) and not q.going then
				local m = mates.oswin
				asked[q] = (asked[q] or 0) + 1
				if asked[q] >= 4 and m and not q.asks[m] and not no[q] and not Hall.party(m) and not require("./HallDuel").fighting(m) then no[q] = true Hall.ask(m, q.leader) end -- once; that he waits in the ring is no reason
				for _, x in mates do
					if table.find(q.members, x) then
						got[x] = (got[x] or 0) + 1
						if got[x] >= 4 then Board.ready[x] = true end
					else
						got[x] = nil
					end
				end
			end
		end
		for q in asked do if Hall.parties[q.leader] ~= q then asked[q], no[q] = nil, nil end end
	end
	T.step = step -- for the test
	task.spawn(function() while true do task.wait(1) step() end end)
end
function T.start(Saves, Room)
	if not T.owner then return end
	workspace:SetAttribute("HallFrom", note and note.from) -- what the card calls the way back (client/HallCard)
	local Desk = script.Parent:FindFirstChild("CommissionDesk")
	if Desk then (require(Desk) :: any).tour = true end
	-- the Board: Tilda's seats and Oswin's asking (T.seats) go through the real server/Hall: what he tries here is what everybody gets
	task.delay(6, function() -- the first time, by itself: what this place is, and where to begin
		for _, p in Players.list() do if T.is(p) then require("./Cast").toast("hall_say", {}, "This is the hall to try things in. TEST on the left has everything; begin with Show me the next.", "info", "bell", { p }) end end
	end)
	local function came(p)
		if T.is(p) then p:SetAttribute("TourOK", true) else p:Kick("This hall is only for trying things out.") end
	end
	for _, p in Players.list() do came(p) end
	task.delay(2, function() -- the three who stand in for other players (nights)
		local ok, e = pcall(function() require("./HallMates").start() end)
		if not ok then warn("[HallTest] mates: " .. tostring(e)) end
	end)
	Players.joined:Connect(came)
	pcall(function() game:GetService("TeleportService").TeleportInitFailed:Connect(function(p, _, why)
		warn("[HallTest] the way home: " .. tostring(why))
		if T.failed then T.failed(p) end
	end) end)
	Net.on("HallTest", function(p, what)
		if what == "home" then return T.home(p) end
		local said = T.press(p, what, Saves, Room)
		if said then Net.fire(p, "HallTest", { say = said }) end
		if said and what == "next" then require("./Cast").toast("hall_say", {}, said, "info", "bell", { p }) end -- the card has gone out of his way: it is said in the hall
	end)
	local fine, e = pcall(function() T.seats(require("./Hall"), require("./HallBoard"), require("./HallMates").list) end)
	if not fine then warn("[HallTest] seats: " .. tostring(e)) end
end
return T
