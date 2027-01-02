--!nonstrict
-- THE PROVING FLOOR: a friendly duel, best of three (talk/11_GUILD_HALL.md, corner 4). Owner: hands. Nobody loses anything, nobody is knocked down, nothing is written in a save.
-- One steps into the ring and waits, the next one steps in opposite; or one asks somebody (Duel.ask, the page of another player) and he says yes. They are stood face to face, three, two, one, and it begins.
-- The blows are the ones of the night (server/Combat: wards, parries, dodges, focus); what they take comes off a bar of a hundred that only exists here. Whoever steps out of the ring for two seconds loses the round.
--   Duel.start(opts)   opts = { map = "Area_hall" }        Duel.ask(from, to)   Duel.answer(player, yes)   Duel.leave(player)   Duel.busy(player)
-- Net "Duel" → everybody in the hall: { state = "wait"|"count"|"fight"|"between"|"over", a = { uid, name, hp, wins, wand }, b?, round, t = server time at which this state ends, last = who won the last one (1|2|0), why } | false
--            → one: { ask = { uid, name } }       client → ("yes" | "no" | "leave")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Prompt = require(Shared.Prompt)
local Maps = require("./Maps")
local Players = require("./Players")
local Combat = require("./Combat")
local Cast = require("./Cast")
local Duel: any = { WINS = 2, HP = 100, COUNT = 3.4, ROUND = 60, REST = 3.2, LAST = 5, OUT = 2, ASK = 20, WAIT = 60 }
local MAP = "Area_hall"
local now: any = nil -- the duel that is on
local asks: { [Player]: any } = {} -- whom → { from, till }
local stamp = 0
local function time(): number return workspace:GetServerTimeNow() end
local function say(list, text, tone) Cast.toast("hall_say", {}, text, tone or "info", "bell", list) end
local function side(p) return now and (if now[1].p == p then 1 elseif now[2] and now[2].p == p then 2 else nil) or nil end
function Duel.on(): boolean return now ~= nil end
function Duel.busy(p): boolean return side(p) ~= nil end
function Duel.fighting(p): boolean return side(p) ~= nil and now ~= nil and now.state ~= "wait" end -- not only waiting for somebody to step in
local function tell()
	if not now then return Net.all("Duel", false) end
	local function one(e) return e and { uid = Players.uid(e.p), name = e.p.DisplayName, hp = math.ceil(e.hp), wins = e.wins } or nil end
	Net.all("Duel", { state = now.state, a = one(now[1]), b = one(now[2]), round = now.round, t = now.t, last = now.last, why = now.why })
end
local function stand(i: number)
	local e = now[i]
	local m = Maps.marker(if i == 1 then "RingA" else "RingB", MAP)
	if m and e.p.Parent then Players.teleport(e.p, m * CFrame.new(0, 0, 3)) end
end
local function hold(on: boolean) for i = 1, 2 do local e = now[i] if e and e.p.Parent then e.p:SetAttribute("SpeedMul", if on then 0 else nil) end end end
local function apart() -- nobody fights any more
	for i = 1, 2 do local e = now and now[i] if e then Combat.arena(e.p, nil) e.p:SetAttribute("Holding", nil) end end
end
local function put(state, seconds)
	now.state, now.t = state, time() + (seconds or 0)
	tell()
end
local function finish(winner: number?, why: string?)
	if not now then return end
	apart()
	hold(false)
	local d = now
	d.why = why
	d.last = winner or 0
	if d[2] and winner then
		if Duel.won and why ~= "left" then task.spawn(Duel.won, d[winner].p) end -- his wand remembers it (HallRoom)
		say(Players.list(), `{d[winner].p.DisplayName} has won against {d[3 - winner].p.DisplayName}, {d[winner].wins} to {d[3 - winner].wins}.`, "good")
		put("over", 5)
		task.delay(5, function() if now == d then now = nil tell() end end)
	else
		now = nil
		tell()
	end
end
local function round()
	now.round += 1
	now.why = nil
	for i = 1, 2 do
		now[i].hp, now[i].out = Duel.HP, 0
		stand(i)
	end
	hold(true)
	put("count", Duel.COUNT)
end
local function begin()
	now.state = "fight"
	hold(false)
	for i = 1, 2 do
		local me, other = now[i], now[3 - i]
		local w = Combat.wandOf(me.p)
		if w then me.p:SetAttribute("Holding", require(Shared.Items).wandModel(w)) end -- the others see what he fights with
		Combat.arena(me.p, other.p, function(n)
			if not now or now.state ~= "fight" or side(me.p) ~= i then return end
			me.hp = math.max(0, me.hp - n)
			Net.fire(me.p, "Hurt", { amount = n, from = (Players.root(other.p) or Players.root(me.p)).Position })
			tell()
		end)
	end
	put("fight", Duel.ROUND)
end
local function won(i: number, why: string?) -- 0 = nobody
	apart()
	now.last, now.why = i, why
	if i > 0 then now[i].wins += 1 end
	if i > 0 and now[i].wins >= Duel.WINS then return finish(i, why) end
	if now.round >= Duel.LAST then -- it has gone on long enough: whoever is ahead
		local a, b = now[1].wins, now[2].wins
		if a == b then
			say({ now[1].p, now[2].p }, "Nobody is better than the other tonight. Shake hands.")
			return finish(nil, "even")
		end
		return finish(if a > b then 1 else 2, why)
	end
	put("between", Duel.REST)
