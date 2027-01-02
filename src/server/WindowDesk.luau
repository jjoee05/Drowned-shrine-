--!nonstrict
-- THE GREAT WINDOW, server side (rules: Shared/GreatWindow). Owner: craft. Does nothing at all while GreatWindow.ON is false.
--   Desk.start()          once the game has begun: puts a press and the wand on each stand (markers Window_care, _power, _precision, _luck, _mischief in the shop), again whenever the shop is a new one
--   Desk.plan(cases)      a day's customers bring more for every stand that is filled
-- Net "Window": client → { look = stand } | { put = wandId, stand } | { take = stand }        → client: { stand, name, text, wand?, offers = { wand, ... best first, at most 8 }, count, full?, said? }
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS.Shared.Net)
local W = require(RS.Shared.GreatWindow)
local Items = require(RS.Shared.Items)
local Actor = require(RS.Shared.Actor)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Maps = require("./Maps")
local Cast = require("./Cast")
local Prompt = require(RS.Shared.Prompt)
local Desk: any = {}
local D = State.data
local OPEN = { Dawn = true, Day = true, Closing = true }
local stands: { [string]: any } = {}
local pressed: { [string]: number } = {}
local function save() return { stage = D.stage, wands = D.wands, flags = D.flags } end
function Desk.view(id: string, said: string?)
	local s, offers = W.byId[id], {}
	for _, w in D.wands do if W.stand(w) == id then table.insert(offers, w) end end
	table.sort(offers, function(a, b) return if a.grade ~= b.grade then a.grade > b.grade else a.id < b.id end)
	for i = #offers, 9, -1 do offers[i] = nil end
	local n = W.count(D.flags)
	return { stand = id, name = s.name, text = s.text, wand = (D.flags.window or {})[id], offers = offers, count = n, full = n == #W.STANDS, said = said }
end
local function show() -- what really stands there
	local shop = Cast.shop()
	for _, s in W.STANDS do
		local w, cur = (D.flags.window or {})[s.id], stands[s.id]
		if cur and (not w or cur.id ~= w.id or not cur.part.Parent) then
			cur.part:Destroy()
			stands[s.id] = nil
		end
		if w and not stands[s.id] then
			local cf = Maps.marker("Window_" .. s.id, shop)
			if cf then stands[s.id] = { id = w.id, part = Actor.spawn(Items.wandModel(w), cf, { Look = { groups = {}, colors = {}, scale = 1 }, WandId = w.id }, nil, "WindowWand") } end
		end
	end
end
local function apply(new)
	-- into the same tables: others may be holding them while they wait
	for id in D.wands do if not new.wands[id] then D.wands[id] = nil end end
	for id, w in new.wands do D.wands[id] = w end
	D.flags.window, D.flags.windowFirst = new.flags.window, new.flags.windowFirst
	State.patch({ wands = D.wands, flags = D.flags })
	Economy.refreshStock()
	show()
end
function Desk.put(p, id: string): (boolean, string?)
	if not OPEN[D.phase] then return false, "Not now." end
	local new, r = W.put(save(), id, D.day)
	if not new then
		local why = if r == "small" then "The window wants a fine one, or better." elseif r == "gone" then "That wand isn't in the shop any more." else "There's no stand for that one."
		return false, why
	end
	Players.dropWand(id) -- nobody goes on carrying a wand that stands behind glass
	apply(new)
	if r.first then
		Cast.toast("window_first", {}, if r.full then "Five lamps in the window. Nobody walks past without stopping." else "A lamp comes on in the window. People are stopping at the glass.", "good", "star")
		Net.all("Sound", "match_light", (Maps.marker("Window_" .. r.stand, Cast.shop()) or CFrame.new()).Position)
	end
	return true
end
function Desk.take(p, stand: string): (boolean, string?)
	if not OPEN[D.phase] then return false, "Not now." end
	local new = W.take(save(), stand)
	if not new then return false, "There's nothing on that stand." end
	apply(new)
	return true
end
function Desk.plan(cases)
	if not W.ON then return end
	local k = W.pay(D.flags)
	for _, c in cases or {} do if not c.special and type(c.budget) == "number" then c.budget = math.floor(c.budget * k + 0.5) end end
end
function Desk.start()
	if not W.ON then return end
	Net.on("Window", function(p, d)
		if type(d) ~= "table" then return end
		local uid, t = Players.uid(p), os.clock()
		if t - (pressed[uid] or -9) < 0.2 then return end
		pressed[uid] = t
		local id = if type(d.look) == "string" then d.look elseif type(d.take) == "string" then d.take else d.stand
		if type(id) ~= "string" or not W.byId[id] or D.stage < W.STAGE then return end
		local said
		if type(d.put) == "string" then
			local w = D.wands[d.put]
			if w and W.stand(w) ~= id then said = "That one belongs on another stand." else local _, why = Desk.put(p, d.put) said = why end
		elseif d.take then
			local _, why = Desk.take(p, id)
			said = why
		end
		Net.fire(p, "Window", Desk.view(id, said))
	end)
	task.spawn(function()
		local done = {}
		while true do
			task.wait(1.5)
			if D.stage >= W.STAGE and OPEN[D.phase] then
				for _, s in W.STANDS do
					local part = Maps.markerPart("Window_" .. s.id, Cast.shop())
					if part and done[s.id] ~= part then
						done[s.id] = part
						Prompt.make(part, { name = "Do_window", action = "Look", object = s.name, hold = 0.2, dist = 9 }, function(p)
							Players.touch(p)
							if OPEN[D.phase] then Net.fire(p, "Open", "GreatWindow", Desk.view(s.id)) end
						end)
					end
				end
				show()
			end
		end
	end)
end
return Desk
