--!nonstrict
-- The title: a crooked hanging sign over the live view of Lantern Lane, New / Continue, and who is here. Owner: panels.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Motes = require("./Motes")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
return function(ui)
	local root = box(ui.canvas, 0, 0, 0, 0, { name = "Title" })
	root.Size = UDim2.fromScale(1, 1)
	-- dusk gathers at the edges so the letters read over any street
	local shade = box(root, 0, 0, 0, 0, { color = C.shadow, grad = { C.shadow }, gradTrans = { 0.25, 0.85, 1 }, z = 1 })
	shade.Size = UDim2.new(1, 0, 0.55, 0)
	local shade2 = box(root, 0, 0, 0, 0, { color = C.shadow, grad = { C.shadow }, gradTrans = { 1, 0.7, 0.2 }, z = 1 })
	shade2.Size, shade2.Position = UDim2.new(1, 0, 0.5, 0), UDim2.fromScale(0, 0.5)
	-- the sign
	local SW, SH = 1260, 330
	local hang = box(root, 0, 0, SW, SH + 90, { anchor = { 0.5, 0 }, z = 5, name = "Hang" })
	hang.Position = UDim2.new(0.5, 0, 0, -10)
	for _, x in { 210, SW - 210 } do
		for i = 0, 5 do
			box(hang, x, i * 17, 15, 22, { corner = 0.5, stroke = 5, strokeColor = if i % 2 == 0 then C.brass else C.brassDark, anchor = { 0.5, 0 }, z = 1 })
		end
	end
	local sign = box(hang, 0, 92, SW, SH, { z = 2, rot = -1.4, name = "Sign" })
	box(sign, 16, 22, SW, SH, { color = C.shadow, trans = 0.5, corner = 26 })
	for i = 0, 2 do -- three planks that never quite agreed
		Theme.wood(sign, ({ 14, 0, 26 })[i + 1], i * 108, ({ SW - 34, SW, SW - 60 })[i + 1], 114, { tone = ({ "walnut", "red", "walnut" })[i + 1], seed = 31 + i * 4, z = 2, corner = 10 })
	end
	for _, q in { { 44, 54 }, { SW - 60, 54 }, { 40, 160 }, { SW - 40, 160 }, { 60, 270 }, { SW - 70, 270 } } do Theme.nail(sign, q[1], q[2], 20, 6) end
	-- lettering, painted one letter at a time by somebody without a ruler
	local r = Theme.rng(12)
	local letters = {}
	local function row(str, y, size, gap, color)
		local widths = { T = 0.6, h = 0.55, e = 0.48, C = 0.68, r = 0.42, o = 0.53, k = 0.52, d = 0.56, W = 0.95, a = 0.5, n = 0.57, [" "] = 0.34 }
		local total = 0
		for ch in string.gmatch(str, ".") do total += (widths[ch] or 0.55) * size + gap end
		local x = SW / 2 - total / 2
		for ch in string.gmatch(str, ".") do
			local w = (widths[ch] or 0.55) * size
			if ch ~= " " then
				local f = box(sign, x + w / 2, y + r(-7, 7), w + 60, size * 1.5, { anchor = { 0.5, 0.5 }, rot = r(-7, 7), z = 8 })
				local up = Theme.new("UIScale", { Parent = f, Scale = size / 100 })
				f.Size = UDim2.fromOffset((w + 60) * 100 / size, 150)
				text(f, ch, 6, 9, (w + 60) * 100 / size, 150, { font = F.title, size = 100, color = Theme.hex("#170b05"), align = "c", v = "m", wrap = false, trans = 0.3 })
				local l = text(f, ch, 0, 0, (w + 60) * 100 / size, 150, { font = F.title, size = 100, color = color, align = "c", v = "m", wrap = false, z = 2, stroke = 2.5, strokeColor = Theme.hex("#5a3208"), strokeTrans = 0.1 })
				Theme.grad(l, { Theme.hex("#fff3cf"), Theme.hex("#ffd67e"), Theme.hex("#e09a35") }, 90)
				table.insert(letters, { f = f, home = f.Position, rot = f.Rotation, up = up, s = size / 100 })
			end
			x += w + gap
		end
	end
	row("The", 62, 74, 2, C.white)
	row("Crooked Wand", 192, 158, 0, C.white)
	local function cascade()
		for i, L in letters do
			L.up.Scale = 0
			L.f.Rotation = L.rot + 40
			Theme.tween(L.up, 0.5, { Scale = L.s }, Enum.EasingStyle.Back, nil, 0.35 + i * 0.055)
			Theme.tween(L.f, 0.6, { Rotation = L.rot }, Enum.EasingStyle.Back, nil, 0.35 + i * 0.055)
			task.delay(0.42 + i * 0.055, function() if L.f.Parent then Theme.sound("wood", { vol = 0.35, pitch = 0.9 + i * 0.03 }) end end)
		end
	end
	text(sign, "Wands made, mended and regretted", 0, 262, SW, 48, { font = F.italic, size = 32, color = C.honey, align = "c", v = "m", z = 8 })
	local motes = Motes.new(root, 40)
	ui.bin:add(function() motes:destroy() end)
	local t0 = os.clock()
	local nextGlint = 3
	ui.bin:add(RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = if Theme.calm then 0.2 else 1
		hang.Rotation = math.sin(t * 0.9) * 1.1 * k * (1 + 3 * math.exp(-t * 1.1))
		if t > nextGlint then
			nextGlint = t + 2.6
			local L = letters[1 + math.floor(t * 7) % #letters]
			local cs = Theme.scaleFor(ui.gui.AbsoluteSize)
			local p = (L.f.AbsolutePosition + L.f.AbsoluteSize * Vector2.new(0.6, 0.35) - ui.canvas.AbsolutePosition) / cs
			motes:burst("spark", p.X, p.Y, 7, { size = 0.8, speed = 0.5 })
		end
	end))
	-- the menu: slips under the sign
	local menu = box(root, 0, 0, 620, 330, { anchor = { 0.5, 0 }, z = 6, name = "Menu" })
	menu.Position = UDim2.new(0.5, 0, 0.5, -12)
	-- who is here
	local guest = box(root, 0, 0, 470, 330, { anchor = { 1, 1 }, z = 6, name = "Guests" })
	guest.Position = UDim2.new(1, -56, 1, -60)
	local p = { root = root, style = "pop", selfOpen = true, context = "ui", full = true, dim = 0 }
	local sig
	local function send(newGame)
		if p.sent then return end
		p.sent = true
		Theme.sound("bell")
		ui.send("Begin", { newGame = newGame })
		task.delay(6, function() p.sent = false end)
	end
	local confirm = false
	local function draw()
		local t = ui.data.title or {}
		local s = t.save
		local host = t.host == nil or t.host == ui.me
		local key = table.concat({ tostring(t.host), tostring(t.ready), tostring(s and s.day), tostring(s and s.coins), tostring(confirm), tostring(host) }, "|")
		if key == sig then return end
		sig = key
		Theme.clear(menu)
		p.first = nil
		if t.ready == false then
			local c = Theme.parchment(menu, 60, 30, 500, 96, { seed = 4, rot = -0.8 })
			text(c, "Finding last night's ledger…", 20, 0, 460, 96, { font = F.hand, size = 36, align = "c", v = "m" })
		elseif not host then
			local c = Theme.parchment(menu, 10, 20, 600, 150, { seed = 6, rot = -0.8 })
			text(c, (t.hostName or "The shopkeeper") .. " has the key", 20, 14, 560, 60, { font = F.head, size = 42, align = "c", v = "m", scaled = true })
			text(c, "The shutters go up in a moment.", 20, 78, 560, 50, { font = F.hand, size = 32, align = "c", v = "m", color = C.inkSoft })
		elseif confirm then
			local c = Theme.parchment(menu, 0, 0, 620, 130, { seed = 7, rot = 0.5, tone = "rose" })
			text(c, "Start again from the stool?", 20, 12, 580, 54, { font = F.head, size = 42, align = "c", v = "m" })
			text(c, `Day {s and s.day or 1} and everything in it will be gone.`, 20, 68, 580, 44, { font = F.hand, size = 32, align = "c", v = "m", color = C.inkRed, scaled = true })
			p.first = Theme.brassButton(menu, 0, 156, 300, 84, { text = "Keep it", on = function()
				confirm = false
				draw()
			end })
			Theme.brassButton(menu, 320, 156, 300, 84, { text = "Start again", color = "red", on = function() send(true) end })
		else
			local y = 0
			if s then
				p.first = Theme.brassButton(menu, 0, 0, 620, 104, { text = "Continue", size = 58, on = function() send(false) end })
				local q = Theme.parchment(menu, 60, 98, 500, 78, { tone = "old", seed = 3, rot = 0.7, z = 0 })
				text(q, `Day {s.day or 1} · {s.shop or "the stool"} · {s.coins or 0} coins`, 16, 18, 468, 52, { font = F.hand, size = 32, align = "c", v = "m", scaled = true, color = C.inkSoft })
				y = 200
			end
			local b = Theme.brassButton(menu, if s then 90 else 0, y, if s then 440 else 620, if s then 80 else 104, { text = if s then "A new shop" else "Open for business", size = if s then 40 else 56, color = if s then "dark" else nil, on = function()
				if s then
					confirm = true
					draw()
				else send(true) end
			end })
			p.first = p.first or b
		end
		if p.token then
			p.token.first = p.first
			Theme.focus(p.first)
		end
	end
	local gsig
	local function guests()
		local list = {}
		for uid, q in ui.data.players or {} do table.insert(list, { uid = uid, name = q.name or "Somebody", coat = q.coat or 1 }) end
		if #list == 0 then for i, q in Players:GetPlayers() do table.insert(list, { uid = tostring(q.UserId), name = q.DisplayName or q.Name, coat = i }) end end
		table.sort(list, function(a, b) return a.coat < b.coat end)
		local k = ""
		for _, q in list do k ..= q.uid .. q.coat .. "|" end
		if k == gsig then return end
		gsig = k
		Theme.clear(guest)
		local h = 86 + #list * 56
		local c = Theme.parchment(guest, 0, 330 - h, 470, h, { seed = 14, rot = 1.1, tone = "old", mug = false })
		text(c, if #list > 1 then "On the bench tonight" else "On the bench tonight, alone", 30, 14, 410, 48, { font = F.head, size = 34, color = C.inkSoft, scaled = true })
		for i, q in list do
			local col = Theme.ink[(q.coat - 1) % 4 + 1]
			Theme.waxSeal(c, 52, 60 + i * 56 - 22, 44, { color = col, letter = string.upper(string.sub(q.name, 1, 1)), seed = i * 3 })
			text(c, q.name, 88, 60 + i * 56 - 50, 350, 54, { font = F.hand, size = 34, color = col, v = "m", scaled = true })
		end
		Theme.pop(guest, 0.94)
	end
	-- a line of wisdom, changed now and then
	local small = ui.gui and ui.gui.AbsoluteSize.Y < 560 -- a phone: bigger words, on two lines if they need them
	local tip = text(root, "", 0, 0, if small then 760 else 900, if small then 120 else 50, { font = F.italic, size = if small then 46 else 31, color = C.waxCandle, z = 6, v = "b", stroke = 2, strokeColor = C.shadow, strokeTrans = 0.4, scaled = true })
	tip.AnchorPoint, tip.Position = Vector2.new(0, 1), UDim2.new(0, 64, 1, -64)
	ui.bin:add(task.spawn(function()
		local ok, Tips = pcall(function() return require(Shared.Story.Tips) end)
		while ok and tip.Parent do
			local ok2, s = pcall(Tips.pick, nil, (ui.data.title and ui.data.title.save and ui.data.title.save.chapter) or 1)
			tip.TextTransparency = 1
			tip.Text = ok2 and s or ""
			Theme.tween(tip, 0.8, { TextTransparency = 0 })
			task.wait(9)
			Theme.tween(tip, 0.6, { TextTransparency = 1 })
			task.wait(0.7)
		end
	end))
	hang.Position = UDim2.new(0.5, 0, 0, -520)
	Theme.tween(hang, 1.1, { Position = UDim2.new(0.5, 0, 0, -10) }, Enum.EasingStyle.Bounce)
	menu.Position = UDim2.new(0.5, 0, 1, 80)
	Theme.tween(menu, 0.6, { Position = UDim2.new(0.5, 0, 0.5, -12) }, Enum.EasingStyle.Back, nil, 1)
	cascade()
	draw()
	guests()
	function p.update(patch)
		if patch.title or patch.phase then draw() end
		if patch.players then guests() end
	end
	function p.back()
		if confirm then
			confirm = false
			draw()
		end
		return true
	end
	function p.closing(done)
		Theme.tween(hang, 0.5, { Position = UDim2.new(0.5, 0, 0, -560) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Theme.tween(menu, 0.4, { Position = UDim2.new(0.5, 0, 1, 120) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Theme.tween(guest, 0.4, { Position = UDim2.new(1, 560, 1, -60) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Theme.tween(shade, 0.5, { BackgroundTransparency = 1 })
		Theme.tween(shade2, 0.5, { BackgroundTransparency = 1 })
		tip.Visible = false
		task.delay(0.55, done)
	end
	return p
end