end
local function pair(a: Player, b: Player)
	stamp += 1
	asks[a], asks[b] = nil, nil
	now = { { p = a, hp = Duel.HP, wins = 0, out = 0 }, { p = b, hp = Duel.HP, wins = 0, out = 0 }, round = 0, last = nil, state = "count", t = 0, id = stamp }
	round()
end
local function can(p: Player): (boolean, string?)
	if not p.Parent or not Players.isUp(p) then return false, "Not now." end
	if Duel.may and not Duel.may(p) then return false, "Finish what you are doing first." end -- he sits at the trading table, or his carriage is leaving
	if not Combat.wandOf(p) then return false, "You need a wand of your own for that." end
	return true
end
function Duel.step(p: Player): boolean -- into the ring
	local ok, why = can(p)
	if not ok then say({ p }, why, "bad") return false end
	if not now then
		now = { { p = p, hp = Duel.HP, wins = 0, out = 0 }, round = 0, state = "wait", t = time() + Duel.WAIT }
		say({ p }, "You stand in the ring. Whoever steps in opposite has a duel with you.")
		tell()
		return true
	end
	if now.state == "wait" then
		if now[1].p == p then finish() return false end -- he has thought better of it
		pair(now[1].p, p)
		return true
	end
	say({ p }, if now.state == "over" then "One moment." else "The ring is taken. Watch this one first.")
	return false
end
function Duel.ask(from: Player, to: Player): boolean
	local ok, why = can(from)
	if not ok then say({ from }, why, "bad") return false end
	if from == to or not to.Parent or not can(to) then say({ from }, `{to.DisplayName} can't just now.`) return false end
	if now and now.state ~= "wait" then say({ from }, "The ring is taken. Watch this one first.") return false end
	local a = asks[to]
	if a and a.till > time() then
		if a.from ~= from then say({ from }, `{to.DisplayName} has been asked already.`) end
		return false
	end
	asks[to] = { from = from, till = time() + Duel.ASK }
	Net.fire(to, "Duel", { ask = { uid = Players.uid(from), name = from.DisplayName } })
	say({ from }, `You asked {to.DisplayName} for a duel.`)
	return true
end
function Duel.answer(p: Player, yes: boolean)
	local a = asks[p]
	asks[p] = nil
	if not a or a.till < time() or not a.from.Parent then return end
	if not yes then return say({ a.from }, `{p.DisplayName} would rather not.`) end
	if now and now.state ~= "wait" then return say({ p, a.from }, "Somebody was quicker: the ring is taken.") end
	if not can(p) or not can(a.from) then return say({ p, a.from }, "Not now.") end
	if now and now[1].p ~= a.from and now[1].p ~= p then say({ now[1].p }, "Two others have the ring now.") end
	pair(a.from, p)
end
function Duel.leave(p: Player)
	local i = side(p)
	asks[p] = nil
	if not i then return end
	if not now[2] then return finish() end
	if now.state == "over" then return end
	if p.Parent then say({ now[3 - i].p }, `{p.DisplayName} has left the ring.`) end
	now[3 - i].wins = math.max(now[3 - i].wins, 1)
	finish(3 - i, "left")
end
function Duel.tick(dt: number)
	for p, a in asks do if a.till < time() or not p.Parent then asks[p] = nil end end
	local d = now
	if not d then return end
	for i = 1, 2 do if d[i] and not d[i].p.Parent then Duel.leave(d[i].p) return end end
	if d.state == "wait" then
		local m, r = Maps.marker("Ring", MAP), Players.root(d[1].p)
		if time() > d.t or not r or (m and (r.Position - m.Position).Magnitude > Duel.R + 9) then finish() end -- he has wandered off
	elseif d.state == "count" then
		if time() >= d.t then begin() end
	elseif d.state == "fight" then
		local low = { d[1].hp <= 0, d[2].hp <= 0 }
		if low[1] or low[2] then return won(if low[1] and low[2] then 0 elseif low[1] then 2 else 1) end
		local m = Maps.marker("Ring", MAP)
		for i = 1, 2 do
			local r = Players.root(d[i].p)
			local flat = r and m and (r.Position - m.Position) * Vector3.new(1, 0, 1)
			d[i].out = if not r or (flat and flat.Magnitude > Duel.R) then d[i].out + dt else 0
			if d[i].out > Duel.OUT then return won(3 - i, "out") end
		end
		if time() >= d.t then won(if math.abs(d[1].hp - d[2].hp) < 1 then 0 elseif d[1].hp > d[2].hp then 1 else 2, "time") end
	elseif d.state == "between" and time() >= d.t then round() end
end
function Duel.start(o)
	MAP = o and o.map or MAP
	local c, a = Maps.marker("Ring", MAP), Maps.marker("RingA", MAP)
	Duel.R = o and o.radius or (if c and a then (a.Position - c.Position).Magnitude + 4.5 else 10)
	Combat.init()
	Net.on("Duel", function(p, what)
		if what == "yes" or what == "no" then Duel.answer(p, what == "yes") elseif what == "leave" then Duel.leave(p) end
	end)
	for _, n in { "RingA", "RingB" } do
		local m = Maps.markerPart(n, MAP)
		if m then Prompt.make(m, { name = "Duel", action = "Step into the ring", object = "A friendly duel", dist = 7 }, Duel.step) end
	end
	Players.left:Connect(Duel.leave)
	Players.joined:Connect(function(p) task.delay(3, function() if p.Parent and now then tell() end end) end)
	task.spawn(function() while true do Duel.tick(task.wait(0.1)) end end)
end
return Duel
