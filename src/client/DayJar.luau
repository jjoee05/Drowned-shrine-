--!nonstrict
-- THE SAVINGS JAR, on this screen: it stands on our counter, every sale throws its coins into it, and when there is enough it glows. Owner: day. Numbers: Shared/DayJar, what we save for: Shared/DayGoal. Started by client/Hud.
-- Where: on the spot of the open wand box beside the cushion, else of the little pile of coins (that thing is not shown while the jar stands there). No such spot, no jar.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Plan = require(Shared.DayJar)
local DayGoal = require(Shared.DayGoal)
local Rig = require(Shared.Rig)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Jar = {}
local up = nil
local OPEN = { Dawn = true, Day = true, Closing = true }
local SPOT = { "wandbox_open", "coin_pile" }
local function take()
	local w = up
	if not w then return end
	up = nil
	for _, q in w.hidden do if q[1].Parent then q[1].Transparency = q[2] end end
	w.folder:Destroy()
end
local function mapOf()
	local d = ClientState.data
	for _, n in if (d.stage or 1) == 1 then { "Area_road3", "Area_road2", "Area_road" } else { "Shop" .. d.stage } do
		local map = workspace:FindFirstChild(n)
		local l = map and map:FindFirstChild("Markers")
		local c = l and l:FindFirstChild("Customer")
		if c then return map, c end
	end
	return nil
end
local function put(map, customer)
	local best = nil
	for _, name in SPOT do
		local near = 9
		for _, m in map:GetDescendants() do
			if m:IsA("Model") and string.find(m.Name, name, 1, true) then
				local low, mid, n = 1e9, V3(0, 0, 0), 0
				for _, p in m:GetChildren() do if p:IsA("BasePart") then low, mid, n = math.min(low, p.Position.Y - math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2), mid + p.Position, n + 1 end end
				local at = n > 0 and mid / n
				if at and (at - customer.Position).Magnitude < near then near, best = (at - customer.Position).Magnitude, { m, V3(at.X, low, at.Z) } end
			end
		end
		if best then break end
	end
	if not best then return nil end
	local folder = Instance.new("Folder")
	folder.Name = "DayJar"
	local rig = Rig.new("day_jar", { scale = Plan.SIZE }, folder, RS:FindFirstChild("Meshes"))
	if not rig then folder:Destroy() return nil end
	local w = { map = map, folder = folder, rig = rig, hidden = {}, coins = {}, tiers = {}, level = -1, seen = ClientState.data.coins or 0, from = customer.Position + V3(0, 3.6, 0) }
	for _, p in best[1]:GetChildren() do if p:IsA("BasePart") then table.insert(w.hidden, { p, p.Transparency }) p.Transparency = 1 end end
	local to = customer.Position - best[2]
	w.at = CF(best[2]) * A(0, math.atan2(-to.X, -to.Z) + math.pi + 0.25, 0) -- the tag hangs towards us
	for _, p in rig.model:GetDescendants() do
		if p:IsA("BasePart") then
			local n = string.match(p.Name, "^tier_(%d)$")
			if n then w.tiers[tonumber(n)] = p end
		end
	end
	local p = Instance.new("Part")
	p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = V3(0.1, 0.1, 0.1), 1, true, false, false, false, false
	p.CFrame = w.at * CF(0, 0.55, 0)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 196, 110), 4.5, 0, false
	l.Parent = p
	p.Parent = folder
	w.light = l
	rig:apply(w.at)
	folder.Parent = workspace
	return w
end
local function sound(w, name, vol, pitch) local A_ = Theme.audio() if A_ and A_.play then pcall(A_.play, name, w.at.Position, { vol = vol, pitch = pitch }) end end
local function show(w, level)
	if w.level == level then return end
	w.level = level
	for i, p in w.tiers do p.Transparency = if i < level then 0 else 1 end
