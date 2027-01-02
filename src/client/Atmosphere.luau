--!nonstrict
-- The light and the air. Follows the day by itself (ClientState.phase, the Teleported key) and focuses the camera on close-up stages by itself. Owner: look.
--   Atmosphere.set(key?, seconds?)    force a mood ("Dawn", "Night", "Area_oak"... see Shared/Moods). nil = follow the game again
--   Atmosphere.closeUp(name?)         force a close-up stage ("Bench") or false for none. nil = notice by where the camera is
--   Atmosphere.key                    the mood showing now, "CloseUp" while a stage fills the picture
--   Atmosphere.changed:Connect(fn(key))
-- It never touches a map's own lamps. LightingStyle and PrioritizeLightingQuality cannot be set by scripts: they stay in default.project.json.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Shared = RS:WaitForChild("Shared")
local Moods = require(Shared.Moods)
local Plan = require(Shared.LightPlan)
local Signal = require(Shared.Signal)
local Net = require(Shared.Net)
local spr = require(Shared.vendor.spr)
local ClientState = require("./ClientState")

local Atmosphere = { key = "", changed = Signal.new() }
local air, grade, bloom, rays, dof
local now, from, to = nil, nil, nil -- moods
local t, len = 1, 1
local area, forced, forcedStage = nil, nil, nil
local room = false -- the camera is inside the town shop
local most = 0 -- the longest queue seen today
local stage = nil -- the close-up in the picture: a row of Moods.stages plus map, S
local small = UserInputService.TouchEnabled and not GuiService:IsTenFootInterface()

local function col(c) return Color3.new(c[1], c[2], c[3]) end
local function make(class, name, props)
	local e = Lighting:FindFirstChildOfClass(class) or Instance.new(class)
	e.Name = name
	for k, v in props do e[k] = v end
	e.Parent = Lighting
	return e
