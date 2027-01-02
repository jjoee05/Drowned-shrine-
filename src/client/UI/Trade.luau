--!nonstrict
-- THE TRADE CLOTH (talk/11_GUILD_HALL.md, corner 3). Left your bag, right the cloth between two people: what they lay above, what you lay below, all of it, always. Owner: hands.
-- Shows what server/TradeTable tells it (Net "Trade") and sends presses back; decides nothing. Press a thing in the bag: it lies on the cloth. Press it on the cloth: it goes back. HOLD the seal.
-- p.view(v) a new view. d = the first view.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Rules = require(Shared.TradeRules)
local Mark = require(Shared.GuildMark)
local WandPage = require("./WandPage")
local WandTurn = require("./WandTurn")
local C, F, box, text, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.hex
local AN = { 0.5, 0.5 }
local SW, SH, GAP = 196, 236, 10 -- a place on the cloth
local HOLD, GIFT = 0.9, 2 -- seconds on the seal; longer when one gets nothing for it
local INK = hex("#3a2614")
-- a length of wood with its bark, or a core that has some light in it
local function stuff(f, id, cx, cy, s)
	local m = Draw.mat(id)
	local col = hex(m.color or "#8a6a48")
	if m.kind == "core" then
		for i = 3, 1, -1 do box(f, cx, cy, s * (0.5 + i * 0.18), s * (0.5 + i * 0.18), { color = col, trans = 0.6 + i * 0.1, corner = 0.5, anchor = AN, z = 2 }) end
		local o = box(f, cx, cy, s * 0.5, s * 0.5, { grad = { Theme.shade(col, 1.5), col, Theme.shade(col, 0.5) }, gradRot = 60, corner = 0.5, anchor = AN, z = 3 })
		Theme.stroke(o, 1.5, Theme.shade(col, 1.6), 0.3)
		box(f, cx - s * 0.09, cy - s * 0.1, s * 0.12, s * 0.09, { color = C.white, trans = 0.25, corner = 0.5, anchor = AN, z = 4 })
	elseif m.kind == "wood" then
		for i = -1, 1 do
			local y = cy + i * s * 0.2
			local l = box(f, cx + i * s * 0.05, y, s * 0.96, s * 0.19, { grad = { Theme.shade(col, 1.35), col, Theme.shade(col, 0.45) }, corner = 0.5, anchor = AN, z = 3 - i, rot = -14 })
			box(l, s * 0.885, s * 0.095, s * 0.15, s * 0.15, { color = Theme.shade(col, 1.7), corner = 0.5, anchor = AN, z = 4, stroke = 1.5, strokeColor = Theme.shade(col, 0.5) })
		end
	else box(f, cx, cy, s * 0.6, s * 0.5, { grad = { Theme.shade(col, 1.3), Theme.shade(col, 0.6) }, corner = 10, anchor = AN, z = 3, rot = -6 }) end
end
local function words(t) -- what it is, in one line
	if t.kind == "wand" then
		local w = t.wand or {}
		local wood, core = Draw.mat(w.wood), Draw.mat(w.core)
		return w.name or "A wand", `{w.tier or "Plain"}, grade {math.floor(w.grade or 0)}. {wood.name}{if w.core and w.core ~= "none" then ", " .. string.lower(core.name) else ""}. {string.upper(string.sub(Mark.of(w), 1, 1))}{string.sub(Mark.of(w), 2)}`
	end
	local m = Draw.mat(t.id)
	return m.name, m.desc or ""
end
-- the same button in another mood: gold = the one thing to do, red = stop, dark = quiet
local MOOD = { gold = { "#efd395", "#b98a41", "#1d1206" }, red = { "#7a2326", "#3a1012", "#fbeedd" }, dark = { "#2b2420", "#120e0c", "#f3e6cf" } }
local function mood(b, k)
	if b:GetAttribute("Mood") == k then return end
	b:SetAttribute("Mood", k)
	local m, g = MOOD[k], b.Plate:FindFirstChildOfClass("UIGradient")
	if g then g.Color = Theme.seq({ hex(m[1]), hex(m[2]) }) end
	Theme.label(b).TextColor3 = hex(m[3])
