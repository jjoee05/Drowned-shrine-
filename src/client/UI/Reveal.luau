--!nonstrict
-- THE REVEAL: the last beat of making a wand (CraftChain's "label"). Owner: old PM chat (co-lead).
-- The finished wand lies on the maker's board under the lamp (client/WandInspect, when its stage is loaded) and this panel is only the luggage label tied to it:
-- its name, what it turned out to be, who made it, and every slip that stayed in the wood. Two choices: carry it, or put it in stock.
-- d = CraftReveal { wand, exploded, by, coop, comment? }. Sends EquipWand(wand.id). If the wand burst there is no close-up, only what it would have been.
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
	-- the close-up behind the label. Never fatal: without the stage the label is still the whole truth about the wand
	local okI, Inspect = pcall(function() return require("../WandInspect") end)
	local shown = false
	if okI and type(Inspect) == "table" and not burst then
		local ok, r = pcall(Inspect.show, wand, { empower = true })
		shown = ok and r == true
	end
	-- the label: buff card, clipped corners, a reinforced eyelet and a loop of string going up to the wand
	local LW, LH = 1120, if burst then 300 else 344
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
	if not shown and not burst then Draw.wand(root, LX + LW * 0.56, LY - 190, 1040, wand, { thick = 118, rot = -3, z = 6 }) end -- no stage behind us: the wand itself, on paper
	if burst then
		text(tag, "It burst.", X0, 14, TW, 104, { font = F.title, size = 76, color = C.inkRed, align = "l", v = "m" })
		text(tag, `It would have been {wand.name or "a wand"}.`, X0, 116, TW, 50, { font = F.body, size = 34, color = C.ink, align = "l", v = "m", scaled = true, min = 22 })
		text(tag, d.comment or "Sweep it up. The wood remembers, and so will you.", X0, 176, TW, 96, { font = F.hand, size = 34, color = C.inkSoft, align = "l", v = "t", wrap = true })
	else
		text(tag, wand.name or "A wand", X0, 18, TW - 110, 88, { font = F.title, size = 72, color = C.ink, align = "l", v = "m", scaled = true, min = 36, name = "Name" })
		local facts = {}
		if wand.tier then table.insert(facts, tostring(wand.tier)) end
		if wand.grade then table.insert(facts, `grade {math.floor(wand.grade + 0.5)}`) end
		if wand.value then table.insert(facts, `worth about {math.floor(wand.value + 0.5)}`) end
		text(tag, table.concat(facts, "   ·   "), X0, 108, TW, 46, { font = F.bold, size = 34, color = C.inkSoft, align = "l", v = "m", name = "Facts" })
		box(tag, X0, 160, TW, 3, { color = C.paperEdge, z = 6 })
		if wand.grade then
			local g = wand.grade
			Theme.waxSeal(tag, LW - 74, 74, 104, { color = if g >= 85 then C.wax elseif g >= 45 then C.bottle else Theme.hex("#5a4632"), letter = string.sub(tostring(wand.tier or "?"), 1, 1), seed = math.floor(g), z = 8, rot = 8 })
		end
		-- the slips, in the maker's hand. A clean wand says so
		local marks, y = if type(wand.marks) == "table" then wand.marks else {}, 172
		if #marks == 0 then
			text(tag, "Made without a slip.", X0, y, TW, 44, { font = F.hand, size = 36, color = C.inkGreen, align = "l", v = "m" })
			y += 46
		end
		for i = 1, math.min(#marks, 3) do
			local m = marks[i]
			text(tag, "· " .. tostring(type(m) == "table" and m.text or m), X0, y, TW, 40, { font = F.hand, size = 32, color = C.inkBlue, align = "l", v = "m", scaled = true, min = 22, name = "Mark" .. i })
			y += 40
		end
		if #marks > 3 then text(tag, `and {#marks - 3} more, if you look closely.`, X0, y, TW, 36, { font = F.hand, size = 28, color = C.inkFaint, align = "l", v = "m" }) end
		local by = d.by or wand.maker or ""
		if by ~= "" then text(tag, (if d.coop then "Made together by " else "Made by ") .. by, X0, LH - 58, TW, 44, { font = F.italic, size = 30, color = C.inkSoft, align = "r", v = "m", name = "Maker" }) end
	end
	-- the two choices, stacked to the right of the label
	local BX, BW = LX + LW + 40, 330
	local function done() ui.close() end
	if burst then
		p.first = Theme.brassButton(root, BX, LY + LH - 110, BW, 96, { text = "Sweep up", color = "red", size = 40, on = done })
	else
		p.first = Theme.brassButton(root, BX, LY + LH - 226, BW, 100, { text = "Carry it", color = "green", size = 42, sound = "good", on = function()
			if wand.id then ui.send("EquipWand", wand.id) end
			done()
		end })
		p.first.Name = "Carry"
		local s = Theme.brassButton(root, BX, LY + LH - 110, BW, 92, { text = "Into stock", size = 38, on = done })
		s.Name = "Stock"
	end
	p.shown = shown
	p.destroy = function() if shown and Inspect.isOpen and Inspect.isOpen() then pcall(Inspect.hide) end end
	return p
end
