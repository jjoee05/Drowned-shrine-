--!nonstrict
-- THE REVEAL: the last beat of making a wand. Owner: choosing and reveal chat.
-- The plain stick is swallowed by light, the luck meter climbs through the rarities (Shared/RevealRoll) and nobody knows where it stops; then it bursts, the wand is in your hand (client/RevealStage), and big over it: the rarity, "1 in 500".
-- Any button goes to the end. Two choices: carry it, or put it in stock. d = CraftReveal { wand, roll = { r, luck, oneIn, new }, exploded, by, coop, comment? }. Sends EquipWand(wand.id). No room to show it in: the drawn wand, the same meter.
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local W, H = 1800, 984
return function(ui, d)
	d = d or {}
	local wand = type(d.wand) == "table" and d.wand or {}
	local burst = d.exploded == true
	local root = Theme.stage(ui.canvas, W, H, { name = "Reveal", pad = 16 })
	local p = { root = root, style = "rise", dim = 0, openSound = if burst then "bad" else "bell" }
	local first = tostring(wand.tier or "")
	local rare = nil -- how lucky it was (Shared/Luck)
	if d.roll then
		local ok, Luck = pcall(function() return require(game:GetService("ReplicatedStorage").Shared.Luck) end)
		rare = ok and Luck.RARITY[d.roll.r] or nil
	end
	local shown, stage = false, nil
	if not burst then
<<<<<<< HEAD
		local label, bar = nil, nil
		local Luck, Roll = require(Shared.Luck), require(Shared.RevealRoll)
		local q = type(d.roll) == "table" and d.roll or { r = 1, luck = 1, oneIn = 1 }
		local colors = {}
		for i, e in Luck.RARITY do colors[i] = e.color end
		local roll = Roll.new({ r = q.r, colors = colors })
		local kind = Luck.RARITY[roll.r]
		local dark = Theme.hex("#120a06")
		local function chance(r) -- "1 in 500", as it stood for this wand
			if r == roll.r then return math.max(1, math.floor((q.oneIn or 1) + 0.5)) end
			local c = Luck.odds(q.luck or 1)[r].chance
			return if c > 0 then math.max(1, math.floor(1 / c + 0.5)) else 1
		end
		local function said(n) local t = tostring(math.floor(n)) while true do local k t, k = string.gsub(t, "^(%d+)(%d%d%d)", "%1,%2") if k == 0 then return "1 in " .. t end end end
		-- the luck meter
		bar = box(root, 0, 0, W, H, { z = 6, name = "Meter" })
		local BX0, BY, BW0, BH = 300, 850, 1200, 56
		local title = text(bar, "", 300, 672, 1200, 110, { font = F.title, size = 74, align = "c", v = "m", color = Theme.hex(colors[1]), stroke = 5, strokeColor = dark, name = "Rarity" })
		local count = text(bar, "", 300, 774, 1200, 60, { font = F.bold, size = 48, align = "c", v = "m", color = C.paperLight, stroke = 4, strokeColor = dark, name = "Count" })
		local tube = box(bar, BX0, BY, BW0, BH, { color = dark, trans = 0.15, corner = 0.5, stroke = 5, strokeColor = C.brass, z = 2 })
		local fill = box(tube, 6, 6, BH - 12, BH - 12, { color = Theme.hex(colors[1]), corner = 0.5, z = 3, name = "Fill" })
		local shine = box(fill, 0, 5, 0, 10, { color = C.paperLight, trans = 0.6, corner = 0.5, z = 4 })
		shine.Position, shine.Size = UDim2.new(0, 14, 0, 6), UDim2.new(1, -28, 0, 9)
		for i = 1, 6 do box(tube, BW0 * i / 7 - 2, 8, 4, BH - 16, { color = C.brass, trans = 0.5, z = 5 }) end
		bar.Visible = false
		local shownAt, shownN = 0, 1
		local function meter() -- from the roll to the glass
			local v, at = roll.v, math.max(1, roll.at)
			local col = Theme.hex(colors[at])
			fill.Size = UDim2.fromOffset(math.max(BH - 12, (BW0 - 12) * math.min(1, v / 7)), BH - 12)
			fill.BackgroundColor3 = col
			local j = roll.shake * 7
			bar.Position = UDim2.fromOffset(math.sin(roll.t * 71) * j, math.cos(roll.t * 57) * j)
			if roll.at > shownAt then
				shownAt = roll.at
				title.Text, title.TextColor3 = Luck.RARITY[at].name, col
				Theme.pop(title, 1.35)
