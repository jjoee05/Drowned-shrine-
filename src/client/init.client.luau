--!nocheck
-- Boot order. Owner: lead.
if not game:IsLoaded() then game.Loaded:Wait() end
local names = { "Faults", "Loading", "ClientState", "Settings", "Audio", "ShopFront", "HallDoor", "HallShields", "HearthFire", "HallHonour", "MakerEcho", "RankClasp", "TillCount", "FirstPay", "Atmosphere", "LaneLight", "Windows", "LaneMirror", "Flames", "Contact", "Puddles", "FX", "ActorRenderer", "Voices", "Camera", "ShopBuild", "RealSurfaces", "GroundDetail", "Controls", "Viewmodel", "WandInspect", "HallCase", "RankView", "DuelView", "PeopleView", "GuildLetterView", "BenchDoor", "CraftStage", "ForgeView", "Combat", "KindView", "FightView", "Hud", "Tour", "UI", "MissionClient", "Story", "PeopleLight", "Visitors", "Thimbles", "Jig" }
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DemoMode")).on then
	local out = { Tour = true, ShopBuild = true, Visitors = true }
	local keep = {}
	for _, n in names do if not out[n] then table.insert(keep, n) end end
	table.insert(keep, 2, "Demo")
	names = keep
end
if require(game:GetService("ReplicatedStorage").Shared:WaitForChild("HallMode")).on then -- the Guild Hall: no shop, no day, no night
	local out = { Tour = true, ShopBuild = true, Visitors = true, Story = true, Thimbles = true, Jig = true }
	local keep = {}
	for _, n in names do if not out[n] then table.insert(keep, n) end end
	table.insert(keep, "HallView")
	table.insert(keep, "HallCard") -- only in the owner's test hall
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
