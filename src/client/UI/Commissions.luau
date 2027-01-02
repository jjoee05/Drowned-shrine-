--!nonstrict
-- THE GUILD'S ORDERS: three cards pinned to the board in the hall (talk/11_GUILD_HALL.md, change 6). Shows what server/CommissionDesk tells it (Net "Commission"), decides nothing. Owner: craft.
-- Each card: who wants it, the wand they want drawn as it would look, what it must be with a tick for what yours already is, the purse, and your wand for it. HOLD to hand it over: it does not come back.
-- p.view(v) a new view. d = the first view (Commissions.view + paid | refused).
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.hex
local INK, GREEN = hex("#3a2614"), hex("#2f6b48")
local W, GAP, HOLD = 588, 38, 0.9
local LEVEL = { "An easy one", "A fair one", "A hard one" }
local NO = {
	old = "That card came down at midnight.", done = "You've already filled that one.", story = "That wand stays with you.", unfit = "That isn't what they asked for.", gone = "That wand isn't in your bag any more.",
	wait = "The Clerk has his hands full. Try again in a moment.", save = "It couldn't be written down. You still have your wand.", far = "Step up to the board.", closed = "The Clerk isn't taking wands yet.",
}
local function clock(s)
	local h, m = math.floor(s / 3600), math.ceil(s % 3600 / 60)
	if m == 60 then h, m = h + 1, 0 end
	return if h > 0 then `{h} h {m} min` else `{math.max(1, m)} min`
