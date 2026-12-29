--!nocheck
-- Boot order. Owner: lead.
if not game:IsLoaded() then game.Loaded:Wait() end
local names = { "Faults", "ClientState", "Settings", "Audio", "ShopFront", "Atmosphere", "LaneLight", "Windows", "LaneMirror", "Flames", "Contact", "Puddles", "FX", "ActorRenderer", "Voices", "Camera", "ShopBuild", "RealSurfaces", "GroundDetail", "Controls", "Viewmodel", "WandInspect", "ForgeView", "Combat", "Hud", "Tour", "UI", "MissionClient", "Story", "PeopleLight", "Visitors" }
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DemoMode")).on then
	local out = { Tour = true, UI = true, Hud = true, Story = true, ShopBuild = true, Viewmodel = true, Combat = true, MissionClient = true, WandInspect = true, ForgeView = true, Visitors = true }
	local keep = {}
	for _, n in names do if not out[n] then table.insert(keep, n) end end
	table.insert(keep, 2, "Demo")
	names = keep
end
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
