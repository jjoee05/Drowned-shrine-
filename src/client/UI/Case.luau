--!nonstrict
-- A GLASS CASE ON THE WAND WALL: the wand itself turns in the glass on the left (client/HallCase), here is what it is. Your own case: below it, your wands; press one and it hangs there. Owner: hands.
-- d = { i, mine, own = {wands}, e = { uid, name, rank, wand, best } }.  p.case(e) = something in this case has changed
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Mark = require(Shared.GuildMark)
local C, F, box, text, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.hex
local BEST = { "The best in the hall tonight", "Second best tonight", "Third best tonight" }
local function long(w) local ok, s = pcall(function() return require(Shared.WandMath).lengthText(w.length) end) return ok and w.length and s or nil end
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1000, { name = "Case", pad = 12 })
	local p = { root = root, style = "slide", context = "ui", full = true, dim = 0, openSound = "page" }
	local e, own = d.e or {}, d.own or {}
	local page = Theme.slate(root, 1130, 0, 710, 1000, { tone = "cream", seed = 22, mug = false, stain = false, z = 2, name = "Page" })
	local top = box(page, 0, 0, 710, 1000, { z = 3, name = "About" })
	local sig, tiles = nil, {}
	local function about()
		local w = e.wand
		local s = `{e.name}|{e.rank}|{w and w.id}|{w and w.grade}|{w and w.maker}`
		if s == sig then return end
		sig = s
		Theme.clear(top)
		local whose = if e.best then BEST[e.best] elseif d.mine then "Your case" else `{e.name or "?"}'s case`
		text(top, whose, 48, 26, 540, 48, { font = F.hand, size = 38, color = C.wax, v = "m", scaled = true, min = 26 })
		if not w then
			text(top, "Empty glass", 48, 80, 614, 80, { font = F.title, size = 66, v = "m" })
			text(top, if d.mine then "Make a wand in your shop and it hangs here for the whole hall to see." else "Nothing hangs here yet.", 48, 176, 614, 120, { font = F.body, size = 34, color = C.inkSoft, wrap = true })
			return
		end
		text(top, w.name or "A wand", 48, 74, 614, 84, { font = F.title, size = 68, v = "m", scaled = true, min = 40, name = "WandName" })
		text(top, `{Mark.of(w)}{if e.rank and not e.best then ", " .. e.rank else ""}`, 48, 158, 614, 46, { font = F.hand, size = 37, color = C.inkSoft, v = "m", scaled = true, min = 26, name = "Maker" })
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
		if not d.mine then
			if w.aff then
				y += 14
				text(top, "What it is good at", 48, y, 614, 48, { font = F.head, size = 36, v = "m" })
				Draw.traits(top, w, 48, y + 58, 614, { row = 58, size = 32, n = 3 })
				y += 58 * 4
			end
			if w.marks and #w.marks > 0 and w.history then text(top, w.history, 48, y + 10, 614, 120, { font = F.hand, size = 30, color = C.inkSoft, wrap = true, scaled = true, min = 22 }) end
		end
	end
	about()
	Theme.closeButton(root, 1800, 40, function() ui.close() end)
	local out = Theme.brassButton(root, 1160, 892, 650, 88, { name = "Away", text = "Step back", action = "Back", color = "dark", size = 34, z = 6, on = function() ui.close() end })
	p.first = out
	if d.mine and #own > 0 then
		text(page, "Hang another one here", 48, 526, 614, 44, { font = F.head, size = 34, v = "m", z = 4 })
		local list = Theme.scroll(page, 30, 576, 650, 302, { z = 4 })
		list.Name = "Own"
		local function lit()
			for id, t in tiles do
				local on = e.wand and e.wand.id == id
				t.ring.Transparency = if on then 0 else 1
				t.mark.Text = if on then "in the glass" else ""
			end
		end
		for k, w in own do
			local b = Theme.button(list, 8, 6 + (k - 1) * 98, 618, 90, { z = 5, name = "Own_" .. w.id, sound = "paper", lift = 1.01, on = function()
				if e.wand and e.wand.id == w.id then return end
				ui.send("Case", "put", w.id)
			end })
			local c = box(b, 0, 0, 618, 90, { color = C.white, trans = 0.93, corner = 8, z = 5 })
			local ring = Theme.stroke(c, 3, C.wax, 1)
			Draw.wand(c, 92, 45, 150, w, { thick = 18, rot = -12, z = 6, glow = false })
			text(c, w.name or "A wand", 186, 6, 420, 42, { font = F.head, size = 31, v = "m", scaled = true, min = 23, z = 6 })
			text(c, `{w.tier or ""}, {math.floor(w.grade or 0)}`, 186, 48, 240, 34, { font = F.hand, size = 28, color = C.inkSoft, v = "m", scaled = true, min = 22, z = 6 })
			local mark = text(c, "", 430, 48, 176, 34, { font = F.hand, size = 28, color = C.wax, align = "r", v = "m", z = 6 })
			tiles[w.id] = { ring = ring, mark = mark, b = b }
			if e.wand and e.wand.id == w.id then p.first = b end
		end
		list.CanvasSize = UDim2.fromOffset(0, 12 + #own * 98)
		lit()
		p.lit = lit
	end
	function p.case(q) -- the server's word: what hangs there now
		if not q then return ui.close() end -- he has gone home, and his case with him
		e = q
		about()
		if p.lit then p.lit() end
	end
	function p.destroy() local H = ui.optional("HallCase") if H and H.left then H.left() end end
	return p
end
