--!nocheck
-- Boot order. Owner: lead.
local names = { "Faults", "State", "Meshes", "Maps", "InspectStage", "Save", "Players", "LoadGate", "Economy", "Customers", "Crafting", "Morning", "Night", "Game", "Stroll", "Helpers", "StrawMan" }
if require(game:GetService("ReplicatedStorage").Shared.DemoMode).on then names = { "Faults", "State", "Meshes", "Maps", "InspectStage", "Players", "Economy", "Crafting", "Morning", "Night", "Demo" } end -- the demo: the wand bench and the night jobs are the game's own, its days and its save are not
if require(game:GetService("ReplicatedStorage").Shared.HallMode).on then names = { "Faults", "State", "Meshes", "Maps", "Players", "LoadGate", "HallSaves", "TradeTable", "WallCases", "Hall" } end -- the Guild Hall: a server of its own, nobody's shop runs in it (server/Hall)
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
