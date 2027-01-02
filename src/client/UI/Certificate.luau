--!nonstrict
-- The day's certificate: a folded sheet the Inspector fills in while you watch. Sums, tallies, grade, his remark, the V with the long tail, and the seal. Owner: panels.
-- data = the table server/Economy.certificate sends. The first press finishes his writing for him; after that the buttons do what they say.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Motes = require("./Motes")
local Ready = require("./Ready")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local INK, FADED = Theme.hex("#231a2b"), Theme.hex("#6a563c")
local PRINT = Theme.hex("#4a3320")
-- how the grade is stamped: colour of the ink
local function gradeInk(score) return if score >= 78 then Theme.hex("#8a5a0c") elseif score >= 55 then Theme.hex("#1f5a3b") elseif score >= 30 then Theme.hex("#27407a") else Theme.hex("#7e1c1c") end
local function tally(parent, n, x, y, h, color, seed) -- strokes in fives, by hand
	local r = Theme.rng(seed or 3)
	local f = box(parent, x, y, 10, h, { name = "Tally" })
	local list = {}
	local px = 0
	for i = 1, math.min(n, 15) do
		if i % 5 == 0 then
			table.insert(list, Theme.line(f, px - 58 + r(-2, 2), h * 0.72 + r(-3, 3), px + 2, h * 0.24 + r(-3, 3), 3.6, color, { round = true }))
			px += 16
		else
			table.insert(list, Theme.line(f, px + 5 + r(-2, 2), h * 0.12 + r(-2, 3), px + 2 + r(-2, 2), h * 0.88 + r(-3, 2), 3 + r(0, 1.4), color, { round = true }))
			px += 14
		end
	end
	return list, px
