--!nonstrict
-- THE COUNTER: the main screen of the game. The living person stands in the middle of the view (Regard frames them); everything else lies at the edges as real things. Owner: panels; words and people: cast.
-- Three things to do here and no more: ask them something, hand them a wand, or send them away. Lean in to look at them, because they are worth looking at.
-- modes: counter (stand back) · lean (close to face, hands, coat, floor) · weigh (send them away) · watch (they try a wand) · box (the wands)
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local ClientState = require("../ClientState")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Things = require("./Things")
local Regard = require("./Regard")
local Closeup = require("./Closeup")
local C, F, box, text, line, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line, Theme.hex

local MOVES = { { "hold", "Hold my price" }, { "lower", "Come down a little" }, { "charm", "Pay a compliment" }, { "accept", "Take it" } }

return function(ui)
	local data = ui.data
	local canvas = ui.canvas
	local root = box(canvas, 0, 0, 0, 0, { name = "Customer" })
	root.Size = UDim2.fromScale(1, 1)
	local W, H = canvas.Size.X.Offset, canvas.Size.Y.Offset
	local p = { root = root, selfOpen = true, context = "ui", full = true, dim = 0 }
	local mode, c, cid = "counter", data.customer, nil
	local pending = {} -- [action] = time sent; cleared by the answer or after a while
	local function waitingFor(k) return pending[k] ~= nil and os.clock() - pending[k] < 4 end

	-- the edges of the view fall into shadow, so the person has the light
	for i, q in { { 0, 0, 0.3, 1, 0.55, 1 }, { 0.7, 0, 0.3, 1, 1, 0.55 } } do
		local s = box(root, 0, 0, 0, 0, { color = C.shadow, grad = { C.shadow }, gradRot = 0, gradTrans = { q[5], q[6] }, z = 1, name = "Edge" .. i })
		s.Position, s.Size = UDim2.fromScale(q[1], q[2]), UDim2.fromScale(q[3], q[4])
	end
	local dusk = box(root, 0, 0, 0, 0, { color = C.shadow, trans = 1, z = 2, name = "Dusk" })
	dusk.Size = UDim2.fromScale(1, 1)
	-- the person themselves: drag to let the gaze wander, tap to lean in
	local eyes = Theme.new("TextButton", { Name = "Person", Size = UDim2.fromScale(1, 1), ZIndex = 1, Selectable = false, Parent = root })
	local left = box(root, 0, 0, 440, H, { z = 5, name = "Left" })
	local row = box(root, 0, H - 152, W, 152, { z = 6, name = "Row" })
	local plate = box(root, 36, H - 226, 396, 62, { z = 7, name = "Plate" })
	local over = box(root, 0, 0, W, H, { z = 20, name = "Over" }) -- the wand box
	over.Visible = false
	local hand = box(root, 0, 0, W, H, { z = 8, name = "Hand" })
	local R

	-- ── small helpers ────────────────────────────────────────────────────────────────────────────────────────────
	local function focus(b)
		p.first = b
		if p.token then
			p.token.first = b
			Theme.focus(b)
		end
	end
	local function redraw(frame, fn) -- rebuilds a part of the screen without stealing the pad's place in it
		local sel = GuiService.SelectedObject
		local name = sel and sel:IsDescendantOf(frame) and sel.Name
		Theme.clear(frame)
		fn()
		if name and Theme.device() == "gamepad" then GuiService.SelectedObject = frame:FindFirstChild(name, true) or p.first end
	end
	local function send(name, arg)
		local k = name .. tostring(arg or "")
		if waitingFor(k) or not c then return false end
		pending[k] = os.clock()
		ui.send(name, arg)
		return true
	end
	local slips = 0
	local function slip(str, tone) -- a note that slides over the counter and is taken away again
		slips += 1
		local n = slips
		local old = root:FindFirstChild("Slip")
		if old then old:Destroy() end
		local f = box(root, W / 2 - 370, H - 384, 740, 88, { z = 30, name = "Slip" })
		local q = Theme.parchment(f, 0, 0, 740, 88, { tone = if tone == "bad" then "rose" else "white", seed = #str, rot = -0.6, mug = false })
		text(q, str, 28, 4, 684, 78, { font = F.hand, size = 33, align = "c", v = "m", scaled = true, min = 24 })
		local home = f.Position
		f.Position = home + UDim2.fromOffset(0, 60)
		Theme.tween(f, 0.35, { Position = home }, Enum.EasingStyle.Back)
		Theme.sound("paper", { vol = 0.5 })
		ui.bin:add(task.delay(4.5, function()
			if slips == n and f.Parent then
				Theme.tween(f, 0.3, { Position = home + UDim2.fromOffset(0, 420) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(0.32, function() f:Destroy() end)
			end
		end))
	end
	local function tuck(on) -- everything draws back to leave the two of you alone
		for _, q in { { left, UDim2.fromOffset(if on then -520 else 0, 0) }, { row, UDim2.fromOffset(0, if on then H + 40 else H - 152) } } do
			q[1].Visible = true
			Theme.tween(q[1], if on then 0.38 else 0.5, { Position = q[2] }, if on then Enum.EasingStyle.Quad else Enum.EasingStyle.Back, if on then Enum.EasingDirection.In else nil)
		end
		p.tucked = on
		if on then task.delay(0.4, function() if p.tucked and root.Parent then row.Visible, left.Visible = false, false end end) end
	end
	local set -- (mode, arg)

	-- ── where am I looking: a brass plate with two arrows ────────────────────────────────────────────────────────
	local function drawPlate()
		redraw(plate, function()
			local busy = mode == "watch" or mode == "weigh" or mode == "box" or not c
			plate.Visible = not busy
			if busy then return end
			local b = Theme.brass(plate, 0, 0, 396, 62, { screws = false, dull = true, corner = 12, z = 1 })
			local z = R and R.zone or "whole"
			text(b, if z == "whole" then "Lean in" else Regard.NAMES[z], 66, 2, 264, 56, { font = F.head, size = 34, align = "c", v = "m", scaled = true, min = 24, z = 4 })
			for _, q in { { "Prev", 32, -1, "‹" }, { "Next", 364, 1, "›" } } do
				local a = Theme.button(plate, q[2] - 32, -4, 64, 70, { name = q[1], z = 5, sound = "tick", on = function() p.lean(q[3]) end })
				a.Selectable = false
				local t = text(a, q[4], 0, 0, 64, 62, { font = F.title, size = 60, align = "c", v = "m" })
				Theme.glyph(a, q[1], 32, 35, 50)
				t.Visible = Theme.device() == "touch"
			end
		end)
	end
	function p.lean(d)
		if not R or not c then return end
		R:cycle(d)
		if mode == "counter" and R.zone ~= "whole" then set("lean") elseif mode == "lean" and R.zone == "whole" then set("counter") end
		drawPlate()
	end

	-- ── left: who they are, what they want, what they say ────────────────────────────────────────────────────────
	local flame -- the patience candle
	local sigLeft
	local function drawLeft(force)
		if not c then return end
		local k = { c.id, tostring(c.stage == "arriving"), tostring(c.stage == "haggling") }
		for _, q in c.questions or {} do table.insert(k, q.id .. tostring((c.answers or {})[q.id] ~= nil) .. tostring(waitingFor("Ask" .. q.id))) end
		if c.haggle then table.insert(k, `{c.haggle.offer}/{c.haggle.ask}/{c.haggle.beat}`) end
		local s = table.concat(k, "|")
		if s == sigLeft and not force then return end
		sigLeft = s
		redraw(left, function()
			local q = Theme.parchment(left, 28, 26, 404, 196, { seed = 21, rot = -1, tone = "cream", mug = false, lift = 9 })
			text(q, c.name, 24, 8, 292, 46, { font = F.head, size = 42, v = "m", scaled = true, min = 26 })
			local who = c.trade or ""
			if (c.visit or 1) > 1 then who ..= if c.visit == 2 then ", here before" elseif c.visit < 6 then `, {c.visit}th time here` else ", an old friend" end
			text(q, string.gsub(who, "3th", "3rd"), 24, 50, 292, 26, { font = F.italic, size = 24, v = "m", scaled = true, min = 20, color = C.inkSoft })
			text(q, c.want or "", 24, 74, 292, 36, { font = F.handBold, size = 32, v = "m", scaled = true, min = 22, color = C.inkBlue })
			text(q, if c.wantLine and c.wantLine ~= "" then `“{c.wantLine}”` else "", 24, 110, 356, 76, { font = F.italic, size = 27, color = C.inkSoft, scaled = true, min = 21 })
			local setCandle = Draw.candle(q, 352, 100, 62, { z = 7 })
			flame = setCandle
			setCandle(c.patience or 1)
			if c.stage == "haggling" and c.haggle then
				local h = c.haggle
				local d = Theme.parchment(left, 28, 244, 404, 384, { seed = 8, rot = 0.8, tone = "old", mug = false, lift = 9 })
				text(d, "They put down", 26, 14, 352, 38, { font = F.italic, size = 28, color = C.inkSoft, v = "m" })
				local pile = box(d, 26, 58, 150, 108, { z = 4 })
				local r = Theme.rng(h.offer)
				for i = 1, math.clamp(math.ceil(h.offer / 6), 2, 13) do Draw.coin(pile, 24 + (i - 1) % 4 * 32 + r(-5, 5), 92 - (i - 1) // 4 * 15 - r(0, 5), 44, i) end
				text(d, tostring(h.offer), 186, 48, 194, 120, { font = F.head, size = 98, v = "m", wrap = false, name = "Offer" })
				Theme.rule(d, 26, 178, 352)
				text(d, "You ask", 26, 194, 150, 60, { font = F.italic, size = 28, color = C.inkSoft, v = "m" })
				text(d, tostring(h.ask), 186, 188, 194, 72, { font = F.head, size = 58, v = "m", color = C.inkRed, wrap = false })
				text(d, "Their temper", 26, 262, 200, 40, { font = F.italic, size = 28, color = C.inkSoft, v = "m" })
				local m = Theme.meter(d, 26, 306, 352, 28, { color = C.lantern, z = 5 })
				m(h.patience or 0, true, if (h.patience or 0) < 0.3 then C.bad else C.lantern)
				for i = 1, h.max or 3 do box(d, 262 + i * 34, 283, 22, 22, { color = if i <= (h.beat or 1) then C.wax else C.paperEdge, corner = 0.5, anchor = { 0.5, 0.5 }, z = 5, stroke = 2, strokeColor = C.inkSoft }) end
				text(d, if (h.beat or 1) >= (h.max or 3) then "Their last word" else `Word {h.beat} of {h.max or 3}`, 26, 338, 352, 36, { font = F.hand, size = 28, v = "m" })
				Theme.pop(d, 1.04)
				return
			end
			if c.special == "ambrose" then return end
			for i, v in c.questions or {} do
				local y, a = 238 + (i - 1) * 122, (c.answers or {})[v.id]
				if a then -- the answer stays, in your own quick hand
					local d = Theme.parchment(left, 28, y, 404, 114, { seed = i * 7, rot = (i % 2 - 0.5) * 0.9, tone = "white", mug = false, stain = false, lift = 5 })
					text(d, v.text, 18, 6, 368, 30, { font = F.italic, size = 25, color = C.inkSoft, scaled = true, min = 20, v = "m" })
					text(d, a, 18, 36, 368, 74, { font = F.hand, size = 30, color = C.inkBlue, scaled = true, min = 23, v = "m", lh = 0.9 })
				else
					local b = Theme.paperButton(left, 28, y + 14, 404, 84, { name = "Ask_" .. v.id, text = v.text, seed = i * 7, rot = (i % 2 - 0.5) * 1.4, size = 33, padL = 26, on = function()
						if send("Ask", v.id) then drawLeft() end
					end })
					if c.stage == "arriving" or waitingFor("Ask" .. v.id) then Theme.enable(b, false) end
				end
			end
		end)
	end

	-- ── the counter itself ───────────────────────────────────────────────────────────────────────────────────────
	local function thing(id, x, w, label, name, on, o)
		o = o or {}
		local b = Theme.button(row, x, -14, w, 158, { name = name, lift = 1.07, z = 3, sound = o.sound or "wood", on = on })
		Things[o.art or id](b, w / 2, 58, o.s or 104, 3, o.wand)
		Things.tag(b, label, w / 2, 106, w + 8, { h = 52, size = 38 })
		return b
	end
	local function drawRow()
		redraw(row, function()
			if not c then return end
			local talk = c.stage == "talking"
			if c.stage == "haggling" then
				local busy = false
				for _, q in MOVES do busy = busy or waitingFor("HaggleMove" .. q[1]) end
				for i, m in MOVES do
					local label = if m[1] == "accept" then `Take {c.haggle and c.haggle.offer or ""}` else m[2]
					local b = Theme.brassButton(row, 36 + (i - 1) * 300, 22, 286, 100, { name = "Move_" .. m[1], text = label, size = 36, color = if m[1] == "accept" then "green" elseif m[1] == "hold" then nil else "dark", on = function()
						if send("HaggleMove", m[1]) then
							if m[1] == "accept" then Theme.sound("coins") end
							drawRow()
						end
					end })
					if busy then Theme.enable(b, false) end
				end
			end
			-- the weighty side of the counter
			if c.stage ~= "haggling" then
				local stock, any = 0, nil
				for _, w in data.wands or {} do stock, any = stock + 1, any or w end
				local b = thing("wandbox", W - (if c.special == "ambrose" then 360 else 560), 330, if stock == 0 then "No wands made" else "Offer a wand", "Offer", function() set("box") end, { s = 108, wand = any, sound = "drawer" })
				if stock == 0 or not talk then Theme.enable(b, false) end
			end
			if c.special ~= "ambrose" then
				local a = thing("slate", W - 212, 178, "Send away", "Refuse", function() set("weigh") end, { s = 116 })
				if not (talk or c.stage == "haggling") then Theme.enable(a, false) end
			end
		end)
	end

	-- ── the wand box ─────────────────────────────────────────────────────────────────────────────────────────────
	local picked
	local function drawBox()
		Theme.clear(over)
		local list = {}
		for _, w in data.wands or {} do table.insert(list, w) end
		table.sort(list, function(a, b) return if a.grade == b.grade then a.id < b.id else a.grade > b.grade end)
		if #list == 0 then return set("counter") end
		if not picked or not (data.wands or {})[picked] then picked = nil end
		local top = H - 424
		local lid = Theme.wood(over, 20, top, W - 40, 440, { tone = "dark", seed = 4, z = 2, corner = 10 })
		local tray = box(lid, 20, 18, W - 640, 390, { grad = { hex("#5d1220"), C.velvet, hex("#4c0d18") }, corner = 6, clip = true, z = 3, stroke = 5, strokeColor = hex("#120604") })
		Theme.texture(tray, "ui_cloth", 0.3, 220)
		box(tray, 0, 0, W - 640, 60, { color = C.shadow, grad = { C.shadow }, gradTrans = { 0.3, 1 }, z = 9 })
		local s = Theme.new("ScrollingFrame", { Name = "Wands", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.fromOffset(#list * 246 + 30, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 12, ScrollBarImageColor3 = C.brass, Selectable = false, ZIndex = 4, Parent = tray })
		local side = box(lid, W - 600, 14, 544, 400, { z = 4 })
		local cells = {}
		local function detail(w)
			Theme.clear(side)
			local q = Theme.parchment(side, 0, 4, 544, 272, { tone = "cream", seed = 6, rot = 0.6, mug = false })
			text(q, w.name, 24, 8, 330, 56, { font = F.head, size = 40, v = "m", scaled = true, min = 25 })
			Theme.ribbon(q, 364, 14, 156, 44, { text = w.tier, color = Draw.tierColor[w.tier], tails = false, z = 6 })
			text(q, `{Draw.temperWord(w.temper)}, {string.lower(Draw.mat(w.wood).name)}, {string.lower(Draw.mat(w.core).name)}`, 24, 62, 496, 40, { font = F.hand, size = 29, color = C.inkSoft, v = "m", scaled = true, min = 22 })
			Draw.traits(q, w, 24, 104, 480, { row = 42, size = 30 })
			text(q, `Made by {w.maker or "somebody"}`, 24, 230, 496, 36, { font = F.italic, size = 26, color = C.inkSoft, v = "m", scaled = true })
			local tried = (c and c.tested or {})[w.id]
			local close = Closeup.can(ui)
			local give = Theme.brassButton(side, 0, 292, if close then 330 else 544, 92, { name = "Give", text = if tried then "They have tried it" else "Hand it over", size = 40, on = function()
				if c and c.stage == "talking" and send("OfferWand", w.id) then
					Theme.sound("whoosh")
					set("watch")
				end
			end })
			if tried or not c or c.stage ~= "talking" then Theme.enable(give, false) end
			if close then Theme.brassButton(side, 346, 292, 198, 92, { name = "Close", text = "Look", color = "dark", size = 38, on = function() Closeup.open(ui, p, w) end }) end
			return give
		end
		local firstB
		for i, w in list do
			local b
			b = Theme.button(s, 18 + (i - 1) * 246, 16, 230, 346, { name = "W_" .. w.id, lift = 1.05, sound = "wood", hover = function(on) if on then
				picked = w.id
				detail(w)
			end end, on = function()
				picked = w.id
				focus(detail(w))
			end })
			box(b, 115, 128, 78, 262, { color = C.shadow, trans = 0.72, corner = 0.5, anchor = { 0.5, 0.5 }, rot = 14, z = 1 }) -- the dent it has made in the velvet
			Draw.wand(b, 115, 128, 262, w, { rot = -76, thick = 34, z = 3, slices = 28 })
			Things.tag(b, w.name, 115, 262, 214, { size = 29, h = 46 })
			text(b, if (c and c.tested or {})[w.id] then "tried" else w.tier, 8, 310, 214, 34, { font = F.italic, size = 27, color = C.brassLight, align = "c", v = "m", z = 6 })
			cells[w.id] = b
			firstB = firstB or b
		end
		local start = picked and cells[picked] or firstB
		detail((data.wands or {})[picked or list[1].id])
		focus(start)
		Theme.closeButton(over, W - 58, top - 6, function() set("counter") end)
	end

	-- ── a decision: the room goes quiet, and the hand has to stay on it ──────────────────────────────────────────────
	local heart
	local function drawWeigh()
		Theme.clear(hand)
		local f = box(hand, W / 2 - 560, H - 356, 1120, 330, { name = "Weigh", z = 3 })
		local q = Theme.parchment(f, 0, 0, 1120, 190, { tone = "cream", seed = 11, rot = -0.4, mug = false, lift = 12 })
		text(q, `Send {c.name} away with nothing?`, 40, 14, 1040, 70, { font = F.head, size = 52, align = "c", v = "m", scaled = true })
		text(q, "They will remember it, whoever they are.", 60, 86, 1000, 90, { font = F.hand, size = 34, align = "c", v = "m", scaled = true, min = 26, color = C.inkSoft })
		local no = Theme.brassButton(f, 60, 212, 440, 104, { name = "No", text = "Not yet", action = "Back", size = 44, on = function() set("counter") end })
		local need = if ui.assist() > 0 then 0.5 else 1.2
		local t, down = 0, false
		local yes = Theme.brassButton(f, 530, 212, 530, 104, { name = "Yes", text = "Hold to send them away", color = "red", size = 44, sound = false })
		local fill = box(yes, 12, 80, 506, 12, { color = C.shadow, trans = 0.45, corner = 6, z = 10, clip = true })
		local bar = box(fill, 0, 0, 0, 12, { color = C.brassLight, corner = 6 })
		local function hold(on)
			return function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return then down = on end
			end
		end
		yes.InputBegan:Connect(hold(true))
		yes.InputEnded:Connect(hold(false))
		yes.MouseLeave:Connect(function() down = false end)
		yes.SelectionLost:Connect(function() down = false end)
		local home, born = f.Position, os.clock()
		local beat = 0
		local con
		con = RunService.RenderStepped:Connect(function(dt)
			if not f.Parent then
				con:Disconnect()
				return
			end
			t = math.clamp(t + (if down then dt else -dt * 2.2), 0, need)
			local k = t / need
			bar.Size = UDim2.fromOffset(506 * k, 12)
			if os.clock() - born > 0.55 then
				dusk.BackgroundTransparency = 0.72 - 0.34 * k
				f.Position = if k > 0 and not Theme.calm then home + UDim2.fromOffset(math.sin(os.clock() * 61) * 5 * k, math.cos(os.clock() * 53) * 4 * k) else home
			end
			if R then R.closeGoal = 0.5 + 0.5 * k end
			beat += dt * (1 + k)
			if beat > 0.9 then
				beat = 0
				Theme.sound("thump", { vol = 0.3 + 0.5 * k, pitch = 0.6 })
			end
			if k >= 1 then
				con:Disconnect()
				if c and (c.stage == "talking" or c.stage == "haggling") and send("Refuse") then
					Theme.sound("wood")
					local Cam = ui.optional("Camera")
					if Cam and Cam.shake then Cam.shake(0.25, 0.4) end
					set("watch")
				else set("counter") end
			end
		end)
		ui.bin:add(con)
		f.Position = home + UDim2.fromOffset(0, 420)
		Theme.tween(f, 0.5, { Position = home }, Enum.EasingStyle.Quint)
		focus(no)
	end

	-- ── changing what the hands are doing ────────────────────────────────────────────────────────────────────────
	function set(m, arg)
		local from = mode
		mode = m
		if heart then
			heart:stop(0.4)
			heart = nil
		end
		if m ~= "weigh" then Theme.clear(hand) end
		local big = m == "box"
		if over.Visible and not big then Theme.clear(over) end
		over.Visible = big
		if m == "weigh" or from == "weigh" then Theme.tween(dusk, 0.5, { BackgroundTransparency = if m == "weigh" then 0.72 else 1 }) end
		if R then R.closeGoal, R.away = if m == "weigh" then 0.5 else 0, big end
		tuck(m ~= "counter")
		if m == "counter" then
			if R then R:to("whole") end
			drawLeft(true)
			drawRow()
			local id = arg or p.back_to
			p.back_to = nil
			focus(id and (row:FindFirstChild(id) or left:FindFirstChild(id)) or left:FindFirstChildWhichIsA("TextButton") or row:FindFirstChildWhichIsA("TextButton"))
		elseif m == "lean" then
			focus(Theme.brassButton(hand, W / 2 - 170, H - 112, 340, 80, { name = "Back", text = "Stand back", color = "dark", action = "Back", size = 36, on = function() set("counter") end }))
		elseif m == "box" then
			p.back_to = "Offer"
			if R then R:to("whole") end
			drawBox()
		elseif m == "weigh" then
			p.back_to = "Refuse"
			if R then R:to("face") end
			heart = Theme.sound("heart", { loop = true, fade = 0.4, vol = 0.8 })
			drawWeigh()
		elseif m == "watch" then
			if R then R:to("whole") end
			local since = os.clock()
			p.since = since
			ui.bin:add(task.delay(5, function() -- the server had other plans: give the counter back
				if mode == "watch" and p.since == since and c and c.stage == "talking" then set("counter") end
			end))
			focus(nil)
		end
		drawPlate()
	end
	ui.bin:add(Net.on("Toast", function(t) if type(t) == "table" and t.text then slip(t.text, t.tone) end end))

	-- nobody at the counter: the next one, or the end of the queue
	local empty
	local function nobody()
		if empty then return end
		empty = os.clock()
		set("watch")
		tuck(true)
		local more = (data.customersLeft or 0) > 0
		local q = Theme.parchment(hand, W / 2 - 330, H - 230, 660, 104, { name = "Next", tone = "old", seed = 5, rot = -0.6, mug = false })
		text(q, if more then "Next, please." else "Nobody is waiting.", 20, 4, 620, 92, { font = F.head, size = 46, align = "c", v = "m" })
		focus(Theme.brassButton(hand, W / 2 - 170, H - 112, 340, 80, { name = "Leave", text = "Step away", action = "Back", color = "dark", size = 36, on = function() ui.close() end }))
		local mark = empty
		if not more then ui.bin:add(task.delay(3, function() if empty == mark and not p.gone then ui.close() end end)) end
	end
	local function meet() -- somebody (else) is at the counter
		c = data.customer
		empty = nil
		if cid ~= c.id then
			cid, picked = c.id, nil
			pending = {}
			if R then R:reset() end
		end
		set(if c.stage == "testing" or c.stage == "leaving" then "watch" else "counter")
	end
	function p.update(patch, full)
		if patch.customer or full or (data.customer == nil) ~= (c == nil) then
			local was = c
			c = data.customer
			if not c then
				if was then nobody() end
				return
			end
			if not was or was.id ~= c.id then return meet() end
			if was.stage ~= c.stage or (was.haggle and was.haggle.beat) ~= (c.haggle and c.haggle.beat) then
				for k in pending do if not string.find(k, "^Ask") then pending[k] = nil end end
				-- somebody acted (perhaps the other apprentice): put down what no longer makes sense
				if c.stage == "testing" or c.stage == "leaving" then set("watch")
				elseif c.stage == "haggling" and was.stage ~= "haggling" then set("counter", "Move_hold")
				elseif mode == "watch" and c.stage == "talking" then set("counter") end
			end
			if mode == "counter" then
				drawLeft()
				drawRow()
			end
			if flame and left.Visible then flame(c.patience or 1) end
		end
		if patch.wands and c then if mode == "box" then drawBox() elseif mode == "counter" then drawRow() end end
	end
	function p.action(a)
		if p.closeup or not c then return end
		if (a == "Next" or a == "Prev") and (mode == "counter" or mode == "lean") then
			Theme.sound("tick")
			p.lean(if a == "Next" then 1 else -1)
		end
	end
	function p.back()
		if Closeup.back(p) then return true end
		if not c or mode == "counter" or mode == "watch" then return false end
		set("counter")
		return true
	end
	-- fingers and mice on the person
	local from, moved
	local function canLook() return R ~= nil and c ~= nil and (mode == "counter" or mode == "lean") end
	eyes.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then from, moved = i.Position, 0 end
	end)
	eyes.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseWheel then
			if not canLook() then return end
			if i.Position.Z > 0 and R.zone == "whole" then p.lean(1) elseif i.Position.Z < 0 and R.zone ~= "whole" then p.lean(1 - table.find(Regard.ORDER, R.zone)) end
		elseif from and R then
			local d = i.Position - from
			moved += math.abs(d.X) + math.abs(d.Y)
			from = i.Position
			R:pan(d.X, d.Y)
		end
	end)
	eyes.InputEnded:Connect(function(i)
		if from and moved < 14 and canLook() then
			R:tapped(i.Position.X, i.Position.Y)
			if mode == "counter" and R.zone ~= "whole" then set("lean") elseif mode == "lean" and R.zone == "whole" then set("counter") end
			drawPlate()
		end
		from = nil
	end)
	function p.closing(done)
		tuck(true)
		plate.Visible, over.Visible = false, false
		Theme.clear(hand)
		if heart then heart:stop(0.2) end
		R:destroy()
		task.delay(0.42, done)
	end
	p.debug = function() return { mode = mode, regard = R } end
	R = Regard.new(ui, function() end)
	left.Position, row.Position = UDim2.fromOffset(-520, 0), UDim2.fromOffset(0, H + 40)
	if c then
		meet()
	else
		nobody()
	end
	return p
end
