-- the whole server starts inside the real engine, before anybody plays: every module loads, init and start run, the maps are there
local LogService = game:GetService("LogService")
local SSS = game:GetService("ServerScriptService")
local boot = SSS:FindFirstChild("Server", true) or SSS:FindFirstChildWhichIsA("Script", true)
print("server script", boot and boot:GetFullName(), "children", boot and #boot:GetChildren())
local faults = 0
LogService.MessageOut:Connect(function(m, k) if k == Enum.MessageType.MessageError or k == Enum.MessageType.MessageWarning then faults += 1 if faults < 60 then print("FAULT", m) end end end)
local names = { "State", "Meshes", "Maps", "InspectStage", "Players", "Economy", "Customers", "ShopOdds", "Crafting", "Night", "Game" } -- not Save and Faults: a check must never touch what players own
local mods = {}
for _, n in names do
	local ok, m = pcall(require, boot:FindFirstChild(n))
	if ok then table.insert(mods, { n, m }) else print("LOAD FAIL", n, m) end
end
for _, step in { "init", "start" } do for _, e in mods do if type(e[2]) == "table" and e[2][step] then
	local t0 = os.clock()
	local done, ok, err = false, nil, nil
	task.spawn(function() ok, err = pcall(e[2][step]) done = true end)
	while not done and os.clock() - t0 < 20 do task.wait() end
	if not done then print("STILL RUNNING after 20 s", e[1], step) elseif not ok then print("STEP FAIL", e[1], step, err) end
end end end
for _, m in boot:FindFirstChild("Missions"):GetChildren() do local ok, r = pcall(require, m) if not ok then print("MISSION FAIL", m.Name, r) end end
task.wait(8)
local parts, meshes = 0, 0
for _, d in workspace:GetDescendants() do if d:IsA("MeshPart") then meshes += 1 elseif d:IsA("BasePart") then parts += 1 end end
print("phase", require(boot.State).data.phase, "workspace parts", parts, "meshes", meshes, "faults", faults)
