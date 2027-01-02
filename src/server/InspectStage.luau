--!strict
-- The close-up stages: the maker's board (world/Inspect.luau), the binding furnace (world/Forge.luau), the carving bench (world/Bench.luau) and the threading
-- desk (world/CoreBench.luau). Owner: away team. In the server boot list after "Maps".
-- They are the most detailed things in the game and are built at four times life size, so they are NOT kept in the world all the time any more (28 Dec: a phone
-- standing in shop 1 was carrying all four from the first second). The maker's board stays, because the journal opens it with no word to the server. The three
-- crafting stages come into the world when somebody opens the workbench or a job starts, and go again a minute after the last job ends.
--   InspectStage.want()      somebody is about to craft: bring the crafting stages in (does nothing if they are in)
--   InspectStage.hold()      a job has started: bring them in and keep them
--   InspectStage.release()   a job has ended
--   InspectStage.loaded()    are the crafting stages in the world
local ServerStorage = game:GetService("ServerStorage")
local Maps = require("./Maps")
local Meshes = require("./Meshes")
local State = require("./State")
local InspectStage = {}
local WorkPlace = require(game:GetService("ReplicatedStorage").Shared.WorkPlace)
InspectStage.stages = { "Inspect", "Forge" } -- the threading desk (CoreBench) is not brought in any more: the long bench has its own
InspectStage.always = { Inspect = true } :: { [string]: boolean }
InspectStage.linger = 60 -- seconds the crafting stages stay after the last job, so a second wand straight away does not wait for them
local holds, last, up = 0, 0, false
local function bring(name: string)
	local store = ServerStorage:FindFirstChild("Maps")
	if not (store and store:FindFirstChild(name)) or Maps.get(name) then return end
	local m = Maps.load(name)
	if m then
		pcall(function() (m :: any).ModelStreamingMode = Enum.ModelStreamingMode.Persistent end) -- with streaming on, players far away must still get it
	end
end
-- WHO WAITS BEHIND THE BENCH (characters, 2 Jan; the bodies stand in world/Workcart as Wait1..4): only people who are really there. Wait1 is Ambrose: the first wand is for him
function InspectStage.who(d: any): { [number]: boolean }
	local r = {} :: { [number]: boolean }
	if d.phase ~= "Day" then return r end -- in the morning one works for the shelf
	if type(d.customer) == "table" and d.customer.id == "ambrose" then
		r[1] = true
		return r
	end
	for i = 1, math.clamp((tonumber(d.customersLeft) or 0) + (if type(d.customer) == "table" then 1 else 0), 0, 3) do r[1 + i] = true end
	return r
end
function InspectStage.waiting()
	local m = if InspectStage.place then Maps.get(InspectStage.place) else nil
	if not m then return end
	local r = InspectStage.who(State.data)
	for i = 1, 4 do
		local g = m:FindFirstChild("Wait" .. i, true)
		if g then
			for _, p in g:GetDescendants() do
				if p:IsA("BasePart") then
					p.Transparency = if r[i] then 0 else 1
					p.CastShadow = r[i] == true
				end
			end
		end
	end
end
function InspectStage.want()
	last = os.clock()
	local place = WorkPlace.of(State.data) -- where they make it: at the cart or in the shop
	if up and place == InspectStage.place then return end
	if up and holds > 1 then return end -- somebody is at work in the other one: it stays until he has done
	InspectStage.place, InspectStage.stump = place, WorkPlace.stump(State.data)
	Maps.unload(if InspectStage.stump == "Bench" then "Stump" else "Bench")
	for _, n in WorkPlace.ALL do if n ~= place then Maps.unload(n) end end
	if up then
		task.spawn(function()
			bring(place)
			InspectStage.waiting()
			bring(InspectStage.stump)
		end)
		return
	end
	up = true
	task.spawn(function()
		Meshes.wait(20) -- a map copied before the mesh packs are here keeps its placeholder blocks for good
		for _, name in InspectStage.stages do
			if up and not InspectStage.always[name] then bring(name) end
		end
		if up then
			bring(InspectStage.place)
			InspectStage.waiting()
			bring(InspectStage.stump)
		end
	end)
end
function InspectStage.hold()
	holds += 1
	InspectStage.want()
	InspectStage.waiting()
end
function InspectStage.release()
	holds = math.max(0, holds - 1)
	last = os.clock()
end
function InspectStage.loaded(): boolean return up end
function InspectStage.sweep() -- put the crafting stages away if nobody has needed them for a while. Called every few seconds; tests call it directly
	if not up or holds > 0 or os.clock() - last < InspectStage.linger then return false end
	up = false
	for _, name in InspectStage.stages do
		if not InspectStage.always[name] then Maps.unload(name) end
	end
	for _, name in WorkPlace.ALL do Maps.unload(name) end
	Maps.unload("Bench")
	Maps.unload("Stump")
	return true
end
function InspectStage.start()
	task.spawn(function()
		Meshes.wait(20)
		for _, name in InspectStage.stages do
			if InspectStage.always[name] then bring(name) end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(10)
			InspectStage.sweep()
		end
	end)
end
return InspectStage
