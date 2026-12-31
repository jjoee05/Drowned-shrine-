--!nonstrict
-- THE END. Lantern Lane before dawn: thirteen dead shops along the bottom of the screen. The credits go by, and then the names come home, one lamp each, and it gets light. Last, the shop's own account of itself
-- and one button: tomorrow. Owner: story screens. Opened by client/Story after its film (or for somebody who joins during the end).
-- d = Cutscene "Ending" params { wand = first wand sold, creatures = flags.allies, day, sold, duels }; anything missing is read from State.flags or left out. Words: Story/Credits.
-- One press goes straight to the account; there everybody says ready (ReadyUp). Closes only with the phase: there is nothing behind it to go back to.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Ready = require("./Ready")
local C, F, box, text, line, hex, tween = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line, Theme.hex, Theme.tween
local AN = { 0.5, 0.5 }
local SHOPS, GROUND = 13, 930
local ALLIES = {
	{ "unicorn", kind = "The unicorn came as far as the window. Nobody had told it about the queue.", wronged = "The glade is empty. The flowers still lean away from where you stood." },
	{ "troll", kind = "Grumbold sent jam. The label says I HAVE GOT THE FRIEND NOW.", wronged = "The bridge says nothing when you cross it now. It used to." },
	{ "phoenix", kind = "Something warm has moved into the chimney. It sings flat.", wronged = "The chimney is cold. Somebody sweeps it anyway." },
	{ "dragon", kind = "Smoke over the mountain, in rings. It is practising.", wronged = "No smoke over the mountain. People remark on the view." },
	{ "serpent", kind = "The bells rang by themselves on Sunday. All in the right order.", wronged = "Nobody rings at St Bride's now. The water is very flat." },
	{ "wood", kind = "Thirteen trees outside the baker's. Yesterday there were twelve.", wronged = "The wood has moved a little further off. It took the path with it." },
}
local FALLBACK = { { kind = "title", text = "The Crooked Wand", sub = "A shop, in the end" }, { kind = "line", text = "Leave a lamp on." } }

