--!nonstrict
-- A WEDDING, seen: a few petals come down over the pitch all day (somebody up at a window has a basket), and when the two match, all of it at once. Owner: day. Real little leaves that tumble, no picture.
-- When: State.dayKind = "wedding". The shower: whoever has the attribute Petals (server/Customers, the second of the pair).
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ClientState = require("./ClientState")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Petals = { OPEN = { Dawn = true, Day = true, Closing = true }, FEW = 16, MANY = 90 }
local COLORS = { "#f3e6da", "#ecd3cb", "#e2b7b0", "#f6efe6", "#d99c9c" }
local list, folder, spare, look, rate, over = {}, nil, {}, 0, 0, nil
local function leaf()
	local p = table.remove(spare)
	if p then return p end
	p = Instance.new("Part")
	p.Name, p.Size, p.Material = "petal", V3(0.09 + 0.04 * math.random(), 0.014, 0.14 + 0.06 * math.random()), Enum.Material.Fabric
	local m = Instance.new("SpecialMesh") -- an oval, not a scrap of paper
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	p.Color = Color3.fromHex(COLORS[math.random(#COLORS)])
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end
local function drop(at: Vector3, wide: number, high: number)
	local a, r = math.random() * 6.28, wide * math.sqrt(math.random())
	table.insert(list, { p = leaf(), at = at + V3(math.cos(a) * r, high * (0.7 + 0.5 * math.random()), math.sin(a) * r), floor = at.Y + 0.03, s = math.random() * 9, t = 0, v = 0.9 + 0.5 * math.random(), lie = nil })
end
local function place() -- where the customers stand
	local d = ClientState.data
	for _, n in if (d.stage or 1) == 1 then { "Area_road3", "Area_road2", "Area_road" } else { "Shop" .. d.stage } do
		local m = workspace:FindFirstChild(n)
		local l = m and m:FindFirstChild("Markers")
		local c = l and l:FindFirstChild("Customer")
		if c then return if d.stage >= 3 then V3(-5, 0, -13) else c.Position end -- before the door of a real shop
	end
	return nil
end
local showers = setmetatable({}, { __mode = "k" })
function Petals.step(dt)
	local d = ClientState.data
	local on = d.dayKind == "wedding" and Petals.OPEN[d.phase] == true and not d.mission
	look -= dt
	if look <= 0 then
		look = 0.4
		over = on and place() or nil
		if on and not folder then folder = Instance.new("Folder") folder.Name = "DayPetals" folder.Parent = workspace end
		local f = on and workspace:FindFirstChild("Actors")
		for _, a in f and f:GetChildren() or {} do
			if a:GetAttribute("Petals") and not showers[a] then
				showers[a] = true
				local few = UserInputService.TouchEnabled
				for i = 1, if few then Petals.MANY // 2 else Petals.MANY do task.delay(i * 0.035, function() if folder and a.Parent then drop(a.Position + V3(0, 0, 0), 3.2, 8.5) end end) end
			end
		end
	end
	if not folder then return end
	if over and #list < Petals.FEW then
		rate += dt
		if rate > 0.9 then rate = 0 drop(over, 11, 11) end
	end
	for i = #list, 1, -1 do
		local q = list[i]
		q.t += dt
		local done = false
		if q.lie then
			q.lie += dt
			done = q.lie > 14 or not on and q.lie > 1
		else -- it does not fall, it slides from side to side on its own flat
			local w = q.t * 1.9 + q.s
			q.at += V3(math.sin(w) * 0.75, -q.v * (0.55 + 0.45 * math.abs(math.cos(w))), math.cos(w * 0.7 + q.s) * 0.55) * dt
			if q.at.Y <= q.floor then q.at = V3(q.at.X, q.floor, q.at.Z) q.lie = 0 end
			q.p.CFrame = CF(q.at) * A(if q.lie then 0 else 0.7 * math.cos(w), q.s + q.t * 0.6, if q.lie then 0.06 else 0.6 * math.sin(w))
		end
		if done or not q.p.Parent then
			table.remove(list, i)
			if q.p.Parent then q.p.CFrame = CF(0, -300, 0) table.insert(spare, q.p) end
		end
	end
	if not on and #list == 0 then folder:Destroy() folder = nil table.clear(spare) end
end
function Petals.count(): number return #list end
function Petals.start()
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(Petals.step, math.min(dt, 0.1))
		if not ok then warn("[DayPetals] " .. tostring(e)) look = 1e9 end
	end)
end
return Petals
