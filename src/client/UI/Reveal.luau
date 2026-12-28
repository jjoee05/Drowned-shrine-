--!nonstrict
-- THE REVEAL: the last beat of making a wand (CraftChain's "label"). Owner: old PM chat (co-lead).
-- The finished wand lies on the maker's board under the lamp (client/WandInspect, when its stage is loaded) and this panel is only the luggage label tied to it:
-- its name, what it turned out to be, who made it, and every slip that stayed in the wood. Two choices: carry it, or put it in stock.
-- d = CraftReveal { wand, exploded, by, coop, comment? }. Sends EquipWand(wand.id). If the wand burst there is no close-up, only what it would have been.
local Theme = require("./Theme")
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
	local tag = box(root, LX, LY, LW, LH, { color = C.paper, grad = { C.paperLight, C.paper, C.paperOld }, gradRot = 80, corner = 0.03, stroke = 3, strokeColor = C.paperEdge, z = 5, name = "Label" })
	tag.Rotation = -1.2
	box(tag, 34, LH / 2 - 26, 52, 52, { color = C.paperOld, corner = 0.5, stroke = 4, strokeColor = C.paperEdge, z = 6 })
	box(tag, 48, LH / 2 - 12, 24, 24, { color = C.shadow, corner = 0.5, z = 7 })
	line(root, LX + 60, LY + LH / 2, LX - 40, LY - 150, 5, C.honey, { z = 4, round = true, name = "String" })
	local X0, TW = 120, LW - 160
	if burst then
		text(tag, "It burst.", X0, 14, TW, 104, { font = F.title, size = 76, color = C.inkRed, align = "l", v = "m" })
		text(tag, `It would have been {wand.name or "a wand"}.`, X0, 116, TW, 50, { font = F.body, size = 34, color = C.ink, align = "l", v = "m", scaled = true, min = 22 })
		text(tag, d.comment or "Sweep it up. The wood remembers, and so will you.", X0, 176, TW, 96, { font = F.hand, size = 34, color = C.inkSoft, align = "l", v = "t", wrap = true })
	else
		text(tag, wand.name or "A wand", X0, 18, TW, 88, { font = F.title, size = 72, color = C.ink, align = "l", v = "m", scaled = true, min = 36, name = "Name" })
		local facts = {}
		if wand.tier then table.insert(facts, tostring(wand.tier)) end
		if wand.grade then table.insert(facts, `grade {math.floor(wand.grade + 0.5)}`) end
		if wand.value then table.insert(facts, `worth about {math.floor(wand.value + 0.5)}`) end
		text(tag, table.concat(facts, "   ·   "), X0, 108, TW, 46, { font = F.bold, size = 34, color = C.inkSoft, align = "l", v = "m", name = "Facts" })
		box(tag, X0, 160, TW, 3, { color = C.paperEdge, z = 6 })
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
