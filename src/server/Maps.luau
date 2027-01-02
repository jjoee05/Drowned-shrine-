--!strict
-- Loads/unloads map models and looks up markers. Owner: lead.
local ServerStorage = game:GetService("ServerStorage")
local Meshes = require("./Meshes")
local LightPlan = require(game:GetService("ReplicatedStorage").Shared.LightPlan)
local Maps = {}
local loaded: { [string]: Model } = {}
function Maps.load(name: string): Model?
	if loaded[name] then return loaded[name] end
	local src = ServerStorage:WaitForChild("Maps"):FindFirstChild(name)
	if not src then
		warn("[Maps] no map " .. name)
		return nil
	end
	local m = src:Clone() :: Model
	Meshes.swap(m)
	local ok, err = pcall(LightPlan.apply, m) -- how bright every lamp is, what throws a shadow, which panes are windows: all in one place
	if not ok then warn("[Maps] light plan: " .. tostring(err)) end
	local pieces = 0
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then pieces += 1 end end
	m:SetAttribute("Pieces", pieces) -- client/ShopBuild waits for the whole room before it raises it
	m.Parent = workspace
	loaded[name] = m
	return m
end
-- later: it stands that many seconds more (nobody is told its markers any more): the players' screens need time to fetch what comes in its place
function Maps.unload(name: string, later: number?)
	local m = loaded[name]
	loaded[name] = nil
	if m and later then task.delay(later, function() m:Destroy() end) elseif m then m:Destroy() end
end
function Maps.get(name: string): Model? return loaded[name] end
function Maps.shopName(stage: number): string return "Shop" .. stage end
-- CFrame of a marker (search: given map, else every loaded map)
function Maps.marker(name: string, map: string?): CFrame?
	for n, m in loaded do
		if not map or n == map then
			local f = m:FindFirstChild("Markers")
			local p = f and f:FindFirstChild(name)
			if p then return (p :: BasePart).CFrame end
		end
	end
	return nil
end
function Maps.markerPart(name: string, map: string?): BasePart?
	for n, m in loaded do
		if not map or n == map then
			local f = m:FindFirstChild("Markers")
			local p = f and f:FindFirstChild(name)
			if p then return p :: BasePart end
		end
	end
	return nil
end
return Maps