return function(ui, d)
	d = d or {}
	local W, H = ui.canvas.Size.X.Offset, ui.canvas.Size.Y.Offset
	local root = Theme.new("Frame", { Name = "Ending", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("#0a0d1a"), Active = true, ZIndex = 1, Parent = ui.canvas })
	local p = { root = root, selfOpen = true, context = "ui", full = true, dim = 0, openSound = "page" }
	local flags = ui.data.flags or {}
	local okR, Real = pcall(function() return require("../DayEnding") end)
	local real = okR and Real.begin() -- in the real Lane, before the real signs (day, 31 Dec); without one, the street of paper below
	-- ── the sky, night over morning ──────────────────────────────────────────────────────────────────────────
	local bleed = 160 -- past the safe area
	local function sky(cols, z)
		local s = box(root, -bleed, -bleed, W + bleed * 2, H + bleed * 2, { color = C.white, z = z })
		Theme.grad(s, cols, 90)
		return s
	end
	sky({ hex("#5c6f9c"), hex("#a9a0b4"), hex("#f0bd8e"), hex("#ffdca0"), hex("#ffdca0") }, 1)
	local nightSky = sky({ hex("#070a16"), hex("#101834"), hex("#27305a"), hex("#3a3a62"), hex("#3a3a62") }, 2)
	local r = Theme.rng(297)
	local stars = {}
	for i = 1, 70 do
		local s = r(2, 5)
		stars[i] = box(root, r(0, W), r(0, H * 0.62), s, s, { color = hex("#fff3d6"), trans = r(0.1, 0.6), corner = 0.5, z = 3 })
	end
	local moon = box(root, W * 0.83, 150, 92, 92, { grad = { hex("#fdf3d2"), hex("#d8cba4") }, gradRot = 50, corner = 0.5, anchor = AN, z = 3 })
	for i = 1, 3 do box(moon, 46, 46, 92 + i * 34, 92 + i * 34, { color = hex("#fdf3d2"), trans = 0.88 + i * 0.03, corner = 0.5, anchor = AN, z = 0 }) end
	-- ── the Lane ────────────────────────────────────────────────────────────────────────────────────────────
	local lane = Theme.stage(ui.canvas, 1920, 1080, { name = "Lane", pad = 0, z = 4 })
	lane.Parent = root
	for i = -3, 24 do -- roofs behind roofs
		local x, h = i * 96 + r(-20, 20), r(150, 250)
		local b = box(lane, x, GROUND - h, 104, h + 4, { color = hex("#161a30"), z = 1 })
		local rise = r(50, 96)
		for k = 0, 25 do box(lane, x + 52, GROUND - h - (k + 0.5) * rise / 26, 118 * (1 - k / 26) + 3, rise / 26 + 1, { color = hex("#161a30"), anchor = AN, z = 1 }) end
		if r() > 0.5 then box(b, 74, -r(50, 92), 18, 90, { color = hex("#161a30") }) end
	end
	box(lane, -900, GROUND - 200, 3720, 204, { color = hex("#120f1a"), z = 4 }) -- the dark between two houses
	local ground = box(lane, -900, GROUND, 3720, 420, { grad = { hex("#1c1a26"), hex("#0c0a12") }, z = 8 })
	box(ground, 0, 0, 3720, 5, { color = hex("#4a4254") })
	for i = 0, 78 do box(ground, i * 48 + (i % 2) * 8, 18 + (i % 3) * 26, 34, 9, { color = hex("#39334a"), trans = 0.5, corner = 0.5 }) end
	local shops = {}
	local SW = 1920 / SHOPS
	for i = 1, SHOPS do
		local x = (i - 1) * SW + 7
		local w, h = SW - 14, r(176, 250)
		local col = hex(({ "#3b2c33", "#2c3340", "#38313f", "#2f3a36", "#40332e" })[(i * 3) % 5 + 1])
		local f = box(lane, x, GROUND - h, w, h, { z = 5, name = "Shop" .. i, grad = { Theme.shade(col, 1.15), col, Theme.shade(col, 0.6) }, stroke = 2, strokeColor = hex("#120e18") })
		-- a roof that has been leaning on its neighbour for two hundred years
		local tip, rise = w / 2 + r(-16, 16), r(58, 100)
		Theme.texture(f, "ui_wood_v", 0.55, 300, Theme.shade(col, 1.7))
		local beam = hex("#1a1219") -- the timbers, no two the same age
		for _, q in { { 5, h - 118, 5, 4 }, { w - 5, h - 118, w - 5, 4 }, { 5, 7, w - 5, 7 }, { 5, h - 120, w - 5, h - 120 }, { w * 0.72, h - 120, w - 6, 10 }, { w * 0.28, 8, 6, h * 0.24 } } do line(f, q[1], q[2], q[3], q[4], 7, beam, { z = 2 }) end
		for k = 0, 21 do
			local u = k / 21
			local half = (w / 2 + 12) * (1 - u) + 3
			box(lane, x + w / 2 + (tip - w / 2) * u, GROUND - h - u * rise, half * 2 + (k % 3), rise / 21 + 2, { color = Theme.shade(hex("#2b2236"), 0.72 + (k % 3) * 0.2 + r(0, 0.1)), anchor = AN, z = 6, corner = 2 })
		end
		local panes = {}
		for k = 0, 1 do
			local q = box(f, w * (0.11 + k * 0.31), h - 174, w * 0.26, 44, { color = hex("#10121e"), stroke = 3, strokeColor = hex("#15101a"), corner = 3, z = 2 })
			box(q, w * 0.12, 0, 2, 44, { color = hex("#15101a"), z = 3 }) box(q, 0, 21, w * 0.26, 2, { color = hex("#15101a"), z = 3 })
			table.insert(panes, q)
		end
		local shopw = box(f, w * 0.1, h - 80, w * 0.48, 58, { color = hex("#10121e"), stroke = 3, strokeColor = hex("#15101a"), corner = 3, z = 2 })
		for k = 1, 3 do box(shopw, w * 0.12 * k, 0, 2, 58, { color = hex("#15101a"), z = 3 }) end
		table.insert(panes, shopw)
		box(f, w * 0.66, h - 84, w * 0.24, 84, { color = Theme.shade(col, 0.45), stroke = 2, strokeColor = hex("#120e18"), corner = 4, z = 2 })
		local sign = box(f, 2, h - 131, w - 4, 48, { color = hex("#201823"), stroke = 2, strokeColor = hex("#0f0b13"), corner = 3, z = 4 })
		Theme.texture(sign, "ui_wood", 0.5, 256, hex("#8a6a58"))
		local name = text(sign, "", 2, 0, w - 8, 48, { font = F.head, size = 25, lh = 0.84, color = C.brassLight, align = "c", v = "m", scaled = true, min = 14, trans = 1, z = 3 })
		-- the lamp, on its bracket over the door
		local lx, ly = x + w * 0.85, GROUND - 150
		line(lane, lx - 16, ly - 30, lx, ly - 30, 4, hex("#0f0b13"), { z = 7 })
		line(lane, lx, ly - 30, lx, ly - 14, 3, hex("#0f0b13"), { z = 7 })
		local halo = {}
		for k = 1, 9 do halo[k] = box(lane, lx, ly, 26 + k * 24, 26 + k * 24, { color = C.lantern, trans = 1, corner = 0.5, anchor = AN, z = 7 }) end
		local lamp = box(lane, lx, ly, 20, 28, { color = hex("#1b1a26"), corner = 5, stroke = 3, strokeColor = hex("#0f0b13"), anchor = AN, z = 8 })
		local pool = {}
		for k = 1, 5 do pool[k] = box(lane, x + w * 0.62, GROUND + 6 + k * 5, 60 + k * 26, 6 + k * 7, { color = C.lantern, trans = 1, corner = 0.5, anchor = AN, z = 9 }) end
		shops[i] = { panes = panes, name = name, lamp = lamp, halo = halo, pool = pool, sign = sign, lx = lx, ly = ly }
	end
	local lit = 0
	local function morning(k, t) -- 0 night … 1 day
		tween(nightSky, t, { BackgroundTransparency = k }, Enum.EasingStyle.Sine)
		for i, s in stars do tween(s, t, { BackgroundTransparency = math.min(1, 0.25 + k * (0.8 + (i % 5) * 0.2)) }, Enum.EasingStyle.Sine) end
		tween(moon, t, { Position = UDim2.fromOffset(W * 0.83 + k * 70, 150 + k * 330), BackgroundTransparency = k * 0.8 }, Enum.EasingStyle.Sine)
	end
	local function light(i, who, quick)
		local s = shops[i]
		if not s or s.on then return end
		s.on = true
		lit += 1
		local t = if quick then 0.15 else 0.7
		s.name.Text = who or ""
		tween(s.name, t, { TextTransparency = 0 })
		tween(s.sign, t, { BackgroundColor3 = hex("#4b2a1e") })
		s.lamp.BackgroundColor3 = hex("#fff0c0")
		if not quick then Theme.pop(s.lamp, 2.1, 0.6) end
		for k, h in s.halo do tween(h, t, { BackgroundTransparency = 0.86 + k * 0.011 }) end
		for k, q in s.panes do tween(q, t * 1.4, { BackgroundColor3 = if k == 2 then hex("#e2a04c") else hex("#ffcf7a") }, nil, nil, if quick then 0 else k * 0.18) end
		for _, q in s.pool do tween(q, t, { BackgroundTransparency = 0.88 }) end
		morning(0.62 * lit / SHOPS, t * 2)
	end
	local lights = nil -- the shop windows and the sky of that morning (client/EndLights)
	if real then
		local okL, l = pcall(function() return require("../EndLights").begin() end)
		if okL then lights = l else warn("[Ending] " .. tostring(l)) end
		if lights then ui.bin:add(lights.close) end
		root.BackgroundTransparency = 1
		for _, x in root:GetChildren() do if x:IsA("GuiObject") then x.Visible = false end end
		local shade = box(root, -bleed, -bleed, W + bleed * 2, H * 0.62 + bleed, { color = hex("#05060c"), z = 3, name = "Shade" }) -- white words on a street full of windows
		local g = Instance.new("UIGradient")
		g.Rotation, g.Transparency = 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.7, 0.5), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = shade
		local foot = box(root, -bleed, H * 0.66, W + bleed * 2, H * 0.34 + bleed, { color = hex("#05060c"), z = 3, name = "Foot" }) -- the names stand below: over them is the sign they belong to
		local g2 = Instance.new("UIGradient")
		g2.Rotation, g2.Transparency = 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0.2) })
		g2.Parent = foot
	end
	-- ── the words ───────────────────────────────────────────────────────────────────────────────────────────
	local stage = Theme.stage(ui.canvas, 1840, 1040, { name = "Words", pad = 14, z = 10 })
	stage.Parent = root
	local words = box(stage, 0, 0, 1840, 620, { name = "Reel", clip = true })
	local ok, list = pcall(function() return require(Shared.Story.Credits).list end)
	list = ok and type(list) == "table" and #list > 0 and list or FALLBACK
	local finished = false
	local skipB
	local function show(fn, secs) -- one thing on the screen at a time
		local f = box(words, 0, 0, 1840, 620, { name = "Slide" })
		local l = fn(f)
		for _, t in l do
			local to = t.TextTransparency
			t.TextTransparency = 1
			tween(t, 0.6, { TextTransparency = to }, Enum.EasingStyle.Sine)
		end
		task.wait(secs)
		for _, t in l do tween(t, 0.35, { TextTransparency = 1 }, Enum.EasingStyle.Sine) end
		task.wait(0.36)
		f:Destroy()
	end
	local function big(f, s, y, size, o)
		o = o or {}
		if Theme.device() == "touch" then size *= 1.2 end
		return text(f, s, 120, y, 1600, size * 1.35, { font = o.font or F.title, size = size, color = o.color or C.waxCandle, align = "c", v = "m", scaled = true, min = 28, stroke = 2.5, strokeColor = hex("#0a0d1a"), strokeTrans = 0.35 })
	end
	local account
	local n0 = 0 -- how many names have gone by
	local function finale()
		if finished then return end
		finished = true
		Theme.clear(words)
		if skipB then skipB:Destroy() end
		local names = {}
		for _, e in list do if e.kind == "name" then table.insert(names, e.text) end end
		for i = 1, SHOPS do light(i, names[i], true) end
		if real then Real.all() end
		if lights then lights.morning(7) end
		morning(1, 5)
		if real then -- the last thing to look at is the Lane itself, all thirteen lit and the day coming up behind it; the paper can wait
			local foot = root:FindFirstChild("Foot")
			if foot then tween(foot, 1.2, { BackgroundTransparency = 1 }) end
			task.wait(if n0 >= SHOPS then 7.5 else 4)
			if not root.Parent then return end
		end
		-- the account of the shop
		account = box(stage, 0, 0, 1840, 1040, { name = "Account", z = 3 })
		local c = Theme.parchment(account, 200, 26, 1180, 664, { seed = 77, tone = "cream", rot = -0.4, z = 2, lift = 16, mug = false })
		text(c, "The Crooked Wand", 60, 10, 1060, 104, { font = F.title, size = 78, color = C.ink, align = "c", v = "m" })
		text(c, "An honest account, so far", 60, 108, 1060, 44, { font = F.hand, size = 34, color = C.inkSoft, align = "c", v = "m" })
		Theme.rule(c, 340, 162, 500)
		local function count(v) return if type(v) == "table" then #v elseif type(v) == "number" then v else 0 end
		local sold = count(d.sold or flags.sold)
		if sold == 0 then for _, q in ui.data.records or {} do if q.outcome == "sold" then sold += 1 end end end
		local rows = { { "Days open", d.day or ui.data.day or 1, C.ink }, { "Wands sold", sold, C.ink }, { "Duels won", count(d.duels or flags.duels), C.inkGreen }, { "People who came back", (function() local n = 0 for _, r in flags.regulars or {} do if (r.n or 0) > 1 then n += 1 end end return n end)(), C.ink } }
		for i, q in rows do
			local x, y = if i % 2 == 1 then 70 else 620, 186 + ((i - 1) // 2) * 62
			text(c, q[1], x, y, 380, 54, { font = F.body, size = 32, color = C.inkSoft, v = "m", scaled = true })
			text(c, tostring(q[2]), x + 380, y, 104, 54, { font = F.handBold, size = 44, color = q[3], align = "r", v = "m", scaled = true })
		end
		local y = 326
		local allies = type(d.creatures) == "table" and d.creatures or type(flags.allies) == "table" and flags.allies or flags
		local any, step = 0, 0
		for _, a in ALLIES do if a[allies[a[1]]] then step += 1 end end
		step = if step > 5 then 37 else 44 -- six old friends still fit above the wand
		for _, a in ALLIES do
			local s = a[allies[a[1]]]
			if s then
				any += 1
				text(c, s, 70, y, 1040, step - 2, { font = F.hand, size = 32, color = if allies[a[1]] == "kind" then C.inkBlue else C.inkFaint, align = "c", v = "m", scaled = true, min = 24 })
				y += step
			end
		end
		if any < 4 then text(c, "The cat has kept your chair warm. You will not be getting it back.", 70, y, 1040, 42, { font = F.hand, size = 32, color = C.inkBlue, align = "c", v = "m", scaled = true, min = 24 }) end
		local w = type(d.wand) == "table" and d.wand or type(flags.firstWand) == "table" and flags.firstWand or { wood = "twig", core = "none", rune = "none", handle = "bare", name = "A Hedge Twig" }
		local okW, wand = pcall(Draw.wand, c, 590, 556, 460, w, { z = 6, rot = -2, thick = 30 })
		text(c, `{w.name or "A Hedge Twig"}. Sold first, coughed last.`, 70, 590, 1040, 46, { font = F.italic, size = 30, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 24 })
		if okW then -- it coughs
			ui.bin:add(task.delay(2.2, function()
				if not wand.Parent then return end
				Theme.shake(wand, 9, 0.4)
				Theme.sound("forge_cough", { vol = 0.5, pitch = 1.5 })
				for i = 1, 4 do
					local q = box(c, 822, 542, 12, 12, { color = C.ash, trans = 0.35, corner = 0.5, anchor = AN, z = 7 })
					tween(q, 1.4, { Position = UDim2.fromOffset(840 + i * 22, 520 - i * 13), Size = UDim2.fromOffset(20 + i * 9, 20 + i * 9), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, nil, i * 0.07)
				end
			end))
		end
		Theme.open(account, "drop", true)
		Theme.sound("page")
		p.ready = Ready(ui, account, 1420, 400, 400, { text = "Open the shop", waiting = "Five more minutes" })
		p.first = p.ready.button
		if p.token then
			p.token.first = p.first
			Theme.focus(p.first)
		end
	end
	skipB = Theme.brassButton(stage, 1500, 18, 320, 74, { name = "SkipCredits", reach = 16, text = "To the morning", color = "dark", size = 32, z = 20, on = finale })
	p.first = skipB
	-- ── the reel ────────────────────────────────────────────────────────────────────────────────────────────
	root.BackgroundTransparency = if real then 1 else 0
	local curtain = box(root, -bleed, -bleed, W + bleed * 2, H + bleed * 2, { color = hex("#080504"), z = 60, name = "Curtain" })
	tween(curtain, 1.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	ui.bin:add(task.spawn(function()
		local i, n = 1, 0
		while i <= #list and not finished do
			local e = list[i]
			if real then
				local low = e.kind == "name"
				words.Position = UDim2.fromOffset(0, if low then 590 else 0)
				local sh = root:FindFirstChild("Shade")
				if sh and low and not sh:GetAttribute("Gone") then sh:SetAttribute("Gone", true) tween(sh, 1, { BackgroundTransparency = 1 }) end
			end
			if e.kind == "title" then
				show(function(f) return { big(f, e.text or "", 170, 100), big(f, e.sub or "", 330, 46, { font = F.hand, color = C.honey }) } end, 3)
			elseif e.kind == "role" then -- all the roles in a row go up the screen together
				local roles = {}
				while list[i] and list[i].kind == "role" do
					table.insert(roles, list[i])
					i += 1
				end
				i -= 1
				local rowH = 74
				local f = box(words, 0, 620, 1840, #roles * rowH, { name = "Roll" })
				for k, q in roles do
					text(f, q.text or "", 60, (k - 1) * rowH, 830, rowH, { font = F.head, size = 38, color = C.honey, align = "r", v = "m", scaled = true, min = 26, stroke = 2, strokeColor = hex("#0a0d1a"), strokeTrans = 0.4 })
					text(f, q.sub or "", 940, (k - 1) * rowH, 850, rowH, { font = F.hand, size = 38, color = C.waxCandle, v = "m", scaled = true, min = 26, stroke = 2, strokeColor = hex("#0a0d1a"), strokeTrans = 0.4 })
				end
				local secs = 12.5
				tween(f, secs, { Position = UDim2.fromOffset(0, -#roles * rowH) }, Enum.EasingStyle.Linear)
				task.wait(secs)
				f:Destroy()
			elseif e.kind == "name" then
				n += 1
				n0 = n
				light(n, e.text)
				if real then Real.name(n) end
				if lights then lights.on(n) end
				Theme.sound("match", { vol = 0.6 })
				Theme.sound("name", { vol = 0.55, pitch = 0.9 + n * 0.02 })
				show(function(f) return { big(f, e.text or "", 210, 88, { color = C.brassLight }), big(f, e.sub or "", 344, 38, { font = F.hand }) } end, if n == SHOPS then 3.4 elseif real then 2.3 else 1.65) -- in the real Lane one has to get there first
			elseif e.kind == "line" then
				show(function(f) return { big(f, e.text or "", 250, 60, { font = F.head }) } end, 1.7)
			end
			i += 1
		end
		if not finished then
			task.wait(0.3)
			finale()
		end
	end))
	function p.reopen(more) -- the server's numbers may come after the page
		if type(more) == "table" and not finished then for k, v in more do d[k] = v end end
	end
	function p.back()
		if not finished then task.spawn(finale) end
		return true
	end
	function p.action(a) if a == "Confirm" and not finished and Theme.device() ~= "gamepad" then task.spawn(finale) end end
	function p.update(patch) if p.ready then p.ready.update(patch) end end
	function p.closing(done)
		curtain.BackgroundTransparency = 1
		tween(curtain, 0.55, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine)
		if account then Theme.close(account, "drop", nil, true) end
		task.delay(0.6, function()
			if real then Real.done() end
			done()
		end)
	end
	p.lit = function() return lit end
	return p
end