end
local function key(t) return t.kind .. ":" .. t.id .. ":" .. tostring(t.n or "") .. (if t.wand then t.wand.name or "" else "") end
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1000, { name = "Trade", pad = 12 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.55, openSound = "page" }
	local v, bag = d, d.bag or { coins = 0, mats = {}, wands = {} }
	local tab = if next(bag.wands) then "wands" else "stuff"
	local function send(a, q) ui.send("Trade", a, q) end
	-- ── the bag ────────────────────────────────────
	local left = Theme.parchment(root, 0, 0, 560, 1000, { tone = "old", seed = 14, mug = false, stain = false, z = 2 })
	text(left, "Your bag", 40, 22, 480, 64, { font = F.title, size = 54, align = "c", v = "m" })
	local tabs = {}
	local list = Theme.scroll(left, 24, 190, 520, 560, { z = 3 })
	list.Name = "Bag"
	-- ── the cloth ───────────────────────────────────
	local cloth = box(root, 584, 0, 1256, 1000, { grad = { hex("#1f3d36"), hex("#16302b"), hex("#0f231f") }, gradRot = 80, corner = 10, z = 2, name = "Cloth" })
	Theme.stroke(cloth, 3, C.gilt, 0.2)
	local hem = box(cloth, 12, 12, 1232, 976, { corner = 6, z = 2 })
	Theme.stroke(hem, 1.5, C.gilt, 0.65)
	local function head(y) return text(cloth, "", 34, y, 760, 50, { font = F.head, size = 38, color = C.cream, v = "m", scaled = true, min = 26, z = 4 }) end
	local hisHead, myHead = head(24), head(428)
	local hisCoins, myCoins = box(cloth, 800, 24, 420, 50, { z = 4 }), box(cloth, 800, 428, 420, 50, { z = 4 })
	local hisRow, myRow = box(cloth, 15, 84, 1226, SH, { z = 3, name = "Theirs" }), box(cloth, 15, 488, 1226, SH, { z = 3, name = "Mine" })
	Theme.rule(cloth, 128, 412, 1000, C.gilt)
	local what, more = text(cloth, "", 34, 330, 1188, 40, { font = F.head, size = 32, color = C.honey, align = "c", v = "m", scaled = true, min = 24, z = 4 }), text(cloth, "", 34, 368, 1188, 36, { font = F.body, size = 27, color = C.cream, align = "c", v = "m", scaled = true, min = 22, z = 4 })
	local note = text(cloth, "", 34, 738, 1188, 50, { font = F.hand, size = 36, color = C.cream, align = "c", v = "m", scaled = true, min = 26, z = 4 })
	local hisSeal, mySeal = box(cloth, 1120, 812, 110, 110, { z = 4 }), box(cloth, 26, 812, 110, 110, { z = 4 })
	local said = nil -- what the last change was, until something else happens
	local look
	local function tell(t) what.Text, more.Text = words(t) end
	local function quiet() -- nobody points at anything
		local w = false
		for _, t in v.theirs and v.theirs.things or {} do if t.kind == "wand" then w = true end end
		what.Text, more.Text = "", if w then "Press a wand of theirs to turn it under the lamp" else ""
	end
	local sigs = {}
	local held, turn, glass = nil, nil, nil
	local function unlook()
		if not glass then return end
		local g = glass
		glass, turn = nil, nil
		if g.token then Theme.popFocus(g.token) end
		g.f:Destroy()
		if p.token and p.first and p.first.Parent then Theme.focus(g.back and g.back.Parent and g.back or p.first) end
	end
	function look(w) -- his wand under the lamp: it turns, and it says what it is
		unlook()
		held = nil
		local f = Theme.button(root, 0, 0, 1840, 1000, { z = 30, name = "Glass", sound = false, on = function() end }) -- nothing below it can be pressed meanwhile
		f.Selectable = false
		box(f, 0, 0, 1840, 1000, { grad = { hex("#241a14"), hex("#0e0a08") }, gradRot = 90, corner = 10, stroke = 3, strokeColor = C.gilt })
		turn = WandTurn(f, 40, 40, 1050, 920, w, 31)
		local page = Theme.slate(f, 1130, 0, 710, 1000, { tone = "cream", seed = 22, mug = false, stain = false, z = 32, name = "Page" })
		text(page, `{v.other or "The other"} gives`, 48, 26, 540, 48, { font = F.hand, size = 38, color = C.wax, v = "m", scaled = true, min = 26, z = 3 })
		local side, story, flip = box(page, 0, 0, 710, 1000, { z = 3 }), false, nil
		WandPage(side, w)
		flip = Theme.brassButton(page, 30, 776, 650, 92, { name = "Story", text = "Its story", size = 36, color = "dark", z = 6, on = function()
			story = not story
			Theme.clear(side)
			WandPage(side, w, { story = story })
			Theme.label(flip).Text = if story then "What it is" else "Its story"
		end })
		local down = Theme.brassButton(page, 30, 872, 650, 104, { name = "PutDown", text = "Back to the cloth", action = "Back", size = 38, z = 6, on = unlook })
		glass = { f = f, id = w.id, back = hisRow:FindFirstChild("See_" .. tostring(w.id)), token = Theme.pushFocus(f, down) }
	end
	p.back = function() if glass then unlook() return true end return false end
	local function card(row, i, t, mine)
		local x = (i - 1) * (SW + GAP)
		if not t then
			local e = box(row, x, 0, SW, SH, { color = C.shadow, trans = 0.72, corner = 8, z = 1, name = "Place" .. i })
			Theme.stroke(e, 1.5, C.gilt, 0.75)
			return
		end
		local b = Theme.button(row, x, 0, SW, SH, { z = 3, name = (if mine then "Lay_" else "See_") .. t.id, sound = "paper", lift = 1.03, hover = function(on) if on then tell(t) else quiet() end end, on = function()
			tell(t)
			if not mine and t.kind == "wand" then return look(t.wand) end -- nobody should trade for a wand he has not looked at
			if mine then send("lay", { kind = t.kind, id = t.id, n = if t.kind == "mat" then t.n - 1 else 0 }) end
		end })
		local c = Theme.slate(b, 0, 0, SW, SH, { tone = if t.kind == "wand" then "cream" else "white", seed = Draw.hash(t.id) % 40, mug = false, stain = false, z = 2 })
		local nm = words(t)
		if t.kind == "wand" then
			Draw.wand(c, SW / 2, 74, 176, t.wand, { thick = 22, rot = -28, z = 4, glow = false })
			text(c, t.wand.tier or "", 10, 186, SW - 20, 34, { font = F.hand, size = 27, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 20 })
		else
			stuff(c, t.id, SW / 2, 74, 92)
			text(c, "x " .. t.n, 10, 186, SW - 20, 38, { font = F.bold, size = 32, color = INK, align = "c", v = "m" })
		end
		text(c, nm, 10, 130, SW - 20, 58, { font = F.head, size = 27, color = INK, align = "c", v = "m", scaled = true, min = 20 })
		return b
	end
	local function row(f, s, mine)
		local k = ""
		for _, t in s.things do k ..= key(t) .. "|" end
		if sigs[f] == k then return false end
		local was = sigs[f]
		sigs[f] = k
		local gs = game:GetService("GuiService")
		local kept = gs.SelectedObject
		kept = kept and kept:IsDescendantOf(f) and kept.Name or nil
		Theme.clear(f)
		for i = 1, Rules.SLOTS do card(f, i, s.things[i], mine) end
		if kept and p.token then Theme.focus(f:FindFirstChild(kept) or p.first) end
		return was ~= nil
	end
	-- ── laying things down ─────────────────────────────
	local function lies(kind, id)
		for _, t in (v.mine or { things = {} }).things do if t.kind == kind and t.id == id then return t.n or 1 end end
		return 0
	end
	local rows = {}
	local function fill()
		for _, c in list:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
		rows = {}
		local all = {}
		if tab == "wands" then
			for id, w in bag.wands do table.insert(all, { kind = "wand", id = id, wand = w, o = w.grade or 0 }) end
		else
			for id, n in bag.mats do table.insert(all, { kind = "mat", id = id, have = n, o = (if Draw.mat(id).kind == "core" then 100 else 0) + (Draw.mat(id).tier or 0) }) end
		end
		table.sort(all, function(a, b) return if a.o ~= b.o then a.o > b.o else a.id < b.id end)
		for i, t in all do
			local b = Theme.button(list, 0, (i - 1) * 104, 484, 96, { name = "Bag_" .. t.id, sound = "paper", lift = 1.015, hover = function(on) if on then tell(t) else quiet() end end, on = function()
				tell(t)
				local n = lies(t.kind, t.id)
				if t.kind == "wand" then send("lay", { kind = "wand", id = t.id, n = if n > 0 then 0 else 1 }) elseif n < t.have then send("lay", { kind = "mat", id = t.id, n = n + 1 }) end
			end })
			local c = Theme.slate(b, 0, 0, 484, 96, { tone = "white", seed = i, mug = false, stain = false, z = 2 })
			if t.kind == "wand" then Draw.wand(c, 74, 48, 120, t.wand, { thick = 17, rot = -24, z = 4, glow = false }) else stuff(c, t.id, 66, 48, 66) end
			text(c, (words(t)), 142, 8, 322, 46, { font = F.head, size = 30, color = INK, v = "m", scaled = true, min = 21 })
			local sub = text(c, "", 142, 52, 322, 36, { font = F.hand, size = 27, color = C.inkSoft, v = "m", scaled = true, min = 20 })
			local mark = Theme.stroke(box(b, 0, 0, 484, 96, { corner = 4, z = 6 }), 3, hex("#3f7a5c"), 1)
			rows[t.kind .. t.id] = { t = t, sub = sub, mark = mark }
		end
		if #all == 0 then text(list, if tab == "wands" then "No wand here that you could give away." else "Nothing in the bag.", 20, 40, 440, 120, { font = F.hand, size = 32, color = C.inkSoft, align = "c" }) end
	end
	local function marks()
		for _, r in rows do
			local n = lies(r.t.kind, r.t.id)
			r.sub.Text = if r.t.kind == "wand" then (if n > 0 then "On the cloth" else r.t.wand.tier or "") elseif n > 0 then `{n} of {r.t.have} on the cloth` else `{r.t.have} in the bag`
			r.mark.Transparency = if n > 0 then 0 else 1
		end
	end
	local function pick(t)
		tab = t
		for k, b in tabs do mood(b, if k == t then "gold" else "dark") end
		fill()
		if what.Text == "" then quiet() end
		marks()
	end
	for i, q in { { "wands", "Wands" }, { "stuff", "Woods, cores" } } do
		tabs[q[1]] = Theme.brassButton(left, 32 + (i - 1) * 252, 92, 242, 86, { name = "Tab_" .. q[1], text = q[2], size = 31, on = function() pick(q[1]) end })
	end
	-- coins: as many as the purse and the day allow
	local purse = text(left, "", 32, 758, 496, 40, { font = F.head, size = 30, color = INK, align = "c", v = "m", scaled = true, min = 22 })
	local function coins(by)
		local top = math.min(bag.coins, v.outLeft or 0)
		local n = math.clamp((v.mine and v.mine.coins or 0) + by, 0, top)
		if v.mine and n ~= v.mine.coins then send("lay", { kind = "coins", n = n }) elseif by > 0 and v.mine then said = if bag.coins <= top then "That is every coin you have" else "No more coins than that in one day" note.Text = said end
	end
	for i, by in { -100, -10, 10, 100 } do
		Theme.brassButton(left, 32 + (i - 1) * 126, 804, 118, 98, { name = "Coins" .. by, text = (if by > 0 then "+" else "−") .. math.abs(by), size = 32, sound = "coin", on = function() coins(by) end })
	end
	local day = text(left, "", 24, 908, 512, 62, { font = F.head, size = 39, color = INK, align = "c", v = "m", scaled = true, min = 30, name = "Day" })
	-- ── the seal ────────────────────────────────────
	local heldRev, need = 0, HOLD
	local spent = false -- this press has already been a hold: letting go is not a second press (it would take the new seal off again)
	local seal = Theme.brassButton(cloth, 164, 806, 600, 112, { name = "Seal", text = "Hold to seal", color = "green", size = 46, sound = false, z = 6, on = function()
		if spent then return end
		if v.state == "cooling" or (v.mine and v.mine.sealed) then send("pull") end
	end })
	local bar = Theme.meter(cloth, 164, 926, 600, 34, { color = C.lantern, z = 6 })
	bar(0, true)
	local function canSeal() return v.state == "open" and v.mine and not v.mine.sealed and (#v.mine.things + #v.theirs.things > 0 or v.mine.coins + v.theirs.coins > 0) end
	local function gift() return v.mine and #v.theirs.things == 0 and v.theirs.coins == 0 and (#v.mine.things > 0 or v.mine.coins > 0) end
	local function press(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return then
			spent = canSeal()
			if spent then held, heldRev, need = os.clock(), v.rev, if gift() then GIFT else HOLD end
		end
	end
	local function let(i)
		if held and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return) then
			held = nil
			bar(0)
			if canSeal() then note.Text = "Keep it pressed until the gold is full" end
		end
	end
	seal.InputBegan:Connect(press)
	seal.InputEnded:Connect(let)
	ui.bin:add(UIS.InputEnded:Connect(let)) -- a finger that slid off
	p.press, p.let = press, let
	local up = Theme.brassButton(cloth, 792, 806, 300, 112, { name = "Up", text = "Get up", color = "dark", size = 36, z = 6, on = function() ui.close() end })
	-- ── what the table says ──────────────────────────────
	local function purseOf(f, n, k)
		if sigs[f] == n then return end
		sigs[f] = n
		Theme.clear(f)
		if n > 0 then Draw.coins(f, n, 250, 25, 40, { color = C.honey, name = k }) end
	end
	local function drop(f, on, nm, coat)
		if sigs[f] == on then return end
		sigs[f] = on
		Theme.clear(f)
		if on then
			Theme.waxSeal(f, 55, 55, 104, { color = Theme.ink[coat], letter = string.upper(string.sub(nm, 1, 1)), seed = coat })
			Theme.pop(Theme.centre(f), 1.7, 0.3)
			Theme.sound("seal", { vol = 0.8 })
		end
	end
	local function show()
		local wait = v.state == "waiting"
		local my, his = v.mine or { things = {}, coins = 0 }, v.theirs or { things = {}, coins = 0 }
		hisHead.Text = if wait then "The other chair is empty" else `{v.other or "?"} gives`
		myHead.Text = "You give"
		if row(hisRow, his, false) and not wait then Theme.sound("paper", { vol = 0.6 }) end
		row(myRow, my, true)
		purseOf(hisCoins, his.coins, "HisCoins")
		purseOf(myCoins, my.coins, "MyCoins")
		drop(hisSeal, his.sealed == true, v.other or "?", 2)
		drop(mySeal, my.sealed == true, v.name or "?", 1)
		purse.Text = `Coins in your purse: {bag.coins}`
		day.Text = if (v.outLeft or 0) < bag.coins then `You may give away {v.outLeft or 0} today` else ""
		marks()
		Theme.label(seal).Text = if v.state == "cooling" then "Pull back" elseif my.sealed then "Take my seal off" elseif v.state == "writing" then "Shaking hands" elseif v.state == "done" then "Done" else "Hold to seal"
		mood(seal, if v.state == "cooling" or my.sealed then "red" else "gold")
		Theme.enable(seal, v.state == "cooling" or my.sealed == true or canSeal())
		Theme.enable(up, v.state ~= "writing")
		note.TextColor3 = C.cream
		if wait then note.Text = "Somebody has to sit down opposite. Nothing leaves your bag until you both seal."
		elseif v.state == "cooling" then note.TextColor3 = C.honey note.Text = `Both sealed. {math.ceil(v.left or Rules.COOL)}`
		elseif v.state == "writing" then note.Text = "It is being written into both books."
		elseif v.state == "done" then note.TextColor3 = C.honey note.Text = `Shaken on. It's in your bag.`
		elseif v.state == "off" then note.Text = "It could not be written down. Nothing has changed hands."
		elseif v.broke then note.Text = (v.broke.why or "Something has changed") .. ". Both seals are off."
		elseif my.sealed then note.Text = `Your seal is on it. {v.other or "The other"} has to seal too.`
		elseif said then note.Text = said
		elseif his.sealed then note.Text = `{v.other or "The other"} has sealed. Look at both sides, then hold to seal.`
		elseif gift() then note.TextColor3 = hex("#f0a58c") note.Text = "You get nothing for this."
		elseif canSeal() then note.Text = "Happy with both sides? Hold the seal."
		else note.Text = "Lay something on the cloth." end
	end
	local coolAt = nil
	function p.view(q)
		local was = v
		if q.bag then bag = q.bag end
		v = q
		said = nil
		if glass then -- it has gone from the cloth, or the three seconds are running: back to it
			local there = false
			for _, t in q.theirs and q.theirs.things or {} do if t.kind == "wand" and t.id == glass.id then there = true end end
			if not there or q.state ~= "open" then unlook() end
		end
		if held and q.rev ~= heldRev then held = nil bar(0, true) end
		if was.mine and was.mine.sealed and q.mine and not q.mine.sealed and q.rev ~= was.rev and q.state == "open" and was.state ~= "done" then
			said = `{q.other or "The other"} changed something. Your seal is off. Look again.`
			Theme.sound("bad", { vol = 0.5 })
			Theme.shake(hisRow, 8, 0.3)
		end
		coolAt = if q.state == "cooling" then os.clock() - (Rules.COOL - (q.left or Rules.COOL)) else nil
		if q.bag then fill() end
		if q.state == "done" and was.state ~= "done" then Theme.sound("coins") end
		show()
	end
	ui.bin:add(RunService.Heartbeat:Connect(function(dt)
		if turn then turn.step(dt or 0.016) end
		if held then
			local k = (os.clock() - held) / need
			bar(k, true)
			if k >= 1 then
				held = nil
				bar(0)
				send("seal", { rev = heldRev })
			end
		elseif coolAt then
			local l = Rules.COOL - (os.clock() - coolAt)
			bar(math.max(0, l / Rules.COOL), true)
			local s = `Both sealed. {math.max(1, math.ceil(l))}`
			if note.Text ~= s then note.Text = s Theme.sound("tick") end
		end
	end))
	Theme.closeButton(root, 1812, 26, function() ui.close() end)
	pick(tab)
	show()
	p.first = list:FindFirstChildWhichIsA("TextButton") or up
	function p.destroy() if not p.cleared then send("leave") end end
	return p
end
