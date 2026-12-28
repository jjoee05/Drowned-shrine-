--!strict
-- Keeps the close-up stages in the world: the maker's board (world/Inspect.luau, for client/WandInspect.luau), the binding furnace (world/Forge.luau) and the carving
-- bench (world/Bench.luau) when they exist. Owner: away team. In the server boot list after "Maps".
-- They are scenery far from every map: they never unload, cost nothing while nobody looks at them, and hold no game state.
local ServerStorage = game:GetService("ServerStorage")
local Maps = require("./Maps")
local Meshes = require("./Meshes")
local InspectStage = {}
InspectStage.stages = { "Inspect", "Forge", "Bench", "CoreBench" }
function InspectStage.start()
	task.spawn(function()
		Meshes.wait(20) -- a map copied before the mesh packs are here keeps its placeholder blocks for good
		local store = ServerStorage:FindFirstChild("Maps")
		for _, name in InspectStage.stages do
			if store and store:FindFirstChild(name) then
				local m = Maps.load(name)
				if m then
					pcall(function() (m :: any).ModelStreamingMode = Enum.ModelStreamingMode.Persistent end) -- with streaming on, players far away must still get it
				end
			end
		end
	end)
end
return InspectStage
