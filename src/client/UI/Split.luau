--!nonstrict
-- MORNING JOB: split a log at the stump. Owner: bench. Rules: Shared/SplitSim. Picture: Shared/SplitRig over world/Bench.luau. Opened by the server (Open "Split") after the Workbench asked for it.
-- One button: A or RT on a pad, a click or Space, a tap. d = { id, seed, mat }. Sends Morning { job = "split", id, q }. The server decides what it was worth.
local Theme = require("./Theme")
local Sim = require(game:GetService("ReplicatedStorage").Shared.SplitSim)
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local W, H = 1800, 984
return function(ui, d)
	d = d or {}
	local root = Theme.stage(ui.canvas, W, H, { name = "Split", pad = 16 })
	local p = { root = root, style = "rise", dim = 0 }
	local sim = Sim.new(d.seed or 1, ui.assist and ui.assist() or 0)
	local map = require(game:GetService("ReplicatedStorage").Shared.WorkPlace).findStump(workspace, ui.data)
	local RS, Run, UIS = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("UserInputService")
	local rig, folder, Camera
	pcall(function()
		folder = Instance.new("Folder")
		folder.Name = "Split"
		folder.Parent = workspace
		local stage = ui.data and ui.data.stage
		rig = require(RS.Shared.SplitRig).bind(map, { folder = folder, step = stage and (({ 1, 3, 4 })[stage] or 5) })
	end)
	pcall(function() Camera = require("../Camera") end)
	local undo = {}
	local gui = ui.canvas:FindFirstAncestorOfClass("ScreenGui")
	for _, v in if gui and gui.Parent then gui.Parent:GetDescendants() else {} do
		if v.Name == "Vignette" and v:IsA("Frame") and v.Visible then
			v.Visible = false
			table.insert(undo, function() v.Visible = true end)
		end
	end
	local function aspect()
		local c = workspace.CurrentCamera
		local v = c and c.ViewportSize
		return if v and v.Y > 1 then v.X / v.Y else W / H
	end
	if rig and Camera then
		pcall(Camera.setUIMode, true, "split")
		pcall(Camera.cutscene, function() return rig:camera(aspect()) end, { hold = true, sway = 0.1, blend = 0.6 })
	end
	-- words: what to do, and how it went
	local slip = Theme.slate(root, W / 2 - 430, H - 128, 860, 100, { z = 4 })
	local say = text(slip, "Swing when the edge lies on the crack", 100, 0, 740, 100, { font = F.body, size = 38, align = "c", v = "m", scaled = true, z = 5 })
	if Theme.device() ~= "touch" then Theme.glyph(slip, "Confirm", 54, 50, 66, { z = 6 }) end
	local word = text(root, "", W / 2 - 400, 90, 800, 110, { font = F.title, size = 88, color = C.paperLight, align = "c", v = "m", z = 6, stroke = 6, strokeColor = C.shadow, strokeTrans = 0.1 })
	-- without the stage there is still the game: a crack and an edge
	local flat = if rig then nil else box(root, W / 2 - 300, H / 2 - 60, 600, 120, { color = Theme.hex("#c79c68"), corner = 20, z = 3 })
	local edge = flat and box(flat, 300, 60, 10, 150, { color = C.white, anchor = { 0.5, 0.5 }, z = 5 })
	if flat then box(flat, 300 + sim.crack * 1000, 60, 6, 120, { color = C.shadow, anchor = { 0.5, 0.5 }, z = 4 }) end
	local sent, over = false, 0
	local touched = nil
	p.destroy = function() if not sent and (touched == nil or os.clock() - touched < 0.6) then ui.send("Morning", { job = "split", id = d.id, leave = true }) end end -- put away untouched: it can be done later
	local function strike()
		touched = touched or os.clock() -- (the finger on the way out is a tap as well)
		if sim:press() then Theme.sound("whoosh", { vol = 0.6, pitch = 0.8 }) end
	end
	function p.action(a) if a == "Confirm" or a == "Cast" then strike() end end
	ui.bin:add(UIS.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then strike() end
	end))
	local function move(ps, cfs) workspace:BulkMoveTo(ps, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	local Controls = nil
	pcall(function() Controls = require("../Controls") end)
	ui.bin:add(Run.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 1 / 20)
		for _, e in sim:step(dt) do
			if e.kind == "blow" then
				if rig then rig:blow(e.q) end
				word.Text = if e.q > 0.85 then "Clean" elseif e.q > 0.4 then "It gives" else "Off the grain"
				word.TextColor3 = if e.q > 0.4 then C.paperLight else C.honey
				Theme.pop(word, 1.25, 0.2)
				Theme.sound("knot", { vol = 0.6 + 0.4 * e.q, pitch = 0.75 + 0.2 * e.q })
				if Camera and not Theme.calm then pcall(Camera.shake, 0.12 + 0.2 * e.q, 0.25) end
				if Controls and Controls.rumble then pcall(Controls.rumble, 0.4 + 0.5 * e.q, 0.3, 0.12) end
			elseif e.kind == "split" then
				sim.n = e.n
				word.Text = if e.n == 3 then "Three good lengths" elseif e.n == 2 then "Two lengths" else "One, and some kindling"
				say.Text = if e.n == 3 then "Straight as a ruler." elseif e.n == 2 then "The rest will do for the fire." else "The fire will be pleased."
				Theme.sound("crack")
				Theme.sound(if e.n > 1 then "perfect" else "good", { vol = 0.6 })
				if not sent then
					sent = true
					ui.send("Morning", { job = "split", id = d.id, q = sim:score() })
				end
			end
		end
		if rig then rig:draw(sim, dt, move) elseif edge then edge.Position = UDim2.fromOffset(300 + sim.aim * 1000, 60) end
		if sim.done then
			over += dt
			if over > 2.4 then ui.close() end -- not straight into a new wand, which nobody had asked for (there was a menu here once)
		end
	end))
	local function leave()
		for _, f in undo do f() end
		undo = {}
		if Camera then
			pcall(Camera.release, 0.6)
			pcall(Camera.setUIMode, false, "split")
		end
		task.delay(0.6, function()
			if rig then rig:restore() end
			if folder then folder:Destroy() end
		end)
	end
	ui.bin:add(leave)
	p.debug = function() return sim, rig end
	return p
end
