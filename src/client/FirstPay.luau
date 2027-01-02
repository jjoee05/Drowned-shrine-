--!nonstrict
-- THE FIRST MONEY, seen: coins put down on the cloth one after another, each with its own ring, and taken by our own hand. Owner: day. Numbers: Shared/FirstPay.
-- Net "FirstPay": ({ n, from, at }) he counts them out · ("take") somebody has taken them: they go into the savings jar (client/DayJar), or to us if no jar stands here
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Pay = require(Shared.FirstPay)
local Theme = require("./UI/Theme")
local DayJar = require("./DayJar")
local Haptics = require("./Feel/Haptics")
local V3, CF = Vector3.new, CFrame.new
local First = {}
local up = nil
local function sound(name, at, vol, pitch)
	local A = Theme.audio()
	if A and A.play then pcall(A.play, name, at, { vol = vol, pitch = pitch }) end
end
local function clear()
	if up then up.folder:Destroy() up = nil end
end
local function floorAt(p) -- the cloth under the middle of the place, whatever the map has there
	local map = workspace:FindFirstChild("Area_road")
	if not map then return p end
	local ray = RaycastParams.new()
	ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { map }
	local hit = workspace:Raycast(p + V3(0, 0.6, 0), V3(0, -1.2, 0), ray)
	return if hit then V3(p.X, hit.Position.Y, p.Z) else p
end
function First.begin(m)
	clear()
	local folder = Instance.new("Folder")
	folder.Name = "FirstPay"
	local low = floorAt(m.at.Position)
	up = { folder = folder, t = 0, n = m.n, from = m.from, at = CF(low) * m.at.Rotation, coins = {}, down = 0 }
	for i = 1, m.n do
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Material = "Coin", Enum.PartType.Cylinder, Enum.Material.Metal
		p.Color, p.Reflectance = Color3.fromHex(if i % 3 == 0 then "#dfa05a" else "#f3cd74"), 0.12
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Size = V3(Pay.THICK, Pay.SIZE, Pay.SIZE)
		p.CFrame = CF(0, -300, 0)
		p.Parent = folder
		up.coins[i] = p
	end
	local lamp = Instance.new("Part")
	lamp.Name, lamp.Size, lamp.Transparency = "Glow", V3(0.1, 0.1, 0.1), 1
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, false, false, false
	lamp.CFrame = up.at * CF(0, 0.9, 0.2)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 200, 120), 3.6, 0, false
	l.Parent = lamp
	lamp.Parent = folder
	up.light = l
	folder.Parent = workspace
end
function First.take()
	local w = up
	if not w or w.took then return end
	w.took = 0
	sound("coins", w.at.Position, 0.8, 1)
	Haptics.pulse(0.25, 0.4, 0.16)
	local places = {}
	for i = 1, w.n do places[i] = (w.at * Pay.rest(i, w.n)).Position end
	w.jar = DayJar.gather(places, function(i) if up == w and w.coins[i] then w.coins[i].Transparency = 1 end end)
end
function First.step(dt)
	local w = up
	if not w then return end
	w.t += dt
	if w.took then
		w.took += dt
		w.light.Brightness = math.max(0, w.light.Brightness - dt * 1.5)
		if not w.jar then -- no jar on this counter: into our own hand
			local cam = workspace.CurrentCamera
			local to = cam and (cam.CFrame * CF(0.5, -1.1, -1)).Position or w.at.Position + V3(0, 2, 0)
			for i, p in w.coins do
				local u = math.clamp((w.took - (i - 1) * 0.05) / 0.45, 0, 1)
				p.CFrame = CF((w.at * Pay.rest(i, w.n)).Position:Lerp(to, u * u) + V3(0, 0.7 * u * (1 - u), 0)) * CFrame.Angles(u * 8 + i, 0, u * 5)
				if u >= 1 then p.Transparency = 1 end
			end
		end
		if w.took > 3 then clear() end
		return
	end
	for i, p in w.coins do
		local c = Pay.fly(w.from, w.at, i, w.n, w.t)
		if c then p.CFrame = c * CFrame.Angles(0, 0, math.pi / 2) end
	end
	while w.down < w.n and w.t >= Pay.leaves(w.down + 1, w.n) + Pay.WAY do
		w.down += 1
		local last = w.down == w.n
		sound("coin", w.coins[w.down].Position, if last then 0.9 else 0.55, if last then 1.25 else 0.92 + 0.025 * w.down)
	end
	w.light.Brightness = 0.9 * w.down / w.n
	if w.t > Pay.long(w.n) + Pay.WAIT + 8 then clear() end -- the word that they are taken never came
end
function First.start()
	Net.on("FirstPay", function(m)
		if m == "take" then First.take() elseif type(m) == "table" and typeof(m.at) == "CFrame" and typeof(m.from) == "Vector3" then First.begin(m) end
	end)
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(First.step, math.min(dt, 0.1))
		if not ok then warn("[FirstPay] " .. tostring(e)) pcall(clear) end
	end)
end
return First
