--!nocheck
-- Boot order. Owner: lead.
pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MaterialSet")).apply(game:GetService("MaterialService"), { workspace }) end) -- real photographed surfaces for every material
local names = { "Faults", "State", "Meshes", "Maps", "InspectStage", "Save", "Players", "Economy", "Customers", "Crafting", "Morning", "Night", "Game" }
local mods = {}
for _, n in names do
	local s = script:FindFirstChild(n)
	if s then
		local ok, m = pcall(require, s)
		if ok then table.insert(mods, { n, m }) else warn(`[Server] {n} failed to load: {m}`) end
	else
		warn("[Server] missing module " .. n)
	end
end
for _, step in { "init", "start" } do
	for _, e in mods do
		if type(e[2]) == "table" and e[2][step] then
			local ok, err = pcall(e[2][step])
			if not ok then warn(`[Server] {e[1]}.{step}: {err}`) end
		end
	end
end
print("[Server] ready")
