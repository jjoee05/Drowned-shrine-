--!nonstrict
-- THE GUILD'S ORDERS, server side: the Clerk takes a wand and pays. Owner: craft. The rules are Shared/Commissions (pure; test tools/tests/craft_commissions).
-- The hall gives it the same two things as the trading table (server/TradeTable), so one piece of save work serves both:
--   Desk.saveOf = fn(uid) → that player's save as it is now, or nil            (required)
--   Desk.write  = fn(new, log) → true only when the save is safely written; may yield. new = { [uid] = whole save } with ONE player in it. On true, saveOf answers with the new one from then on
--   Desk.blocked = fn(uid) → true while something else is writing his save (TradeTable.isBusy)          and TradeTable must ask Desk.isBusy(uid) the same way
--   Desk.near   = fn(player) → bool   optional: is he standing at the board?
--   Desk.show(player)   he steps up to the board: opens the cards on his screen
--   Desk.init()   Desk.step() once a second or so: turns the board over at midnight UTC
-- Net "Commission": client → { look = true } | { order, wand }        → client: Commissions.view(...) + { paid = { first, coins, purse, rank }? } | { refused = reason }
-- The first place is held while his save is being written, so two people with the right wand in the same second cannot both be first.
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS.Shared.Net)
local C = require(RS.Shared.Commissions)
local Players = require("./Players")
local Desk: any = { saveOf = nil, write = nil, blocked = nil, near = nil }
local board = nil
local writing: { [string]: boolean } = {} -- uid
local held: { [string]: boolean } = {} -- order id
local pressed: { [string]: number } = {}
-- the owner's test mode: Desk.another() puts tomorrow's three orders on the board, as often as he likes. It does nothing unless the tour has set Desk.tour = true
local ahead = 0
function Desk.time(): number return os.time() + ahead * 86400 end
local function today()
	local d = C.day(Desk.time())
	if not board or board.day ~= d then board = C.board(d) end
	return board
end
local function nameOf(uid)
	local p = Players.byUid(uid)
	return p and p.DisplayName or nil
end
local function tell(p, extra)
	local uid = Players.uid(p)
	local v = C.view(today(), Desk.saveOf and Desk.saveOf(uid), Desk.time(), nameOf)
	for k, x in pairs(extra or {}) do v[k] = x end
	Net.fire(p, "Commission", v)
end
function Desk.show(p) tell(p, { open = true }) end
function Desk.isBusy(uid: string): boolean return writing[uid] == true end
function Desk.bring(p, orderId, wandId)
	local uid = Players.uid(p)
	local save = Desk.saveOf and Desk.saveOf(uid)
	if not save or not Desk.write then return false, "closed" end
	if Desk.near and not Desk.near(p) then return false, "far" end
	if writing[uid] or held[orderId] or (Desk.blocked and Desk.blocked(uid)) then return false, "wait" end
	local b = today()
	local new, log = C.settle(save, b, orderId, wandId, uid, Desk.time())
	if not new then return false, log end
	writing[uid], held[orderId] = true, true
	local fine, safe = pcall(Desk.write, { [uid] = new }, log)
	writing[uid], held[orderId] = nil, nil
	if not fine then warn("[Commission] write: " .. tostring(safe)) end
	if not (fine and safe == true) then return false, "save" end -- nothing has happened: he still has his wand
	C.won(b, log)
	return true, log
end
function Desk.step() -- a new day: whoever is reading the board sees it turn
	local was = board and board.day
	if today().day ~= was and was then for _, p in ipairs(Players.list()) do tell(p) end end
end
function Desk.another(): boolean
	if Desk.tour ~= true then return false end
	ahead += 1
	Desk.step()
	return true
end
function Desk.orders() return C.orders(C.day(Desk.time())) end -- what stands on the board now: for a bag that holds something that fits (C.fitting)
function Desk.init()
	today()
	Net.on("Commission", function(p, d)
		if type(d) ~= "table" then return end
		local uid, t = Players.uid(p), os.clock()
		if t - (pressed[uid] or -9) < 0.25 then return end
		pressed[uid] = t
		if d.look then return tell(p, { open = true }) end
		if type(d.order) ~= "string" or type(d.wand) ~= "string" or #d.order > 24 or #d.wand > 64 then return end
		local ok, r = Desk.bring(p, d.order, d.wand)
		if not p.Parent then return end -- he left while it was being written; it stands
		if not ok then return tell(p, { refused = r }) end
		tell(p, { paid = { first = r.first, coins = r.coins, purse = r.purse, rank = r.rank } })
		if r.first then for _, q in ipairs(Players.list()) do if q ~= p then tell(q) end end end
	end)
end
return Desk
