--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local ClientState = {}
ClientState.data = { phase = "Title", players = {}, wands = {}, materials = {}, upgrades = {}, jobs = {}, flags = {}, objective = "", coins = 0, rep = 50, stage = 1, day = 0, chapter = 1, customersLeft = 0 } :: any
ClientState.changed = Signal.new()
function ClientState.init()
	Net.on("State", function(patch: any, full: boolean)
		for k, v in patch do
			if v == "\0nil" then ClientState.data[k] = nil else ClientState.data[k] = v end
		end
		ClientState.changed:Fire(patch, full)
	end)
end
function ClientState.start() Net.send("ClientReady") end
return ClientState
