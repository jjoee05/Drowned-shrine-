--!nonstrict
-- Keeps the picture at sixty (Shared/SpeedPlan has the numbers and says why it stood at 45). Watches the frame time everywhere, not only in the lane, and gives back what is missed least: lamps that throw shadows, shadows of
-- people far off, fingers nobody can see. Started by client/ActorRenderer. Owner: characters.
--   Speed.now → { lamps, folk, fine, puffs }     Lighting attributes: ShadowLamps (LaneLight, Windows), SpeedLevel, Fps     Lighting attribute ShowSpeed = true → the numbers in a corner
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("SpeedPlan"))
local Speed = { now = Plan.levels[0], level = 0 }
local watch
local maps = {} -- [map] = { { l = light, at = Vector3 } } : lamps of a map that were meant to throw a shadow
local function mine(m: Instance) return string.match(m.Name, "^Area_") ~= nil end -- the lane and the rooms have keepers of their own (LaneLight, Windows), who read ShadowLamps
local function gather(m)
	local list = {}
	for _, d in m:GetDescendants() do
		if d:IsA("Light") and d.Shadows and d.Parent and d.Parent:IsA("BasePart") then table.insert(list, { l = d, at = d.Parent.Position }) end
	end
	maps[m] = list
end
local function lamps()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local at, n = cam.CFrame.Position + cam.CFrame.LookVector * 6, 0 -- those before you count for more than those behind
	local all = {}
	for m, list in maps do for _, q in list do if q.l.Parent then table.insert(all, q) end end end
	for _, q in all do q.d = (q.at - at).Magnitude - (if q.l.Shadows then 3 else 0) end -- the one that has it keeps it, unless another is clearly nearer
	table.sort(all, function(a, b) return a.d < b.d end)
	for _, q in all do
		local want = n < Speed.now.lamps and q.d < (q.l.Range or 20) + 30
		if want then n += 1 end
		if q.l.Shadows ~= want then q.l.Shadows = want end
	end
end
local function set()
	Speed.level, Speed.now = watch.level, Plan.levels[watch.level]
	Lighting:SetAttribute("ShadowLamps", Speed.now.lamps)
	Lighting:SetAttribute("SpeedLevel", watch.level)
	lamps()
end
local label
local function show()
	local on = Lighting:GetAttribute("ShowSpeed") == true
	if not on then
		if label then label.Parent:Destroy() end
		label = nil
		return
	end
	if not label then
		local g = Instance.new("ScreenGui")
		g.Name, g.ResetOnSpawn, g.DisplayOrder = "Speed", false, 90
		label = Instance.new("TextLabel")
		label.Size, label.Position, label.BackgroundTransparency, label.TextColor3 = UDim2.fromOffset(420, 40), UDim2.new(0, 12, 0, 60), 0.4, Color3.fromRGB(240, 226, 196)
		label.BackgroundColor3, label.TextXAlignment, label.TextSize, label.Font = Color3.new(0, 0, 0), Enum.TextXAlignment.Left, 15, Enum.Font.Code
		label.Parent = g
		g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	end
	local more = ""
	pcall(function()
		local S = game:GetService("Stats") :: any
		more = string.format(" | draw %d calls %.2fM | shadow %d calls %.2fM", S.SceneDrawcallCount, S.SceneTriangleCount / 1e6, S.ShadowsDrawcallCount, S.ShadowsTriangleCount / 1e6)
	end)
	label.Size = UDim2.fromOffset(if more == "" then 200 else 560, 26)
	label.Text = string.format(" %d fps, step %d of %d%s", math.floor(1 / (watch.avg or 1 / 60) + 0.5), watch.level, Plan.LAST, more)
end
function Speed.start()
	if watch then return end
	local touch = UserInputService.TouchEnabled and not GuiService:IsTenFootInterface()
	watch = Plan.new(if touch then 2 else 0) -- a phone begins modestly and is given more when it runs smoothly
	set()
	local due = {}
	local function came(m)
		if m:IsA("Folder") or m:IsA("Model") then
			if mine(m) then due[m] = os.clock() + 1 end
			if mine(m) or string.match(m.Name, "^Shop") or m.Name == "Street" then Plan.rest(watch, 6) end
		end
	end
	workspace.ChildAdded:Connect(came)
	workspace.ChildRemoved:Connect(function(m) maps[m], due[m] = nil, nil end)
	for _, m in workspace:GetChildren() do came(m) end
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		if Plan.feed(watch, dt) then set() end
		t += dt
		if t < 0.5 then return end
		t = 0
		for m, at in due do if os.clock() > at then due[m] = nil gather(m) end end
		lamps()
		Lighting:SetAttribute("Fps", math.floor(1 / (watch.avg or 1 / 60) + 0.5))
		show()
	end)
end
return Speed
