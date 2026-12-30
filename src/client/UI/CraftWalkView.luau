--!nonstrict
-- The four hand games over the long bench. Owner: next chat. The games, their rules and their scores are the old ones (CarveView, CoreView, BindView, FlickView); only the picture changes:
-- (30 Dec: only the carving still is; the core, the binding and the first spell are UI/PlayView, played in the room itself, and these slates are what is left when that cannot be.)
-- the desk is cleared away, client/CraftStage shows both hands doing the work, and the game's own drawing becomes a small slate at the side. A finger still works anywhere on the screen, exactly as far as before.
-- local w = View.open(ui, root, job, design) → { beat, close } or nil (no long bench: UI/Bench uses its old pictures).    View[id](area, p, kit) → the view UI/Bench wants
local Theme = require("./Theme")
local C, box = Theme.C, Theme.box
local plain = { carve = require("./CarveView"), core = require("./CoreView"), bind = require("./BindView"), flick = require("./FlickView") }
local PlayView = require("./PlayView") -- all but the carving are played with the hand itself (Shared/CraftPlay)
local View = {}
local Stage = nil
local data, tint = nil, nil
-- where the slate stands: k = its size, x, y = its corner in the area, cut = the part of the old drawing it shows {x, y, w, h}
local SLATE = {
	carve = { k = 0.4, x = 1240, y = 0, cut = { 180, 60, 1480, 630 } },
	core = { k = 0.46, x = 1440, y = 0, cut = { 490, -64, 860, 860 } },
	bind = { k = 1, x = 0, y = 0 },
	flick = { k = 0.62 },
}

function View.open(ui, root, job, design)
	local S = ui.optional("CraftStage")
	if not S or not S.open then return nil end
	local ok, on = pcall(S.open, { wood = job.wood, core = job.core, rune = design.rune, handle = design.handle, pattern = design.pattern, id = job.jobId })
	if not ok or not on then
		if not ok then
			warn("[CraftWalkView] " .. tostring(on))
			pcall(S.close, true)
		end
		return nil
	end
	Stage = S
	data = ui.data
	local okI, Items = pcall(function() return require(game:GetService("ReplicatedStorage").Shared.Items) end)
	local core = okI and Items.materials[job.core]
	tint = if core and job.core ~= "none" and core.color then core.color else "#ffb45a"
	local undo = {}
	local function hide(i, prop, v)
		if not i or i[prop] == v then return end
		local was = i[prop]
		i[prop] = v
		table.insert(undo, function() if i.Parent then i[prop] = was end end)
	end
	hide(root:FindFirstChild("Desk"), "Visible", false)
	local gui = root:FindFirstAncestorOfClass("ScreenGui")
	local layer = gui and gui.Parent
	local function clear() -- the panel fades its veil and blur in over a third of a second: look again
		if not root.Parent then return end
		for _, v in if layer then layer:GetDescendants() else {} do if v.Name == "Vignette" and v:IsA("Frame") then hide(v, "Visible", false) end end
		hide(game:GetService("Lighting"):FindFirstChild("PanelBlur"), "Enabled", false)
	end
	clear()
	task.delay(0.1, clear)
	task.delay(0.4, clear)
	return { beat = S.beat, good = S.good, close = function()
		for i = #undo, 1, -1 do undo[i]() end
		undo = {}
		S.close()
	end }
end

