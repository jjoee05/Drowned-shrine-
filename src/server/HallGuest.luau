--!nonstrict
-- SOMEBODY ON THE BOARD, for the owner's test hall only (server/HallTest; Jamie, 2 Jan, part 2c). Owner: craft.
-- One who tests alone could never ask to come along, be let in, say "ready", let somebody in or drive with him. Wren can: a shop on the Board that is not there.
-- He is a table that looks like a Player to server/Hall and server/HallBoard, and to nothing else: he is in no list of players, no teleport and no save.
--   Guest.start(Hall, Board)   by HallTest.start, when everything stands      Guest.WREN.Character = a body, if somebody gives him one (nights)
--   Guest.step(dt)             once a second
-- What he does: has a shop on the Board; lets you in after three seconds; when you are ready he "drives": dark, the sound of wheels, and you stand in the hall again.
-- When you call your own carriage he sends his away, asks to come with you, gets in when you let him, is ready; and gets out again as you drive.
local Players = require("./Players")
local Guest: any = { ASK = 3, READY = 4, DRIVE = 3, BACK = 6 }
Guest.WREN = { UserId = -71, DisplayName = "Wren", Name = "Wren", Parent = true, Character = nil, test = true }
local Hall: any = nil
local Board: any = nil
local clock: { [string]: number } = {}
local W = Guest.WREN
local function say(p, text) require("./Cast").toast("hall_say", {}, text, "info", "bell", { p }) end
local function after(what, on, dt, seconds): boolean -- true once `on` has held for so many seconds
	clock[what] = if on then (clock[what] or 0) + dt else 0
	return on and clock[what] >= seconds
end
local function owner() for _, p in Players.list() do if require("./HallTest").is(p) then return p end end return nil end

-- his carriage has come, with you in it
local function drive(q, p)
	q.going = true
	local Gate = require("./LoadGate")
	Gate.cover("Wren's shop", "Mind the step.", { p })
	task.delay(Guest.DRIVE, function()
		q.going = false
		Hall.leave(W) -- the carriage is gone from the Board
		if p.Parent then
			Gate.lift({ p })
			say(p, "With a real friend you would stand in his shop now. Wren has none: this is the hall again.")
		end
	end)
end
function Guest.step(dt: number)
	local p = owner()
	if not p then return end
	local his, yours = Hall.parties[W], Hall.parties[p]
	if his and his.going then return end
	if yours and his then -- you have a carriage of your own: he would rather come with you
		Hall.leave(W)
		his = nil
	end
	if not yours and not Hall.party(W) and after("open", true, dt, Guest.BACK) then
		clock.open = 0
		Hall.press(W)
		his = Hall.parties[W]
	end
	if after("let", his ~= nil and his.asks[p] ~= nil, dt, Guest.ASK) then Hall.answer(W, p) end
	local aboard = his ~= nil and table.find(his.members, p) ~= nil
	if after("drive", aboard and Board.ready[p] == true, dt, Guest.READY) then clock.drive = 0 return drive(his, p) end
	-- your carriage
	local free = yours ~= nil and not yours.going and not Hall.party(W) and yours.asks[W] == nil and clock.no == nil
	if after("ask", free, dt, Guest.ASK) then
		clock.no = 0 -- he asks once for each carriage
		yours.asks[W] = {} -- HallPeople hands you the slip, and the Board shows him
	end
	if not yours then clock.no = nil end
	local with = yours ~= nil and table.find(yours.members, W) ~= nil
	if after("ready", with, dt, Guest.READY) then Board.ready[W] = true end
end
function Guest.start(hall, board)
	Hall, Board = hall, board
	local Cast = require("./Cast")
	local toast, byUid, press, saveOf, rank = Cast.toast, Players.byUid, hall.press, board.saveOf, board.rank
	Cast.toast = function(key, vars, text, tone, icon, to) -- he has no screen
		if to then
			local real = {}
			for _, x in to do if x ~= W then table.insert(real, x) end end
			if #real == 0 then return end
			to = real
		end
		return toast(key, vars, text, tone, icon, to)
	end
	local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
	local fire = Net.fire
	Net.fire = function(to, ...) if to ~= W then return fire(to, ...) end end -- nor does a slip go to him (server/HallPeople asks every owner of a carriage)
	Players.byUid = function(uid) if uid == Players.uid(W :: any) then return W :: any end return byUid(uid) end
	board.saveOf = function(uid) if uid == Players.uid(W :: any) then return { stage = 4, day = 31 } end return saveOf and saveOf(uid) end
	board.rank = function(uid) if uid == Players.uid(W :: any) then return "Journeyman" end return rank and rank(uid) end
	hall.press = function(p) -- and no carriage that really drives ever has him in it
		local q = Hall.parties[p]
		local i = q and p ~= W and table.find(q.members, W)
		if i then
			table.remove(q.members, i)
			say(p, "Wren gets out again: only you can leave this hall.")
		end
		return press(p)
	end
	task.spawn(function() while true do Guest.step(task.wait(1)) end end)
end
return Guest