end
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1800, 984, { name = "Certificate", pad = 16 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.62, openSound = "page" }
	local W, H = 1268, 972
	local grey = d.hand ~= "round"
	local page, sheet = Theme.parchment(root, 6, 6, W, H, { seed = 11, rot = -0.5, tone = if grey then "white" else "cream", z = 2, lift = 18, foldTrans = 0, mug = false })
	local later = {} -- everything that is written in, in order: { at, fn(quick) }
	local function at(t, fn) table.insert(later, { t = t, fn = fn }) end
	local motes = Motes.new(root, 70)
	ui.bin:add(function() motes:destroy() end)
	-- the printed form -------------------------------------------------------------------------------------------
	for i, q in { { 30, 3 }, { 38, 1.2 } } do
		local b = box(page, q[1], q[1], W - q[1] * 2, H - q[1] * 2, {})
		Theme.stroke(b, q[2], PRINT, 0.25)
	end
	for i = 0, 3 do -- an engraver's corner: a lamp in a lozenge
		local cx, cy = if i % 2 == 0 then 38 else W - 38, if i < 2 then 38 else H - 38
		box(page, cx, cy, 44, 44, { color = Theme.hex("#efe2c2"), rot = 45, anchor = { 0.5, 0.5 }, stroke = 2, strokeColor = PRINT, strokeTrans = 0.2 })
		for k = 0, 7 do -- a crooked wand and the light it gives
			local a = k * math.pi / 4
			Theme.line(page, cx + 3 + math.cos(a) * 7, cy - 5 + math.sin(a) * 7, cx + 3 + math.cos(a) * 12, cy - 5 + math.sin(a) * 12, 2, PRINT, { trans = 0.2 })
		end
		Theme.line(page, cx - 9, cy + 14, cx - 2, cy + 5, 4, PRINT, { round = true })
		Theme.line(page, cx - 2, cy + 5, cx + 3, cy - 5, 3, PRINT, { round = true })
	end
	text(page, d.letterhead or "", 90, 46, W - 180, 38, { font = F.print, size = 31, color = PRINT, align = "c", v = "m", scaled = true, min = 24 })
	text(page, "Certificate", 90, 84, W - 180, 106, { font = F.title, size = 84, color = PRINT, align = "c", v = "m", wrap = false })
	Theme.rule(page, 330, 186, W - 660, PRINT)
	text(page, `{d.shop or "The Crooked Wand"}  ·  Day {d.day or 1}{if d.date then "  ·  " .. d.date else ""}`, 90, 196, W - 180, 44, { font = F.hand, size = 34, color = INK, align = "c", v = "m", scaled = true })
	-- the sums ---------------------------------------------------------------------------------------------------
	local lx, ly, lw = 78, 254, 500
	local rows = { { "Takings", d.takings or 0 }, { "Spent", -(d.costs or 0) } }
	if (d.bounty or 0) > 0 then table.insert(rows, { "From the Watch", d.bounty }) end
	table.insert(rows, { if grey then "From the Guild" else "From the Watch, for the day", d.pay or 0 })
	table.insert(rows, { "In all", (d.takings or 0) - (d.costs or 0) + (if (d.bounty or 0) > 0 then d.bounty else 0) + (d.pay or 0), true }) -- what the day came to: the double line stood under the Guild's pay, and nobody's sum gave that
	local pitch = if #rows > 4 then 43 else 50
	for i, r in rows do
		local yy = ly + (i - 1) * pitch
		if r[3] then yy += 8 end
		text(page, r[1], lx, yy, 330, 50, { font = F.print, size = 36, color = PRINT, v = "m", scaled = true })
		for k = 0, 40 do -- leader dots
			local xx = lx + 200 + k * 9
			if xx < lx + lw - 118 and xx > lx + #r[1] * 15 + 22 then box(page, xx, yy + 33, 3, 3, { color = PRINT, trans = 0.45, corner = 0.5 }) end
		end
		local v = text(page, "", lx + lw - 170, yy - 4, 170, 60, { font = F.handBold, size = if r[3] then 46 else 38, color = if r[2] < 0 then C.inkRed elseif r[3] then C.inkGreen else INK, align = "r", v = "m", wrap = false })
		local function show(n) v.Text = if n < 0 then "− " .. -n else tostring(n) end
		at(0.55 + i * 0.32, function(quick)
			if quick or r[2] == 0 then return show(r[2]) end
			local t0 = os.clock()
			local c
			c = ui.bin:add(game:GetService("RunService").RenderStepped:Connect(function()
				local k = math.min(1, (os.clock() - t0) / 0.42)
				if p.quick then k = 1 end
				show(math.floor(r[2] * (1 - (1 - k) ^ 3) + 0.5))
				if k >= 1 then c:Disconnect() end
			end))
			Theme.sound(if r[3] then "coins" else "quill", { vol = 0.8 })
			if r[3] then Theme.pop(Theme.centre(v), 1.5, 0.4) end
		end)
		if r[3] then
			box(page, lx + lw - 150, yy - 2, 150, 2, { color = PRINT, trans = 0.2 })
			box(page, lx + lw - 150, yy + 52, 150, 2, { color = PRINT, trans = 0.2 })
			box(page, lx + lw - 150, yy + 56, 150, 2, { color = PRINT, trans = 0.2 })
		end
	end
	-- the tallies ------------------------------------------------------------------------------------------------
	local ty = ly + 238
	local counts = { { "Wands sold", d.sold or 0, INK }, { "Sent away", d.refused or 0, INK }, { "Came in", d.served or 0, INK }, { "Wands exploded", d.exploded or 0, C.inkRed }, { "Duels won", d.duels or 0, C.inkGreen } }
	for i, r in counts do
		local yy = ty + (i - 1) * 46
		local none = r[2] == 0
		text(page, r[1], lx, yy, 250, 46, { font = F.print, size = 34, color = PRINT, trans = if none then 0.35 else 0, v = "m", scaled = true })
		if none then text(page, "none", lx + 262, yy, 120, 46, { font = F.hand, size = 31, color = FADED, v = "m", trans = 0.2 }) else
			local list = tally(page, r[2], lx + 264, yy + 5, 36, r[3], i * 7)
			for _, s in list do s.Visible = false end
			if r[2] > 15 then text(page, `= {r[2]}`, lx + 446, yy, 70, 46, { font = F.hand, size = 31, color = r[3], v = "m" }) end
			at(1.9 + i * 0.16, function(quick)
				for k, s in list do
					if quick then s.Visible = true else task.delay(k * 0.05, function() s.Visible = true end) end
				end
				if not quick then Theme.sound("quill", { vol = 0.5, pitch = 1.1 }) end
			end)
		end
	end
	-- the grade, stamped -------------------------------------------------------------------------------------------
	local g = type(d.grade) == "table" and d.grade or { title = "", line = "" }
	local gc = gradeInk(d.score or 50)
	local gx, gw = 640, W - 640 - 78
	local stamp = box(page, gx + gw / 2, 328, gw - 26, 136, { anchor = { 0.5, 0.5 }, rot = -3.2, name = "Grade" })
	for i, q in { { 0, 6 }, { 11, 2 } } do
		local b = box(stamp, q[1], q[1], gw - 26 - q[1] * 2, 142 - q[1] * 2, { corner = 10 })
		Theme.stroke(b, q[2], gc, 0.12)
	end
	text(stamp, g.title or "", 26, 10, gw - 78, 122, { font = F.title, size = 92, color = gc, align = "c", v = "m", wrap = false, scaled = true, trans = 0.04 })
	local gr = Theme.rng((d.day or 1) * 13 + 5) -- the rubber did not touch everywhere
	for _ = 1, 26 do
		local w = gr(3, 15)
		box(stamp, gr(0, gw - 40), gr(0, 138), w, gr(2, 6), { color = Theme.hex("#f3e7cb"), trans = gr(0.1, 0.5), rot = gr(-30, 30), corner = 2, z = 3 })
	end
	stamp.Visible = false
	local gline = text(page, g.line or "", gx, 420, gw, 66, { font = F.italic, size = 30, color = PRINT, align = "c", v = "m", scaled = true, min = 22, trans = 1 })
	at(2.9, function(quick)
		stamp.Visible = true
		gline.TextTransparency = 0
		if quick then return end
		gline.TextTransparency = 1
		Theme.tween(gline, 0.5, { TextTransparency = 0 }, nil, nil, 0.35)
		Theme.pop(stamp, 2.3, 0.2)
		task.delay(0.13, function()
			if not root.Parent then return end
			Theme.sound("stamp")
			Theme.shake(sheet, 9, 0.3)
			motes:burst("dust", 6 + gx + gw / 2, 334, 12, { size = 0.8 })
		end)
	end)
	-- the best of the day --------------------------------------------------------------------------------------------
	local bw, hp = d.bestWand, d.happiest
	local by = 502
	if bw then
		text(page, "Best wand", gx, by, 190, 40, { font = F.print, size = 33, color = PRINT, v = "m" })
		text(page, `{bw.name or "Unnamed"}`, gx, by + 34, gw - 150, 50, { font = F.handBold, size = 36, color = INK, v = "m", scaled = true, min = 24 })
		text(page, `{bw.tier or ""}{if bw.maker and bw.maker ~= "" then ", " .. require(game:GetService("ReplicatedStorage").Shared.GuildMark).of(bw) else ""}`, gx + 176, by, gw - 176, 40, { font = F.hand, size = 31, color = Draw.tierColor[bw.tier] or INK, v = "m", scaled = true, align = "r" })
		local live
		for _, w in ui.data.wands or {} do if w.name == bw.name then live = w end end
		if live then Draw.wand(page, gx + gw - 74, by + 60, 128, live, { rot = -24, z = 3 }) end
	else
		text(page, "No wand worth naming", gx, by + 12, gw, 50, { font = F.hand, size = 33, color = FADED, v = "m" })
	end
	if type(hp) == "table" and hp.name then
		text(page, "Happiest", gx, by + 86, 150, 40, { font = F.print, size = 33, color = PRINT, v = "m" })
		text(page, hp.name, gx + 150, by + 86, gw - 150, 40, { font = F.handBold, size = 34, color = INK, v = "m", scaled = true, min = 24, align = "r" })
		if hp.text and hp.text ~= "" then text(page, `“{hp.text}”`, gx, by + 126, gw, 104, { font = F.hand, size = 37, color = INK, scaled = true, min = 25, lh = 0.92 }) end
	end
	-- what he thinks -------------------------------------------------------------------------------------------------
	local ry = 742
	Theme.rule(page, 78, ry - 6, W - 156, PRINT)
	local inkBlue = if grey then Theme.hex("#1c2540") else C.inkBlue
	local remark = text(page, d.remark or "", 84, ry + 6, W - 168 - 214, 90, { font = if grey then F.hollow else F.hand, size = 40, color = inkBlue, v = "m", scaled = true, min = 26, rot = -0.4 })
	remark.Visible = false
	local writing
	at(3.6, function(quick)
		remark.Visible = true
		if quick or remark.Text == "" then return end
		local h = Theme.typeOn(remark, 34)
		writing = h
		h.tick = function() Theme.sound("quill", { vol = 0.35, pitch = 0.95 + (os.clock() * 7 % 1) * 0.15 }) end
	end)
	local len = math.min(3.4, #(d.remark or "") / 34)
	-- the hand that signs it -------------------------------------------------------------------------------------------
	local sig = box(page, 96, ry + 98, 720, 126, { name = "Sign", rot = -2 })
	box(page, 96, H - 62, 560, 2, { color = PRINT, trans = 0.35 })
	local name = d.signature or "Vesper Hollow"
	if grey then
		local s = 82
		local hv, segs = Draw.hookV(sig, 0, 0, s, inkBlue, { tail = 2.05 })
		for _, q in segs do q.Visible = false end
		local rest = text(sig, string.sub(name, 2), s * 1.12, -4, 420, s * 1.08, { font = F.hollow, size = 76, color = inkBlue, v = "b", wrap = false, scaled = true })
		rest.Visible = false
		at(3.9 + len, function(quick)
			if quick then
				for _, q in segs do q.Visible = true end
				rest.Visible = true
				return
			end
			local n = #segs
			local head = math.floor(n / 2)
			Theme.sound("letter", { vol = 0.6 })
			ui.bin:add(task.spawn(function()
				local w = game:GetService("RunService").RenderStepped
				local k = 0
				while k < head and not p.quick do -- the V, unhurried
					k = math.min(head, k + w:Wait() * head / 0.5)
					for i = 1, math.floor(k) do segs[i].Visible = true end
				end
				rest.Visible = true
				local h = Theme.typeOn(rest, 26)
				while not h.done and not p.quick do w:Wait() end
				if not h.done then h.skip() end
				Theme.sound("quill", { vol = 0.8, pitch = 0.7 })
				while k < n and not p.quick do -- and then he goes back, and draws the tail under all of it
					local u = (k - head) / (n - head)
					k = math.min(n, k + w:Wait() * (n - head) / (0.42 + u * 0.7))
					for i = head, math.floor(k) do segs[i].Visible = true end
				end
				for _, q in segs do q.Visible = true end
			end))
		end)
	else
		local q = Draw.signature(sig, name, d.hand or "round", 0, 10, 620, 104)
		q.Visible = false
		at(3.9 + len, function(quick)
			q.Visible = true
			if not quick then Theme.sound("quill") end
		end)
	end
	-- wax ------------------------------------------------------------------------------------------------------------
	local sx, sy, sd = W - 168, H - 132, 196
	for i = -1, 1, 2 do -- the ribbon the seal is pressed through
		local t = box(page, sx + i * 20, sy + 66, 40, 118, { grad = if grey then { Theme.hex("#31604b"), Theme.hex("#1d3d2f") } else { C.velvet, Theme.shade(C.velvet, 0.6) }, anchor = { 0.5, 0 }, rot = -i * 11, name = "Tail", z = 2 })
		Theme.texture(t, "ui_cloth", 0, 160)
		t.Visible = false
		at(5 + len, function() t.Visible = true end)
	end
	local seal = Draw.seal(page, sx, sy, sd, if grey then "guild" else "town", 4)
	seal.Visible = false
	seal.Rotation = -9
	at(5.1 + len, function(quick)
		seal.Visible = true
		if quick then return end
		Theme.pop(seal, 2.8, 0.24)
		task.delay(0.16, function()
			if not root.Parent then return end
			Theme.sound("seal")
			Theme.sound("thump", { vol = 0.8 })
			Theme.shake(sheet, 14, 0.4)
			local Controls = ui.optional("Controls")
			if Controls and Controls.rumble then pcall(Controls.rumble, 0.7, 0.3, 0.16) end
			motes:burst("wax", 6 + sx, 6 + sy, 20, {})
		end)
	end)
	-- what everybody else gets: tickets on the desk --------------------------------------------------------------------
	local ax, aw = W + 46, 1800 - W - 74
	local awards = d.awards or {}
	local room = 984 - 92 - 26 - 92 - Ready.height + 60
	local n = math.min(#awards, 5)
	local ah = if n > 0 then math.min(136, (room - 20) / n - 12) else 0
	for i = 1, n do
		local a = awards[i]
		local coat
		for _, q in ui.data.players or {} do if q.name == a.player then coat = q.coat end end
		local col = Theme.ink[((coat or i) - 1) % 4 + 1]
		local hold = box(root, ax, 20 + (i - 1) * (ah + 14), aw, ah, { z = 3, name = "Award", rot = ({ 1.1, -0.9, 0.6, -1.3, 0.9 })[i] })
		local c = Theme.slate(hold, 0, 0, aw, ah, { tone = ({ "cream", "old", "rose", "cream", "old" })[i], seed = i * 9, folds = false, mug = false })
		local m = ah * 0.5
		for k = 0, 11 do -- a pleated rosette, in the winner's colour
			box(c, 26 + m * 0.72, m, m * 1.24, m * 0.34, { grad = { Theme.shade(col, 1.35), Theme.shade(col, 0.6) }, gradRot = 90, rot = k * 15, anchor = { 0.5, 0.5 }, corner = 3 })
		end
		box(c, 26 + m * 0.72, m, m * 0.86, m * 0.86, { grad = { C.brassLight, C.brass, C.brassDark }, gradRot = 50, corner = 0.5, anchor = { 0.5, 0.5 }, z = 2, stroke = 2, strokeColor = Theme.hex("#3a2107") })
		text(c, string.upper(string.sub(a.player or "?", 1, 1)), 26 + m * 0.3, m * 0.57, m * 0.86, m * 0.86, { font = F.head, size = m * 0.66, align = "c", v = "m", z = 3, wrap = false, color = Theme.hex("#3a2107") })
		local tx = 26 + m * 1.44 + 18
		text(c, a.title or "", tx, 8, aw - tx - 18, ah * 0.38, { font = F.head, size = 36, color = Theme.shade(col, 0.8), v = "m", scaled = true, min = 24 })
		text(c, a.text or a.player or "", tx, 8 + ah * 0.38, aw - tx - 18, ah * 0.62 - 18, { font = F.hand, size = 29, color = INK, v = "t", scaled = true, min = 22 })
		hold.Visible = false
		at(5.6 + len + i * 0.22, function(quick)
			hold.Visible = true
			if quick then return end
			local pos = hold.Position
			hold.Position = pos + UDim2.fromOffset(720, -40)
			hold.Rotation += 14
			Theme.tween(hold, 0.4, { Position = pos, Rotation = hold.Rotation - 14 }, Enum.EasingStyle.Back)
			Theme.sound("paper", { vol = 0.7, pitch = 0.95 + i * 0.05 })
		end)
	end
	-- moving on --------------------------------------------------------------------------------------------------------
	local total = 5.8 + len + n * 0.22
	local function finish()
		if p.done then return false end
		p.quick, p.done = true, true
		if writing and not writing.done then writing.skip() end
		for _, e in later do if not e.ran then
			e.ran = true
			e.fn(true)
		end end
		Theme.sound("stamp", { vol = 0.6 })
		return true
	end
	local byy = 984 - Ready.height - 116
	local spend = Theme.brassButton(root, ax, byy, aw, 92, { text = "Spend some of it", size = 42, on = function()
		if finish() then return end
		ui.open("Catalogue", { from = "certificate" })
	end })
	spend.ZIndex = 12
	local ready = Ready(ui, root, ax, byy + 112, aw, { text = "Lock up for the night", waiting = "Wait, not yet", before = finish })
	Theme.closeButton(root, W - 14, 26, function() if not finish() then ui.close() end end)
	p.first = spend
	local function phase()
		local closing = ui.data.phase == "Closing"
		Theme.enable(spend, closing or ui.data.phase == "Dawn")
		ready.root.Visible = closing
	end
	phase()
	ui.bin:add(task.spawn(function()
		local t0 = os.clock()
		table.sort(later, function(a, b) return a.t < b.t end)
		for _, e in later do
			while not p.done and os.clock() - t0 < e.t do task.wait() end
			if p.done or not root.Parent then return end
			e.ran = true
			e.fn(false)
		end
		while not p.done and os.clock() - t0 < total do task.wait() end
		p.done = true
	end))
	function p.update(patch)
		ready.update(patch)
		if patch.phase then phase() end
	end
	function p.back() return finish() end
	function p.reopen(nd) if nd.day ~= d.day then ui.open("Certificate", nd) end end
	p.finish = finish
	return p
end
