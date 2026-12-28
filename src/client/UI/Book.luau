--!nonstrict
-- THE PATTERN BOOK: a customer asks for a kind of wand; the book opens at that wish and shows which wands this shop could make for it. Owner: old PM chat (co-lead).
-- Not a panel: an overlay the Workbench lays over itself.  local b = Book(ui, parent, o)  →  { root, close() }
--   o = { want = Wants entry or nil, wantText, known = flags.patterns, stock = materials, Items, WandMath, onPick(page), onClose() }
-- The pages come from Shared/CraftChain.book (pure, tested by away_craftchain): best fit first, the plainer wand first on a tie, unlearned patterns as torn pages.
-- Picking a page sets pattern, wood and core on the bench's design; everything can still be changed there.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Chain = require(Shared.CraftChain)
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local function fitWord(f)
	if f >= 0.85 then return "Just what they asked for", C.inkGreen end
	if f >= 0.6 then return "Near enough to please", C.inkGreen end
	if f >= 0.35 then return "They would take it, sighing", C.inkSoft end
	return "Not what they asked for", C.inkRed
end
return function(ui, parent, o)
	local Items, WandMath = o.Items, o.WandMath
	local SW, SH = 1860, 1020
	local root = box(parent, 0, 0, SW, SH, { color = C.shadow, trans = 0.3, z = 40, name = "Book" })
	local b = { root = root }
	function b.close()
		if not root.Parent then return end
		root:Destroy()
		if o.onClose then o.onClose() end
	end
	local known = o.known
	if type(known) ~= "table" or next(known) == nil then known = { twig = 0 } end
	local pages = Chain.book(o.want or { aff = {} }, known, Items, WandMath, { stock = o.stock, max = 4 })
	-- the ledger: leather boards, two pages, a ribbon down the gutter
	box(root, 150, 64, 1560, 900, { color = C.redwood, corner = 0.02, stroke = 4, strokeColor = C.shadow, z = 41, name = "Boards" })
	local left = Theme.parchment(root, 176, 86, 746, 856, { seed = 31, tone = "old", z = 42, mug = false })
	local right = Theme.parchment(root, 938, 86, 746, 856, { seed = 32, z = 42, mug = false })
	box(root, 922, 86, 16, 856, { color = C.dark, z = 43, name = "Gutter" })
	box(root, 896, 60, 26, 640, { color = C.velvet, z = 44, name = "Ribbon" })
	Theme.closeButton(root, 1690, 80, function() b.close() end)
	-- left page: what was asked, and how to read the book
	text(left, "The pattern book", 50, 34, 640, 76, { font = F.title, size = 62, v = "m" })
	Theme.rule(left, 50, 116, 640)
	text(left, if o.wantText then "They asked for" else "Nobody is waiting", 50, 134, 640, 40, { font = F.italic, size = 30, color = C.inkSoft, v = "m" })
	text(left, if o.wantText then `“{o.wantText}”` else "Make whatever you like. Somebody will want it.", 50, 178, 640, 150, { font = F.handBold, size = 36, color = C.inkBlue, wrap = true, scaled = true, min = 26, name = "Wish" })
	text(left, "Best fit first. Where two would do, the plainer wand comes first: nobody sends a dragon to light a candle.", 50, 340, 640, 110, { font = F.hand, size = 29, color = C.inkSoft, wrap = true })
	Theme.rule(left, 50, 462, 640)
	text(left, "Pages you have not got", 50, 476, 640, 44, { font = F.head, size = 38, v = "m" })
	local y, torn, said = 528, 0, {}
	for _, pg in pages do
		if pg.locked and y < 800 and not said[tostring(pg.hint)] then
			said[tostring(pg.hint)] = true
			torn += 1
			local stub = box(left, 50, y, 640, 58, { color = C.paperOld, stroke = 2, strokeColor = C.paperEdge, z = 45, name = "Torn" .. torn })
			stub.Rotation = if torn % 2 == 0 then 0.6 else -0.5
			text(stub, "?", 12, 4, 40, 50, { font = F.title, size = 40, color = C.inkFaint, align = "c", v = "m" })
			text(stub, tostring(pg.hint or "Torn out. Somebody has it."), 60, 4, 570, 50, { font = F.hand, size = 27, color = C.inkSoft, v = "m", scaled = true, min = 18 })
			y += 68
		end
	end
	if torn == 0 then text(left, "None. The book is whole.", 50, y, 640, 44, { font = F.hand, size = 30, color = C.inkGreen, v = "m" }) end
	-- right page: up to four wands that would suit
	local n, first = 0, nil
	for _, pg in pages do
		if not pg.locked and n < 4 then
			n += 1
			local cy = 28 + (n - 1) * 204
			local card = box(right, 36, cy, 676, 194, { z = 45, name = "Page" .. n })
			if n > 1 then Theme.rule(right, 36, cy - 6, 676) end
			text(card, pg.name, 0, 0, 430, 54, { font = F.head, size = 44, v = "m", scaled = true, min = 28, name = "Name" })
			if pg.maker then text(card, "after " .. pg.maker, 0, 52, 430, 34, { font = F.italic, size = 26, color = C.inkSoft, v = "m" }) end
			local wn = (Items.materials[pg.wood] or {}).name or pg.wood
			local cn = if pg.core == "none" then "no core" else (Items.materials[pg.core] or {}).name or pg.core
			text(card, `in {string.lower(wn)}, with {string.lower(cn)}`, 0, 88, 430, 38, { font = F.hand, size = 30, v = "m", scaled = true, min = 20 })
			local word, col = fitWord(pg.fit or 0)
			if not o.wantText then word, col = (pg.tier and ("With good hands: " .. tostring(pg.tier)) or ""), C.inkSoft end
			text(card, word, 0, 130, 430, 40, { font = F.handBold, size = 30, color = col, v = "m", scaled = true, min = 20, name = "Fit" })
			pcall(Draw.wand, card, 446, 22, 220, { wood = pg.wood, core = pg.core, rune = "none", handle = "bare", id = "book" .. n }, { z = 46, thick = 18 })
			local btn = Theme.brassButton(card, 446, 96, 226, 76, { text = "Make this", color = if n == 1 then "green" else nil, size = 32, sound = "stamp", on = function()
				local pick = pg
				root:Destroy()
				if o.onPick then o.onPick(pick) end
			end })
			btn.Name = "Pick" .. n
			first = first or btn
		end
	end
	if n == 0 then text(right, "Nothing on the shelf will make any wand in this book. Buy wood.", 60, 80, 620, 120, { font = F.hand, size = 34, color = C.inkRed, wrap = true }) end
	b.first, b.count = first, n
	if first and Theme.device() == "gamepad" then game:GetService("GuiService").SelectedObject = first end
	return b
end
