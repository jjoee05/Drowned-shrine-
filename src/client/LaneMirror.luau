--!nonstrict
-- REAL THINGS STANDING IN THE WATER. Owner: bench. Jamie, 28 Dec 16:47: "actual objects should be reflecting off the puddles".
-- Roblox has no mirrors. But a mirror is only a second world behind the glass, so that is what this builds: every wall, lamp and lit window of the lane once more, upside down under the road, on this
-- player's machine only. The puddles are holes in the road (world/lib/lane_road), with water over them; what you see through the water is the street itself, at the right place from every angle.
-- A part cannot be turned inside out, so each copy is mirrored top to bottom and also left to right about its own middle: exact for every box, wedge, post and lamp, and unseen on the rest.
--   LaneMirror.flip(cf) → the mirrored place     LaneMirror.count = how many parts hang down there     LaneMirror.on(false) takes it all away (a dark puddle stays)
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local V3, CF = Vector3.new, CFrame.new
local LaneMirror = { count = 0 }
local MIDDLE, REACH = V3(6, 0, -18), 74 -- where the puddles are, and how far round them things are worth copying
local MOST = { phone = 900, full = 1900 }
local LEVEL = -0.07 -- the water
local folder, beds, water, lamps = nil, {}, {}, {}
local queue, small, wanted = {}, false, true
local copies, slow, calm, cuts = {}, 0, 0, 0 -- what hangs down there, most important first; seconds spent below a good frame rate; how often it has been thinned
local people, watch = {}, 1 -- [a person drawn by ActorRenderer] = { from = parts, to = their copies }
function LaneMirror.flip(cf: CFrame): CFrame
	local p, x, y, z = cf.Position, cf.XVector, cf.YVector, cf.ZVector
	return CFrame.fromMatrix(V3(p.X, 2 * LEVEL - p.Y, p.Z), V3(-x.X, x.Y, -x.Z), V3(y.X, -y.Y, y.Z), V3(z.X, -z.Y, z.Z))
end
local function worth(p: BasePart): number? -- how much it would be missed: size against distance. nil = never seen in a puddle
	if p.Transparency > 0.85 or p.Name == "Water" or p.Name == "PuddleBed" or p.Name == "Puddle" or p.Name == "Contact" then return nil end
	local s, at = p.Size, p.CFrame.Position
	local d = V3(at.X - MIDDLE.X, 0, at.Z - MIDDLE.Z).Magnitude
	if d > REACH or at.Y + s.Magnitude / 2 < 0.6 then return nil end
	local big = math.max(s.X, s.Y, s.Z)
	local mid = s.X + s.Y + s.Z - big - math.min(s.X, s.Y, s.Z)
	if big < 0.7 or mid < 0.16 then return nil end
	if at.Y < 0.4 and s.Y < 1.3 then return nil end -- the pavement itself
	return big * math.sqrt(mid) / (8 + d) * (if p.Material == Enum.Material.Neon then 4 else 1)
end
local function copy(p: BasePart)
	local ok, c = pcall(function()
		local was = p.Archivable
		p.Archivable = true
		local q = p:Clone()
		p.Archivable = was
		return q
	end)
	if not ok or not c then return end
	for _, k in c:GetChildren() do if not k:IsA("SpecialMesh") then k:Destroy() end end
	c.Name = "Mirrored"
	c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
	c.Reflectance = 0
	c.CFrame = LaneMirror.flip(p.CFrame)
	c.Parent = folder
	table.insert(copies, c)
	LaneMirror.count += 1
end
local function clear()
	if folder then folder:Destroy() end
	folder = nil
	LaneMirror.count = 0
	for _, b in beds do if b.Parent then b.Transparency = 0 end end
	table.clear(beds)
	table.clear(water)
	table.clear(lamps)
	table.clear(queue)
	table.clear(people)
	table.clear(copies)
	slow, calm = 0, 0
