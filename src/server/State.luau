--!strict
-- The one replicated table. Owner: lead.
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Signal = require(game:GetService("ReplicatedStorage").Shared.Signal)
local State = {}
State.NIL = "\0nil"
State.changed = Signal.new()
State.data = {
	phase = "Title", day = 0, stage = 1, chapter = 1, coins = 0, rep = 50, materials = {}, wands = {}, upgrades = {}, customersLeft = 0,
	jobs = {}, players = {}, objective = "", flags = {},
} :: any
local pending: any = nil
local function flush()
	local p = pending
	pending = nil
	if p then Net.all("State", p, false) end
end
-- shallow merge at the top level; nested tables are replaced whole (pass the full new table, or mutate State.data.x and patch({x = State.data.x}))
function State.patch(patch: any)
	for k, v in patch do
		if v == State.NIL then State.data[k] = nil else State.data[k] = v end
	end
	if not pending then
		pending = {}
		task.defer(flush)
	end
	for k, v in patch do pending[k] = v end
	State.changed:Fire(patch)
end
function State.full(player: Player) Net.fire(player, "State", State.data, true) end
function State.init()
	Net.on("ClientReady", function(player) State.full(player) end)
end
return State
