--!nonstrict
-- THE COUNTER: the main screen of the game. The living person stands in the middle of the view (Regard frames them); everything else lies at the edges as real things. Owner: panels.
-- Nothing here ever says that something is odd. A clue one could SEE is written in this player's notebook only after this player has looked there; a clue somebody else found is theirs to say aloud.
-- modes: counter (stand back) · lean (close to face, hands, coat, floor) · hand (a tool held up to them) · weigh (refuse / call the watch) · watch (they try a wand) · desk (papers) · book (ledger) · box (choose a wand)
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
local Readings = require("./Readings")
local C, F, box, text, line, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line, Theme.hex
local Items = Draw.items()

-- ── the notebook: what THIS player has noticed. It lives as long as the game, so a panel closed and opened again still knows ─────────────────────
local notes, waiting = {}, {} -- [customerId] = {ClueView} / look clues nobody has pointed out: they wait until these eyes have been there
local ZONES = { look_frostbreath = "face", look_lateblink = "face", look_softhands = "hands", look_gloves = "hands", look_stillchest = "coat", look_smoke = "coat", look_newclothes = "coat", look_noshadow = "feet", look_scorch = "feet", look_nosteps = "feet" }
local open = nil -- the panel on screen, if any
local function me() return Players.LocalPlayer.DisplayName end
local function write(cid, v)
	notes[cid] = notes[cid] or {}
	for _, q in notes[cid] do if q.id == v.id then return end end
	table.insert(notes[cid], v)
	if open then
		open.noted(v)
	elseif v.channel ~= "look" then -- away from the counter, but it was this player who caught it
		local ok, Hud = pcall(function() return require(script.Parent.Parent.Hud) end)
		if ok and Hud and Hud.toast then Hud.toast({ text = v.text, tone = "info", icon = "clue" }) end
	end
end
local function heard(cid, v)
	if type(v) ~= "table" or v.id == nil then return end
	if v.channel ~= "look" or v.id == "cat" then return write(cid, v) end -- everybody hears the cat
	for _, q in notes[cid] or {} do if q.id == v.id then return end end
	waiting[cid] = waiting[cid] or {}
	for _, q in waiting[cid] do if q.id == v.id then return end end
	table.insert(waiting[cid], v)
end
local function looked(cid, seen)
	local l = waiting[cid]
	if not l then return end
	for i = #l, 1, -1 do
		local z = ZONES[l[i].id]
		if if z then seen[z] else next(seen) ~= nil then write(cid, table.remove(l, i)) end
	end
end
local function gather(c) -- the shared list: things to be seen are for anybody's eyes, the rest belongs to the finder
	if not c then return end
	for _, v in c.clues or {} do if v.channel == "look" or v.finder == me() then heard(c.id, v) end end
end
Net.on("Clue", function(v)
	local c = ClientState.data.customer
	if c then
		heard(c.id, v)
		if open then looked(c.id, open.seen()) end
	end
end)

local TOOLS = {
	lens = { hold = "Look through it", tip = "Move it over them, slowly.", sound = "glass", zone = "face" },
	candle = { hold = "Hold it up to them", tip = "Watch the flame, not the face.", sound = "match", zone = "coat" },
	bell = { hold = "Ring it", tip = "Listen to how it ends.", sound = "glass", zone = "face" },
}
local MOVES = { { "hold", "Hold my price" }, { "lower", "Come down a little" }, { "charm", "Pay a compliment" }, { "accept", "Take it" } }

