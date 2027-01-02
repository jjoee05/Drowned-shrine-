--!nonstrict
-- THE TRADING TABLE, server side. Owner: hands. The law is Shared/TradeRules (pure, tested by tools/tests/hall_trade); this file only seats people, carries their presses to it, keeps the time and asks for the write.
-- The hall (server/Hall, nights) gives it three things and calls two:
--   Table.saveOf = fn(uid) → that player's save as it is now, or nil when it is not open here      (required: without it nobody can sit down)
--   Table.write  = fn(new, log) → true only when BOTH saves are safely written; may yield. new = { [uid] = whole save }, log = who gave what. On true, saveOf must answer with the new ones from then on.
--                  Each new save carries lastTrade = log.id: a write that is repeated after a fault can see that it has already happened
--   Table.note   = fn(log) optional, after a trade that went through
--   Table.sit(player, tableId, chair: Vector3?)   puts him on one of the two chairs; the second one opens the cloth      Table.rise(player)
-- Table.isBusy(uid): while his save is being written nothing else may change it.
-- Net "Trade" → client: { state = "waiting" } | a view of TradeRules + bag = what he has to lay, name, other | false = the table is cleared
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS.Shared.Net)
local Rules = require(RS.Shared.TradeRules)
local Players = require("./Players")
local Table: any = { saveOf = nil, write = nil, note = nil, show = nil }
local tables: { [any]: any } = {} -- id → { seats = { uid, uid }, deal }
local at: { [string]: any } = {} -- uid → table
local serial, FAR, RATE = 0, 14, 25
local presses: { [string]: any } = {}
local job = if game.JobId ~= "" then string.sub(game.JobId, 1, 8) else "here"
local function now(): number return workspace:GetServerTimeNow() end
local function save(uid) return Table.saveOf and Table.saveOf(uid) or nil end
local function saves(t) local r = {} for _, uid in t.seats do r[uid] = save(uid) end return r end
local function name(uid) local p = Players.byUid(uid) return p and p.DisplayName or "?" end
local function bag(uid) -- what he could lay down. Only he is told
	local s = save(uid)
	if not s then return nil end
	local b = { coins = s.coins or 0, mats = {}, wands = {} }
	for id, n in s.materials or {} do if n > 0 and Rules.material(id) then b.mats[id] = n end end
	for id, w in s.wands or {} do if Rules.wand(w) then b.wands[id] = w end end
	return b
end
local function tell(t, full)
	local all = saves(t)
	for _, uid in t.seats do
		local p = Players.byUid(uid)
		if p then
			local v
			if t.deal then
				v = Rules.view(t.deal, uid, all, now())
				local _, o = Rules.side(t.deal, uid)
				v.other, v.name = name(o.uid), name(uid)
			else
				v = { state = "waiting", name = name(uid) }
			end
			if full then v.bag = bag(uid) end
			Net.fire(p, "Trade", v)
		end
	end
end
local function show(t, uid, what) -- for the eyes of the others: server/HallSeats (front)
	local p = Table.show and Players.byUid(uid)
	if p then pcall(Table.show, p, what, t.id, t.chairs and t.chairs[uid]) end
end
local function clear(t)
	for _, uid in t.seats do
		at[uid] = nil
		show(t, uid, "rise")
		local p = Players.byUid(uid)
		if p then Net.fire(p, "Trade", false) end
	end
	tables[t.id] = nil
end
local function begin(t)
	serial += 1
	t.deal = Rules.new(`{job}_{serial}_{math.floor(now())}`, t.seats[1], t.seats[2], now())
	tell(t, true)
end
function Table.isBusy(uid: string): boolean
	local t = at[uid]
	return t ~= nil and t.deal ~= nil and t.deal.state == "writing"
end
function Table.seated(uid: string): any return at[uid] and at[uid].id end
function Table.sit(p: Player, id: any, chair: Vector3?): boolean
	local uid = Players.uid(p)
	if at[uid] or not save(uid) then return false end
	local t = tables[id]
	if not t then
		t = { id = id, seats = {} }
		tables[id] = t
	end
	if #t.seats >= 2 then return false end
	table.insert(t.seats, uid)
	t.chairs = t.chairs or {}
	t.chairs[uid] = chair
	at[uid] = t
	show(t, uid, "sit")
	if #t.seats == 2 then for _, u in t.seats do show(t, u, "pair") end end
	if #t.seats == 2 then begin(t) else tell(t, true) end
	return true
