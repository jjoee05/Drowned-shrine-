--!nonstrict
-- CARVE, REDESIGNED: on screen. Owner: bench. Rules: ShaveSim. Picture: Shared/BenchRig (o.shave) over world/Bench.luau. Same shape as every view of the bench panel (sim, event, pointer, axis, press, stepWith, progress, render, stop, result).
-- Pad: the left stick to the left, or down, draws the knife; to the right carries it back. Finger: stroke along the wood towards the handle. Mouse: hold and draw. Keys: A and D. Confirm = it is done.
-- No line, no meter, no marks. What tells you: the ribbon and how long it gets, the sound of the blade (it climbs as the wood comes right, and rings when it is there), the push in the hand, the wood going from
-- rough and dark to clean and pale, and a finished wand of the same pattern lying on the seat. No stage in the world, or anything missing: BenchCarve, so that a craft can never get stuck here.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./ShaveSim")
local Carve = require("./CarveSim")
local older = require("./BenchCarve")
local RS = game:GetService("ReplicatedStorage")
local C = Theme.C
local pending = nil
local seen = 0
return function(area, p, kit)
	local okR, Rig = pcall(function() return require(RS.Shared.BenchRig) end)
	local map = workspace:FindFirstChild("Bench")
	if pending then pending() end
	if not okR or not map or not map:FindFirstChild("Spawn") then return older(area, p, kit) end
	local mat = Draw.mat(p.wood)
	local col = Theme.hex(mat.color or "#ab8054")
	local folder = Instance.new("Folder")
	folder.Name = "BenchCarve"
	folder.Parent = workspace
	local okB, rig = pcall(Rig.bind, map, { folder = folder, color = col, shave = true, step = map:GetAttribute("Tier") or (p.stage and ({ 1, 3, 4 })[p.stage] or p.stage and 5) or nil })
	if not okB then
		warn("[ShaveView] " .. tostring(rig))
		folder:Destroy()
		return older(area, p, kit)
	end
	seen += 1
	local okC, Camera = pcall(function() return require("../Camera") end)
	Camera = okC and type(Camera) == "table" and Camera or nil
	local pattern = p.pattern or (p.chain and p.chain.pattern)
	local outline, model = nil, nil
	pcall(function()
		local all = require(RS.Shared.WandOutline)
		model = require(RS.Shared.Items).wandModel({ pattern = pattern, wood = p.wood })
		outline = all[model .. "_fine"] or all[model]
	end)
	local inner = Sim.new({ wood = p.wood, tier = p.tier, seed = p.seed, assist = p.assist, skill = p.skill, profile = outline and Carve.profile(outline, p.seed or 1) })
	local sim = setmetatable({ done = false }, { __index = inner }) -- the panel hears "done" only when the wand has been looked at
	function sim.score() return inner:score() end
	function sim.jolt() end
	local V = { sim = sim, name = "Carve", say = inner.trick.say, teach = { icon = "updown", text = "Draw the knife along the wood, to the left. Carry it back, and again", touch = "Stroke along the wood, from the tip to the handle. Again and again" } }
	function V.result() return { score = inner:score(), slips = inner:slips(), shape = inner.cut } end

	local undo = {}
	local function hide(i, prop, v)
		if not i then return end
		local was = i[prop]
		i[prop] = v
		table.insert(undo, function() if i.Parent then i[prop] = was end end)
	end
	local root = area
	while root and root.Name ~= "Bench" do root = root.Parent end
	hide(root and root:FindFirstChild("Desk"), "Visible", false)
	local gui = area:FindFirstAncestorOfClass("ScreenGui")
	local layer = gui and gui.Parent
	for _, v in if layer then layer:GetDescendants() else {} do if v.Name == "Vignette" and v:IsA("Frame") then hide(v, "Visible", false) end end
	hide(game:GetService("Lighting"):FindFirstChild("PanelBlur"), "Enabled", false)

	local function aspect()
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize
		return if v and v.X > 1 and v.Y > 1 then v.X / v.Y else p.w / p.h
	end
	local function px(world)
		local a = aspect()
		local cf, fov = rig:camera(inner, a)
		local q = cf:PointToObjectSpace(world)
		local h = -q.Z * math.tan(math.rad(fov / 2))
		local fx, fy = 0.5 + q.X / (2 * h * a), 0.5 - q.Y / (2 * h)
		if not gui or gui.AbsoluteSize.X < 2 or area.AbsoluteSize.X < 2 then return fx * p.w, fy * p.h end
		local k = area.AbsoluteSize.X / p.w
		return (gui.AbsolutePosition.X + fx * gui.AbsoluteSize.X - area.AbsolutePosition.X) / k, (gui.AbsolutePosition.Y + fy * gui.AbsoluteSize.Y - area.AbsolutePosition.Y) / k
	end
	if Camera then
		pcall(Camera.setUIMode, true, "carve")
		pcall(Camera.cutscene, function() return rig:camera(inner, aspect()) end, { hold = true, sway = if Theme.calm then 0 else 0.12, blend = 0.7 })
	end
	-- the sample on the seat
	local sample = nil
	pcall(function()
		local Shapes = require(RS.Shared.Rig)
		local name = if Shapes.exists(model .. "_fine") then model .. "_fine" else model
		local at, k = rig:sample()
		sample = Shapes.new(name, { colors = {}, scale = k }, folder, RS:FindFirstChild("Meshes"))
		if sample then sample:apply(at) end
	end)
	-- dust off the edge
	local dust = Instance.new("Part")
	dust.Anchored, dust.CanCollide, dust.CanQuery, dust.CanTouch, dust.CastShadow, dust.Transparency, dust.Size = true, false, false, false, false, 1, Vector3.new(0.1, 0.1, 0.1)
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Theme.shade(col, 1.35))
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.04), NumberSequenceKeypoint.new(1, 0.4) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) })
	puff.Lifetime, puff.Speed, puff.SpreadAngle = NumberRange.new(0.4, 0.9), NumberRange.new(0.5, 1.6), Vector2.new(35, 35)
	puff.Acceleration, puff.Rate, puff.LightEmission = Vector3.new(0, -2, 0), 0, 0.1
	puff.Parent = dust
	dust.Parent = folder

	local live, fin, hiss, buzz, note = true, nil, 0, 0, 1
	local function burst(kind, n, o)
		local x, y = px(rig:tip(math.clamp(inner.x, 0, 1), inner.edge))
		kit.motes:burst(kind, x, y, n, o or {})
	end
	local function move(ps, cfs) workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	function V.stepWith(dt, inp)
		if inner.done then return {} end
		return inner:step(dt, inp)
	end
	function V.event(e)
		if e.kind == "pull" then
			note = 0.88 + 0.24 * math.random() -- no two pulls sound the same
			hiss = 0
			Theme.sound("shave", { vol = 0.6, pitch = note })
			kit.rumble(0.35, 0.15, 0.09)
		elseif e.kind == "lift" then
			if e.long > 0.25 then
				Theme.sound("paper", { vol = 0.22 + 0.3 * e.long, pitch = 1.6 - 0.5 * e.long }) -- the ribbon lets go
				burst("splinter", 2 + math.floor(e.long * 5))
			end
			Theme.sound("step_wood", { vol = 0.22, pitch = 1.15 }) -- the clamp bites on the turned wood
		elseif e.kind == "tear" then
			Theme.sound("crack", { vol = 0.8 })
			rig:slip("gouge", e.x)
			kit.shake(14, 0.3)
			if Camera and not Theme.calm then pcall(Camera.shake, 0.3, 0.3) end
			kit.rumble(1, 0.7, 0.3)
			burst("splinter", 18)
			if seen < 4 then kit.shout("It tore. Slower over a knot", C.inkRed) end
		elseif e.kind == "eased" then
			Theme.sound("good", { vol = 0.35 })
			kit.rumble(0.15, 0.4, 0.12)
		elseif e.kind == "ready" then
			Theme.sound("perfect", { vol = 0.8 })
			kit.rumble(0.2, 0.6, 0.25)
			kit.shout("There it is", C.inkGreen)
			burst("spark", 10, { color = Theme.hex("#ffe7b0") })
		end
	end
	function V.pointer(x, _, down, mouse)
		if not down and not mouse then return { at = inner.x, down = false } end -- no finger on the glass: the knife waits where it is
		-- where on the wood is that? the picture has depth, so it is looked up between nine marks and not measured with one ruler
		local at, was = nil, px(rig:tip(0, 0.5))
		if x <= was then at = 0 end
		for i = 1, 8 do
			local now = px(rig:tip(i / 8, 0.5))
			if not at and x <= now then at = (i - 1 + (x - was) / math.max(1, now - was)) / 8 end
			was = now
		end
		return { at = at or 1, down = down == true }
	end
	function V.axis(x, y) return { move = if math.abs(y) > math.abs(x) then y else x } end
	function V.press() return inner:press() end
	function V.progress() return inner:progress() end
	function V.render(dt)
		if not live then return end
		if inner.done then
			if not fin then
				fin = 0
				puff:Emit(8)
			end
			fin += dt
			rig.finish = fin
			if fin > (if seen > 1 or Theme.calm then 1.1 else 1.8) then sim.done = true end
		end
		rig:draw(inner, dt, move)
		local out = rig.out
		dust.CFrame = CFrame.new(out.tip) * CFrame.Angles(-0.7, 0, 0)
		local fast = math.clamp(-inner.v / Sim.SPEED, 0, 1)
		puff.Rate = if inner.pulling then 6 + 18 * fast * (1 - inner.clean) else 0
		if inner.pulling then
			-- the blade sings: higher as the wood comes right, and clear when it is there
			hiss -= dt * (0.5 + 0.7 * fast)
			if hiss <= 0 then
				hiss = 0.17
				Theme.sound("shave", { vol = 0.2 + 0.35 * fast * (1 - 0.4 * inner.clean), pitch = note * (0.85 + 0.45 * inner.clean + 0.1 * fast) })
			end
			-- and the hand feels it: a steady grain, and an uneasy flutter when a knot is coming
			buzz -= dt
			if buzz <= 0 then
				buzz = if inner.near > 0.15 then 0.07 else 0.13
				kit.rumble(0.06 + 0.1 * fast * (1 - inner.clean) + 0.45 * inner.near, 0.1 + 0.25 * inner.near, 0.06)
			end
		end
	end
	function V.stop()
		if not live then return end
		live = false
		for i = #undo, 1, -1 do undo[i]() end
		if Camera then
			pcall(Camera.release, 0.6)
			pcall(Camera.setUIMode, false, "carve")
		end
		local function back()
			if pending ~= back then return end
			pending = nil
			if sample then pcall(function() sample:destroy() end) end
			rig:restore()
			folder:Destroy()
		end
		pending = back
		task.delay(0.6, back) -- once the camera has left
	end
	V.debugSim, V.debugPx, V.debugRig = inner, px, rig
	return V
end
