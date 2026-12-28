-- What does shop 1 really consist of in the engine? Jamie's photo (28 Dec 14:52) shows the upper storey, sign, boards and canopy missing. Owner: old PM chat
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local boot = SSS:FindFirstChild("Server", true) or SSS:FindFirstChildWhichIsA("Script", true)
local Meshes = require(boot.Meshes)
Meshes.init()
Meshes.wait(90)
local folder = RS:FindFirstChild("Meshes")
local t0 = os.clock()
print("templates", folder and #folder:GetChildren(), "ready", folder and folder:GetAttribute("Ready"))
print("precise: set by script", folder:GetAttribute("PreciseSet"), "made again", folder:GetAttribute("PreciseMade"), "failed", folder:GetAttribute("PreciseFailed"))
task.wait(20)
print("20 s later: made again", folder:GetAttribute("PreciseMade"), "failed", folder:GetAttribute("PreciseFailed"))
local Maps = require(boot.Maps)
if Maps.init then pcall(Maps.init) end
local ok, map = pcall(Maps.load, "Shop1")
print("load Shop1", ok, map)
if ok and map then
	task.wait(2)
	local parts, meshes, left, hidden = 0, 0, {}, {}
	local fid, dbl = {}, 0
	local nleft = 0
	for _, p in map:GetDescendants() do
		if p:IsA("BasePart") then
			parts += 1
			local key = p:GetAttribute("Mesh")
			if p:IsA("MeshPart") then
				meshes += 1
				local f = tostring(p.RenderFidelity)
				fid[f] = (fid[f] or 0) + 1
				if p.DoubleSided then dbl += 1 end
			elseif key then
				nleft += 1
				local model = string.match(key, "^([%w_]+)__") or key
				left[model] = (left[model] or 0) + 1
			end
			if p.Transparency >= 0.5 then hidden[p.Name] = (hidden[p.Name] or 0) + 1 end
		end
	end
	print("parts", parts, "meshparts", meshes, "placeholders never swapped", nleft, "double sided", dbl)
	for f, n in fid do print("  fidelity", f, n) end
	local function top(t, label)
		local a = {}
		for k, n in t do table.insert(a, { k, n }) end
		table.sort(a, function(x, y) return x[2] > y[2] end)
		local s = {}
		for i = 1, math.min(#a, 25) do table.insert(s, a[i][1] .. "x" .. a[i][2]) end
		print(label, #a, table.concat(s, " "))
	end
	top(left, "models with unswapped pieces")
	top(hidden, "transparent parts")
	local one = map:FindFirstChildWhichIsA("MeshPart", true)
	if one then
		print("can set DoubleSided", pcall(function() one.DoubleSided = true end))
		print("can set RenderFidelity", pcall(function() (one :: any).RenderFidelity = Enum.RenderFidelity.Precise end))
		local t = os.clock()
		local okc, np = pcall(function() return game:GetService("AssetService"):CreateMeshPartAsync(Content.fromUri(one.MeshId), { RenderFidelity = Enum.RenderFidelity.Precise, CollisionFidelity = Enum.CollisionFidelity.Box }) end)
		print("CreateMeshPartAsync precise", okc, okc and tostring(np.RenderFidelity) or np, string.format("%.2fs", os.clock() - t))
	end
	-- the pieces Jamie cannot see: look for them by name
	for _, word in { "sign", "board", "plaster", "roof", "canopy", "awning", "storey", "upper", "panel", "glass" } do
		local n, ex = 0, nil
		for _, p in map:GetDescendants() do
			if p:IsA("BasePart") and string.find(string.lower(p.Name .. " " .. tostring(p:GetAttribute("Mesh") or "")), word, 1, true) then
				n += 1
				ex = ex or `{p.ClassName} {p.Name} tr {p.Transparency} size {p.Size}`
			end
		end
		print("  word", word, n, ex)
	end
end
return 0