end
function Table.taken(id: any): boolean return tables[id] ~= nil and #tables[id].seats > 0 end
function Table.rise(p: Player)
	local uid = Players.uid(p)
	local t = at[uid]
	if not t or Table.isBusy(uid) then return end -- what is being written is written; he may go in a moment
	if not t.deal then return clear(t) end
	Rules.act(t.deal, uid, "leave", nil, {}, now())
	tell(t)
	local stays = nil
	for _, u in t.seats do if u ~= uid then stays = u end end
	clear(t)
	local q = stays and Players.byUid(stays)
	if q then Net.fire(q, "Toast", { text = `{name(uid)} got up from the table. Nothing has changed hands.`, tone = "info" }) end
end
local function swap(t)
	local all = saves(t)
	local new, log = Rules.change(t.deal, all, now(), { [t.seats[1]] = name(t.seats[1]), [t.seats[2]] = name(t.seats[2]) })
	local ok = false
	if new and Table.write then
		local fine, r = pcall(Table.write, new, log)
		ok = fine and r == true
		if not fine then warn("[Trade] write: " .. tostring(r)) end
	end
	Rules.done(t.deal, ok)
	tell(t, true)
	if ok then for _, u in t.seats do show(t, u, "shake") end end
	if ok and Table.note then task.spawn(Table.note, log) end
	local seats = t.seats
	task.wait(if ok then 2.6 else 1.6) -- the handshake
	for _, uid in seats do if not Players.byUid(uid) then return clear(t) end end
	if tables[t.id] == t then begin(t) end -- they are still sitting: a clean cloth
end
function Table.step()
	for _, t in table.clone(tables) do
		local gone = nil
		for _, uid in t.seats do
			local p = Players.byUid(uid)
			local r = p and Players.root(p)
			local c = t.chairs[uid]
			if not p or not save(uid) or (r and c and (r.Position - c).Magnitude > FAR) then gone = uid end
		end
		if gone and not (t.deal and t.deal.state == "writing") then
			local p = Players.byUid(gone)
			if p then Table.rise(p) else
				if t.deal then Rules.act(t.deal, gone, "leave", nil, {}, now()) end
				clear(t)
			end
			continue
		end
		if t.deal then
			local rev = t.deal.rev
			local r = Rules.tick(t.deal, saves(t), now())
			if r == "swap" then
				tell(t)
				task.spawn(swap, t)
			elseif t.deal.rev ~= rev then
				tell(t, true)
				t.deal.broke = nil
			end
		end
	end
end
function Table.pair(uid: string): boolean local t = at[uid] return t ~= nil and #t.seats == 2 end
function Table.init()
	function Table.press(p, action, d)
		local uid = Players.uid(p)
		local t = at[uid]
		if type(action) ~= "string" or not t then return end
		local q = presses[uid]
		local s = math.floor(os.clock())
		if not q or q.s ~= s then
			q = { s = s, n = 0 }
			presses[uid] = q
		end
		q.n += 1
		if q.n > RATE then return end
		Players.touch(p)
		if action == "leave" then return Table.rise(p) end
		if not t.deal then return end
		local rev, was = t.deal.rev, t.deal.state
		local ok, why = Rules.act(t.deal, uid, action, d, saves(t), now())
		if ok and (action == "seal" or action == "pull") then show(t, uid, action) end
		if ok then tell(t) elseif why then
			Net.fire(p, "Toast", { text = why, tone = "bad", key = "trade" })
			if t.deal.rev ~= rev or t.deal.state ~= was or action == "seal" then tell(t) end
		end
	end
	Net.on("Trade", Table.press)
end
function Table.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			local ok, e = pcall(Table.step)
			if not ok then warn("[Trade] " .. tostring(e)) end
		end
	end)
end
return Table
