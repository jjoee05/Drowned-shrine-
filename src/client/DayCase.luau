--!nonstrict
-- THE COLLECTOR'S CASE, on this screen: he sets it on our counter, it opens, our wand goes in beside those he had before. Owner: day. How it moves: Shared/DayCase. When: State.case = { n, at (server time), cf (where he stands), wands = { { model, colors, r } } } (server/DayCoach), ours first.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Plan = require(Shared.DayCase)
local Rig = require(Shared.Rig)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Actors = require("./ActorRenderer")
require("./Anim/day_case").plan = Plan.hands -- his hands and the case go by the same numbers
local Case = {}
local live = nil
local GLOW = { "#ffc890", "#ffc890", "#cfe0b0", "#a9c8ff", "#d7b0ff", "#ffd27a", "#ffe9b8" }
local function stop()
	local w = live
	live = nil
	if not w then return end
	for _, q in w.moved do if q[1].Parent then q[1].CFrame = q[2] end end
	w.folder:Destroy()
end
local function start(q)
	stop()
	local folder = Instance.new("Folder")
	folder.Name = "DayCase"
	local meshes = RS:FindFirstChild("Meshes")
	local rig = Rig.new("day_case", {}, folder, meshes)
	if not rig then return folder:Destroy() end
	local over = q.cf * CF(0, 6, -Plan.FAR)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local not_ = { folder }
	for _, n in { "Actors", "ActorRigs" } do local f = workspace:FindFirstChild(n) if f then table.insert(not_, f) end end
	for _, p in game:GetService("Players"):GetPlayers() do if p.Character then table.insert(not_, p.Character) end end
	rp.FilterDescendantsInstances = not_
	local ok, hit = pcall(workspace.Raycast, workspace, over.Position, V3(0, -4, 0), rp)
	local y = if ok and hit then hit.Position.Y else q.cf.Y + 3.95
	local w = { q = q, rig = rig, folder = folder, wands = {}, moved = {}, base = CF(over.X, math.clamp(y, q.cf.Y + 2.4, q.cf.Y + 4.6), over.Z) * q.cf.Rotation * A(0, math.pi, 0) } -- its +Z is our side
	for _, n in { "Area_road3", "Area_road2", "Area_road", "Shop2", "Shop3", "Shop4", "Shop5", "Shop6" } do
		local map = workspace:FindFirstChild(n)
		for _, d in map and map:GetDescendants() or {} do
			if d:IsA("BasePart") and d.Parent and string.find(d.Parent.Name, "quill", 1, true) and Plan.inWay(w.base:PointToObjectSpace(d.Position)) then table.insert(w.moved, { d, d.CFrame }) end
		end
	end
	if q.actor and q.actor.Parent then q.actor:SetAttribute("CaseAt", (q.cf * CF(0, 0, -Plan.STEP)):PointToObjectSpace(w.base.Position)) end
	for i, x in q.wands do
		local r = Plan.SLOTS[i] and Rig.new(x.model, { scale = 0.52, colors = x.colors }, folder, meshes)
		if r then w.wands[i] = r end
	end
	local p = Instance.new("Part")
	p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = V3(0.1, 0.1, 0.1), 1, true, false, false, false, false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex(GLOW[math.clamp(q.r or 3, 1, 7)]), 5, 0, false
	l.Parent = p
	p.Parent = folder
	w.lamp, w.light = p, l
	folder.Parent = workspace
	live = w
end
local function sound(w, name, vol, pitch) local A_ = Theme.audio() if A_ and A_.play then pcall(A_.play, name, w.base.Position, { vol = vol, pitch = pitch }) end end
local function step()
	local w = live
	if not w then return end
	local t = workspace:GetServerTimeNow() - w.q.at
	if t > Plan.LONG then return stop() end
	local q = Plan.at(math.max(0, t))
	local at = w.base * Plan.where(q)
	local aside = w.base.LookVector * -Plan.aside(t)
	if aside ~= w.aside then
		w.aside = aside
		for _, m in w.moved do m[1].CFrame = m[2] + aside end
	end
	if q.see < 0.5 then at = CF(0, -300, 0) end
	w.rig.pose.Lid = A(-2.1 * q.lid, 0, 0)
	w.rig:apply(at)
	local his = w.q.actor and w.q.actor.Parent and Actors.rigOf(w.q.actor)
	local hand = his and his:boneCF("HandR")
	for i, r in w.wands do
		if i == 1 and t < Plan.TAKEN then r:apply(CF(0, -300, 0)) else r:apply(at * Plan.wand(i, q, hand and at:PointToObjectSpace(hand * V3(0, -0.12, 0)))) end
	end
	w.lamp.CFrame = at * CF(0, 0.9, 0.2)
	w.light.Brightness = (0.8 + 0.12 * (w.q.r or 3)) * q.glow
	local n = 0
	for i, s in { 0.60, 1.05, Plan.LAID, 6.72 } do if t >= s then n = i end end
	if n ~= (w.heard or 0) then
		w.heard = n
		if n == 1 then sound(w, "box_close", 0.45, 0.7) elseif n == 2 then sound(w, "box_open", 0.7, 0.9) elseif n == 3 then sound(w, "sparkle", 0.25 + 0.08 * (w.q.r or 3), 0.9) elseif n == 4 then sound(w, "box_close", 0.7, 0.95) end
	end
end
function Case.isOut() return live ~= nil end
function Case.start()
	local function take(q)
		if type(q) ~= "table" then stop() elseif not live or live.q.n ~= q.n then
			local ok, e = pcall(start, q)
			if not ok then warn("[DayCase] " .. tostring(e)) stop() end
		end
	end
	ClientState.changed:Connect(function(patch) if patch.case ~= nil then take(patch.case) end if patch.phase == "Night" then stop() end end)
	RunService:BindToRenderStep("DayCase", Enum.RenderPriority.Camera.Value + 7, function()
		local ok, e = pcall(step)
		if not ok then warn("[DayCase] " .. tostring(e)) stop() end
	end)
end
return Case
