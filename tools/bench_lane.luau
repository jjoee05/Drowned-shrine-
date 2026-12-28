--!nocheck
-- The lane as the player sees it: street, the cart (or SHOP=Shop3) and what client/LaneMirror hangs under the road, in one map for tools/render.mjs. Owner: bench. Copied into world/ for one build by tools/bench_lane.sh.
return function(Kit)
	local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
	local R = Kit.roblox
	local m = require("./Street")(Kit)
	local shop = require("./" .. (process.env.SHOP or "Shop1"))(Kit)
	local src = fs.readFile("src/client/LaneMirror.luau")
	local M = luau.load(src, { debugName = "LaneMirror", environment = { Vector3 = R.Vector3, CFrame = R.CFrame, Enum = R.Enum, Instance = R.Instance, Color3 = R.Color3, workspace = {}, game = { GetService = function() return {} end } } })()
	local all = {}
	for _, map in { m, shop } do for _, d in map:GetDescendants() do if d:IsA("BasePart") then table.insert(all, d) end end end
	for _, d in shop:GetChildren() do d.Parent = m end
	local folder = R.Instance.new("Model")
	folder.Name = "Mirror"
	folder.Parent = m
	local list = {}
	for _, d in all do
		if d.Name == "PuddleBed" then d.Transparency = 1 d.Parent = nil elseif d.Name == "Puddle" then d.Parent = nil end
		if d.Parent then local w = M._.worth(d) if w then table.insert(list, { d, w }) end end
	end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	for i = 1, math.min(#list, tonumber(process.env.MOST) or 2600) do
		local d = list[i][1]
		local c = d:Clone()
		c.CFrame = M.flip(d.CFrame)
		c.CastShadow = false
		c.Parent = folder
		for _, l in c:GetDescendants() do if l:IsA("Light") then l.Shadows = false end end
	end
	print("mirrored", math.min(#list, 2600), "of", #list)
	return m
end
