--!nonstrict
-- VISITORS: now and then somebody at the counter is an event, not a customer. Owner: cast. The page with all of them: talk/visitors.md
-- Jamie, 28 Dec 18:55: "There should still be random customers sometimes to make it interesting who do things and you might have to do things as well, for example a dark wizard who you have to duel."
-- Visitors.plan(customers) → { id, after } or nil    decided at dawn: who comes today, and after how many customers
-- Visitors.run(id, q)      yields until they have gone. q = { line = the queue (server/Customers entries), late = 0..1 }.   server/Customers calls it between two customers
-- To add one: a module in server/Visits with { from = first shop stage, gap = days between two visits, weight, run = function(q, visit) }, and its row in LIST.
local State = require("./State")
local Cast = require("./Cast")
local Visitors = {}
local D = State.data
local LIST = { "duel", "rafe", "granny", "thief", "wisps", "wights", "unicorn", "troll", "mags", "fitch" } -- the duel has a file of its own; the small ones share Visits/small
local mods = {}
local function mod(id)
	mods[id] = mods[id] or (if id == "duel" then require("./Visits/duel") elseif id == "fitch" then require("./Visits/jig") else require("./Visits/small")[id])
	return mods[id]
end
Visitors.live = nil :: string?
local function book()
	D.flags.visits = D.flags.visits or { last = 0, n = {}, day = {} }
	return D.flags.visits
end
function Visitors.plan(customers: number): any
	if D.day < 2 then return nil end
	local b = book()
	local quiet = D.day - (b.last or 0)
	if D.day > 2 and quiet < 2 or (quiet < 4 and Cast.rng() > 0.5) then return nil end -- rare enough to be talked about, never so rare that it is forgotten
	local can, sum = {}, 0
	for _, id in LIST do
		local m = mod(id)
		if D.stage >= (m.from or 1) and D.day - (b.day[id] or -99) >= (m.gap or 5) and not (id == "duel" and D.day < 3) then
			sum += m.weight or 1
			table.insert(can, { id, sum })
		end
	end
	local r = Cast.rng() * sum
	for _, c in can do
		if r <= c[2] then return { id = c[1], after = math.max(1, math.ceil(customers * (0.45 + 0.35 * Cast.rng()))) } end -- the light is going by then
	end
	return nil
end
function Visitors.run(id: string, q): any
	local b = book()
	local n = (b.n[id] or 0) + 1
	b.n[id], b.day[id], b.last = n, D.day, D.day
	Visitors.live = id
	local ok, r = xpcall(mod(id).run, function(e) return tostring(e) .. "\n" .. debug.traceback() end, q, n)
	Visitors.live = nil
	State.patch({ flags = D.flags })
	if not ok then warn("[Visitors] " .. id .. ": " .. tostring(r)) end
	return if ok then r else nil
end
return Visitors
