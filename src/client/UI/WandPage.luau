--!nonstrict
-- WHAT A WAND IS, on a page 710 wide: name, number and maker, grade, what it is made of, what it is good at. One look for the glass case and the trading table. Owner: hands.
--   WandPage(top, w, { rank?, short? })   short = without what it is good at. top is not cleared here. Uses y 74 to 790
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Mark = require(Shared.GuildMark)
local C, F, box, text, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.hex
local function long(w) local ok, s = pcall(function() return require(Shared.WandMath).lengthText(w.length) end) return ok and w.length and s or nil end
return function(top, w, o)
	o = o or {}
	if o.story then -- the other side of the page: where it has been
		text(top, w.name or "A wand", 48, 74, 614, 84, { font = F.title, size = 68, v = "m", scaled = true, min = 40, name = "WandName" })
		text(top, "Its story so far", 48, 158, 614, 46, { font = F.hand, size = 37, color = C.inkSoft, v = "m" })
		Theme.rule(top, 48, 218, 614)
		local l = Mark.story(w)
		local step = math.min(78, 560 / #l)
		for i, e in l do
			local y = 240 + (i - 1) * step
			if i < #l then box(top, 61, y + 26, 3, step, { color = C.gilt, trans = 0.55 }) end
			box(top, 54, y + 14, 17, 17, { color = if i == #l then C.honey else C.gilt, corner = 0.5 })
			text(top, e[1], 92, y, 570, if e[2] then step * 0.55 else step * 0.62, { font = F.head, size = 35, v = "m", scaled = true, min = 23, name = "Story" .. i })
			if e[2] then text(top, e[2], 92, y + step * 0.53, 570, step * 0.4, { font = F.hand, size = 28, color = C.inkSoft, v = "m", scaled = true, min = 20 }) end
		end
		return
	end
	text(top, w.name or "A wand", 48, 74, 614, 84, { font = F.title, size = 68, v = "m", scaled = true, min = 40, name = "WandName" })
	text(top, `{Mark.of(w)}{if o.rank then ", " .. o.rank else ""}`, 48, 158, 614, 46, { font = F.hand, size = 37, color = C.inkSoft, v = "m", scaled = true, min = 26, name = "Maker" })
	Theme.rule(top, 48, 218, 614)
	-- the grade, large, in the colour of its class
	local tc = Draw.tierColor[w.tier] or hex("#6b4a25")
	text(top, tostring(math.floor(w.grade or 0)), 48, 232, 170, 110, { font = F.title, size = 104, color = tc, v = "m", scaled = true, min = 60, name = "Grade" })
	text(top, w.tier or "", 226, 240, 436, 50, { font = F.head, size = 42, color = tc, v = "m", scaled = true, min = 28 })
	text(top, `{Draw.temperWord(w.temper)}{if long(w) then ", " .. long(w) else ""}`, 226, 290, 436, 44, { font = F.body, size = 31, color = C.inkSoft, v = "m", scaled = true, min = 24 })
	local y = 362
	local function line(k, m)
		if not m then return end
		box(top, 48, y + 9, 30, 30, { color = hex(m.color or "#8a6a48"), corner = 0.5, stroke = 2, strokeColor = Theme.shade(hex(m.color or "#8a6a48"), 0.5) })
		text(top, k, 94, y, 130, 48, { font = F.body, size = 31, color = C.inkSoft, v = "m" })
		text(top, m.name, 226, y, 436, 48, { font = F.head, size = 34, v = "m", scaled = true, min = 25 })
		y += 52
	end
	line("Wood", Draw.mat(w.wood))
	line("Core", if w.core and w.core ~= "none" then Draw.mat(w.core) else { name = "none", color = "#b8a88c" })
	if w.pattern then
		local pat
		for _, q in Draw.items().patterns or {} do if q.id == w.pattern then pat = q end end
		if pat then line("Shape", { name = pat.name, color = "#b98a41" }) end
	end
	if not o.short then
		if w.aff then
			y += 14
			text(top, "What it is good at", 48, y, 614, 48, { font = F.head, size = 36, v = "m" })
			Draw.traits(top, w, 48, y + 58, 614, { row = 58, size = 32, n = 3 })
			y += 58 * 4
		end
	end
end
