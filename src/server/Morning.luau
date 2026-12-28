--!nonstrict
-- MAKING MATERIALS IN THE MORNING (Jamie, 28 Dec 13:28: "stuff to make the materials in the morning, like the furnace later on and whatever earlier"). Owner: bench.
-- A job is asked for at the workbench (Net Morning { job }), counted here, played on the player's own screen, and paid here. Each player may do each job once a morning.
-- Morning.jobs[id] = { stage = first shop stage, panel = the client panel, pay(q) → { [material] = n }, least = seconds nobody can beat }.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Split = require(Shared.SplitSim)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Morning = {}
Morning.jobs = {
	split = { stage = 1, panel = "Split", least = 1.2, pay = function(q) return { ash = Split.lengths(q) } end },
	brass = { stage = 2, panel = "Melt", least = 4, pay = function(q) return { brass = Split.lengths(q) } end }, -- the furnace: client/UI/Melt
}
local open = {} -- [player] = { id, job, at }
local serial = 0
function Morning.left(uid: string, job: string): boolean
	local m = State.data.morning
	return not (m and m.day == State.data.day and m.did[uid .. job])
end
local function ask(p, job)
	local j = Morning.jobs[job]
	local uid = Players.uid(p)
	if not j or State.data.phase ~= "Dawn" or j.stage > (State.data.stage or 1) or not Morning.left(uid, job) then return end
	local m = State.data.morning
	if not m or m.day ~= State.data.day then m = { day = State.data.day, did = {} } end
	m = { day = m.day, did = table.clone(m.did) }
	m.did[uid .. job] = true -- counted when it is begun, so that a bad start cannot be thrown away and tried again
	State.patch({ morning = m })
	serial += 1
	open[p] = { id = serial, job = job, at = os.clock() }
	Net.fire(p, "Open", j.panel, { id = serial, seed = serial * 31 + State.data.day * 7 })
end
local function done(p, d)
	local o = open[p]
	if not o or d.id ~= o.id or d.job ~= o.job then return end
	open[p] = nil
	local j = Morning.jobs[o.job]
	local q = d.q
	if type(q) ~= "number" or q ~= q then return end
	q = math.clamp(q, 0, 1)
	if os.clock() - o.at < j.least then q = 0 end
	for id, n in j.pay(q) do Economy.give(id, n) end
end
function Morning.start()
	Net.on("Morning", function(p, d)
		if type(d) ~= "table" or type(d.job) ~= "string" or not Players.info(p) then return end
		Players.touch(p)
		if d.id == nil then ask(p, d.job) else done(p, d) end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p) open[p] = nil end)
end
return Morning
