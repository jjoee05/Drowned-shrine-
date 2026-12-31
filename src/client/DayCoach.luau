--!nonstrict
-- THE COLLECTOR'S COACH, on this screen: it comes out of the fog with its lamps lit, a dark horse before it and nobody on the box; it waits; it goes. Owner: day. Where it is: Shared/DayCoach. When: State.coach (server/DayCoach).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Plan = require(Shared.DayCoach)
local Ride = require(Shared.DayRide)
local Rig = require(Shared.Rig)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Coach = {}
local live = nil
local WHEEL = { WFR = 1.26, WFL = 1.26, WBR = 1.70, WBL = 1.70 }
local function stop()
	local w = live
	if not w then return end
	live = nil
	if w.horse then pcall(w.horse.rig.destroy, w.horse.rig) end
	w.folder:Destroy()
end
local function start(q)
	stop()
	local folder = Instance.new("Folder")
	folder.Name = "DayCoach"
	local rig = Rig.new("day_coach", {}, folder, RS:FindFirstChild("Meshes"))
	if not rig then return folder:Destroy() end
	local customer = nil
	local d = ClientState.data
	for _, n in if (d.stage or 1) == 1 then { "Area_road3", "Area_road2", "Area_road" } else { "Shop" .. d.stage } do
		local map = workspace:FindFirstChild(n)
		local l = map and map:FindFirstChild("Markers")
		customer = customer or l and l:FindFirstChild("Customer")
	end
	if not customer then return folder:Destroy() end
	local w = { q = q, rig = rig, folder = folder, way = Plan.way(q.points, customer.Position), lamps = {}, straps = {}, clop = 0 }
	for i, z in { 1.62, -1.62, 0 } do
		local p = Instance.new("Part")
		p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = V3(0.1, 0.1, 0.1), 1, true, false, false, false, false
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = Color3.fromRGB(255, 174, 96), if i < 3 then 1.7 else 0, if i < 3 then 16 else 9, i == 1
		l.Parent = p
		p.Parent = folder
		w.lamps[i] = { p, if i < 3 then CF(2.45, 4.8, z * 1.17) else CF(-0.18, 4, 2.0), l }
	end
	folder.Parent = workspace
	w.horse = require("./DayHorse").new(folder, Ride.DARK)
	live = w
end
local function step(dt)
	local w = live
	if not w then return end
	local q = w.q
	local now = workspace:GetServerTimeNow()
	local t = math.max(0, now - q.come) -- a client's clock can run a hair behind the server's: never a time before he set off (old PM, version 45)
	local away = q.go and now >= q.go
	if away and now > q.go + Plan.AWAY then return stop() end
	local f = if away then Plan.leave(w.way, now - q.go) else Plan.at(w.way, t)
	local cf = f.coach
	if cf.X ~= cf.X or cf.LookVector.X ~= cf.LookVector.X or f.horse.X ~= f.horse.X then -- it never may; if it does, he simply has no coach today, and the log says which road it was
		local l = {}
		for _, p in q.points do table.insert(l, tostring(p)) end
		warn(`[DayCoach] no direction at {t} s, road: {table.concat(l, " | ")}`)
		return stop()
	end
	if not away then -- the springs feel him
		if t > Plan.STOP + 1.2 then cf *= A(Plan.sink(t - Plan.STOP - 1.2), 0, 0) end
		if q.board and now > q.board + 1.2 then cf *= A(Plan.sink(now - q.board - 1.2), 0, 0) end
	end
	local pose = w.rig.pose
	for b, r in WHEEL do pose[b] = A(0, 0, -f.roll / r) end
	local open = Plan.door(t, q.board and q.board - q.come, q.go and q.go - q.come)
	pose.Door = A(0, -1.75 * open, 0)
	-- what stands still is not moved: most of the time it only waits
	local rest = f.speed == 0 and w.was and w.open == open and (w.was.Position - cf.Position).Magnitude < 0.001 and w.was.UpVector:Dot(cf.UpVector) > 0.9999995
	if not rest then
		w.was, w.open = cf, open
		w.rig:apply(cf)
		w.lamps[3][3].Brightness = 2.2 * open
		for _, l in w.lamps do l[1].CFrame = cf * l[2] end
	end
	if w.horse then
		w.owed = (w.owed or 0) + dt
		w.turn = (w.turn or 0) + 1
		local far = (workspace.CurrentCamera.CFrame.Position - f.horse.Position).Magnitude
		local every = if f.speed == 0 then (if far > 45 then 4 else 2) elseif far > 45 then 2 else 1 -- it breathes and flicks an ear: that does not need every frame
		if w.turn % every ~= 0 then return end
		w.horse.step(f.horse, f.speed, w.owed)
		w.owed = 0
		if rest then return end
		for i, s in Ride.shafts(cf, f.horse, V3(2.95, 5.0, 0.35)) do
			local p = w.straps[i]
			if not p then
				p = Instance.new("Part")
				p.Shape, p.Material, p.Color = Enum.PartType.Cylinder, (Enum.Material :: any)[s.mat], Color3.fromHex("#120d0b")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Parent = w.folder
				w.straps[i] = p
			end
			p.Size, p.CFrame = s.size, s.cf
		end
		if f.speed > 1 then -- four beats to a stride
			w.clop += f.speed * dt
			if w.clop > 1.45 then
				w.clop = 0
				local far = (workspace.CurrentCamera.CFrame.Position - f.horse.Position).Magnitude
				if far < 70 then local A_ = Theme.audio() if A_ and A_.play then pcall(A_.play, "step_stone", f.horse.Position, { vol = 0.55, pitch = 0.62 + 0.08 * math.random() }) end end
			end
		end
	end
end
function Coach.isHere() return live ~= nil end
function Coach.start()
	local function take(q)
		if type(q) ~= "table" then stop() elseif live and live.q.n == q.n then live.q = q else
			local ok, e = pcall(start, q)
			if not ok then warn("[DayCoach] " .. tostring(e)) stop() end
		end
	end
	if ClientState.data.coach then take(ClientState.data.coach) end
	ClientState.changed:Connect(function(patch)
		if patch.coach ~= nil then take(patch.coach) end
		if patch.phase == "Night" or patch.phase == "Dawn" then stop() end
	end)
	RunService:BindToRenderStep("DayCoach", Enum.RenderPriority.Camera.Value + 8, function(dt)
		local ok, e = pcall(step, math.min(dt, 0.1))
		if not ok then warn("[DayCoach] " .. tostring(e)) stop() end
	end)
end
return Coach
