-- do the morning jobs, the new carving and the uploaded surfaces really load in the engine? Nobody plays here. Owner: bench
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local boot = SSS:FindFirstChild("Server", true) or SSS:FindFirstChildWhichIsA("Script", true)
local bad = 0
local function try(what, fn)
	local ok, r = pcall(fn)
	if not ok then bad += 1 end
	print(if ok then "OK  " else "FAIL", what, r)
	return ok and r or nil
end
try("Morning loads", function()
	local M = require(boot.Morning)
	assert(M.jobs.split and M.jobs.brass)
	return "split, brass"
end)
local Meshes = require(boot.Meshes)
Meshes.init()
Meshes.wait(60)
for _ = 1, 40 do if RS:FindFirstChild("Surfaces") then break end task.wait(0.5) end
try("surfaces", function()
	local t = {}
	for _, s in RS.Surfaces:GetChildren() do table.insert(t, s.Name) end
	assert(#t == 5, "only " .. #t)
	return table.concat(t, " ")
end)
local Maps = require(boot.Maps)
if Maps.init then pcall(Maps.init) end
local map = try("bench stage", function() return assert(Maps.load("Bench"), "no Bench map") end)
if map then
	try("log, axe and lengths are real meshes", function()
		local g, n = map:FindFirstChild("Split", true), 0
		for _, d in g:GetDescendants() do if d:IsA("BasePart") then assert(d:IsA("MeshPart"), d.Name .. " is still a block") n += 1 end end
		return n
	end)
	try("a surface goes on and takes a colour", function()
		for _, d in map:GetDescendants() do
			if d:IsA("MeshPart") and d.Material == Enum.Material.Wood then
				local c = RS.Surfaces.wood:Clone()
				c.Color = d.Color
				c.Parent = d
				return d.Name
			end
		end
		error("no wood")
	end)
	try("splitting runs on the stage", function()
		local sim, folder = require(RS.Shared.SplitSim).new(5), Instance.new("Folder", workspace)
		local rig = require(RS.Shared.SplitRig).bind(map, { folder = folder })
		for _ = 1, 3000 do
			if math.abs(sim.aim - sim.crack) < 0.02 then sim:press() end
			for _, e in sim:step(1 / 60) do if e.kind == "blow" then rig:blow(e.q) else sim.n = e.n end end
			rig:draw(sim, 1 / 60, function(a, b) workspace:BulkMoveTo(a, b, Enum.BulkMoveMode.FireCFrameChanged) end)
			if sim.done then break end
		end
		rig:restore()
		return sim.n
	end)
end
print("bench check:", bad, "bad")
return bad