=======
		local label = nil
		local function write() -- the label, once it has been seen
			if label or p.gone or not root.Parent then return end
			label = box(root, 0, 0, W, H, { z = 6, name = "Words" })
			local LW, LH = 1180, 212
			local LX, LY = (W - LW - 300) / 2, H - LH - 6
			local card = box(label, LX, LY, LW, LH, { z = 5, name = "Card" })
			Theme.shadow(card, 0, 0, LW, LH, 14, 1)
			local tag = box(card, 0, 0, LW, LH, { color = C.paper, grad = { C.paperLight, C.paper, C.paperOld }, gradRot = 72, corner = 14, z = 2, name = "Label" })
			Theme.texture(tag, "ui_paper", 0.35, 520, Theme.hex("#e6cf9c"), 14)
			box(tag, 12, 12, LW - 24, LH - 24, { trans = 1, stroke = 2, strokeColor = C.inkRed, strokeTrans = 0.55, corner = 8, z = 3 })
			local g = wand.grade or 0
			Theme.waxSeal(tag, 104, LH / 2, 132, { color = if g >= 78 then C.wax elseif g >= 40 then C.bottle else Theme.hex("#5a4632"), letter = string.sub(if first == "" then "?" else first, 1, 1), seed = math.floor(g), z = 8, rot = -6 })
			text(tag, wand.name or "A wand", 196, 14, 700, 78, { font = F.title, size = 62, color = C.ink, align = "l", v = "m", scaled = true, min = 34, name = "Name" })
			local w = Theme.ribbon(tag, LW - 270, 26, 224, 56, { text = if rare then rare.name else first, color = if rare then Theme.hex(rare.color) else Draw.tierColor[wand.tier], z = 6, tails = false })
			w.Name = "Tier"
			local facts = { if wand.value then `worth about {math.floor(wand.value + 0.5)}` else nil }
			local good = {}
			for _, q in Draw.topAffs(wand.aff or {}, 2) do table.insert(good, string.lower(tostring(q.name or q[1] or q))) end
			if #good > 0 then table.insert(facts, "good at " .. table.concat(good, " and ")) end
			if rare then table.insert(facts, 1, if d.roll.oneIn > 1 then `1 in {d.roll.oneIn}` else first) end
			text(tag, table.concat(facts, "   ·   "), 196, 92, LW - 240, 46, { font = F.bold, size = 34, color = C.inkSoft, align = "l", v = "m", scaled = true, min = 24, name = "Facts" })
			-- one thing worth saying about this one, the best there is
			local marks = if type(wand.marks) == "table" then wand.marks else {}
			local best, any = 0, false
			for id, q in (ui.data.wands or {}) do if id ~= wand.id and type(q) == "table" then any = true best = math.max(best, q.grade or 0) end end
			local say, col
			if g >= 92 then say, col = "Nothing you could have done better.", C.inkRed
			elseif any and g > best then say, col = "The best wand in the shop, now.", C.inkGreen
			elseif #marks == 0 then say, col = "Made without a slip.", C.inkGreen
			else
				local m = marks[1]
				say, col = tostring(type(m) == "table" and m.text or m) .. (if #marks > 1 then `  (and {#marks - 1} more)` else ""), C.inkBlue
>>>>>>> origin/wandshop-play
			end
			local a, b = if roll.at == 0 then 1 else chance(roll.at), if roll.at < 7 and roll.at < roll.r then chance(roll.at + 1) else chance(roll.r)
			shownN = math.max(shownN, a * (math.max(1, b) / a) ^ math.clamp(v - roll.at, 0, 1))
			if roll.at >= 1 then count.Text = said(math.min(shownN, chance(roll.r))) end
		end
		local function write() -- what it is: said as soon as it is out
			if label or p.gone or not root.Parent then return end
			bar.Visible = false
			label = box(root, 0, 0, W, H, { z = 6, name = "Words" })
			local col = Theme.hex(kind.color)
			local r = text(label, kind.name, 0, 546, W, 136, { font = F.title, size = 96, align = "c", v = "m", color = col, stroke = 6, strokeColor = dark, name = "Tier" })
			local n = text(label, said(chance(roll.r)), 0, 666, W, 120, { font = F.title, size = 100, align = "c", v = "m", color = C.paperLight, stroke = 6, strokeColor = dark, name = "OneIn" })
			text(label, (wand.name or "A wand") .. (if q.new then "   ·   first one ever!" else ""), 0, 786, W, 52, { font = F.head, size = 42, align = "c", v = "m", color = C.honey, stroke = 4, strokeColor = dark, name = "Name" })
			Theme.pop(r, 1.6)
			Theme.pop(n, 2)
			local carry = Theme.brassButton(label, W / 2 - 320, 866, 300, 96, { text = "Carry it", color = "green", size = 42, sound = "good", name = "Carry", on = function()
				if wand.id then ui.send("EquipWand", wand.id) end
				ui.close()
			end })
			Theme.brassButton(label, W / 2 + 20, 866, 300, 96, { text = "Into stock", size = 38, name = "Stock", on = function() ui.close() end })
			Theme.sound("stamp", { vol = 0.6 })
			p.first = carry
			local veil = root:FindFirstChild("Skip")
			if veil then veil.Selectable = false end
			if p.token then
				p.token.first = carry
				Theme.focus(carry)
			end
		end
		-- the whole screen is one button until then
		local veil = Instance.new("TextButton")
		veil.Name, veil.Text, veil.BackgroundTransparency, veil.AutoButtonColor, veil.Size, veil.ZIndex = "Skip", "", 1, false, UDim2.fromScale(1, 1), 1
		veil.SelectionImageObject = Instance.new("Frame") -- no frame round the whole room
		veil.SelectionImageObject.BackgroundTransparency = 1
		veil.Parent = root
		p.first = veil
		local born = os.clock()
		local function skip()
			if label or os.clock() - born < 0.35 then return end -- the press that ended the last game is not meant for this
			roll:skip()
		end
		veil.Activated:Connect(skip)
		p.action = function(a) if a == "Next" or a == "Alt" then skip() end end
		p.back = function() if not label then skip() return true end return false end
		local okS, RevealStage = pcall(function() return require("../RevealStage") end)
		local live, flat = false, false
		local function plain() -- no long bench: the board under the lamp, and the label at once
			stage = nil
			local okI, Inspect = pcall(function() return require("../WandInspect") end)
			if okI and type(Inspect) == "table" and not p.gone then
				local ok, r = pcall(Inspect.show, wand, { empower = true })
				shown = ok and r == true
				if shown then p.inspect = Inspect end
			end
			flat = true
			if not shown and not p.gone and root.Parent then Draw.wand(root, W * 0.5, H * 0.42, 1040, wand, { thick = 118, rot = -3, z = 6 }).Name = "Drawn" end
			live = true
		end
		if okS and type(RevealStage) == "table" then stage = RevealStage.start(wand, { roll = roll, color = kind.color, onLive = function() live = true end, onBurst = write, onFail = plain }) else plain() end
		-- turning it: the right stick, a finger or the mouse
		local drag = nil
		local okA, Audio = pcall(function() return require("../Audio") end)
		local function hear(n, vol, pitch) if okA and Audio and Audio.play then pcall(Audio.play, n, nil, { vol = vol, pitch = pitch }) end end
		ui.bin:add(RunService.Heartbeat:Connect(function(dt)
			if live and not label then
				bar.Visible = true
				roll:step(math.min(dt or 1 / 60, 0.05))
				meter()
				for _, e in roll:take() do
					if e.kind == "climb" then Theme.sound("press", { vol = 0.5 + 0.06 * e.r }) hear("sparkle", 0.5 + 0.05 * e.r, 0.7 + 0.13 * e.r) else hear("cast_big", 0.4 + 0.08 * e.r, 1.25 - 0.07 * e.r) if e.r >= 3 then hear("reveal_good", 0.6, 1) end end
				end
				if flat and roll.done then write() end
			end
			if not stage then return end
			local x, y = 0, 0
			local ok, list = pcall(UserInputService.GetGamepadState, UserInputService, Enum.UserInputType.Gamepad1)
			if ok and type(list) == "table" then for _, q in list do if q.KeyCode == Enum.KeyCode.Thumbstick2 and q.Position.Magnitude > 0.16 then x, y = q.Position.X, q.Position.Y end end end
			stage.turn(x, y)
		end))
		ui.bin:add(UserInputService.InputBegan:Connect(function(q) if q.UserInputType == Enum.UserInputType.Touch or q.UserInputType == Enum.UserInputType.MouseButton1 then drag = q.Position end end))
		ui.bin:add(UserInputService.InputEnded:Connect(function(q) if q.UserInputType == Enum.UserInputType.Touch or q.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil end end))
		ui.bin:add(UserInputService.InputChanged:Connect(function(q)
			if not drag or not stage or (q.UserInputType ~= Enum.UserInputType.Touch and q.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
			local m = q.Position - drag
			drag = q.Position
			stage.nudge(m.X * 0.009, -m.Y * 0.004)
		end))
		p.style, p.selfOpen = "rise", true
		p.shown = true
		p.debug = function() return { write = write, stage = stage, label = label, roll = roll } end
		p.destroy = function()
			p.gone = true
			if stage then stage.close() end
			if p.inspect and p.inspect.isOpen and p.inspect.isOpen() then pcall(p.inspect.hide) end
		end
		return p
	end
	-- the label: buff card, clipped corners, a reinforced eyelet and a loop of string going up to the wand
	local LW, LH = 1120, 300
	local LX, LY = (W - LW) / 2 - 150, H - LH - 36
	local holder = box(root, LX, LY, LW, LH, { z = 5, name = "Hanging", rot = -1.2 }) -- the card and what it throws on the desk turn together
	Theme.shadow(holder, 0, 0, LW, LH, 16, 1)
	for i = 3, 1, -1 do box(holder, i, i * 1.6, LW, LH, { color = Theme.shade(C.paperOld, 0.72 + i * 0.04), corner = 16, z = 1 }) end -- thick card, seen along its edge
	local tag = box(holder, 0, 0, LW, LH, { color = C.paper, grad = { C.paperLight, C.paper, C.paperOld }, gradRot = 72, corner = 16, z = 2, name = "Label" })
	Theme.texture(tag, "ui_paper", 0.35, 520, Theme.hex("#e6cf9c"), 16) -- fibres
	for _, q in { { 14, 14, LW - 28, 2 }, { 14, LH - 16, LW - 28, 2 }, { LW - 16, 14, 2, LH - 28 }, { 104, 14, 2, LH - 28 } } do box(tag, q[1], q[2], q[3], q[4], { color = C.inkRed, trans = 0.55, z = 3 }) end -- the printed frame
	-- the eyelet: a red paper washer, a brass ring, the hole, and the string through it: two strands, one round the other
	box(tag, 20, LH / 2 - 36, 72, 72, { color = Theme.hex("#a5453a"), corner = 0.5, stroke = 2, strokeColor = Theme.hex("#7a2f28"), z = 6 })
	box(tag, 33, LH / 2 - 23, 46, 46, { grad = { C.brassLight, C.brass, C.brassDark }, gradRot = 60, corner = 0.5, stroke = 2, strokeColor = C.brassDark, z = 7 })
	box(tag, 43, LH / 2 - 13, 26, 26, { color = C.shadow, corner = 0.5, stroke = 2, strokeColor = C.brassDark, z = 8 })
	local function cord(pts, z)
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			line(root, a[1] + 3, a[2] + 5, b[1] + 3, b[2] + 5, 9, C.shadow, { z = 4, round = true, trans = 0.7 })
			line(root, a[1], a[2], b[1], b[2], 9, Theme.hex("#8a6a3c"), { z = z, round = true, name = "String" })
			local n = math.max(1, math.floor(math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2) / 9))
			for k = 0, n - 1 do -- the twist
				local t = (k + 0.5) / n
				local x, y = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
				line(root, x - 3, y + 2, x + 3, y - 3, 3, Theme.hex("#e2c68c"), { z = z, round = true })
			end
		end
	end
	local ex, ey = LX + 56, LY + LH / 2 + 12
	cord({ { ex, ey }, { ex - 34, ey - 40 }, { ex - 62, ey - 104 }, { ex - 66, ey - 180 }, { ex - 40, ey - 262 }, { ex + 6, ey - 330 } }, 9)
	cord({ { ex + 4, ey - 4 }, { ex - 10, ey - 70 }, { ex - 14, ey - 150 }, { ex - 2, ey - 240 }, { ex + 22, ey - 326 } }, 4)
	local X0, TW = 132, LW - 176
	text(tag, "It burst.", X0, 14, TW, 104, { font = F.title, size = 76, color = C.inkRed, align = "l", v = "m" })
	text(tag, `It would have been {wand.name or "a wand"}.`, X0, 116, TW, 50, { font = F.body, size = 34, color = C.ink, align = "l", v = "m", scaled = true, min = 22 })
	text(tag, d.comment or "Sweep it up. The wood remembers, and so will you.", X0, 176, TW, 96, { font = F.hand, size = 34, color = C.inkSoft, align = "l", v = "t", wrap = true })
	-- the two choices, stacked to the right of the label
	local BX, BW = LX + LW + 40, 330
	p.first = Theme.brassButton(root, BX, LY + LH - 110, BW, 96, { text = "Sweep up", color = "red", size = 40, on = function() ui.close() end })
	return p
end