local function make(id)
	return function(area, p, kit)
		if id ~= "carve" and Stage.play and data then
			local ok, V = pcall(PlayView.make(id, Stage, data, tint), area, p, kit)
			if ok and V then return V end
			if not ok then warn("[PlayView] " .. tostring(V)) end
			for _, f in area:GetChildren() do if f.Name == "Prompt" then f:Destroy() end end
		end
		local q = SLATE[id]
		local k = q.k
		local cut = q.cut or { 0, 0, p.w, p.h }
		local ox, oy = (q.x or 0) - cut[1] * k, (q.y or 0) - cut[2] * k -- the old drawing's own corner, in the area
		-- the slate: a frame in the area, clipped, and inside it the old drawing at its own size, scaled down
		local frame = box(area, q.x or 0, q.y or 0, cut[3] * k, cut[4] * k, { z = 6, name = "Slate", clip = q.cut ~= nil, corner = if q.cut then 18 else nil })
		if q.cut then
			frame.BackgroundColor3, frame.BackgroundTransparency = C.shadow, 0.25
			Theme.stroke(frame, 4, C.brassDark, 0.1)
		end
		local inner = box(frame, -cut[1] * k, -cut[2] * k, p.w, p.h, { name = "Inner" })
		local scale = Instance.new("UIScale")
		scale.Scale = k
		scale.Parent = inner
		local mine = setmetatable({}, { __index = kit })
		mine.motes = { burst = function(_, kind, x, y, n, o)
			o = table.clone(o or {})
			o.size, o.speed = (o.size or 1) * math.max(k, 0.6), (o.speed or 1) * math.max(k, 0.6)
			kit.motes:burst(kind, ox + x * k, oy + y * k, n, o)
		end }
		function mine.praise(str, n, x, y, col) kit.praise(str, n, if id == "bind" then x elseif id == "carve" then 420 else p.w / 2 + 60, if id == "bind" then y else 40, col) end
		local V = plain[id](inner, p, mine)
		local sim = V.sim
		-- UI/Bench hears "done" only when the hands have finished what the player began
		local shown, waited = false, 0
		V.sim = setmetatable({ done = false }, { __index = sim })
		V.sim.score = function() return sim:score() end
		V.sim.jolt = function(_, a) sim:jolt(a) end
		if not V.stepWith then V.stepWith = function(dt, inp) return if sim.done then {} else sim:step(dt, inp) end
		else
			local step = V.stepWith
			V.stepWith = function(dt, inp) return if sim.done then {} else step(dt, inp) end
		end
		if id == "bind" then -- the rune hangs in the air like hot metal over the wand: no slab of wood behind it
			for _, f in inner:GetChildren() do if f:IsA("GuiObject") and f.Name ~= "Rune" and f.AbsoluteSize.X >= 0 and f.Size.X.Offset > 900 then f.Visible = false end end
			local veil = box(inner, p.w / 2, 362, 700, 700, { color = C.shadow, trans = 0.78, corner = 0.5, anchor = { 0.5, 0.5 }, z = 1 })
			veil.Name = "Veil"
		elseif id == "flick" then -- the real wand is in the real hand: only the rings are drawn
			for _, n in { "Shelf", "Swing" } do local f = inner:FindFirstChild(n) if f then f.Visible = false end end
			for _, f in inner:GetChildren() do if f:IsA("GuiObject") and f.AnchorPoint.Y == 1 then f.Visible = false end end
		end
		local gui = area:FindFirstAncestorOfClass("ScreenGui")
		local render = V.render
		function V.render(dt)
			Stage.work(id, if sim.done then 1 else math.clamp(V.progress(), 0, 1) * 0.94)
			if sim.done then
				waited += dt
				if not shown then
					shown = true
					Theme.tween(frame, 0.35, { Position = frame.Position + UDim2.fromOffset(0, -p.h * 1.3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
				if sim.broken or Stage.done(id) or waited > 9 then V.sim.done = true end
			elseif id == "flick" and gui then -- the rings close on the tip of the wand, wherever the hand has it
				local tip, cam = Stage.pixel("tip"), workspace.CurrentCamera
				if tip and cam and area.AbsoluteSize.X > 2 then
					local v = cam:WorldToViewportPoint(tip)
					local u = area.AbsoluteSize.X / p.w
					local x, y = (v.X - area.AbsolutePosition.X) / u, (v.Y - area.AbsolutePosition.Y - (if gui.IgnoreGuiInset then 0 else gui.AbsolutePosition.Y)) / u
					if v.Z > 0 then
						ox, oy = math.clamp(x, 300, p.w - 300) - p.w / 2 * k, math.clamp(y, 120, p.h - 120) - 300 * k
						frame.Position = UDim2.fromOffset(ox, oy)
					end
				end
			end
			render(dt)
		end
		return V
	end
end
for id in plain do View[id] = make(id) end
return View
