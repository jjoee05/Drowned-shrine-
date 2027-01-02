--!nonstrict
-- MORNING JOB: melt scrap brass at the binding furnace (from the second shop on). Owner: bench. The furnace, its bellows and its temper are forge's: client/ForgeView. Opened by server/Morning (Open "Melt").
-- One button, in a steady breath: A or RT on a pad, a click or Space, a tap. Hammering makes the furnace sulk. d = { id, seed }. Sends Morning { job = "brass", id, q }.
local Theme = require("./Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local W, H = 1800, 984
return function(ui, d)
	d = d or {}
	local root = Theme.stage(ui.canvas, W, H, { name = "Melt", pad = 16 })
	local p = { root = root, style = "rise", dim = 0 }
	local Run, UIS = game:GetService("RunService"), game:GetService("UserInputService")
	local FV = nil
	pcall(function()
		local v = require("../ForgeView")
		if v.show({ wood = "ash", core = "none", handle = "brass" }, "leaf", { metal = true, eager = true }) then FV = v end
	end)
	local undo = {}
	local gui = ui.canvas:FindFirstAncestorOfClass("ScreenGui")
	for _, v in if gui and gui.Parent then gui.Parent:GetDescendants() else {} do
		if v.Name == "Vignette" and v:IsA("Frame") and v.Visible then
			v.Visible = false
			table.insert(undo, function() v.Visible = true end)
		end
	end
	local slip = Theme.slate(root, W / 2 - 430, H - 128, 860, 100, { z = 4 })
	local say = text(slip, "Work the bellows in a slow, steady beat", 100, 0, 740, 100, { font = F.body, size = 38, align = "c", v = "m", scaled = true, z = 5 })
	if Theme.device() ~= "touch" then Theme.glyph(slip, "Confirm", 54, 50, 66, { z = 6 }) end
	local word = text(root, "", W / 2 - 400, 90, 800, 110, { font = F.title, size = 88, color = C.paperLight, align = "c", v = "m", z = 6, stroke = 6, strokeColor = C.shadow, strokeTrans = 0.1 })
	-- without the furnace on stage: a bar that glows
	local bar = if FV then nil else box(root, W / 2 - 400, H / 2 - 30, 800, 60, { color = C.shadow, corner = 14, z = 3 })
	local fill = bar and box(bar, 6, 6, 1, 48, { color = Theme.hex("#ff9a3c"), corner = 10, z = 4 })
	local t, last, sum, n, sulks, melt, fire, over, sent = 0, -9, 0, 0, 0, 0, 0.35, nil, false
	local function score() return if n > 0 then math.clamp(sum / n - 0.15 * sulks, 0, 1) else 0 end
	local function finish()
		if over then return end
		over = 0
		local q = score()
		word.Text = "It runs like honey"
		word.TextColor3 = C.paperLight
		say.Text = if q >= 0.75 then "Three good fittings." elseif q >= 0.4 then "Two fittings, and a puddle." else "One fitting. It is a thimble."
		Theme.pop(word, 1.25, 0.25)
		Theme.sound(if q >= 0.4 then "perfect" else "good", { vol = 0.6 })
		if not sent then
			sent = true
			ui.send("Morning", { job = "brass", id = d.id, q = q })
		end
	end
	local touched = nil
	p.destroy = function() if not sent and (touched == nil or os.clock() - touched < 0.6) then ui.send("Morning", { job = "brass", id = d.id, leave = true }) end end -- put away untouched: it can be done later
	local function pump()
		touched = touched or os.clock() -- (the finger on the way out is a tap as well)
		if over or t < 0.4 then return end
		local gap = t - last
		if gap < 0.05 then return end -- one press that arrives twice
		local s = if FV then FV.state() else nil
		if s and s.act ~= "stoke" then return end -- the furnace is still looking up
		last = t
		local q
		if FV then q = FV.pump(1) else
			q = if gap < 0.24 then 0 elseif gap < 0.45 then 0.5 else 1
			fire = math.min(1.1, fire + 0.15 * q)
			Theme.sound("whoosh", { vol = 0.5, pitch = 0.6 })
		end
		sum += q
		n += 1
		word.Text = if q >= 0.75 then "" else "Let it breathe"
		word.TextColor3 = C.honey
	end
	function p.action(a) if a == "Confirm" or a == "Cast" then pump() end end
	ui.bin:add(UIS.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then pump() end
	end))
	if FV then ui.bin:add(FV.changed:Connect(function(what)
		if what == "sulk" then
			sulks += 1
			word.Text = "It is sulking"
			word.TextColor3 = C.honey
		elseif what == "melted" then finish() end
	end)) end
	ui.bin:add(Run.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 1 / 20)
		t += dt
		if FV then
			local s = FV.state()
			if s and not over and s.melt >= 1 then finish() end
		elseif not over then
			fire = math.max(0.35, fire - dt * (0.05 + 0.05 * fire))
			melt = math.min(1, melt + dt * math.max(0, fire - 0.6) * 0.55)
			fill.Size = UDim2.fromOffset(788 * math.max(0.01, melt), 48)
			if melt >= 1 then finish() end
		end
		if over then
			over += dt
			if over > 1.9 then ui.close() end -- not straight into a new wand, which nobody had asked for (there was a menu here once)
		end
	end))
	ui.bin:add(function()
		for _, f in undo do f() end
		undo = {}
		if FV then pcall(FV.hide) end
	end)
	p.debug = function() return { t = t, last = last, n = n, over = over, furnace = FV ~= nil } end
	return p
end
