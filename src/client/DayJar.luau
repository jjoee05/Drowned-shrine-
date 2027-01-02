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
	w.way, w.us = Plan.way(best[2], customer.CFrame)
	local ray = RaycastParams.new()
	ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { map }
	local function ground(x, z) -- what stands there on the counter: a cushion is something to fall on, the edge of the counter is not
		local hit = workspace:Raycast((w.way * CF(x, 0.9, z)).Position, V3(0, -1.2, 0), ray)
		return if hit then math.clamp(hit.Position.Y - best[2].Y, 0, 0.6) else 0
	end
	w.under = function()
		w.rise, w.ground = ground(0.8 * Plan.SIZE, 0), {}
		for i = 1, Plan.POUR do w.ground[i] = ground(Plan.rest(i, w.us)) end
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
local lying = nil
function Jar.gather(places, gone): boolean -- the next coins that come in do not come from the customer's hand but lie at these places (client/FirstPay). false: no jar here
	if not up or up.tip then return false end
	lying = { at = places, gone = gone, by = os.clock() + 4 }
	return true
end
local function throw(w, gain, level)
	local n = Plan.count(gain)
	local l = lying
	lying = nil
	if l and os.clock() < l.by then n = #l.at else l = nil end
	for i = 1, n do
		local p = Instance.new("Part")
		p.Shape, p.Material, p.Color, p.Reflectance = Enum.PartType.Cylinder, Enum.Material.Metal, Color3.fromHex(if i % 3 == 0 then "#cf8f4e" else "#e6bd62"), 0.22
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Size = V3(0.025, 0.21, 0.21)
		p.CFrame = CF(0, -300, 0)
		p.Parent = w.folder
		table.insert(w.coins, { p = p, t = -(i - 1) * Plan.EACH, seed = w.seen * 0.37 + i * 3.1, last = i == n, from = l and l.at[i], go = l and function() l.gone(i) end })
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
		if gain < 0 and w.level >= 10 and d.phase ~= "Day" and -gain >= (w.cost or 1e9) * 0.9 then -- it is bought
			for _, c in w.coins do c.p:Destroy() end -- a sale still in the air
			w.coins, w.t = {}, nil
			w.tip = 0
			w.under()
			w.pour = {}
			for i = 1, Plan.POUR do
				local p = Instance.new("Part")
				p.Shape, p.Material, p.Color, p.Reflectance = Enum.PartType.Cylinder, Enum.Material.Metal, Color3.fromHex(if i % 3 == 0 then "#cf8f4e" else "#e6bd62"), 0.22
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
				p.Size = V3(0.025, 0.2, 0.2)
				p.CFrame = CF(0, -300, 0)
				p.Parent = w.folder
				w.pour[i] = p
			end
			sound(w, "teacup", 0.4, 0.8)
		elseif gain > 0 and d.phase ~= "Dawn" then throw(w, gain, level) elseif not w.t then show(w, level) else w.want = level end
	elseif not w.t and not w.tip then show(w, level) end
	w.cost = g and g.cost
	if w.tip then
		w.tip += dt
		local x = w.tip
		show(w, math.ceil(10 * Plan.left(x) - 0.01))
		local body, lid = Plan.over(w.at, w.way, w.us, x, w.rise)
		w.rig.pose.Cap = (body * CF(0, 0.8 * Plan.SIZE, 0)):Inverse() * lid
		w.rig:apply(body)
		for i, p in w.pour do
			local c = Plan.pour(i, x, w.us, w.rise, w.ground[i])
			if c then p.CFrame = w.way * c end
		end
		if x > 0.55 and not w.fell then w.fell = true sound(w, "coin", 0.9, 0.8) sound(w, "coins", 0.9, 0.9) end
		if x > 0.95 and not w.fell2 then w.fell2 = true sound(w, "coins", 0.7, 1.1) end
		w.light.Brightness = 0.9 - 0.3 * math.min(1, x) -- it goes on lying over what has run out
		if x > 9 then -- nobody took us away (a room that is still to be built): it stands up again, empty
			for _, p in w.pour do p:Destroy() end
			w.rig.pose.Cap = nil
			w.rig:apply(w.at)
			w.tip, w.pour, w.fell, w.fell2, w.lift = nil, nil, nil, nil, nil
			show(w, level)
		end
		return
	end
	local cap = 0
	if w.t then
		w.t += dt
		cap = Plan.cap(w.t, w.n)
		local to = (w.at * CF(0, Plan.MOUTH * Plan.SIZE * 0.75, 0)).Position
		local inside = 0
		for i = #w.coins, 1, -1 do
			local c = w.coins[i]
			c.t += dt
			if c.go and c.t > 0 then c.go() c.go = nil end
			if c.t >= Plan.WAY then
				c.p:Destroy()
				table.remove(w.coins, i)
				if c.last or #w.coins % 2 == 0 then sound(w, "coin", 0.3, 0.95 + 0.25 * math.random()) end
			elseif c.t > 0 then c.p.CFrame = Plan.fly(c.from or w.from, to, c.t / Plan.WAY, c.seed) end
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
function Jar.lid(): Vector3? return if up and up.level >= 10 and not up.tip and not up.t then (up.at * CF(0, 0.845 * Plan.SIZE, 0)).Position else nil end -- where a moth may sit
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