return function(ui, args)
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
	local right = box(root, W - 470, 0, 450, H, { z = 5, name = "Right" })
	local row = box(root, 0, H - 152, W, 152, { z = 6, name = "Row" })
	local plate = box(root, 36, H - 226, 396, 62, { z = 7, name = "Plate" })
	local over = box(root, 0, 0, W, H, { z = 20, name = "Over" }) -- desk, ledger, wand box
	over.Visible = false
	local hand = box(root, 0, 0, W, H, { z = 8, name = "Hand" })
	local R
	local function tut() return (data.day or 1) <= 2 end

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
		for _, q in { { left, UDim2.fromOffset(if on then -520 else 0, 0) }, { right, UDim2.fromOffset(if on then W + 60 else W - 470, 0) }, { row, UDim2.fromOffset(0, if on then H + 40 else H - 152) } } do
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
			local busy = mode == "watch" or mode == "weigh" or mode == "desk" or mode == "book" or mode == "box" or not c
			plate.Visible = not busy
			if busy then return end
			local b = Theme.brass(plate, 0, 0, 396, 62, { screws = false, dull = true, corner = 12, z = 1 })
			local z = R and R.zone or "whole"
			text(b, if z == "whole" then (if mode == "hand" then "Hold it nearer" else "Lean in") else Regard.NAMES[z], 66, 2, 264, 56, { font = F.head, size = 34, align = "c", v = "m", scaled = true, min = 24, z = 4 })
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
			text(q, c.name, 24, 12, 292, 52, { font = F.head, size = 42, v = "m", scaled = true, min = 26 })
			text(q, c.want or "", 24, 62, 292, 44, { font = F.handBold, size = 32, v = "m", scaled = true, min = 22, color = C.inkBlue })
			text(q, if c.wantLine and c.wantLine ~= "" then `“{c.wantLine}”` else "", 24, 106, 356, 78, { font = F.italic, size = 27, color = C.inkSoft, scaled = true, min = 21 })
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

	-- ── right: my notebook ───────────────────────────────────────────────────────────────────────────────────────
	local fresh = {}
	local function drawRight()
		redraw(right, function()
			if not c then return end
			local list = notes[c.id] or {}
			local n = 0
			for _ in data.players or {} do n += 1 end
			local h = 96 + (if #list == 0 then 150 else 0) + #list * 128 + (if n > 1 and #list > 0 then 62 else 10)
			h = math.min(h, H - 270)
			local f = box(right, 14, 34, 428, h, { z = 3, rot = 0.9, name = "Notebook" })
			Theme.shadow(f, 0, 0, 428, h, 12, 0)
			box(f, -10, -10, 448, h + 20, { grad = { hex("#6d4630"), hex("#4a2c1c"), hex("#2f1a10") }, gradRot = 60, corner = 12, z = 1, stroke = 2, strokeColor = hex("#1c0e07") })
			local g = Theme.parchment(f, 2, 2, 424, h - 4, { tone = "cream", seed = 31, z = 2, mug = false, folds = false, shadow = false })
			for y = 104, h - 24, 32 do box(g, 14, y, 396, 1, { color = C.inkBlue, trans = 0.82 }) end
			box(g, 52, 0, 2, h - 4, { color = C.inkRed, trans = 0.7 })
			for i = 0, 8 do -- wire binding
				local x = 34 + i * 45
				box(f, x, 9, 11, 11, { color = hex("#2a1a10"), corner = 0.5, z = 6 })
				line(f, x + 5, -16, x + 5, 13, 5, C.ash, { round = true, z = 7 })
				line(f, x + 4, -15, x + 4, 11, 2, C.white, { round = true, z = 8 })
			end
			text(g, "What I noticed", 68, 24, 340, 58, { font = F.child, size = 43, v = "m", color = C.ink, scaled = true })
			if #list == 0 then text(g, if tut() then "Nothing yet. Lean in and look: face, hands, coat, the floor by their feet." else "Nothing yet.", 68, 92, 336, 140, { font = F.hand, size = 31, color = C.inkSoft, scaled = true, min = 24 }) end
			local rh = math.min(128, (h - 96 - (if n > 1 then 62 else 10)) / math.max(1, #list))
			local r = Theme.rng(#c.id + 3)
			for i, v in list do
				local y = 92 + (i - 1) * rh
				local t = text(g, v.text, 68 + r(-3, 3), y, 338, rh - 8, { font = F.hand, size = 30, color = C.ink:Lerp(C.inkBlue, r(0, 0.55)), scaled = true, min = 21, v = "m", rot = r(-0.7, 0.7), lh = 0.92, name = "Note" .. i })
				line(g, 24, y + rh / 2 - 4, 38, y + rh / 2 - 1, 4, C.inkSoft, { round = true })
				if fresh[v.id] then
					fresh[v.id] = nil
					local h2 = Theme.typeOn(t, 60)
					h2.tick = function() Theme.sound("quill", { vol = 0.35 }) end
				end
			end
			if n > 1 and #list > 0 then text(g, "Nobody else has read this.", 68, h - 62, 336, 44, { font = F.italic, size = 27, color = C.inkRed, v = "m", scaled = true }) end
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
	local function inUse(id) return c ~= nil and (c.used or {})[id] == true end
	local function canAgain(id) return c ~= nil and (c.again or {})[id] == true end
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
			elseif c.special ~= "ambrose" then
				local x = 34
				for _, id in c.tools or {} do
					local t = Items.tool[id]
					if id == "papers" then
						local b = thing("papers", x, 148, "Papers", "Tool_papers", function() p.papers() end, { sound = "paper", s = 110 })
						if not c.papers and (not talk or waitingFor("UseToolpapers")) then Theme.enable(b, false) end
						x += 160
						thing("almanac", x, 140, "Almanac", "Almanac", function() set("desk") end, { sound = "page" })
						x += 152
					elseif id == "records" then
						thing("records", x, 140, "Ledger", "Tool_records", function() set("book") end, { sound = "page" })
						x += 152
					elseif t and TOOLS[id] then
						local b = thing(id, x, 136, ({ lens = "Lens", candle = "Candle", bell = "Bell" })[id], "Tool_" .. id, function() set("hand", id) end, { sound = TOOLS[id].sound })
						if not talk or inUse(id) then Theme.enable(b, false) end
						if canAgain(id) then text(b, "again?", 0, -30, 136, 34, { font = F.hand, size = 28, color = C.waxCandle, align = "c", v = "m", z = 6, stroke = 2, strokeColor = C.shadow, strokeTrans = 0.3 }) end
						x += 148
					end
				end
			end
			-- the weighty side of the counter
			if c.stage ~= "haggling" then
				local stock, any = 0, nil
				for _, w in data.wands or {} do stock, any = stock + 1, any or w end
				local b = thing("wandbox", W - (if c.special == "ambrose" then 360 else 730), 310, if stock == 0 then "No wands made" else "Offer a wand", "Offer", function() set("box") end, { s = 108, wand = any, sound = "drawer" })
				if stock == 0 or not talk then Theme.enable(b, false) end
			end
			if c.special ~= "ambrose" then
				local a = thing("slate", W - 402, 172, "Refuse", "Refuse", function() set("weigh", "Refuse") end, { s = 116 })
				local g = thing("pull", W - 214, 180, "The watch", "Guards", function() set("weigh", "CallGuards") end, { s = 118, sound = "press" })
				if not Items.anomalies then g.Visible = false end -- nobody to ring the watch for any more (Jamie, 28 Dec 18:50)
				if not (talk or c.stage == "haggling") then
					Theme.enable(a, false)
					Theme.enable(g, false)
				end
			end
		end)
	end

	-- ── a tool in the hand ───────────────────────────────────────────────────────────────────────────────────────
	local held -- {id, sent, play, show = Readings}
	local function heldText()
		Theme.clear(hand, { Tool = true })
		if not held then return end
		local t = TOOLS[held.id]
		-- one press on the counter is the whole test: it is used as soon as it is up, and put down again by itself
		local b = Theme.brassButton(hand, W / 2 - 200, H - 112, 400, 80, { name = "Use", text = "Put it down", action = "Back", color = "dark", size = 36, on = function() set("counter") end })
		text(hand, t.tip, W / 2 - 500, H - 164, 1000, 44, { font = F.italic, size = 30, color = C.waxCandle, align = "c", v = "m", stroke = 2, strokeColor = C.shadow, strokeTrans = 0.3 })
		focus(b)
	end
	local function pickUp(id)
		Theme.clear(hand)
		held = { id = id, sent = inUse(id) }
		local mine = held
		local f = box(hand, W / 2, H / 2, 10, 10, { name = "Tool", z = 2 })
		if id == "lens" then
			local d = math.min(680, H * 0.62)
			local r = box(f, 0, -40, d * 2, d * 2, { anchor = { 0.5, 0.5 } })
			line(r, d + d * 0.37, d + d * 0.37, d + d * 0.9, d + d * 0.95, 62, hex("#3a1a10"), { round = true, z = 1 })
			line(r, d + d * 0.37, d + d * 0.36, d + d * 0.9, d + d * 0.94, 46, hex("#7d3b26"), { round = true, z = 2 })
			Things.ring(r, d, d, d, 26, 4)
			held.play = function() Theme.pop(r, 1.08, 0.6) end
			held.show = Readings.lens(r, d, d, d * 0.94)
		elseif id == "candle" then
			local h = box(f, W * 0.2, 90, 400, 600, { anchor = { 0.5, 0.5 } })
			local _, cf = Things.candle(h, 200, 300, 520, 3)
			local drawn = cf:FindFirstChild("Flame")
			if drawn then drawn.Visible = false end
			held.show = Readings.candle(h, 200, 166, 140)
			held.play = function() Theme.tween(h, 0.9, { Position = UDim2.fromOffset(W * 0.1, 40) }, Enum.EasingStyle.Sine) end
		else
			local b = Things.bell(f, W * 0.17, 150, 420, 3)
			held.play = function()
				for i = 0, 5 do task.delay(i * 0.16, function() if b.Parent then Theme.tween(b, 0.16, { Rotation = (if i % 2 == 0 then 24 else -24) * (1 - i / 6) }, Enum.EasingStyle.Sine) end end) end
			end
			held.show = Readings.bell(f, b, W * 0.17, 230)
		end
		local home = f.Position
		f.Position = home + UDim2.fromOffset(120, 700)
		Theme.tween(f, 0.4, { Position = home }, Enum.EasingStyle.Back)
		heldText()
		ui.bin:add(task.delay(0.4, function()
			if held ~= mine or mode ~= "hand" or mine.sent then return end
			if send("UseTool", id) then
				mine.sent = true
				Theme.sound(TOOLS[id].sound)
				mine.play()
			end
		end))
	end

	-- ── things to read: big paper on the desk, each of which can be brought up to the eyes ───────────────────────────
	local readers = {}
	local function readable(parent, name, cx, cy, w, h, stops, build)
		local f = box(parent, cx, cy, w, h, { anchor = { 0.5, 0.5 }, z = 3, name = name .. "Lie" })
		local sc = Theme.new("UIScale", { Parent = f })
		local at = 0
		local b = Theme.button(f, 0, 0, w, h, { name = name, lift = 1, sound = "paper", on = function()
			at = (at + 1) % (#stops + 1)
			f.ZIndex = if at > 0 then 9 else 3
			local k = if at == 0 then 1 else math.min(1.75, (W - 80) / w)
			Theme.tween(sc, 0.4, { Scale = k }, Enum.EasingStyle.Quint)
			Theme.tween(f, 0.4, { Position = if at == 0 then UDim2.fromOffset(cx, cy) else UDim2.fromOffset(W / 2, H / 2 + (h / 2 - stops[at] * h) * k) }, Enum.EasingStyle.Quint)
		end })
		build(b)
		table.insert(readers, function() -- B lays it down again before it closes the desk
			if at == 0 then return false end
			at = 0
			f.ZIndex = 3
			Theme.tween(sc, 0.3, { Scale = 1 })
			Theme.tween(f, 0.3, { Position = UDim2.fromOffset(cx, cy) })
			return true
		end)
		return b
	end
	local function hintBar(parent, str)
		text(parent, str, 0, H - 48, W - 150, 42, { font = F.italic, size = 29, color = C.waxCandle, align = "c", v = "m", z = 12, stroke = 2, strokeColor = C.shadow, strokeTrans = 0.35 })
		Theme.closeButton(parent, W - 60, 58, function() set("counter") end)
	end
	local function drawDesk()
		readers = {}
		Theme.clear(over)
		Theme.desk(over, 0, 0, W, H, { planks = 5 })
		local P = require(Shared.Story.Papers)
		local fit = math.min(1, (H - 70) / 1000)
		local cxDoc, dw, dh = W / 2 - 520, 780, 960 * fit
		local doc
		if c and c.papers then
			local v = c.papers
			doc = readable(over, "Doc", cxDoc, H / 2 - 18, dw, dh, { 0.3, 0.76 }, function(b)
				local q = Theme.parchment(b, 0, 0, dw, dh, { tone = "cream", seed = Draw.hash(v.number or "x") % 40 + 1, rot = -0.8, z = 2, lift = 13, mug = true })
				box(q, 20, 20, dw - 40, dh - 40, { stroke = 2, strokeColor = C.inkSoft, strokeTrans = 0.35 })
				text(q, "Leave to Carry a Wand", 40, 34, dw - 80, 74, { font = F.news, size = 62, align = "c", v = "m", scaled = true })
				text(q, "given under the seal of the town, to be shown when asked for", 40, 102, dw - 80, 36, { font = F.italic, size = 26, align = "c", v = "m", color = C.inkSoft, scaled = true })
				Theme.rule(q, 60, 148, dw - 120)
				local rows = {}
				for _, fd in P.fields do if fd.id ~= "sign" then table.insert(rows, fd) end end
				local rh = (dh - 160 - 250) / #rows
				local r = Theme.rng(Draw.hash(v.number or "x"))
				for i, fd in rows do
					local y = 158 + (i - 1) * rh
					text(q, fd.label, 52, y, 250, rh - 4, { font = F.print, size = 31, color = C.inkSoft, v = "b", scaled = true, min = 24 })
					line(q, 300, y + rh - 5, dw - 52, y + rh - 5, 2, C.inkFaint, { trans = 0.35 })
					-- a clerk's pen: the ink is fuller in some words than in others, and no line sits quite level
					text(q, v[fd.id] or "", 312 + r(-4, 6), y - 2, dw - 372, rh, { font = F.hand, size = 37, v = "b", scaled = true, min = 25, color = hex("#1c2a4a"):Lerp(hex("#3d5385"), r(0, 0.5)), rot = r(-0.35, 0.35), name = "F_" .. fd.id })
				end
				local by = dh - 238
				text(q, "Signed", 52, by + 26, 160, 40, { font = F.print, size = 31, color = C.inkSoft, v = "m" })
				Draw.signature(q, v.sign or "", v.hand, 60, by + 66, 440, 116, 7)
				Draw.seal(q, dw - 170, by + 104, 216, v.seal, 8)
			end)
		else
			local q = Theme.parchment(over, cxDoc - 300, H / 2 - 90, 600, 180, { tone = "old", seed = 4, rot = -2, z = 3 })
			text(q, "They have not been asked for their papers.", 40, 10, 520, 160, { font = F.hand, size = 38, align = "c", v = "m", scaled = true })
		end
		-- the almanac lies open beside it
		local ax, aw = W / 2 - 90, 960
		local bk = box(over, ax, H / 2 - 18 - dh / 2 + 24, aw, dh - 48, { z = 2, rot = 0.8 })
		Theme.shadow(bk, 0, 0, aw, dh - 48, 16, 0)
		box(bk, -14, -12, aw + 28, dh - 24, { grad = { hex("#8d2c39"), hex("#6b1b28"), hex("#430f18") }, corner = 12, z = 1, stroke = 2, strokeColor = hex("#26070c") })
		local pw, ph = aw / 2 - 6, dh - 72
		local today = P.today(data.day or 1)
		local cy = H / 2 - 18
		local lp = readable(over, "Today", ax + pw / 2 + 6, cy, pw, ph, { 0.32, 0.72 }, function(b)
			local q = Theme.parchment(b, 0, 0, pw, ph, { tone = "white", seed = 14, z = 2, folds = false, lift = 3, mug = false })
			text(q, "Lane Almanac", 30, 22, pw - 60, 52, { font = F.news, size = 46, align = "c", v = "m", scaled = true })
			Theme.rule(q, 40, 84, pw - 80)
			text(q, "To-day", 30, 96, pw - 60, 34, { font = F.italic, size = 27, align = "c", v = "m", color = C.inkSoft })
			text(q, today.text, 24, 130, pw - 48, 60, { font = F.head, size = 50, align = "c", v = "m", scaled = true })
			Theme.rule(q, 40, 206, pw - 80)
			text(q, "Hereabouts", 34, 222, pw - 68, 40, { font = F.head, size = 34 })
			local th = 74 * fit
			for i, t in P.towns do
				text(q, t.prefix, 34, 268 + (i - 1) * th, 70, th - 6, { font = F.type, size = 32, v = "m", color = C.inkRed })
				text(q, `{t.name}. {t.known}`, 104, 268 + (i - 1) * th, pw - 134, th - 6, { font = F.print, size = 29, v = "m", scaled = true, min = 23 })
			end
			local y = 280 + 4 * th
			text(q, "They told me", 34, y, pw - 68, 40, { font = F.head, size = 34 })
			local said = {}
			for _, v in c and c.questions or {} do
				local a = (c.answers or {})[v.id]
				if a then table.insert(said, a) end
			end
			local each = (ph - y - 70) / math.max(2, #said)
			if #said == 0 then text(q, "Nothing. I have not asked.", 34, y + 42, pw - 68, 50, { font = F.hand, size = 30, color = C.inkSoft, scaled = true }) end
			for i, a in said do text(q, a, 34, y + 42 + (i - 1) * each, pw - 68, each - 6, { font = F.hand, size = 29, color = C.inkBlue, scaled = true, min = 20, lh = 0.9, v = "m" }) end
		end)
		local rp = readable(over, "Rules", ax + pw * 1.5 + 2, cy, pw, ph, { 0.3, 0.72 }, function(b)
			local q = Theme.parchment(b, 0, 0, pw, ph, { tone = "white", seed = 17, z = 2, folds = false, lift = 3, mug = false })
			text(q, "Of Papers and Seals", 30, 22, pw - 60, 52, { font = F.news, size = 42, align = "c", v = "m", scaled = true })
			Theme.rule(q, 40, 84, pw - 80)
			local each = (ph - 110) / #P.rules
			for i, s in P.rules do
				text(q, tostring(i), 26, 98 + (i - 1) * each, 40, each - 8, { font = F.head, size = 38, color = C.inkRed, align = "c", v = "m" })
				text(q, s, 74, 98 + (i - 1) * each, pw - 104, each - 8, { font = F.print, size = 31, v = "m", scaled = true, min = 23 })
			end
		end)
		hintBar(over, if Theme.device() == "touch" then "Tap a page to bring it nearer" else "Bring a page nearer, again for the lower half")
		focus(doc or rp or lp)
	end
	local function drawBook()
		readers = {}
		Theme.clear(over)
		Theme.desk(over, 0, 0, W, H, { planks = 5 })
		local bw, bh = math.min(1640, W - 200), H - 130
		local bk = box(over, W / 2 - bw / 2, 44, bw, bh, { z = 2, rot = -0.6 })
		Theme.shadow(bk, 0, 0, bw, bh, 18, 0)
		box(bk, -16, -14, bw + 32, bh + 28, { grad = { hex("#3d6350"), hex("#29453a"), hex("#152720") }, corner = 12, z = 1, stroke = 2, strokeColor = hex("#0b1511") })
		local list = data.records or {}
		local per = math.floor((bh - 290) / 72)
		for s = 0, 1 do
			local pw = bw / 2 - 6
			local q = Theme.parchment(bk, 4 + s * (pw + 4), 2, pw, bh - 4, { tone = "white", seed = 41 + s, z = 2, folds = false, lift = 3, mug = false })
			text(q, if s == 0 then "Sold on Lantern Lane" else "and before that", 40, 20, pw - 80, 56, { font = F.head, size = 42, v = "m" })
			Theme.rule(q, 40, 82, pw - 80)
			for i = 1, per do
				local e = list[s * per + i]
				local y = 96 + (i - 1) * 72
				line(q, 36, y + 68, pw - 36, y + 68, 1.5, C.inkBlue, { trans = 0.7 })
				if e then
					text(q, `Day {e.day or "?"}`, 40, y, 104, 66, { font = F.italic, size = 28, color = C.inkSoft, v = "m" })
					text(q, e.name or "", 146, y, 270, 66, { font = F.hand, size = 34, v = "m", scaled = true, min = 23, color = hex("#1c2a4a") })
					text(q, if e.outcome == "sold" then (e.wand or "a wand") else ({ refused = "sent away", arrested = "taken by the watch", accused = "wrongly accused", left = "walked out", fled = "ran" })[e.outcome or ""] or "", 424, y, pw - 464, 66, { font = F.hand, size = 31, v = "m", scaled = true, min = 22, color = if e.outcome == "arrested" then C.inkRed else C.ink })
				end
			end
			if s == 0 and #list == 0 then text(q, "The first page is still clean.", 40, 100, pw - 80, 60, { font = F.hand, size = 34, color = C.inkSoft }) end
			if s == 1 and c then -- what looking them up brings
				local found
				for _, v in notes[c.id] or {} do if v.channel == "records" then found = v.text end end
				local d = Theme.parchment(q, 40, bh - 176, pw - 80, 128, { tone = "old", seed = 3, rot = 0.8, z = 8, mug = false, stain = false })
				local b = Theme.button(q, 40, bh - 176, pw - 80, 128, { name = "Find", z = 9, sound = "page", on = function()
					if not inUse("records") and c.stage == "talking" and send("UseTool", "records") then drawBook() end
				end })
				text(d, if found then found elseif inUse("records") then `I have looked for {c.name}.` elseif waitingFor("UseToolrecords") then "Turning pages…" else `Look for {c.name}`, 26, 6, pw - 132, 114, { font = if found then F.hand else F.head, size = if found then 32 else 42, align = "c", v = "m", scaled = true, min = 24, name = "Found" })
				focus(b)
			end
		end
		hintBar(over, "")
	end

	-- ── the wand box ─────────────────────────────────────────────────────────────────────────────────────────────
	local picked
	local function drawBox()
		readers = {}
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
	local function drawWeigh(what)
		Theme.clear(hand)
		local guards = what == "CallGuards"
		local f = box(hand, W / 2 - 560, H - 356, 1120, 330, { name = "Weigh", z = 3 })
		local q = Theme.parchment(f, 0, 0, 1120, 190, { tone = if guards then "rose" else "cream", seed = 11, rot = -0.4, mug = false, lift = 12 })
		text(q, if guards then `Ring for the watch, for {c.name}?` else `Send {c.name} away with nothing?`, 40, 14, 1040, 70, { font = F.head, size = 52, align = "c", v = "m", scaled = true })
		text(q, if guards then "If I am right, the Lane is safer tonight. If I am wrong, somebody honest is marched off in front of all their neighbours." else "They will remember it, whoever they are.", 60, 86, 1000, 90, { font = F.hand, size = 34, align = "c", v = "m", scaled = true, min = 26, color = C.inkSoft })
		local no = Theme.brassButton(f, 60, 212, 440, 104, { name = "No", text = "Not yet", action = "Back", size = 44, on = function() set("counter") end })
		local need = if ui.assist() > 0 then 0.5 else 1.2
		local t, down = 0, false
		local yes = Theme.brassButton(f, 530, 212, 530, 104, { name = "Yes", text = if guards then "Hold to ring" else "Hold to refuse", color = "red", size = 44, sound = false })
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
				if c and (c.stage == "talking" or c.stage == "haggling") and send(what) then
					Theme.sound(if guards then "bell" else "wood")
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
		if m ~= "hand" then held = nil end
		readers = {}
		if m ~= "weigh" and m ~= "hand" then Theme.clear(hand) end
		local big = m == "desk" or m == "book" or m == "box"
		if over.Visible and not big then Theme.clear(over) end
		over.Visible = big
		if m == "weigh" or from == "weigh" then Theme.tween(dusk, 0.5, { BackgroundTransparency = if m == "weigh" then 0.72 else 1 }) end
		if R then R.closeGoal, R.away = if m == "weigh" then 0.5 else 0, big end
		tuck(m ~= "counter" and m ~= "desk" and m ~= "book")
		if m == "counter" then
			if R then R:to("whole") end
			drawLeft(true)
			drawRow()
			drawRight()
			local id = arg or p.back_to
			p.back_to = nil
			focus(id and (row:FindFirstChild(id) or left:FindFirstChild(id)) or left:FindFirstChildWhichIsA("TextButton") or row:FindFirstChildWhichIsA("TextButton"))
		elseif m == "lean" then
			focus(Theme.brassButton(hand, W / 2 - 170, H - 112, 340, 80, { name = "Back", text = "Stand back", color = "dark", action = "Back", size = 36, on = function() set("counter") end }))
		elseif m == "hand" then
			p.back_to = "Tool_" .. arg
			if R and R.zone == "whole" then R:to(TOOLS[arg].zone) end
			pickUp(arg)
		elseif m == "desk" then
			p.back_to = "Tool_papers"
			drawDesk()
		elseif m == "book" then
			p.back_to = "Tool_records"
			drawBook()
		elseif m == "box" then
			p.back_to = "Offer"
			if R then R:to("whole") end
			drawBox()
		elseif m == "weigh" then
			p.back_to = if arg == "Refuse" then "Refuse" else "Guards"
			if R then R:to("face") end
			heart = Theme.sound("heart", { loop = true, fade = 0.4, vol = 0.8 })
			drawWeigh(arg)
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
	function p.papers()
		if c and c.papers then return set("desk") end
		if c and c.stage == "talking" and send("UseTool", "papers") then
			p.wantPapers = os.clock()
			drawRow()
		end
	end

	-- ── what the notebook and the world tell the panel ───────────────────────────────────────────────────────────────
	function p.seen() return R and R.seen or {} end
	function p.noted(v)
		fresh[v.id] = true
		Theme.sound("clue", { vol = 0.6 })
		if mode == "book" then drawBook() end
		drawRight()
		if p.tucked and mode ~= "box" then -- the notebook comes up to be written in, and goes again
			right.Visible = true
			Theme.tween(right, 0.4, { Position = UDim2.fromOffset(W - 470, 0) }, Enum.EasingStyle.Back)
			p.lastNote = v.id
			ui.bin:add(task.delay(4.2, function() if p.tucked and p.lastNote == v.id then Theme.tween(right, 0.4, { Position = UDim2.fromOffset(W + 60, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end end))
		end
	end
	-- the server says what the thing in my hand does, the moment it is used (Customers.useTool)
	ui.bin:add(Net.on("FX", function(_, _, q)
		if type(q) == "table" and q.tool and mode == "hand" and held and held.show and held.sent and held.id == q.tool then
			held.show.read(q.id, q.failed == true)
			local mine = held
			ui.bin:add(task.delay(3.4, function() if held == mine and mode == "hand" then set("counter") end end)) -- seen: back to the person
		end
	end))
	ui.bin:add(RunService.RenderStepped:Connect(function(dt) if mode == "hand" and held and held.show then held.show.step(dt, os.clock()) end end))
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
			for _, t in { notes, waiting } do for k in t do if k ~= c.id then t[k] = nil end end end
			cid, picked = c.id, nil
			pending = {}
			if R then R:reset() end
		end
		gather(c)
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
			gather(c)
			if R then looked(c.id, R.seen) end
			if was.stage ~= c.stage or (was.haggle and was.haggle.beat) ~= (c.haggle and c.haggle.beat) then
				for k in pending do if k ~= "UseToolpapers" and not string.find(k, "^Ask") then pending[k] = nil end end
				-- somebody acted (perhaps the other apprentice): put down what no longer makes sense
				if c.stage == "testing" or c.stage == "leaving" then set("watch")
				elseif c.stage == "haggling" and was.stage ~= "haggling" then set("counter", "Move_hold")
				elseif mode == "watch" and c.stage == "talking" then set("counter") end
			end
			if c.papers and not was.papers and p.wantPapers and os.clock() - p.wantPapers < 8 and mode == "counter" then
				p.wantPapers = nil
				set("desk")
				return
			end
			if c.papers and not was.papers and mode == "desk" then drawDesk() end
			if mode == "hand" and held and false then heldText() end
			if mode == "book" and inUse("records") and not (was.used or {}).records then drawBook() end
			if mode == "counter" then
				drawLeft()
				drawRow()
			end
			if flame and left.Visible then flame(c.patience or 1) end
		end
		if patch.wands and c then if mode == "box" then drawBox() elseif mode == "counter" then drawRow() end end
		if patch.players and c then drawRight() end
	end
	function p.action(a)
		if p.closeup or not c then return end
		if (a == "Next" or a == "Prev") and (mode == "counter" or mode == "lean" or mode == "hand") then
			Theme.sound("tick")
			p.lean(if a == "Next" then 1 else -1)
		end
	end
	function p.back()
		if Closeup.back(p) then return true end
		for _, r in readers do if r() then return true end end
		if not c or mode == "counter" or mode == "watch" then return false end
		set("counter")
		return true
	end
	function p.reopen(d) if d and d.tab == "papers" and c then p.papers() end end
	-- fingers and mice on the person
	local from, moved
	local function canLook() return R ~= nil and c ~= nil and (mode == "counter" or mode == "lean" or mode == "hand") end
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
		if open == p then open = nil end
		tuck(true)
		plate.Visible, over.Visible = false, false
		Theme.clear(hand)
		if heart then heart:stop(0.2) end
		R:destroy()
		task.delay(0.42, done)
	end
	p.debug = function() return { mode = mode, regard = R, notes = c and notes[c.id] or {}, waiting = c and waiting[c.id] or {} } end
	R = Regard.new(ui, function() if c then looked(c.id, R.seen) end end)
	open = p
	left.Position, right.Position, row.Position = UDim2.fromOffset(-520, 0), UDim2.fromOffset(W + 60, 0), UDim2.fromOffset(0, H + 40)
	if c then
		meet()
		if args and args.tab == "papers" then p.papers() end
	else
		nobody()
	end
	return p
end