end
-- the dusk itself: our own sky (tools/dusk.py), so that what lights the lane, what the wet stone shines with and what you see over the roofs are one evening
-- 2 Jan, nights (Jamie's own two phone pictures: a black sky, black woods, no mist): after 18:00 and before 6:00 Roblox paints EVERY sky black, ours too, and the mist takes its colour from the sky.
-- So the engine's clock never goes there while our own sky hangs: it stands in the afternoon, the dusk is in our picture, and the sun is turned down to a moon. The mood's own hour is in Lighting's attribute "Hour".
local DUSK = { Title = true, Dawn = true, DayEarly = true, DayLate = true, Day = true, Closing = true, Demo = true, Area_road = true, Area_road2 = true, Area_road3 = true, Area_oak = true }
local sky
local dark = false -- the mood now wants an evening or a night
local wants = false
local function hang() -- one sky at a time: a night brings its own (Missions/_heaven) and that one goes before this
	if sky then sky.Parent = if (wants or dark) and not Lighting:FindFirstChild("NightHeaven") then Lighting else nil end
end
local function heaven(key)
	if sky == nil then
		local ok, ids = pcall(function() return require(Shared.gen.AssetIds).images end)
		sky = false
		if ok and ids and ids.sky_ft and ids.sky_up then
			local s = Instance.new("Sky")
			local function uri(n) return "rbxassetid://" .. string.format("%.0f", ids[n]) end
			s.Name, s.SkyboxFt, s.SkyboxLf, s.SkyboxBk, s.SkyboxRt, s.SkyboxUp, s.SkyboxDn = "Dusk", uri("sky_ft"), uri("sky_lf"), uri("sky_bk"), uri("sky_rt"), uri("sky_up"), uri("sky_dn")
			s.CelestialBodiesShown, s.StarCount = false, 260
			sky = s
		end
	end
	wants = DUSK[key] == true
	hang()
end
local function apply(m)
	local was = dark
	dark = Moods.dark(m.clock)
	if dark ~= was then hang() end
	local lit = dark and sky and true or false -- without our own sky an afternoon would be bright blue: then the old way, black but a night
	Lighting:SetAttribute("Hour", m.clock)
	Lighting.ClockTime = if lit then Moods.AFTERNOON else m.clock
	Lighting.Brightness = if lit then m.bright * Moods.MOON else m.bright
	Lighting.ExposureCompensation = m.exposure + (Lighting:GetAttribute("Dial") or 0) -- the demo has a dial for it
	Lighting.ShadowSoftness = m.soft
	Lighting.EnvironmentDiffuseScale = m.diffuse
	Lighting.EnvironmentSpecularScale = m.specular
	Lighting.Ambient = col(m.ambient)
	Lighting.OutdoorAmbient = col(m.outdoor)
	Lighting.ColorShift_Top = col(m.sun) -- warm key against the cool sky: colour temperature (Jamie, 28 Dec)
	air.Density, air.Offset, air.Haze, air.Glare = m.density, m.offset, m.haze, if lit then 0 else m.glare
	air.Color, air.Decay = col(m.air), col(m.decay)
	grade.Saturation, grade.Contrast, grade.Brightness, grade.TintColor = m.sat, m.contrast, m.lift, col(m.tint)
	bloom.Intensity, bloom.Threshold = m.bloom, m.bloomAt
	rays.Intensity = m.rays
	rays.Enabled = m.rays > 0.001 and not small and not lit -- no beams from a sun that is not there
end
local function go(key, m, seconds)
	if Atmosphere.key ~= key then
		Atmosphere.key = key
		heaven(key)
		Atmosphere.changed:Fire(key)
	end
	from, to, t, len = now or m, m, 0, math.max(seconds, 1e-3)
	if seconds <= 0 or not now then
		now, t = m, 1
		apply(m)
	end
end
local function progress()
	local left = ClientState.data.customersLeft or 0
	most = math.max(most, left)
	return if most > 0 then 1 - left / most else 0
end
local function refresh(seconds)
	if stage and not stage.row.open then return go("CloseUp", Moods.list.CloseUp, 0) end -- a cut, never a fade: the camera is already there
	local key, m = forced, forced and Moods.list[forced]
	local d = ClientState.data
	local place = area or (if d.stage == 1 and (d.phase == "Dawn" or d.phase == "Day" or d.phase == "Closing" or d.phase == "Night" or d.phase == "Demo") then "Area_road" else nil) -- stage 1 is lived on the forest road
	if not key then key, m = Moods.pick(d.phase, place, progress()) end
	if stage and m then -- at the cart: the very same evening, only the mist thinner by as much as the wood is larger
		m = table.clone(m)
		m.density, m.haze = (m.density or 0) * stage.row.air, (m.haze or 0) * stage.row.air
		return go(key, m, 0)
	end
	go(key, if room and string.sub(key, 1, 5) ~= "Area_" then Moods.indoors(m) else m, seconds) -- the key stays the hour's own: whoever listens for it hears nothing new
end

-- ── close-ups ───────────────────────────────────────────────────────────────────────────────────────────────────────
local function subject(row, map) -- where the sharp thing starts and which way it runs
	local marks = map:FindFirstChild("Markers")
	local g = row.group and map:FindFirstChild(row.group, true)
	local pivot = g and g:GetAttribute("Pivot")
	if typeof(pivot) == "CFrame" then return pivot end
	local m = marks and marks:FindFirstChild(row.at)
	return m and m.CFrame
end
local function look(cam)
	if forcedStage == false then return nil end
	for _, row in Moods.stages do
		local map = workspace:FindFirstChild(row.name)
		if map and (forcedStage == nil or forcedStage == row.name) then
			local cf = subject(row, map)
			local S = map:GetAttribute("Scale") or 1
			if cf and (cam.Position - cf.Position).Magnitude < Moods.reach * S then return { row = row, map = map, S = S } end
		end
	end
	return nil
end
local focusAt = nil
local function focus(cam, dt)
	local row, S = stage.row, stage.S
	local cf = subject(row, stage.map)
	if not cf then return end
	local a, d = cam:PointToObjectSpace(cf.Position), cam:VectorToObjectSpace(cf.LookVector)
	local z, miss = Moods.focus(a.X, a.Y, -a.Z, d.X, d.Y, -d.Z, row.length * S)
	if a.Z > 0 then miss = 9 end -- behind the camera
	for _, name in row.also or {} do
		local g = stage.map:FindFirstChild(name, true)
		local pivot = g and g:GetAttribute("Pivot")
		if typeof(pivot) == "CFrame" then
			local b = cam:PointToObjectSpace(pivot.Position)
			local z2, miss2 = Moods.focus(b.X, b.Y, -b.Z, 0, 0, 0, 0)
			if b.Z < 0 and miss2 < miss then z, miss = z2, miss2 end
		end
	end
	if focusAt and math.abs(focusAt - z) < 0.05 * S then return end
	local first = focusAt == nil
	focusAt = z
	if first then
		spr.stop(dof)
		dof.FocusDistance = z
	else
		spr.target(dof, 0.8, 1.6, { FocusDistance = z }) -- an eye finding the thing: a touch too far, then right
	end
end
local function enter(s)
	stage = s
	focusAt = nil
	if s then
		dof.InFocusRadius = s.row.depth * s.S
		dof.FarIntensity, dof.NearIntensity = s.row.far, s.row.near
	end
	dof.Enabled = s ~= nil
	refresh(0)
end

local tick, eye = 0, Vector3.zero
local function step(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	tick += dt
	if tick > 0.1 then
		tick = 0
		local s = look(cam.CFrame)
		if (s and s.map) ~= (stage and stage.map) then enter(s) end
		local r = Plan.indoors(cam.CFrame.Position) and (workspace:FindFirstChild("Shop3") or workspace:FindFirstChild("Shop4") or workspace:FindFirstChild("Shop5") or workspace:FindFirstChild("Shop6")) ~= nil
		if r ~= room then
			room = r
			if not stage then refresh(if (cam.CFrame.Position - eye).Magnitude > 12 then 0 else 0.9) end -- through the door: an eye getting used to it. A jump of the camera: at once
		end
		eye = cam.CFrame.Position
	end
	if stage then focus(cam.CFrame, dt) end
	if t < 1 then
		t = math.min(1, t + dt / len)
		now = if t >= 1 then to else Moods.mix(from, to, t * t * (3 - 2 * t))
		apply(now)
	end
end

function Atmosphere.set(key, seconds)
	if key ~= nil and not Moods.list[key] then return warn("[Atmosphere] no mood called " .. tostring(key)) end
	forced = key
	if air then refresh(seconds or 3) end
end
function Atmosphere.closeUp(name)
	forcedStage = name
	tick = 1
end
function Atmosphere.init()
	air = make("Atmosphere", "Air", {})
	grade = make("ColorCorrectionEffect", "Grade", {})
	bloom = make("BloomEffect", "Bloom", { Size = 22 })
	rays = make("SunRaysEffect", "Rays", { Spread = 0.7 })
	dof = make("DepthOfFieldEffect", "Lens", { Enabled = false })
	refresh(0)
	Net.on("Teleported", function(key)
		area = if type(key) == "string" then key else nil
		refresh(0) -- behind the travel cutscene
	end)
	local was = ClientState.data.phase
	ClientState.changed:Connect(function(patch, full)
		if patch.phase then full, was = full or was == "Title", patch.phase end -- the first morning is a cut: a fade would run the sun backwards
		if patch.phase then
			if patch.phase ~= "Night" and patch.phase ~= "Finale" and patch.phase ~= "Demo" then area = nil end
			if patch.phase == "Dawn" or patch.phase == "Day" then most = 0 end
		end
		if patch.stage and not patch.phase then refresh(0) end
		if patch.phase or patch.customersLeft then refresh(if full then 0 elseif patch.phase then 8 else 12) end
	end)
	task.spawn(function() -- real surfaces for the close-up stages, made a little at a time
		local ok, maps = pcall(require, script.Parent:WaitForChild("SurfaceMaps"))
		if ok then ok, maps = pcall(maps.start) end
		if not ok then warn("[Atmosphere] surfaces: " .. tostring(maps)) end
	end)
	Lighting.ChildAdded:Connect(function(c) if c.Name == "NightHeaven" then hang() end end)
	Lighting.ChildRemoved:Connect(function(c) if c.Name == "NightHeaven" then task.defer(hang) end end)
	Lighting:GetAttributeChangedSignal("Dial"):Connect(function() if now then apply(now) end end)
	RunService:BindToRenderStep("Atmosphere", Enum.RenderPriority.Camera.Value + 2, step) -- after GameCamera (+1)
end
return Atmosphere
