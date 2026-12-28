--!nocheck
-- Boot order. Owner: lead.
if not game:IsLoaded() then game.Loaded:Wait() end
pcall(function() -- real photographed surfaces for every material
	local Set = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MaterialSet"))
	Set.apply(game:GetService("MaterialService"), { workspace })
	Set.guard(game:GetService("MaterialService"))
end)
local names = { "Faults", "ClientState", "Settings", "Audio", "ShopFront", "Atmosphere", "LaneLight", "FX", "ActorRenderer", "Camera", "ShopBuild", "Controls", "Viewmodel", "WandInspect", "ForgeView", "Combat", "Hud", "Tour", "UI", "MissionClient", "Story" }
local mods = {}
for _, n in names do
	local s = script:FindFirstChild(n)
	if s then
		local ok, m = pcall(require, s)
		if ok then table.insert(mods, { n, m }) else warn(`[Client] {n} failed to load: {m}`) end
	else
		warn("[Client] missing module " .. n)
	end
end
for _, step in { "init", "start" } do
	for i = 1, #mods do
		local e = mods[step == "start" and #mods + 1 - i or i] -- ClientState starts last, so everyone hears the first State
		if type(e[2]) == "table" and e[2][step] then
			local ok, err = pcall(e[2][step])
			if not ok then warn(`[Client] {e[1]}.{step}: {err}`) end
		end
	end
end
