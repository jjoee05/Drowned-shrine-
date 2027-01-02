--!nonstrict
-- THE CORNERS OF THE GUILD HALL THAT NEED A SAVE, plugged together: the Wand Wall, the Trading Tables, the Board, the Clerk's orders. Owner: hands. server/Hall (nights) calls three things and needs to know nothing else:
--   Room.start()          once, when the map Area_hall is loaded
--   Room.away(players)    yields: gives these players' saves back. BEFORE the carriage is sent, or their shop finds its door locked
--   Room.back(players)    the carriage did not come: they stay, and their saves are opened again
-- Joining and leaving it hears by itself. Somebody whose save is not open (yet, or because he has no shop) walks about like everybody else; he is told at the table why not.
local Shared = game:GetService("ReplicatedStorage").Shared
local Prompt = require(Shared.Prompt)
local Maps = require("./Maps")
local Players = require("./Players")
local Cast = require("./Cast")
local Saves = require("./HallSaves")
local Table = require("./TradeTable")
local Cases = require("./WallCases")
local Board = require("./HallBoard")
local MAP = "Area_hall"
local Room: any = { gone = {} }
local function desk() local m = script.Parent:FindFirstChild("CommissionDesk") return m and require(m) or nil end
local function say(p, text, tone) Cast.toast("hall_say", {}, text, tone or "info", "bell", { p }) end
local function ranks() local m = Shared:FindFirstChild("GuildRank") return m and require(m) or nil end -- craft's rules
local function rankOf(uid): number?
	local R, s = ranks(), Saves.saveOf(uid)
	if not R or not s then return nil end
	local ok, r = pcall(R.of, s)
	return ok and type(r) == "table" and r.n or nil
end
local function rankWord(uid) local n = rankOf(uid) return n and require(Shared.GuildRank).of(Saves.saveOf(uid)).name or nil end
local function seal(p) -- what his own screen and everybody's lockets read (client/RankView)
	local n = rankOf(Players.uid(p))
	if n and p:GetAttribute("Rank") ~= n then p:SetAttribute("Rank", n) end
end
local function shields(p) -- the thirteen over the fire: lit for whoever has found those shops (front's)
	local m, s = Shared:FindFirstChild("HallShields"), Saves.saveOf(Players.uid(p))
	if m and s then local ok, w = pcall(function() return require(m).word(s.flags or {}) end) if ok then p:SetAttribute("Makers", w) end end
end
local function enter(p)
	if Room.gone[p] then return end
	if Saves.open(p) and p.Parent and not Room.gone[p] then seal(p) shields(p) Cases.take(p) else Cases.refresh(true) end
end
local function leave(p)
	Table.rise(p)
	Cases.drop(p)
	return Saves.close(p)
end
local function sit(p, i, side)
	local uid = Players.uid(p)
	if not Saves.saveOf(uid) then return say(p, "Your bag is not here yet. If you have a shop, try again in a moment.", "bad") end
	local m = Maps.marker("Trade" .. i .. side, MAP)
	if not Table.sit(p, i, m and m.Position) then say(p, if Table.seated(uid) then "You are sitting already." else "Both chairs are taken.") end
end
function Room.start()
	Saves.init()
	Saves.start()
	Table.saveOf, Table.write = Saves.saveOf, Saves.write
	Table.note = function() Cases.refresh() end -- a wand that was traded leaves its maker's glass
	Table.init()
	Table.start()
	Cases.saveOf = Saves.saveOf
	Cases.keep = function(uid, id) return Saves.change(uid, function(s) s.case = id end) end
	local glass, best = {}, {}
	for i = 1, 12 do local m = Maps.markerPart("Case" .. i, MAP) if m then table.insert(glass, m) end end
	for i = 1, 3 do local m = Maps.markerPart("Plinth" .. i, MAP) if m then table.insert(best, m) end end
	Cases.init()
	Cases.place(glass, best)
	for i = 1, 3 do
		for _, side in { "A", "B" } do
			local m = Maps.markerPart("Trade" .. i .. side, MAP)
			if m then Prompt.make(m, { name = "Trade", action = "Sit down and trade", object = "Trading table", dist = 6 }, function(p) sit(p, i, side) end) end
		end
	end
	Board.saveOf = Saves.saveOf
	Cases.rank, Board.rank = rankWord, rankWord
	Board.start(require("./Hall")) -- only now: the hall has started us
	local d = desk()
	if d then
		d.saveOf, d.write = Saves.saveOf, function(new, log) local ok = Saves.write(new, log) if ok then for uid in new do local p = Players.byUid(uid) if p then seal(p) end end Cases.refresh() end return ok end
		d.blocked = Saves.isBusy
		d.init()
		Board.orders = d.show
		task.spawn(function() while true do task.wait(1) d.step() end end)
	end
	local clerk = script.Parent:FindFirstChild("HallClerk") -- the old man at the desk by the doors (front)
	if clerk then task.spawn(function() (require(clerk) :: any).start(Saves) end) end
	local folk = script.Parent:FindFirstChild("HallFolk") -- and the six who live here (front)
	if folk then task.spawn(function() (require(folk) :: any).start() end) end
	Players.joined:Connect(function(p) task.spawn(enter, p) end)
	Players.left:Connect(function(p) Room.gone[p] = nil task.spawn(leave, p) end)
	for _, p in Players.list() do task.spawn(enter, p) end
end
function Room.away(list: { Player })
	local n = #list
	for _, p in list do
		Room.gone[p] = true
		task.spawn(function() pcall(leave, p) n -= 1 end)
	end
	local t = os.clock()
	while n > 0 and os.clock() - t < 20 do task.wait(0.1) end
end
function Room.back(list: { Player })
	for _, p in list do
		Room.gone[p] = nil
		if p.Parent then task.spawn(enter, p) end
	end
end
return Room
