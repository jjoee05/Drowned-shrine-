--!nonstrict
-- A FAIR DAY, on this screen: poles, ropes, flags and paper lanterns over the pitch, from dawn to closing, and all of it moves. Owner: day. Where everything hangs: Shared/DayFair. Started by client/Hud.
-- The road and the Lane only (stage 1 and 2: the pitch is out of doors). Looks only: nothing collides or decides.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Fair = require(Shared.DayFair)
local Rig = require(Shared.Rig)
local ClientState = require("./ClientState")
local Controls = require("./Controls")
local V3, CF = Vector3.new, CFrame.new
local Day = {}
local up = nil
local OPEN = { Dawn = true, Day = true, Closing = true }
local function take()
	if not up then return end
	up.folder:Destroy()
	up = nil
end
local WHITE = { "#efe6d6", "#e6cfc4", "#f3ede2", "#d9b0a8" } -- a wedding: the same ropes, the good linen
local function pitch() -- the middle of whatever we sell from, on the ground; front = -Z
	local d = ClientState.data
	for _, n in if (d.stage or 1) == 1 then { "Area_road3", "Area_road2", "Area_road" } elseif d.stage == 2 then { "Shop2" } else {} do
		local map = workspace:FindFirstChild(n)
		if not map then continue end
		local l = map:FindFirstChild("Markers")
		local m = l and l:FindFirstChild("Cart")
		if m then
			local f = m.CFrame.LookVector * V3(1, 0, 1)
			return map, CFrame.lookAt(m.Position, m.Position + f) * CF(if n == "Area_road3" then 3 else 1.6, 0, 0)
		end
		local cloth = map:FindFirstChild("canvas", true)
		if cloth then return map, CF(cloth.Position.X, 0, cloth.Position.Z) end
	end
	local lane = (d.stage or 1) >= 3 and workspace:FindFirstChild("Street") -- a real shop: across the Lane before its door, where our cart used to stand
	if lane then return lane, CF(-5.8, 0, -4.6) end
	return nil
end
local function put()
	local map, F = pitch()
	if not map then return end
	local few = Controls.device == "touch"
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local not_ = {}
	for _, n in { "Actors", "ActorRigs" } do local f = workspace:FindFirstChild(n) if f then table.insert(not_, f) end end
	rp.FilterDescendantsInstances = not_
	local plan = Fair.plan(function(x, z)
		local p = (F * CF(x, 0, z)).Position
		local ok, hit = pcall(workspace.Raycast, workspace, p + V3(0, 3, 0), V3(0, -7, 0), rp)
		return if ok and hit then hit.Position.Y - F.Y else 0
	end, few)
	local w = { map = map, F = F, plan = plan, things = {}, bits = {}, parts = {}, cfs = {}, folder = Instance.new("Folder"), t = 0, wait = 0 }
	w.folder.Name = "DayFair"
	local meshes = RS:FindFirstChild("Meshes")
	local function model(name, size, color)
		local l = {}
		local d = Rig.def(name)
		for _, pc in d and d.pieces or {} do
			local ok, p = pcall(Rig.makePart, name, pc, Color3.fromHex(color or pc.color), size, meshes)
			if ok and p then
				p.CanCollide, p.CanQuery, p.CanTouch, p.Anchored = false, false, false, true
				p.Parent = w.folder
				table.insert(l, { p, CF(V3(pc.pos[1], pc.pos[2], pc.pos[3]) * size) })
			end
		end
		return l
	end
	for _, c in plan.poles do for _, q in model("day_fairpole", 1) do q[1].CFrame = F * c * q[2] end end
	local white = ClientState.data.dayKind == "wedding"
	for _, q in plan.things do
		for _, m in model(q.model, q.size, if white and q.color then WHITE[(q.seed or 0) % #WHITE + 1] else q.color) do
			table.insert(w.things, { q, m[2] })
			table.insert(w.parts, m[1])
			if m[1].Material == Enum.Material.Neon then
				m[1].CastShadow = false
				if q.light and m[1].Name == "paper_d" then
					local l = Instance.new("PointLight")
					l.Color, l.Brightness, l.Range, l.Shadows = Color3.fromRGB(255, 169, 92), 1.1, 12, false
					l.Parent = m[1]
				end
			end
		end
	end
	local n = if few then 7 else 14
	w.n = n
	for i in plan.ropes do
		for k = 1, n do
			local p = Instance.new("Part")
			p.Shape, p.Material, p.Color = Enum.PartType.Cylinder, Enum.Material.Fabric, Color3.fromHex("#6b5a44")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size = V3(1, 0.05, 0.05)
			p.Parent = w.folder
			table.insert(w.bits, { i, k, p })
			table.insert(w.parts, p)
		end
	end
	w.folder.Parent = workspace
	up = w
end
local function step(dt)
	local w = up
	if not w then return end
	if w.map.Parent == nil then return take() end
	w.t += dt
	w.wait += dt
	local far = (workspace.CurrentCamera.CFrame.Position - w.F.Position).Magnitude
	if w.wait < (if far > 90 then 0.5 elseif Controls.device == "touch" or far > 45 then 1 / 24 else 1 / 45) and w.done then return end
	w.wait, w.done = 0, true
	local t, F, cfs = w.t, w.F, w.cfs
	local at = {}
	for i, q in w.things do
		local c = at[q[1]]
		if not c then
			c = F * Fair.hang(w.plan, q[1], t)
			at[q[1]] = c
		end
		cfs[i] = c * q[2]
	end
	local o = #w.things
	local bits = {}
	for j, q in w.bits do
		bits[q[1]] = bits[q[1]] or Fair.bits(w.plan.ropes[q[1]], t, w.n)
		local b = bits[q[1]][q[2]]
		local d = b[2] - b[1]
		if not q[4] then q[4] = true q[3].Size = V3(d.Magnitude + 0.04, 0.05, 0.05) end
		cfs[o + j] = F * CFrame.lookAt((b[1] + b[2]) / 2, b[2]) * CFrame.Angles(0, math.pi / 2, 0)
	end
	workspace:BulkMoveTo(w.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function Day.isUp() return up ~= nil end
function Day.start()
	require("./DaySnow").start()
	require("./DayToss").start() -- the coin a happy customer flips you
	require("./DayRockets").start() -- one for every wand sold, when the shop has shut
	require("./DayLanterns").start() -- the ones we paid for, over the Lane
	local look = 0
	RunService:BindToRenderStep("DayFair", Enum.RenderPriority.Camera.Value + 10, function(dt)
		look -= dt
		if look <= 0 then
			look = 1
			local d = ClientState.data
			local want = (d.dayKind == "rush" or d.dayKind == "wedding" or d.dayKind == "opening") and OPEN[d.phase] == true and not d.mission
			if not want then take() elseif not up then
				local ok, e = pcall(put)
				if not ok then warn("[DayFair] " .. tostring(e)) look = 1e9 end
			end
		end
		local ok, e = pcall(step, math.min(dt, 0.1))
		if not ok then warn("[DayFair] " .. tostring(e)) take() look = 1e9 end
	end)
end
return Day
