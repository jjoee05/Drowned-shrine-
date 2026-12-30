--!nonstrict
-- THE REVEAL: the last beat of making a wand. Owner: choosing and reveal chat.
-- First only the room and the wand in your hand (client/RevealStage, Shared/RevealShow): nothing is written until you have seen for yourself. Any button goes straight to the end. Then a small label slides up with its name and what it is,
-- and the wand can still be turned in the fingers. Two choices: carry it, or put it in stock. So the hundredth wand costs two presses.
-- d = CraftReveal { wand, exploded, by, coop, comment? }. Sends EquipWand(wand.id). No room to show it in: the old close-up on the maker's board (WandInspect). Burst: only what it would have been.
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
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
			end
			text(tag, say, 196, 140, LW - 240 - 330, 52, { font = F.hand, size = 36, color = col, align = "l", v = "m", scaled = true, min = 24, name = "Mark1" })
			local by = d.by or wand.maker or ""
			if by ~= "" then text(tag, (if d.coop then "Made together by " else "Made by ") .. by, LW - 360, 144, 326, 44, { font = F.italic, size = 28, color = C.inkSoft, align = "r", v = "m", scaled = true, min = 20, name = "Maker" }) end
			local BX, BW = LX + LW + 30, 300
			local carry = Theme.brassButton(label, BX, LY, BW, 100, { text = "Carry it", color = "green", size = 42, sound = "good", on = function()
				if wand.id then ui.send("EquipWand", wand.id) end
				ui.close()
			end })
			carry.Name = "Carry"
			Theme.brassButton(label, BX, LY + 112, BW, 100, { text = "Into stock", size = 38, on = function() ui.close() end }).Name = "Stock"
			if stage then
				local dev = Theme.device()
				text(label, if dev == "gamepad" then "Right stick: turn it" elseif dev == "touch" then "Drag: turn it" else "Drag with the mouse: turn it", LX, LY - 50, LW, 42, { font = F.italic, size = 30, color = C.honey, align = "c", v = "m", stroke = 3, strokeColor = C.shadow, strokeTrans = 0.2, name = "Hint" })
			end
			Theme.open(label, "rise", true)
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
			if stage then stage.skip() end
		end
		veil.Activated:Connect(skip)
		p.action = function(a) if a == "Next" or a == "Alt" then skip() end end
		p.back = function() if not label then skip() return true end return false end
		local okS, RevealStage = pcall(function() return require("../RevealStage") end)
		local function plain() -- no long bench: the board under the lamp, and the label at once
			stage = nil
			local okI, Inspect = pcall(function() return require("../WandInspect") end)
			if okI and type(Inspect) == "table" and not p.gone then
				local ok, r = pcall(Inspect.show, wand, { empower = true })
				shown = ok and r == true
				if shown then p.inspect = Inspect end
			end
			if not shown and not p.gone and root.Parent then Draw.wand(root, W * 0.5, H * 0.42, 1040, wand, { thick = 118, rot = -3, z = 6 }) end
			write()
		end
		if okS and type(RevealStage) == "table" then stage = RevealStage.start(wand, { onRest = write, onFail = plain }) else plain() end
		-- turning it: the right stick, a finger or the mouse
		local drag = nil
		ui.bin:add(RunService.Heartbeat:Connect(function()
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
		p.debug = function() return { write = write, stage = stage, label = label } end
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
