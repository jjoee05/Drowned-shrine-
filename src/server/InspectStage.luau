--!strict
-- Keeps the maker's board (world/Inspect.luau) in the world for client/WandInspect.luau. Owner: away team (shop look). Add "InspectStage" to the server boot list after "Maps".
-- The board is scenery far from every map: it never unloads, costs nothing while nobody looks at it, and holds no game state.
local Maps = require("./Maps")
local InspectStage = {}
function InspectStage.init()
	local m = Maps.load("Inspect")
	if m then
		pcall(function() (m :: any).ModelStreamingMode = Enum.ModelStreamingMode.Persistent end) -- with streaming on, players far away must still get it
	end
end
return InspectStage
