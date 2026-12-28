--!nonstrict
-- THE CORE, REDESIGNED: on screen. Owner: bench. Rules: HeartSim. Places: Shared/HeartRig over world/CoreBench.luau. Same shape as every view of the bench panel.
-- The wand stands tip down in the little vice; above the brass cup hangs the thing that is to live in it. Pad: hold A or the right trigger, or the stick down. Keys: Space or S. Finger or mouse: lay it on and hold.
-- No circle, no meter. What tells you: its heart in your hand and in your ear, slow or racing; how it hangs or thrashes; and the light that sinks into the wood with it.
-- No stage in the world, or anything missing: CoreView, so that a craft can never get stuck here.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./HeartSim")
local older = require("./CoreView")
local RS = game:GetService("ReplicatedStorage")
local C = Theme.C
local pending, seen = nil, 0
return function(area, p, kit)
	if pending then pending() end
	local map = workspace:FindFirstChild("CoreBench")
	local okR, Places = pcall(function() return require(RS.Shared.HeartRig) end)
	local okS, Shapes = pcall(function() return require(RS.Shared.Rig) end)
	if not map or not okR or not okS then return older(area, p, kit) end
	local mat = Draw.mat(p.core)
	local col = Theme.hex(mat.color or "#ffffff")
	local inner = Sim.new({ core = p.core, tier = p.tier, seed = p.seed, assist = p.assist, skill = p.skill })
	local folder = Instance.new("Folder")
	folder.Name = "HeartView"
	folder.Parent = workspace
	local f, core, wand = nil, nil, nil
	local ok, e = pcall(function()
		f = Places.frames(map)
		local meshes = RS:FindFirstChild("Meshes")
		local Items = require(RS.Shared.Items)
		local name = Items.wandModel({ pattern = p.pattern or (p.chain and p.chain.pattern), wood = p.wood })
		if Shapes.exists(name .. "_fine") then name ..= "_fine" end
		core = Shapes.new(Places.MODEL[inner.kind] or "core_feather", { colors = {}, scale = f.S }, folder, meshes)
		wand = Shapes.new(name, { colors = {}, scale = f.S }, folder, meshes)
		wand:apply(f.stand)
	end)
	if not ok or not core or not wand then
		warn("[HeartView] " .. tostring(e))
		folder:Destroy()
		return older(area, p, kit)
	end
	seen += 1
	local okC, Camera = pcall(function() return require("../Camera") end)
	Camera = okC and type(Camera) == "table" and Camera or nil
	local okK, Controls = pcall(function() return require("../Controls") end)
	Controls = okK and type(Controls) == "table" and Controls or nil
	local sim = setmetatable({ done = false }, { __index = inner })
	function sim.score() return inner:score() end
	function sim.jolt(_, a) inner:jolt(a) end
	local V = { sim = sim, name = "Core", say = inner.mood.say, teach = { icon = "press", text = "It is alive. Hold to ease it in while it is quiet. Let go when its heart races", touch = "It is alive. Hold your thumb down while it is quiet. Lift it when its heart races" } }
	function V.result() return { score = inner:score() } end
	-- the stage: what is not wanted goes, the light that goes down with it is ours
	local undo = {}
	local function set(i, prop, v)
		if not i then return end
		local was = i[prop]
		i[prop] = v
		table.insert(undo, function() if i.Parent then i[prop] = was end end)
	end
	for _, n in Places.AWAY do
		local g = map:FindFirstChild(n, true)
		if g then for _, d in g:GetDescendants() do if d:IsA("BasePart") then set(d, "Transparency", 1) end end end
	end
	local root = area
	while root and root.Name ~= "Bench" do root = root.Parent end
	set(root and root:FindFirstChild("Desk"), "Visible", false)
	local gui = area:FindFirstAncestorOfClass("ScreenGui")
	local layer = gui and gui.Parent
	for _, v in if layer then layer:GetDescendants() else {} do if v.Name == "Vignette" and v:IsA("Frame") then set(v, "Visible", false) end end
	set(game:GetService("Lighting"):FindFirstChild("PanelBlur"), "Enabled", false)
	local lamp = Instance.new("Part")
	lamp.Name, lamp.Size, lamp.Transparency = "HeartLight", Vector3.new(0.1, 0.1, 0.1), 1
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch, lamp.CastShadow = true, false, false, false, false
	local light = Instance.new("PointLight")
	light.Color, light.Shadows = col:Lerp(Theme.hex("#ffd9a0"), 0.45), false
	light.Parent = lamp
	local spark = Instance.new("ParticleEmitter") -- what comes off it when it is hurt, and the breath it lets go when it is home
	spark.Texture, spark.Rate = "rbxasset://textures/particles/sparkles_main.dds", 0
	spark.Color, spark.LightEmission = ColorSequence.new(Theme.shade(col, 1.25)), 0.7
	spark.Size, spark.Lifetime, spark.Speed = NumberSequence.new(0.12 * f.S / 4), NumberRange.new(0.5, 1.2), NumberRange.new(1, 5)
	spark.SpreadAngle, spark.Acceleration = Vector2.new(60, 60), Vector3.new(0, -4, 0)
	spark.Parent = lamp
	lamp.Parent = folder
	for i, l in Places.LIGHTS do
		local h = lamp:Clone()
		h:ClearAllChildren()
		h.Name, h.CFrame = "HeartFill" .. i, CFrame.new(f.mouth.Position + l[1] * f.S)
		local b = Instance.new("PointLight")
		b.Color, b.Brightness, b.Range, b.Shadows = Theme.hex(l[2]), l[3], l[4] * f.S, false
		b.Parent = h
		h.Parent = folder
	end
	-- the glow through the wood itself: a soft streak from the cup down to where the thing has got to
	local top, low = Instance.new("Attachment"), Instance.new("Attachment")
	top.Parent, low.Parent = lamp, lamp
	local streak = Instance.new("Beam")
	streak.Texture, streak.TextureMode, streak.TextureLength, streak.TextureSpeed = "rbxasset://textures/particles/sparkles_main.dds", Enum.TextureMode.Stretch, 1, 0
	streak.FaceCamera, streak.LightEmission, streak.LightInfluence, streak.Segments = true, 1, 0, 1
	streak.Color = ColorSequence.new(light.Color)
	streak.Width0, streak.Width1 = 0.5 * f.S, 0.7 * f.S
	streak.Attachment0, streak.Attachment1 = top, low
	streak.Parent = lamp
	local bits = {}
	for _, it in core.items do
		local z, q = it.pc.size, it.pc.pos
		table.insert(bits, { part = it.part, pos = Vector3.new(q[1], q[2], q[3]), size = Vector3.new(z[1], z[2], z[3]) })
	end
	local clock, live, fin, near = 0, true, nil, 0
	local function aspect()
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize
		return if v and v.X > 1 and v.Y > 1 then v.X / v.Y else p.w / p.h
	end
	if Camera then
		pcall(Camera.setUIMode, true, "core")
		pcall(Camera.cutscene, function() return Places.camera(f, inner, clock, aspect()) end, { hold = true, sway = if Theme.calm then 0 else 0.12, blend = 0.7 })
	end
	local hum = Theme.sound("core", { loop = true, vol = 0.12 })
	function V.stepWith(dt, inp) return if inner.done then {} else inner:step(dt, inp) end
	function V.event(ev)
		if ev.kind == "beat" then
			kit.rumble(0.1 + 0.5 * ev.k, 0.05 + 0.2 * ev.k, 0.06 + 0.05 * ev.k) -- two knocks, as a heart does
			Theme.sound("knot", { vol = 0.1 + 0.2 * ev.k, pitch = 0.42 + 0.12 * ev.k })
			task.delay(0.13, function()
				if not live then return end
				kit.rumble(0.05 + 0.3 * ev.k, 0.02, 0.05)
				Theme.sound("knot", { vol = 0.06 + 0.12 * ev.k, pitch = 0.36 + 0.1 * ev.k })
			end)
		elseif ev.kind == "start" then
			Theme.sound("creak", { vol = 0.3, pitch = 1.9 })
			if seen < 3 and inner.t < 12 then kit.shout("Wait. Let it settle", C.honey) end
		elseif ev.kind == "third" then
			Theme.sound("step_wood", { vol = 0.35, pitch = 1.3 })
		elseif ev.kind == "jump" then
			spark:Emit(22)
			Theme.sound("crack", { vol = 0.5, pitch = 1.3 })
			kit.rumble(1, 0.8, 0.3)
			kit.shake(16, 0.3)
			if Camera and not Theme.calm then pcall(Camera.shake, 0.3, 0.3) end
			if ev.n <= 2 then kit.shout("Out it comes", C.inkRed) end
		elseif ev.kind == "home" then
			spark:Emit(30)
			Theme.sound("perfect", { vol = 0.8 })
			kit.rumble(0.3, 0.7, 0.4)
			kit.shout("It is home", C.inkGreen)
			kit.flash(Theme.shade(col, 1.2), if Theme.calm then 0.08 else 0.22)
		end
	end
	function V.pointer(_, _, down) return { push = if down == true then 1 else 0 } end
	function V.axis(_, y)
		local held = false
		if Controls and Controls.isDown then
			local okH, h = pcall(function() return Controls.isDown("Confirm") or Controls.isDown("Cast") end)
			held = okH and h == true
		end
		return { push = if held then 1 else math.clamp(-y, 0, 1) }
	end
	function V.progress() return inner.depth end
	function V.render(dt)
		if not live then return end
		clock += dt
		if inner.done then
			fin = (fin or 0) + dt
			if fin > (if seen > 1 or Theme.calm then 0.5 else 1) then sim.done = true end
		end
		Places.place(bits, Places.core(f, inner, clock), f.S, Places.fold(inner))
		local at, bright, range = Places.glow(f, inner)
		lamp.CFrame = at
		light.Brightness, light.Range = bright, range
		local head = f.mouth.Position - Vector3.new(0, math.min(inner.depth, 1) * f.long * 0.85 + 0.3 * f.S, 0)
		top.WorldPosition = Vector3.new(at.X, f.mouth.Y, at.Z) - Vector3.new(0.12, 0, 0.12) * f.S
		low.WorldPosition = Vector3.new(at.X, head.Y, at.Z) - Vector3.new(0.12, 0, 0.12) * f.S
		streak.Transparency = NumberSequence.new(math.clamp(0.93 - 0.24 * bright, 0.25, 0.96))
		if hum and hum.set then hum:set({ pitch = 0.75 + 0.7 * inner.fear, vol = 0.1 + 0.25 * inner.fear }) end
		-- a hand that pushes against it feels it about to go
		near -= dt
		if inner.tension > 0.25 and near <= 0 then
			near = 0.08
			kit.rumble(0.2 + 0.6 * inner.tension, 0.3, 0.06)
		end
	end
	function V.stop()
		if not live then return end
		live = false
		if hum then hum:stop(0.3) end
		for i = #undo, 1, -1 do undo[i]() end
		if Camera then
			pcall(Camera.release, 0.6)
			pcall(Camera.setUIMode, false, "core")
		end
		local function back()
			if pending ~= back then return end
			pending = nil
			core:destroy()
			wand:destroy()
			folder:Destroy()
		end
		pending = back
		task.delay(0.6, back)
	end
	V.debugSim = inner
	return V
end
