--!strict
-- The server's half of the loading screen (client/Loading). Owner: hands.
--   Gate.cover(title, line?, who?)      the screen comes down for everybody (yields until it is dark)
--   Gate.settle({map, …}, who?, cap?)   after the maps are up and people stand where they will be: yields until every one of them has it all, at most `cap` seconds
--   Gate.lift(who?)                     and up it goes
--   Gate.ahead({map, …})                the shapes of a place we may go to soon: fetched while they play, nothing is seen and nobody waits
--   Gate.fetch({map, …}, cap?)          the same, but wait for it (before a film that swaps the place underneath)
-- Only players whose client has said hello are waited for: robots in the tests, and anybody whose client is broken, hold nobody up.
local ServerStorage = game:GetService("ServerStorage")
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Maps = require("./Maps")
local Players = require("./Players")
local Gate = {}
local hello: { [Player]: boolean } = {}
local got: { [Player]: number } = {}
local serial = 0
local open: { [Player]: number } = {}
local keysOf: { [string]: { string } } = {}
local function crowd(who: { Player }?): { Player }
	local r = {}
	for _, p in who or Players.list() do if hello[p] and p.Parent then table.insert(r, p) end end
	return r
end
local function await(l: { Player }, id: number, cap: number)
	local t0 = os.clock()
	while os.clock() - t0 < cap do
		local left = 0
		for _, p in l do if p.Parent and (got[p] or 0) < id then left += 1 end end
		if left == 0 then return end
		task.wait(0.1)
	end
end
local function keys(names: { string }): { string }
	local r, seen = {}, {}
	for _, n in names do
		if not keysOf[n] then
			local l, here = {}, {}
			local dir = ServerStorage:FindFirstChild("Maps")
			local m = dir and dir:FindFirstChild(n)
			for _, d in if m then m:GetDescendants() else {} do
				local k = d:IsA("BasePart") and d:GetAttribute("Mesh")
				if type(k) == "string" and not here[k] then
					here[k] = true
					table.insert(l, k)
				end
			end
			keysOf[n] = l
		end
		for _, k in keysOf[n] do if not seen[k] then seen[k] = true table.insert(r, k) end end
	end
	return r
end
function Gate.cover(title: string?, line: string?, who: { Player }?)
	local l = crowd(who)
	if #l == 0 then return end
	serial += 1
	for _, p in l do
		open[p] = serial
		Net.fire(p, "Loading", { on = true, id = serial, title = title, line = line })
	end
	task.wait(0.45)
end
function Gate.settle(names: { string }, who: { Player }?, cap: number?)
	local l = crowd(who)
	if #l == 0 then return end
	local need = {}
	for _, n in names do
		local m = Maps.get(n)
		if m then
			local c = 0
			for _, d in m:GetDescendants() do if d:IsA("BasePart") then c += 1 end end
			table.insert(need, { n, c } :: any)
		end
	end
	local id = 0
	for _, p in l do
		if not open[p] then
			serial += 1
			open[p] = serial
		end
		id = open[p]
		Net.fire(p, "Loading", { id = id, need = need })
	end
	local t0 = os.clock()
	for _, p in l do await({ p }, open[p], math.max(0, (cap or 20) - (os.clock() - t0))) end
end
function Gate.lift(who: { Player }?)
	for _, p in crowd(who) do
		if open[p] then
			Net.fire(p, "Loading", { id = open[p], go = true })
			open[p] = nil
		end
	end
end
function Gate.ahead(names: { string }) for _, p in crowd() do Net.fire(p, "Loading", { keys = keys(names) }) end end
function Gate.fetch(names: { string }, cap: number?)
	local l = crowd()
	if #l == 0 then return end
	serial += 1
	for _, p in l do Net.fire(p, "Loading", { id = serial, keys = keys(names) }) end
	await(l, serial, cap or 8)
end
function Gate.init()
	Net.on("Loaded", function(p, id)
		if id == "hello" then hello[p] = true elseif type(id) == "number" and id == id then got[p] = math.max(got[p] or 0, id) end
	end)
	Players.left:Connect(function(p) hello[p], got[p], open[p] = nil, nil, nil end)
end
return Gate
