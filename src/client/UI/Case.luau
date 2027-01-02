--!nonstrict
-- A GLASS CASE ON THE WAND WALL: the wand itself turns in the glass on the left (client/HallCase), here is what it is. Your own case: below it, your wands; press one and it hangs there. Owner: hands.
-- d = { i, mine, own = {wands}, e = { uid, name, rank, wand, best } }.  p.case(e) = something in this case has changed
local Theme = require("./Theme")
local Draw = require("./Draw")
local WandPage = require("./WandPage")
local C, F, box, text, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.hex
local BEST = { "The best in the hall tonight", "Second best tonight", "Third best tonight" }
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1000, { name = "Case", pad = 12 })
	local p = { root = root, style = "slide", context = "ui", full = true, dim = 0, openSound = "page" }
	local e, own = d.e or {}, d.own or {}
	local page = Theme.slate(root, 1130, 0, 710, 1000, { tone = "cream", seed = 22, mug = false, stain = false, z = 2, name = "Page" })
	local top = box(page, 0, 0, 710, 1000, { z = 3, name = "About" })
	local sig, tiles = nil, {}
	local story, turn, shelf = false, nil, nil
	local function about()
		local w = e.wand
		local s = `{story}|{e.name}|{e.rank}|{w and w.id}|{w and w.grade}|{w and w.maker}`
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
		WandPage(top, w, { rank = if e.best then nil else e.rank, short = d.mine, story = story })
	end
	about()
	if e.wand then -- the page has two sides
		turn = Theme.brassButton(page, if d.mine then 400 else 30, if d.mine then 490 else 786, if d.mine then 270 else 650, if d.mine then 94 else 92, { name = "Story", text = "Its story", size = if d.mine then 32 else 36, color = "dark", z = 6, on = function()
			story = not story
			about()
			Theme.label(turn).Text = if story then "What it is" else "Its story"
			if shelf then
				shelf.Visible = not story
				turn.Position = if story then UDim2.fromOffset(30, 786) else UDim2.fromOffset(400, 490)
			end
		end })
	end
	Theme.closeButton(root, 1800, 40, function() ui.close() end)
	local out = Theme.brassButton(root, 1160, 892, 650, 88, { name = "Away", text = "Step back", action = "Back", color = "dark", size = 34, z = 6, on = function() ui.close() end })
	p.first = out
	if d.mine and #own > 0 then
		shelf = box(page, 0, 0, 710, 1000, { z = 4, name = "Shelf" })
		text(shelf, "Hang another one here", 48, 526, 340, 44, { font = F.head, size = 34, v = "m", z = 4, scaled = true, min = 24 })
		local list = Theme.scroll(shelf, 30, 592, 650, 288, { z = 4 })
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
