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
	local shown, stage = false, nil
	if not burst then
		local label, bar = nil, nil
		local Luck, Roll = require(Shared.Luck), require(Shared.RevealRoll)
		local q = type(d.roll) == "table" and d.roll or { r = 1, luck = 1, oneIn = 1 }
		local colors = {}
		for i, e in Luck.RARITY do colors[i] = e.color end
		local roll = Roll.new({ r = q.r, colors = colors, seed = #tostring(wand.id) * 7 + (string.byte(tostring(wand.id), -1) or 1) })
		local felt = {} -- what the room is told
		local kind = Luck.RARITY[roll.r]
		local dark = Theme.hex("#120a06")
		local function chance(r) -- "1 in 500", as it stood for this wand
			if r == roll.r then return math.max(1, math.floor((q.oneIn or 1) + 0.5)) end
			local c = Luck.odds(q.luck or 1)[r].chance
			return if c > 0 then math.max(1, math.floor(1 / c + 0.5)) else 1
		end
		local function said(n)
			if chance(roll.r) <= 1 then return if (ui.data.day or 2) <= 1 then "Your very own" elseif roll.r >= 3 then "Luck was with you" else "As they come" end -- "1 in 1" says nothing to anybody
			local t = tostring(math.floor(n)) while true do local k t, k = string.gsub(t, "^(%d+)(%d%d%d)", "%1,%2") if k == 0 then return "1 in " .. t end end end
		-- the edges of the screen take its colour
		local edges = {}
		local rim = box(ui.canvas, 0, 0, 0, 0, { z = 0, name = "Rim" })
		rim.Position, rim.Size = UDim2.fromScale(-0.15, 0), UDim2.fromScale(1.3, 1) -- over the notch as well: its edge stood in the picture
		p.rim = rim
		for _, e in { { 0, 0, 0.28, 1, 0 }, { 0.72, 0, 0.28, 1, 180 }, { 0, 0, 1, 0.3, 90 }, { 0, 0.7, 1, 0.3, 270 } } do
			local f = box(rim, 0, 0, 0, 0, { color = Theme.hex(colors[1]), trans = 1 })
			f.Position, f.Size = UDim2.fromScale(e[1], e[2]), UDim2.fromScale(e[3], e[4])
			local g = Instance.new("UIGradient")
			g.Rotation = e[5]
			g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1) })
			g.Parent = f
			table.insert(edges, f)
		end
		local rimK, rimC = 0, Theme.hex(colors[1])
		local function tint(want, col, dt)
			rimK += (want - rimK) * math.min(1, dt * 7)
			rimC = rimC:Lerp(col, math.min(1, dt * 9))
			for _, f in edges do f.BackgroundTransparency, f.BackgroundColor3 = 1 - rimK, rimC end
		end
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
			local j = roll.shake * (4 + roll.at * 1.6)
			tube.BackgroundTransparency = 0.15 + 0.35 * roll.hush
			fill.BackgroundTransparency = 0.55 * roll.hush
			title.TextTransparency, count.TextTransparency = 0.35 * roll.hush, 0.35 * roll.hush
			bar.Position = UDim2.fromOffset(math.sin(roll.t * 71) * j, math.cos(roll.t * 57) * j)
			if roll.at > shownAt then
				shownAt = roll.at
				title.Text, title.TextColor3 = Luck.RARITY[at].name, col
				Theme.pop(Theme.centre(title), 1.35)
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
			local big = 92 + roll.r * 8 -- the rarer, the louder
			-- light behind the words: none for a plain one, a whole sunrise for the rarest. It turns, slowly
			local ty = 660 - big / 2 - 10
			if roll.r >= 3 then
				local fan = box(label, W / 2, ty, 10, 10, { trans = 1, anchor = { 0.5, 0.5 }, z = 0, name = "Rays" })
				local many, long = 4 + roll.r * 2, 260 + 90 * roll.r
				for i = 1, many do
					local far = long * (if i % 2 == 0 then 1 else 0.7)
					local ray = box(fan, 5, 5, far * 2, 16 + 5 * roll.r, { color = col, anchor = { 0.5, 0.5 }, rot = (i - 1) * 180 / many, z = 0 })
					local g = Instance.new("UIGradient")
					g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.36, 0.92 - 0.025 * roll.r), NumberSequenceKeypoint.new(0.47, 1), NumberSequenceKeypoint.new(0.53, 1), NumberSequenceKeypoint.new(0.64, 0.92 - 0.025 * roll.r), NumberSequenceKeypoint.new(1, 1) })
					g.Parent = ray
				end
				if not Theme.calm then p.turn = function(dt) fan.Rotation += dt * (2 + roll.r) end end
			end
			-- the word, as if cast in it: light on top, deep at the foot, its own glow round it
			local word = if roll.r >= 6 then string.upper(kind.name) else kind.name
			local o = { font = F.title, size = big, align = "c", v = "m" }
			local function cast(dy, c, stroke, sc, st, z, name)
				local q = table.clone(o)
				q.color, q.z, q.name = c, z, name
				local t = text(label, word, 0, 660 - big - 34 + dy, W, big + 50, q)
				if stroke then Theme.stroke(t, stroke, sc, st, "text") end
				return t
			end
			if roll.r >= 2 then cast(0, col, 16 + 2 * roll.r, col, 0.93 - 0.012 * roll.r, 1, "Glow").TextTransparency = 1 end
			cast(5, dark, 3, dark, 0.45, 2, "Shade").TextTransparency = 0.25
			local r = cast(0, C.white, 2.5, col:Lerp(dark, 0.78), 0, 3, "Tier")
			Theme.grad(r, { col:Lerp(C.white, 0.72), col:Lerp(C.white, 0.18), Theme.shade(col, 0.72) }, 90)
			local n = text(label, said(chance(roll.r)), 0, 668, W, 84, { font = F.bold, size = 66, align = "c", v = "m", color = C.paperLight, stroke = 2.5, strokeColor = dark, z = 3, name = "OneIn" })
			local half = 170 + 9 * #said(chance(roll.r))
			for s = -1, 1, 2 do -- a gilt line to each side, thinning out
				local l = box(label, W / 2 + s * (half + 150), 712, 300, 3, { color = col:Lerp(C.gilt, 0.4), anchor = { 0.5, 0.5 }, z = 3 })
				local g = Instance.new("UIGradient")
				g.Transparency = NumberSequence.new(if s < 0 then 1 else 0, if s < 0 then 0 else 1)
				g.Parent = l
				box(label, W / 2 + s * half, 712, 12, 12, { color = col:Lerp(C.gilt, 0.4), rot = 45, anchor = { 0.5, 0.5 }, z = 3 })
			end
			for i = 1, 7 do -- how far up the ladder: seven stones, lit as far as it came
				local on = i <= roll.r
				local c = Theme.hex(colors[i])
				local stone = box(label, W / 2 + (i - 4) * 46, 768, if i == roll.r then 22 else 15, if i == roll.r then 22 else 15, { color = if on then c else dark, trans = if on then 0 else 0.35, rot = 45, anchor = { 0.5, 0.5 }, z = 3, stroke = 2, strokeColor = if on then c:Lerp(C.white, 0.55) else C.gilt, strokeTrans = if on then 0 else 0.6, name = "Stone" })
				if on then
					local k = Theme.new("UIScale", { Scale = 0.01, Parent = stone })
					task.delay(0.09 * i, function() if stone.Parent then Theme.tween(k, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end end)
				end
			end
			text(label, (wand.name or "A wand") .. (if wand.no then `, no. {wand.no}` else "") .. (if q.new then "   ·   first one ever!" else ""), 0, 780, W, 52, { font = F.italic, size = 40, align = "c", v = "m", color = C.honey, stroke = 2, strokeColor = dark, z = 3, name = "Name" })
			local okA, art = pcall(function() return require(game:GetService("ReplicatedStorage").Shared.WandArts).of(wand) end) -- what it will do in a fight: made here, decided here
			-- luck turned it into something else than what they put in: said the first few times, or it looks like a mistake. Then the line makes room for what the wand does
			local put = d.made and d.made.core
			local function family(id) return string.match(tostring(id or "none"), "^[^_]+") end
			local odd = nil
			if put and put ~= "none" and family(put) ~= family(wand.core) and ((ui.data.flags or {}).wandsMade or 99) <= 6 then
				odd = text(label, `You put in: {string.lower(Draw.mat(put).name)}. Luck had other ideas.`, 0, 830, W, 38, { font = F.hand, size = 34, align = "c", v = "m", color = C.cream, stroke = 2, strokeColor = dark, z = 3, name = "Odd", scaled = true, min = 24 })
			end
			local arts = nil
			if okA and ((ui.data.day or 2) > 1 or ui.data.demo) then -- not on the first day: nobody has fought anything yet, the words would mean nothing
				arts = text(label, `Tap: {art.light.name}   ·   Hold: {art.heavy.name}`, 0, 830, W, 38, { font = F.head, size = 31, align = "c", v = "m", color = C.cream, stroke = 2, strokeColor = dark, z = 3, name = "Arts", scaled = true, min = 22 })
			end
			local tenth, tell = Luck.tenthLine(q), nil
			if tenth then
				tell = text(label, tenth, 0, 830, W, 38, { font = F.hand, size = 34, align = "c", v = "m", color = C.honey, stroke = 2, strokeColor = dark, z = 3, name = "Tenth", scaled = true, min = 24 })
			end
			local made, work = (ui.data.flags or {}).wandsMade or 99, nil
			local worth = if made > 1 then Luck.workLine(q.skill, made) else nil -- the very first has enough to say
			if worth then
				work = text(label, worth, 0, 830, W, 38, { font = F.hand, size = 34, align = "c", v = "m", color = if (q.skill or 1) >= 1.2 then C.honey else C.cream, stroke = 2, strokeColor = dark, z = 3, name = "Work", scaled = true, min = 24 })
			end
			-- one line at a time in the same place, four and a half seconds each; the last one stays
			local turn = {}
			for i, l in { work or false, odd or false, tell or false, arts or false } do if l then table.insert(turn, l) end end
			for i, l in turn do
				l.Visible = i == 1
				if i > 1 then task.delay(4.5 * (i - 1), function()
					if not l.Parent then return end
					turn[i - 1].Visible, l.Visible = false, true
				end) end
			end
			Theme.centre(r) Theme.centre(n)
			Theme.pop(r, 1.4 + 0.12 * roll.r)
			Theme.pop(n, 2)
			if roll.r >= 3 then -- the number runs up to what it is, and lands
				local t0, to = os.clock(), chance(roll.r)
				p.count = function()
					local u = math.clamp((os.clock() - t0) / (0.35 + 0.09 * roll.r), 0, 1)
					n.Text = said(math.max(1, to ^ (1 - (1 - u) ^ 2)))
					if u >= 1 then
						p.count = nil
						n.Text = said(to)
						Theme.pop(n, 1.5)
						Theme.sound("stamp", { vol = 0.8 })
					end
				end
			end
			if roll.r >= 5 then -- one breath of light over everything
				local f = box(rim, 0, 0, 0, 0, { color = col:Lerp(C.paperLight, 0.4), trans = 0.35 })
				f.Size = UDim2.fromScale(1, 1)
				Theme.tween(f, 0.7, { BackgroundTransparency = 1 })
			end
			local open = os.clock() + 1 -- the three buttons come up under the thumb that was hurrying the light along: for a second they are only to be read (Jamie, 2 Jan 16:29: "accidentally started crafting things multiple times")
			local pressed = false
			local function meant(fn) return function() if pressed or os.clock() < open then return end pressed = true fn() end end
			local function again() -- straight on to the next: this one goes into stock
				if stage then stage.close() end
				ui.open("Craft")
			end
			local more = Theme.brassButton(label, W / 2 - 590, 874, 370, 94, { text = "Make another", hold = true, size = 42, name = "Again", on = meant(again) })
			local carry = Theme.brassButton(label, W / 2 - 185, 874, 370, 94, { text = "Carry it", color = "green", size = 42, sound = "good", name = "Carry", on = meant(function()
				if wand.id then ui.send("EquipWand", wand.id) end
				ui.close()
			end) })
			Theme.brassButton(label, W / 2 + 220, 874, 370, 94, { text = "Put it in stock", size = 42, name = "Stock", on = meant(function() ui.close() end) }).Visible = (ui.data.day or 2) > 1 or ui.data.demo == true -- the first day somebody stands there waiting for it: one thing to do
			local bench = ui.data.demo or ui.data.phase == "Demo" or (ui.data.phase == "Dawn" and (ui.data.day or 2) > 1) -- the shop is open: no more wands today, so it is not offered. Nor on the first day: somebody is on his way already
			more.Visible = bench
			local go = if ui.data.customer or ui.data.demo or not bench then carry else more -- somebody is waiting: they come first
			Theme.sound("stamp", { vol = 0.6 })
			p.first = go
			local veil = root:FindFirstChild("Skip")
			if veil then veil.Selectable = false end
			if p.token then
				p.token.first = go
				Theme.focus(go)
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
		if okS and type(RevealStage) == "table" then stage = RevealStage.start(wand, { roll = roll, events = felt, color = kind.color, onLive = function() live = true end, onBurst = write, onFail = plain }) else plain() end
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
					table.insert(felt, e)
					if e.kind == "climb" then
						Theme.sound("press", { vol = 0.5 + 0.06 * e.r })
						hear("sparkle", 0.5 + 0.05 * e.r, 0.7 + 0.13 * e.r)
						hear("candle", 0.6, 0.9 + 0.05 * e.r)
						rimK = 0.5 + 0.05 * e.r
					elseif e.kind == "hush" then hear("wand_fizzle", 0.6, 0.8) hear("reveal_bad", 0.25, 1)
					elseif e.kind == "wake" then hear("thunder_1", 0.4, 1.3) hear("charge", 0.7, 1.1) rimK = 0.8
					else
						hear("cast_big", 0.4 + 0.08 * e.r, 1.25 - 0.07 * e.r)
						if e.r >= 3 then hear("reveal_good", 0.6, 1) end
						if e.r >= 6 then hear("thunder_1", 0.5, 0.8) end
						rimK = 0.9
					end
				end
				tint(if roll.hush > 0.3 then 0 else 0.05 + 0.035 * roll.v + 0.14 * roll.shake, Theme.hex(colors[math.max(1, roll.at)]), dt or 1 / 60)
				if flat and roll.done then write() end
			end
			if label then tint(if roll.r >= 3 then 0.08 + 0.028 * roll.r else 0.05, Theme.hex(kind.color), dt or 1 / 60) end
			if p.count then p.count() end
			if p.turn then p.turn(dt or 1 / 60) end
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
			rim:Destroy()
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