end
local function throw(w, gain, level)
	local n = Plan.count(gain)
	for i = 1, n do
		local p = Instance.new("Part")
		p.Shape, p.Material, p.Color, p.Reflectance = Enum.PartType.Cylinder, Enum.Material.Metal, Color3.fromHex(if i % 3 == 0 then "#a9743a" else "#c39a4b"), 0.12
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Size = V3(0.025, 0.21, 0.21)
		p.CFrame = CF(0, -300, 0)
		p.Parent = w.folder
		table.insert(w.coins, { p = p, t = -(i - 1) * Plan.EACH, seed = w.seen * 0.37 + i * 3.1, last = i == n })
	end
	w.t, w.n, w.want, w.old = 0, n, level, math.max(0, w.level)
end
local function step(dt)
	local w = up
	if not w then return end
	if w.map.Parent == nil then return take() end
	local d = ClientState.data
	local g = DayGoal.next(d)
	local coins = d.coins or 0
	local level = Plan.level(coins, g)
	if coins ~= w.seen then
		local gain = coins - w.seen
		w.seen = coins
		if gain > 0 and d.phase ~= "Dawn" then throw(w, gain, level) elseif not w.t then show(w, level) else w.want = level end
	elseif not w.t then show(w, level) end
	local cap = 0
	if w.t then
		w.t += dt
		cap = Plan.cap(w.t, w.n)
		local to = (w.at * CF(0, Plan.MOUTH * Plan.SIZE * 0.75, 0)).Position
		local inside = 0
		for i = #w.coins, 1, -1 do
			local c = w.coins[i]
			c.t += dt
			if c.t >= Plan.WAY then
				c.p:Destroy()
				table.remove(w.coins, i)
				if c.last or #w.coins % 2 == 0 then sound(w, "coin", 0.3, 0.95 + 0.25 * math.random()) end
			elseif c.t > 0 then c.p.CFrame = Plan.fly(w.from, to, c.t / Plan.WAY, c.seed) end
		end
		inside = w.n - #w.coins
		if inside > 0 then show(w, math.floor(w.old + (w.want - w.old) * inside / w.n + 0.5)) end
		if #w.coins == 0 and cap <= 0 then
			w.t = nil
			show(w, w.want)
			if w.want >= 10 and w.old < 10 then sound(w, "reveal_good", 0.5, 1.1) w.full = 0 end
		end
	end
	local enough = g ~= nil and level >= 10 and not w.t
	w.k = (w.k or 0) + ((if enough then 1 else 0) - (w.k or 0)) * math.min(1, dt * 3)
	local now = os.clock()
	w.light.Brightness = w.k * (0.85 + 0.15 * math.sin(now * 2.3))
	local lift = math.max(cap, 0) -- the cloth is pushed up on one side, and drops again
	if lift ~= w.lift then
		w.lift = lift
		w.rig.pose.Cap = CF(0, 0.05 * lift, -0.12 * lift) * A(-0.9 * lift, 0, 0)
		w.rig:apply(w.at)
	end
end
function Jar.where(): Vector3? return up and up.at.Position or nil end
function Jar.level(): number? return up and up.level or nil end
function Jar.start()
	local look = 0
	RunService:BindToRenderStep("DayJar", Enum.RenderPriority.Camera.Value + 6, function(dt)
		look -= dt
		if look <= 0 then
			look = 1
			local d = ClientState.data
			local map, customer = nil, nil
			if OPEN[d.phase] and not d.mission then map, customer = mapOf() end
			if up and up.map ~= map then take() end
			if map and not up and map ~= Jar.none then
				local ok, w = pcall(put, map, customer)
				if ok and w then up = w else Jar.none = map if not ok then warn("[DayJar] " .. tostring(w)) end end
			end
		end
		local ok, e = pcall(step, math.min(dt, 0.1))
		if not ok then warn("[DayJar] " .. tostring(e)) pcall(take) look = 1e9 end
	end)
end
return Jar
