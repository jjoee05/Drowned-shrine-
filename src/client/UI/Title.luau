--!nonstrict
-- The title: a crooked hanging sign over the live view of Lantern Lane, New / Continue, and who is here. Owner: panels.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Way = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").HallWay)
local Theme = require("./Theme")
local Motes = require("./Motes")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
return function(ui)
	local root = box(ui.canvas, 0, 0, 0, 0, { name = "Title" })
	root.Size = UDim2.fromScale(1, 1)
	-- dusk gathers at the edges so the letters read over any street
	local shade = box(root, 0, 0, 0, 0, { color = C.shadow, grad = { C.shadow }, gradTrans = { 0.25, 0.85, 1 }, z = 1 })
	shade.Position, shade.Size = UDim2.fromScale(-0.15, 0), UDim2.new(1.3, 0, 0.55, 0)
	local shade2 = box(root, 0, 0, 0, 0, { color = C.shadow, grad = { C.shadow }, gradTrans = { 1, 0.7, 0.2 }, z = 1 })
	shade2.Size, shade2.Position = UDim2.new(1.3, 0, 0.5, 0), UDim2.fromScale(-0.15, 0.5)
	-- the name, in gold over the street itself
	local SW, SH = 1500, 330
	local hang = box(root, 0, 0, SW, SH, { anchor = { 0.5, 0 }, z = 5, name = "Hang" })
	local letters = {}
	local function row(str, y, size, gap, z)
		local widths = { C = 0.66, r = 0.4, o = 0.55, k = 0.52, e = 0.47, d = 0.55, W = 0.92, a = 0.46, n = 0.56, [" "] = 0.3 }
		local total = 0
		for ch in string.gmatch(str, ".") do total += (widths[ch] or 0.5) * size + gap end
		local x = SW / 2 - total / 2
		for ch in string.gmatch(str, ".") do
			local w = (widths[ch] or 0.5) * size
			if ch ~= " " then
				local k = size / 100
				local f = box(hang, x + w / 2, y, (w + 60) / k, 150, { anchor = { 0.5, 0.5 }, z = z })
				local up = Theme.new("UIScale", { Parent = f, Scale = k })
				text(f, ch, 1, 3, (w + 60) / k, 150, { font = F.title, size = 100, color = C.shadow, align = "c", v = "m", wrap = false, trans = 0.35 })
				local l = text(f, ch, 0, 0, (w + 60) / k, 150, { font = F.title, size = 100, color = C.white, align = "c", v = "m", wrap = false, z = 2 })
				Theme.grad(l, { Theme.hex("#fffaf0"), Theme.hex("#f3d9a0"), Theme.hex("#c4913f") }, 90)
				table.insert(letters, { f = f, up = up, s = k })
			end
			x += w + gap
		end
	end
	text(hang, "The", 0, 20, SW, 90, { font = F.title, size = 62, color = C.cream, align = "c", v = "m", z = 8 })
	row("Crooked Wand", 168, 178, 6, 8)
	Theme.rule(hang, 330, 268, SW - 660, C.gilt, { z = 8 })
	text(hang, "Wands made, mended and regretted", 0, 284, SW, 50, { font = F.head, size = 42, color = C.cream, align = "c", v = "m", z = 8, stroke = 2, strokeColor = C.glassLow, strokeTrans = 0.35 })
	local function cascade()
		for i, L in letters do
			L.up.Scale = 0
			Theme.tween(L.up, 0.9, { Scale = L.s }, Enum.EasingStyle.Quint, nil, 0.5 + i * 0.06)
		end
	end
	local motes = Motes.new(root, 40)
	ui.bin:add(function() motes:destroy() end)
	local t0 = os.clock()
	local nextGlint = 3
	ui.bin:add(RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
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
		local key = table.concat({ tostring(t.host), tostring(t.ready), tostring(s and s.day), tostring(s and s.coins), tostring(confirm), tostring(host), tostring(t.idle) }, "|")
		if key == sig then return end
		sig = key
		Theme.clear(menu)
		p.first = nil
		if t.ready == false then
			local c = Theme.slate(menu, 60, 30, 500, 96, { seed = 4, rot = -0.8 })
			text(c, "Finding last night's ledger…", 20, 0, 460, 96, { font = F.hand, size = 36, align = "c", v = "m" })
		elseif not host then
			local c = Theme.slate(menu, 10, 20, 600, 150, { seed = 6, rot = -0.8 })
			text(c, (t.hostName or "The shopkeeper") .. " goes first", 20, 14, 560, 60, { font = F.head, size = 42, align = "c", v = "m", scaled = true })
			text(c, if t.idle then "...and seems to have wandered off." else "We open in a moment.", 20, 78, 560, 50, { font = F.hand, size = 32, align = "c", v = "m", color = C.inkSoft })
			if t.idle then
				p.first = Theme.brassButton(menu, 60, 194, 500, 96, { text = "Open my own shop instead", size = 42, name = "Own", on = function()
					if p.taken and os.clock() - p.taken < 5 then return end
					p.taken = os.clock()
					Theme.sound("bell")
					ui.send("Begin", { take = true })
				end })
			end
		elseif confirm then
			local c = Theme.slate(menu, 0, 0, 620, 130, { seed = 7, rot = 0.5, tone = "rose" })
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
				local both = Way.may(s) -- the Guild Hall is open: two ways in (Shared/HallWay)
				p.first = Theme.brassButton(menu, 0, 0, 620, 104, { text = if both then "Straight to my shop" else "Continue", size = if both then 50 else 56, color = "green", name = "Continue", on = function() send(false) end })
				if both then
					Theme.brassButton(menu, 0, 112, 620, 104, { text = "To the Guild Hall", size = 50, name = "Hall", on = function()
						if p.sent then return end
						p.sent = true
						Theme.sound("bell")
						ui.send("TitleHall")
						task.delay(6, function() p.sent = false end)
					end })
					y = 112
				end
				local q = Theme.slate(menu, 60, y + 112, 500, 66, { tone = "old", seed = 3, rot = 0.7, z = 0 })
				text(q, `Day {s.day or 1} · {s.shop or "the stool"} · {s.coins or 0} coins`, 16, 7, 468, 52, { font = F.hand, size = 32, align = "c", v = "m", scaled = true, color = C.inkSoft })
				y += 200
			end
			local b = Theme.brassButton(menu, if s then 90 else 0, y, if s then 440 else 620, if s then (if Theme.device() == "touch" then 96 else 80) else 104, { text = if s then "A new shop" else "Open for business", size = if s then 40 else 56, color = if s then "dark" else "green", on = function()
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
		local c = Theme.slate(guest, 0, 330 - h, 470, h, { seed = 14, rot = 1.1, tone = "old", mug = false })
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
	for _, L in letters do L.up.Scale = 0 end
	menu.Position = UDim2.new(0.5, 0, 1, 80)
	local function arrive() -- once the loading screen has gone (client/Loading): the letters light one by one for somebody who can see them
	hang.Position = UDim2.new(0.5, 0, 0, 40)
	Theme.tween(hang, 1.4, { Position = UDim2.new(0.5, 0, 0, 64) }, Enum.EasingStyle.Quint)
	Theme.tween(menu, 0.6, { Position = UDim2.new(0.5, 0, 0.5, 30) }, Enum.EasingStyle.Quint, nil, 0.9)
	cascade()
	end
	local L_ = script.Parent.Parent:FindFirstChild("Loading")
	local okL, Loading = pcall(require, L_)
	if L_ and okL and Loading.busy() then
		ui.bin:add(task.spawn(function()
			Loading.clear()
			if root.Parent then arrive() end
		end))
	else arrive() end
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
