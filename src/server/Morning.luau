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
local Cast = require("./Cast")
local InspectStage = require("./InspectStage") -- the stump and the furnace must stay in the world while somebody works at them
local Morning = {}
Morning.jobs = {
	split = { stage = 1, panel = "Split", least = 1.2, pay = function(q) return { ash = Split.lengths(q) } end },
	brass = { stage = 3, panel = "Melt", least = 4, pay = function(q) return { brass = Split.lengths(q) } end }, -- the furnace: client/UI/Melt. From the first shop on: a wagon has none
}
local open = {} -- [player] = { id, job, at }
local serial = 0
Morning.longest = 120 -- seconds after which a job that was never handed in lets go of the stage
local function let(p, o) -- once only
	if o.held then
		o.held = false
		InspectStage.release()
	end
	if open[p] == o then open[p] = nil end
end
function Morning.left(uid: string, job: string): boolean
	local m = State.data.morning
	return not (m and m.day == State.data.day and m.did[uid .. job])
end
local function ask(p, job)
	local j = Morning.jobs[job]
	local uid = Players.uid(p)
	if not j or (State.data.phase ~= "Dawn" and State.data.phase ~= "Demo") or j.stage > (State.data.stage or 1) or not Morning.left(uid, job) then return end
	local m = State.data.morning
	if not m or m.day ~= State.data.day then m = { day = State.data.day, did = {} } end
	m = { day = m.day, did = table.clone(m.did) }
	m.did[uid .. job] = true -- counted when it is begun, so that a bad start cannot be thrown away and tried again
	if State.data.phase == "Demo" then -- the demo: when every job has had its turn, they all come round again
		local any = false
		for id, q in Morning.jobs do if q.stage <= (State.data.stage or 1) and not m.did[uid .. id] then any = true end end
		if not any then m.did = if (State.data.stage or 1) > 1 then { [uid .. job] = true } else {} end
	end
	State.patch({ morning = m })
	serial += 1
	if open[p] then let(p, open[p]) end
	local o = { id = serial, job = job, at = os.clock(), held = true }
	open[p] = o
	InspectStage.hold()
	task.delay(Morning.longest, function() if o.held then let(p, o) end end)
	Net.fire(p, "Open", j.panel, { id = serial, seed = ((tonumber(uid) or 0) % 99991) * 31 + State.data.day * 7 + #job }) -- the same log for the same man all morning: leaving it is no way to be dealt a better one
end
Morning.ask = ask -- the stump by the cart asks for it (server/Game)
local function done(p, d)
	local o = open[p]
	if not o or d.id ~= o.id or d.job ~= o.job then return end
	let(p, o)
	local j = Morning.jobs[o.job]
	local q = d.q
	if type(q) ~= "number" or q ~= q then return end
	q = math.clamp(q, 0, 1)
	if os.clock() - o.at < j.least then q = 0 end
	for id, n in j.pay(q) do Economy.give(id, n) end
	if o.job == "split" then -- what the stump promises: new wood brings luck, to every wand of this morning
		local f = State.data.flags
		local n = Split.lengths(q)
		local held = Players.wandOf(p)
		if held and held.pattern == "butter" then n = math.min(3, n + 1) end -- the butter-knife opens it clean: one good length more
		local was = if type(f.log) == "table" and f.log.day == State.data.day then f.log.n else 0
		if n > was then
			f.log = { day = State.data.day, n = n }
			State.patch({ flags = f })
		end
		Cast.toast("log_luck", {}, if n == 3 then "Three lengths of fresh wood. Today's wands will be much luckier." elseif n == 2 then "Two lengths of fresh wood. Today's wands will be luckier." else "One length of fresh wood. A little luck for today's wands.", "good", "wand", { p })
	end
end
function Morning.start()
	Net.on("Morning", function(p, d)
		if type(d) ~= "table" or type(d.job) ~= "string" or not Players.info(p) then return end
		Players.touch(p)
		if d.leave == true then -- opened by mistake and put away untouched: it is still there for him (Jamie, 2 Jan 16:29)
			local o = open[p]
			if not o or d.id ~= o.id or d.job ~= o.job then return end
			let(p, o)
			local m = State.data.morning
			if m and m.day == State.data.day then
				local did = table.clone(m.did)
				did[Players.uid(p) .. o.job] = nil
				State.patch({ morning = { day = m.day, did = did } })
			end
			return
		end
		if d.id == nil then ask(p, d.job) else done(p, d) end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p) if open[p] then let(p, open[p]) end end)
end
return Morning