end
local function presses(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return end
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1000, { name = "Commissions", pad = if Theme.device() == "gamepad" then 100 else 24 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.55, openSound = "page" }
	local v, at = d, os.clock()
	local which = { 1, 1, 1 } -- which of his wands each card shows
	local held = nil -- { slot, t, order, wand }
	local sent = false
	local cards, sigs = {}, {}
	text(root, "The Guild's orders", 40, 0, 1000, 84, { font = F.title, size = 66, color = C.honey, v = "m" })
	local time = text(root, "", 1040, 10, 660, 64, { font = F.hand, size = 36, color = C.cream, align = "r", v = "m", scaled = true, min = 26 })
	local note = text(root, "", 120, 930, 1600, 60, { font = F.hand, size = 40, color = C.cream, align = "c", v = "m", scaled = true, min = 28 })
	local function say(t, good)
		note.Text = t
		note.TextColor3 = if good then C.honey else C.cream
	end
	local function card(i)
		local o = v.orders[i]
		local offer = o.offer or {}
		which[i] = math.clamp(which[i], 1, math.max(1, #offer))
		local mine = offer[which[i]]
		local sig = `{o.id}|{o.won}|{o.done}|{mine and mine.id}|{#offer}|{sent}`
		if sigs[i] == sig then return end
		sigs[i] = sig
		local f = cards[i].f
		Theme.clear(f)
		cards[i].bar = nil
		local c = Theme.parchment(f, 0, 0, W, 826, { tone = if i == 3 then "old" else "white", seed = 20 + o.day % 7 + i, mug = false, rot = (i - 2) * 0.6, z = 2 })
		box(c, W / 2, 14, 26, 26, { grad = { hex("#f2d48c"), hex("#8a5f22") }, corner = 0.5, anchor = { 0.5, 0.5 }, z = 6 }) -- the pin
		text(c, LEVEL[i], 36, 34, W - 72, 34, { font = F.hand, size = 28, color = C.inkSoft, align = "c", v = "m" })
		text(c, o.from, 36, 68, W - 72, 56, { font = F.head, size = 42, color = INK, align = "c", v = "m", scaled = true, min = 28 })
		text(c, o.text, 44, 126, W - 88, 100, { font = F.hand, size = 31, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 23 })
		-- the wand they see in their heads
		local look = o.core
		for _, m in { "_given", "_taken" } do if look and Draw.mat(look).id ~= look then look = o.core .. m end end
		Draw.wand(c, W / 2, 284, 430, { wood = o.wood, core = look or "none", rune = "none", handle = "bare", id = o.id }, { thick = 38, rot = -7, z = 4, glow = false })
		local y = 344
		local why = mine and mine.why or nil
		for k, n in o.needs or {} do
			local ok = why and why[k] and why[k].ok
			text(c, if o.done or ok then "\u{2713}" else "\u{2022}", 70, y, 40, 42, { font = F.bold, size = 34, color = if o.done or ok then GREEN else C.inkSoft, align = "c", v = "m" })
			text(c, n, 120, y, W - 170, 42, { font = F.head, size = 32, color = if why and not ok and not o.done then C.inkRed else INK, v = "m", scaled = true, min = 23 })
			y += 44
		end
		Theme.rule(c, 70, 530, W - 140, C.gilt)
		if o.won then
			text(c, `{o.won} brought the first and took the purse.`, 40, 536, W - 80, 48, { font = F.hand, size = 36, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 21 })
			text(c, `Yours still earns its worth. Rank +{o.rank}.`, 40, 586, W - 80, 48, { font = F.head, size = 36, color = INK, align = "c", v = "m", scaled = true, min = 27 })
		else
			Draw.coins(c, o.purse, 112, 560, 50, { color = INK, name = "Purse" .. i })
			text(c, "for the first one in", 276, 536, W - 306, 48, { font = F.head, size = 38, color = INK, v = "m", scaled = true, min = 28 })
			text(c, `on top of its worth. Rank +{o.rank + 1}.`, 40, 586, W - 80, 48, { font = F.hand, size = 40, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 30 })
		end
		if o.done then
			Theme.waxSeal(c, W / 2, 724, 130, { color = C.wax, letter = "G", seed = i })
			return
		end
		if not mine then
			text(c, "Nothing in your bag is near it. Make one, or find one at the trading table.", 50, 664, W - 100, 110, { font = F.hand, size = 31, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 23 })
			return
		end
		local many = #offer > 1
		text(c, if mine.ok then `{mine.wand.name}, {mine.wand.tier or ""}` else `{mine.wand.name} comes nearest`, if many then 100 else 40, 640, if many then W - 200 else W - 80, 46, { font = F.head, size = 31, color = INK, align = "c", v = "m", scaled = true, min = 22 })
		if many then
			for s, x in { [-1] = 26, [1] = W - 96 } do
				Theme.brassButton(c, x, 630, 70, 66, { name = (if s < 0 then "Prev" else "Next") .. i, text = if s < 0 then "<" else ">", size = 34, z = 5, sound = "paper", on = function()
					if held or sent then return end
					which[i] = (which[i] - 1 + s) % #offer + 1
					card(i)
					Theme.focus(f:FindFirstChild((if s < 0 then "Prev" else "Next") .. i, true) or p.first)
				end })
			end
		end
		if not mine.ok then
			text(c, "What is in red is still missing.", 40, 704, W - 80, 60, { font = F.hand, size = 31, color = C.inkRed, align = "c", v = "m", scaled = true, min = 23 })
			return
		end
		local b = Theme.brassButton(c, 74, 704, W - 148, 84, { name = "Give" .. i, text = if sent then "One moment" else "Hold to hand over", color = "green", size = 38, sound = false, z = 5 })
		Theme.enable(b, not sent)
		cards[i].bar = Theme.meter(c, 74, 792, W - 148, 22, { color = C.lantern, z = 5 })
		cards[i].bar(0, true)
		b.InputBegan:Connect(function(k)
			if presses(k) and not sent then held = { slot = i, t = os.clock(), order = o.id, wand = mine.id } end
		end)
		b.InputEnded:Connect(function(k) if presses(k) then p.let() end end)
	end
	function p.let()
		if not held then return end
		local b = cards[held.slot].bar
		held = nil
		if b then b(0) end
		say("Keep it pressed until the gold is full. It won't come back.")
	end
	local function show()
		for i = 1, 3 do card(i) end
		p.first = root:FindFirstChild("Give1", true) or root:FindFirstChild("Give2", true) or root:FindFirstChild("Give3", true) or p.close
	end
	function p.view(q)
		local hadPad = sent
		v, at, sent, held = q, os.clock(), false, nil
		show()
		if q.refused then
			say(NO[q.refused] or "The Clerk shakes his head.")
			Theme.sound("bad", { vol = 0.5 })
		elseif q.paid then
			local a = q.paid
			say(if a.first then `First in the hall. {a.coins} coins, {a.purse} more for being first. Rank +{a.rank}.` else `{a.coins} coins. Rank +{a.rank}. The Clerk writes your name down.`, true)
			Theme.sound("seal")
			Theme.sound("coins")
		end
		if hadPad then Theme.focus(p.first) end
	end
	for i = 1, 3 do cards[i] = { f = box(root, (i - 1) * (W + GAP), 92, W, 826, { name = "Card" .. i, z = 2 }) } end
	p.close = Theme.closeButton(root, 1776, 42, function() ui.close() end)
	ui.bin:add(UIS.InputEnded:Connect(function(k) if presses(k) then p.let() end end)) -- a finger that slid off
	ui.bin:add(RunService.Heartbeat:Connect(function()
		local left = math.max(0, v.left - (os.clock() - at))
		local s = `New cards in {clock(left)}`
		if time.Text ~= s then time.Text = s end
		if not held then return end
		local k = (os.clock() - held.t) / HOLD
		local bar = cards[held.slot].bar
		if bar then bar(k, true) end
		if k >= 1 then
			local h = held
			held, sent = nil, true
			ui.send("Commission", { order = h.order, wand = h.wand })
			say("The Clerk turns it under his lamp.")
			show()
		end
	end))
	show()
	say(if v.cap then `The Clerk pays a shop your size up to {v.cap} coins an order.` else "The same three hang in every hall tonight. Anybody's wand will do, bought or made.")
	if d.paid or d.refused then p.view(d) end
	return p
end