end
local function build(street)
	clear()
	if not wanted then return end
	small = UserInputService.TouchEnabled and not GuiService:IsTenFootInterface()
	folder = Instance.new("Folder")
	folder.Name = "LaneMirror"
	folder.Parent = workspace
	local list = {}
	local function gather(map)
		for _, d in map:GetDescendants() do
			if d:IsA("BasePart") then
				if d.Name == "PuddleBed" then table.insert(beds, d) elseif d.Name == "Water" then table.insert(water, d) end
				local w = worth(d)
				if w then table.insert(list, { p = d, w = w }) end
			elseif d:IsA("PointLight") and d.Parent and d.Parent:IsA("BasePart") then
				local at = d.Parent.CFrame.Position
				if (V3(at.X, 0, at.Z) - V3(MIDDLE.X, 0, MIDDLE.Z)).Magnitude < 60 and at.Y > 2 then table.insert(lamps, { l = d, at = at }) end
			end
		end
	end
	gather(street)
	for _, m in workspace:GetChildren() do if m:IsA("Model") and string.match(m.Name, "^Shop%d$") then gather(m) end end
	table.sort(list, function(a, b) return a.w > b.w end)
	for i = 1, math.min(#list, if small then MOST.phone else MOST.full) do queue[i] = list[i].p end
	-- the lamps shine down there too, or the mirrored street would be black
	table.sort(lamps, function(a, b) return (a.at - MIDDLE).Magnitude < (b.at - MIDDLE).Magnitude end)
	for i = #lamps, (if small then 7 else 15), -1 do table.remove(lamps, i) end
	for _, q in lamps do
		local h = Instance.new("Part")
		h.Name, h.Size, h.Transparency = "MirroredLamp", V3(0.2, 0.2, 0.2), 1
		h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow = true, false, false, false, false
		h.CFrame = LaneMirror.flip(CF(q.at))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = q.l.Color, q.l.Range, q.l.Brightness, false
		l.Parent = h
		h.Parent = folder
		q.m = l
	end
	-- and a sky under everything
	local sky = Instance.new("Part")
	sky.Name, sky.Size, sky.CFrame = "MirroredSky", V3(700, 1, 700), CF(0, -95, 0)
	sky.Anchored, sky.CanCollide, sky.CanQuery, sky.CanTouch, sky.CastShadow, sky.Material = true, false, false, false, false, Enum.Material.Neon
	sky.Parent = folder
	LaneMirror._sky = sky
end
-- people walk through the water too: whoever is near the puddles has a double under the road that is put in place every frame
local ps, cfs = {}, {}
local function crowd(dt)
	watch += dt
	if watch > 0.4 then
		watch = 0
		local seen, list = {}, {}
		local all = workspace:FindFirstChild("ActorVisuals")
		for _, m in if all then all:GetChildren() else {} do
			local p = m:FindFirstChildWhichIsA("BasePart", true)
			if p and not p:IsA("Folder") then
				local at = p.CFrame.Position
				local d = V3(at.X - MIDDLE.X, 0, at.Z - MIDDLE.Z).Magnitude
				if d < 46 and at.Y < 14 and at.Y > -2 then table.insert(list, { m = m, d = d }) end
			end
		end
		table.sort(list, function(a, b) return a.d < b.d end)
		for i = 1, math.min(#list, if small then 2 else 6) do
			local m = list[i].m
			seen[m] = true
			local n = 0
			for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
			local e = people[m]
			if e and e.n ~= n then -- something was put on or taken off
				for _, c in e.to do c:Destroy() end
				e = nil
			end
			if not e then
				e = { n = n, from = {}, to = {} }
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < 0.9 then
						local ok, c = pcall(function() return d:Clone() end)
						if ok and c then
							for _, k in c:GetChildren() do if not k:IsA("SpecialMesh") and not k:IsA("SurfaceAppearance") then k:Destroy() end end
							c.Name, c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = "Mirrored", true, false, false, false, false
							c.Parent = folder
							table.insert(e.from, d)
							table.insert(e.to, c)
						end
					end
				end
				people[m] = e
			end
		end
		for m, e in people do
			if not seen[m] then
				for _, c in e.to do c:Destroy() end
				people[m] = nil
			end
		end
	end
	table.clear(ps)
	table.clear(cfs)
	for _, e in people do
		for i, d in e.from do
			table.insert(ps, e.to[i])
			table.insert(cfs, LaneMirror.flip(d.CFrame))
		end
	end
	if #ps > 0 then workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
end
-- a smooth street matters more than a full reflection. Four seconds of poor frames, and the less important half of the copies goes, twice at most; after that the water is only dark glass.
-- It never comes back by itself in the same visit: a picture that keeps changing is worse than a plain one
function LaneMirror.thin()
	cuts += 1
	if cuts > 2 then
		clear()
		wanted = false
		return
	end
	local keep = math.ceil(#copies / 2)
	for i = #copies, keep + 1, -1 do
		copies[i]:Destroy()
		copies[i] = nil
	end
	LaneMirror.count = #copies
end
local function pace(dt)
	if #queue > 0 or not beds[1] then return end -- still being hung up
	calm += dt
	if calm < 6 then return end -- arriving is always rough
	local limit = if small then 1 / 27 else 1 / 48
	slow = if dt > limit then slow + dt else math.max(0, slow - dt * 0.5)
	if slow > 4 then
		slow, calm = 0, 0
		LaneMirror.thin()
	end
end
local wait = 0
local function step(dt)
	if not folder then return end
	pace(dt)
	if not folder then return end
	for _ = 1, (if small then 14 else 30) do -- a little a frame: nobody should feel it being built
		local p = table.remove(queue, 1)
		if not p then break end
		if p.Parent then copy(p) end
	end
	if #queue == 0 and beds[1] and beds[1].Transparency < 1 then for _, b in beds do b.Transparency = 1 end end -- the water opens when the street is hanging there
	local cam = workspace.CurrentCamera
	if cam then
		for _, w in water do -- water is a mirror when you look along it and a window when you look down into it
			local to = w.CFrame.Position - cam.CFrame.Position
			local sine = math.clamp(-to.Y / math.max(1, to.Magnitude), 0, 1)
			local t = math.floor((0.88 - 0.5 * sine ^ 1.5) * 25) / 25
			if w.Transparency ~= t then w.Transparency = t end
		end
	end
	crowd(dt)
	wait += dt
	if wait > 0.5 then
		wait = 0
		for _, q in lamps do if q.m and q.l.Parent and math.abs(q.m.Brightness - q.l.Brightness) > 0.02 then q.m.Brightness = q.l.Brightness end end
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		local c = if air then air.Color else Color3.new(0.5, 0.55, 0.7)
		local day = math.clamp((0.917 * math.sin(((Lighting:GetAttribute("Hour") or Lighting.ClockTime) - 6) / 12 * math.pi) + 0.35) / 0.6, 0.12, 0.6)
		if LaneMirror._sky then LaneMirror._sky.Color = Color3.new(c.R * day * 0.4, c.G * day * 0.4, c.B * day * 0.42) end -- it glows by itself down there: keep it under the sky's own brightness
	end
end
function LaneMirror.on(yes)
	wanted = yes
	local s = workspace:FindFirstChild("Street")
	if yes and s then build(s) else clear() end
end
function LaneMirror.start()
	local function again()
		task.wait(2.5) -- the shop map and its meshes come in just after the street
		local s = workspace:FindFirstChild("Street")
		if s then
			local ok, e = pcall(build, s)
			if not ok then
				warn("[LaneMirror] " .. tostring(e))
				clear()
			end
		end
	end
	workspace.ChildAdded:Connect(function(m) if m.Name == "Street" or string.match(m.Name, "^Shop%d$") then again() end end)
	workspace.ChildRemoved:Connect(function(m) if m.Name == "Street" then clear() end end)
	RunService.RenderStepped:Connect(step)
	if workspace:FindFirstChild("Street") then task.spawn(again) end
end
LaneMirror._ = { worth = worth, build = build, step = step, clear = clear, lamps = lamps }
return LaneMirror
