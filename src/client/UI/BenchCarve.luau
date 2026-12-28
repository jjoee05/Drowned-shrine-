--!nonstrict
-- CARVE at the live lathe. Owner: bench. Drop-in for CarveView (same shape: the bench panel calls sim, event, pointer, axis, stepWith, progress, render, stop). Maths: CarveSim, untouched.
-- The desk is cleared away and the real pole lathe (world/Bench.luau, moved by Shared/BenchRig) fills the picture. The player's line is cut into real turning wood under a real gouge.
-- When the cut is over the chisel lifts, the lathe runs down and the camera draws back to show what was made; only then does the panel hear that the step is done.
-- With a pattern (p.pattern, or p.chain from CraftChain.setup) the blank is first shown square, and that wand's outline is chalked on it (1.9 s, 1.0 s after the first time).
-- V.result() → { score, slips } for CraftChain.result(work, "carve", ...): where the hand slipped. The slip stays on the wood where it happened.
-- No bench in the world, or anything missing: the old CarveView, so a craft can never get stuck on this.
-- p.stage (the shop's stage, Shared/ShopGrowth) decides what there is to work on: 1 = the shaving horse and a knife; 2 = the back workshop brings the bench and the lathe; 3 = the rack; 4 on = the lamp.
-- The map's attribute Tier (1..5 as in world/Bench.luau) overrules it. Neither = everything.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./CarveSim")
local plain = require("./CarveView")
local Slips = require("./CarveSlips")
local RS = game:GetService("ReplicatedStorage")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local seen = 0
local pending = nil -- a stage still waiting to be put back after the last carve
return function(area, p, kit)
	local okR, Rig = pcall(function() return require(RS.Shared.BenchRig) end)
	local map = workspace:FindFirstChild("Bench")
	if pending then pending() end
	if not okR or not map or not map:FindFirstChild("Spawn") then return plain(area, p, kit) end
	local mat = Draw.mat(p.wood)
	local col = Theme.hex(mat.color or "#ab8054")
	local folder = Instance.new("Folder")
	folder.Name = "BenchCarve"
	folder.Parent = workspace
	local okB, rig = pcall(Rig.bind, map, { folder = folder, color = col, step = map:GetAttribute("Tier") or (p.stage and ({ 1, 3, 4 })[p.stage] or p.stage and 5) or nil })
	if not okB then
		warn("[BenchCarve] " .. tostring(rig))
		folder:Destroy()
		return plain(area, p, kit)
	end
	local okC, Camera = pcall(function() return require("../Camera") end)
	Camera = okC and type(Camera) == "table" and Camera or nil
	seen += 1
	local quick = seen > 1 or Theme.calm
	-- the outline of the wand they chose
	local outline, chalkT, chalkLen = nil, 0, if quick then 1.0 else 1.9
	local pattern = p.pattern or (p.chain and p.chain.pattern)
	if pattern then
		pcall(function()
			local all = require(RS.Shared.WandOutline)
			local model = require(RS.Shared.Items).wandModel({ pattern = pattern, wood = p.wood })
			outline = all[model .. "_fine"] or all[model]
		end)
	end
	local inner = Sim.new({ wood = p.wood, tier = p.tier, seed = p.seed, assist = p.assist, skill = p.skill, profile = outline and Sim.profile(outline, p.seed or 1) })
	-- what the panel sees: CarveSim's own numbers, but not "done" until the wand has been looked at
	local sim = setmetatable({ done = false }, { __index = inner })
	function sim.score() return inner:score() end
	function sim.jolt(_, a) inner:jolt(a) end
	local slips = Slips.new()
	local V = { sim = sim, slips = slips.list, name = "Carve", say = inner.trick.say, teach = { icon = "updown", text = "Keep the chisel on the chalk line", touch = "Slide a finger up and down: keep the chisel on the chalk line" } }

	function V.result() return { score = inner:score(), slips = slips.list } end
	if outline then rig.wide = 1 end

	-- see through to the lathe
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

	-- camera, and the way from the world to this panel's own pixels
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
		pcall(Camera.cutscene, function() return rig:camera(inner, aspect()) end, { hold = true, sway = if Theme.calm then 0 else 0.1, blend = 0.7 })
	end

	-- what stays drawn: how close the edge is to the chalk, and the strain
	local halo = box(area, 0, 0, 44, 44, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 5, strokeColor = C.brassLight, z = 8, name = "Halo" })
	local haloS = halo:FindFirstChildOfClass("UIStroke")
	local gauge = box(area, 0, 0, 160, p.h, { z = 10, name = "Gauge" })
	local tube = Theme.brass(gauge, 46, 92, 62, 540, { screws = false, corner = 31, dull = true, z = 10 })
	local glass = box(tube, 13, 13, 36, 514, { color = Theme.hex("#150b06"), corner = 18, z = 2, clip = true })
	local merc = box(glass, 0, 514, 36, 10, { grad = { C.lantern, Theme.hex("#c4381c") }, anchor = { 0, 1 }, corner = 18 })
	text(gauge, "Strain", 0, 640, 156, 40, { font = F.head, size = 32, color = C.honey, align = "c", z = 10, stroke = 5, strokeColor = C.shadow, strokeTrans = 0.2 })
	for i = 1, 3 do box(tube, 40, 60 + i * 120, 16, 3, { color = Theme.hex("#3a2107"), z = 4 }) end

	-- dust off the edge
	local dust = Instance.new("Part")
	dust.Anchored, dust.CanCollide, dust.CanQuery, dust.CanTouch, dust.CastShadow, dust.Transparency, dust.Size = true, false, false, false, false, 1, Vector3.new(0.1, 0.1, 0.1)
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Theme.shade(col, 1.35))
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0.5) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
	puff.Lifetime, puff.Speed, puff.SpreadAngle = NumberRange.new(0.4, 0.9), NumberRange.new(0.6, 2), Vector2.new(35, 35)
	puff.Acceleration, puff.Rate, puff.LightEmission = Vector3.new(0, -2, 0), 0, 0.1
	puff.Parent = dust
	dust.Parent = folder

	if not rig.horse then V.lathe = Theme.sound("lathe", { loop = true }) end
	local fin, hiss, live = nil, 0, true
	local function burst(kind, n, o)
		local x, y = px(rig:tip(math.clamp(inner.x, 0, 1), inner.edge))
		kit.motes:burst(kind, x, y, n, o or {})
	end
	local function move(ps, cfs) workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged) end

	function V.stepWith(dt, inp)
		if inner.done or outline then return {} end -- not while it is still being chalked
		local ev = inner:step(dt, inp)
		local slip = slips:step(inner, dt, ev)
		if slip and slip.kind ~= "crack" then rig:slip(slip.kind, slip.x) end -- a crack shows itself
		return ev
	end
	function V.event(e)
		if e.kind == "combo" then
			local x, y = px(rig:tip(inner.x, 1))
			kit.praise(if e.n >= 6 then "Like butter" elseif e.n >= 3 then "Clean cut" else "Clean", e.n, x + 60, math.max(40, y - 230))
			Theme.sound("combo", { pitch = 1 + math.min(e.n, 10) * 0.05 })
		elseif e.kind == "knot" then
			kit.shake(16, 0.35)
			if Camera and not Theme.calm then pcall(Camera.shake, 0.25, 0.3) end
			burst("splinter", 16)
			Theme.sound("knot")
			kit.rumble(0.8, 0.6, 0.25)
			kit.shout("Knot!", C.inkRed)
		elseif e.kind == "shaved" then
			Theme.sound("perfect")
			kit.shout("Over it, by a whisker", C.inkGreen)
		elseif e.kind == "crack" then
			rig:crack(inner.x)
			Theme.sound("crack")
			kit.shake(26, 0.5)
			if Camera and not Theme.calm then pcall(Camera.shake, 0.45, 0.45) end
			kit.rumble(1, 0.8, 0.35)
			burst("splinter", 26)
			kit.shout(if e.n == 1 then "It cracked" elseif e.n == 2 then "One more and it's kindling" else "Kindling.", C.inkRed)
			if e.n >= 3 then rig.snapped = inner.x end
		elseif e.kind == "warn" then
			Theme.sound("knot", { vol = 0.4, pitch = 0.7 })
			kit.rumble(0.3, 0.5, 0.2)
		elseif e.kind == "saved" then kit.shout("Saved it", C.inkGreen)
		elseif e.kind == "bolt" then
			rig:bolt()
			Theme.sound("bolt")
			kit.flash(Theme.hex("#cfe0ff"), if Theme.calm then 0.12 else 0.35)
			kit.shake(18, 0.3)
			burst("spark", 14, { color = Theme.hex("#cfe0ff") })
		elseif e.kind == "lost" and e.n >= 3 then Theme.sound("back", { vol = 0.5 }) end
	end
	-- a finger is on the chisel itself: its height on the wood in the picture is the radius it asks for
	function V.pointer(_, py)
		local at = math.clamp(inner.x, 0, 1)
		local _, y0 = px(rig:tip(at, 0))
		local _, y1 = px(rig:tip(at, 1))
		return { target = math.clamp((y0 - py) / math.max(1, y0 - y1), 0, 1) }
	end
	function V.axis(_, y) return { y = y, guide = true } end
	function V.progress() return inner.x end
	function V.render(dt)
		if not live then return end
		if inner.done then
			if not fin then
				fin = 0
				halo.Visible, gauge.Visible = false, false
				if not inner.broken then puff:Emit(14) end
				if V.lathe then V.lathe:stop(1.1) V.lathe = nil end
			end
			fin += dt
			rig.finish = fin
			if fin > (if inner.broken then 1.1 elseif quick then 1.0 else 1.9) then sim.done = true end
		end
		if outline then
			chalkT += dt
			local k = chalkT / chalkLen
			if k >= 1.25 or inner.t > 0 then
				rig:chalk(outline, nil)
				outline = nil
				burst("splinter", 10)
				puff:Emit(12)
				Theme.sound("knot", { vol = 0.35, pitch = 1.3 })
			else
				rig:chalk(outline, k)
				halo.Visible = false
				hiss -= dt
				if hiss <= 0 and k < 1 then
					hiss = 0.16
					Theme.sound("paper", { vol = 0.25, pitch = 1.5 })
				end
			end
		elseif rig.wide then
			rig.wide = if rig.wide > 0.01 then rig.wide * math.exp(-dt * 7) else nil
			halo.Visible = not fin
		end
		rig:draw(inner, dt, move)
		if outline then return end
		local out = rig.out
		dust.CFrame = CFrame.new(out.tip) * CFrame.Angles(-0.7, 0, 0)
		local cutting = out.peel ~= nil
		puff.Rate = if cutting then 10 + (1 - inner.edge) * 26 else 0
		-- the lathe's own noises: the foot, the pole, the shaving
		if out.beat then
			Theme.sound("step_wood", { vol = 0.3, pitch = if rig.horse then 1.1 else 0.62 }) -- the treadle, or the clamp biting
			if inner.strain > 0.45 then Theme.sound("creak", { vol = 0.25 + inner.strain * 0.4, pitch = 1.1 + inner.strain * 0.3 }) end
		end
		if cutting then
			hiss -= dt
			if hiss <= 0 then
				hiss = 0.19
				Theme.sound("shave", { vol = 0.35 + math.min(0.5, math.max(0, -(inner.err or 0)) * 3), pitch = 0.85 + inner.edge * 0.5 })
			end
		end
		if V.lathe and V.lathe.set then V.lathe:set({ pitch = inner.speed * (1 - inner.strain * 0.2) * (if out.push then 1 else 1.25) }) end
		if fin then return end
		local x, y = px(rig:tip(math.clamp(inner.x, 0, 1), inner.edge - (inner.err or 0)))
		halo.Position = UDim2.fromOffset(x, y)
		local good = inner.q and inner.q > 0.97
		haloS.Color = if good then C.brassLight elseif (inner.err or 0) < 0 then Theme.hex("#e0452c") else C.honey
		haloS.Transparency = if good then 0.05 else 0.45
		merc.Size = UDim2.fromOffset(36, 30 + inner.strain * 484)
		if (inner.hum or 0) > 0.2 and not Theme.calm and math.floor(inner.t * 30) % 4 == 0 then burst("spark", 1, { color = Theme.hex("#cfe0ff"), speed = 0.5 }) end
	end
	function V.stop()
		if not live then return end
		live = false
		if V.lathe then V.lathe:stop(0.4) end
		for i = #undo, 1, -1 do undo[i]() end
		if Camera then
			pcall(Camera.release, 0.6)
			pcall(Camera.setUIMode, false, "carve")
		end
		local function back()
			if pending ~= back then return end
			pending = nil
			rig:restore()
			folder:Destroy()
		end
		pending = back
		task.delay(0.6, back) -- once the camera has left
	end
	V.debugSim, V.debugPx, V.debugRig = inner, px, rig
	return V
end
