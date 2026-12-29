--!nonstrict
-- The design of a wand: wood, core, rune, handle, length; what it will be good at; who is helping. Sends CraftStart, the Bench takes over at CraftBegin. Owner: panels.
-- SLOTS is the whole recipe. A future "pattern" is one more entry whose `apply` may set several fields of the design at once.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GuiService = game:GetService("GuiService")
local WandMath = require(Shared.WandMath)
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local Items = Draw.items()
local SW, SH = 1860, 1020
local last = { wood = nil, core = nil, rune = "none", handle = "bare", length = 11 } -- the wand made before, offered again
local STEPS = { { "carve", "Carver" }, { "core", "Threader" }, { "bind", "Binder" }, { "flick", "Flicker" } }

-- ── what there is to choose. option = { id, name, desc, icon(parent,cx,cy,s), n (in stock) | nil, off = why not, hidden = never met } ────────────
local function supplyOf(id, stage)
	for _, s in Items.supplies do if s.mat == id and s.stage <= stage then return s end end
	return nil
end
local function material(d, id, icon)
	local m, n = Items.materials[id], (d.materials or {})[id] or 0
	if id == "none" then return { id = id, name = m.name, desc = m.desc, icon = icon } end
	local fl = d.flags or {}
	local shop = supplyOf(id, d.stage or 1)
	local met = n > 0 or shop or id == "twig" or (fl.given or {})[id] or (fl.taken or {})[id]
	return { id = id, name = if met then m.name else "Not found yet", desc = if met then m.desc else "Something the night has not given you. Yet.", icon = icon, n = n, hidden = not met,
		off = if n > 0 then nil elseif shop then `None left. The catalogue sells it for {shop.cost}.` elseif met then "None left." else "Try Mother Tansy's board tonight." }
end
local function missing(d, needs)
	for id, n in needs or {} do
		if ((d.materials or {})[id] or 0) < n then
			local s = supplyOf(id, d.stage or 1)
			return `Needs {string.lower(Items.materials[id].name)}` .. (if s then `, {s.cost} coins in the catalogue.` else ".")
		end
	end
	return nil
end
local function fitted(d, list, icon)
	local r = {}
	for i, e in list do
		local locked = e.stage > (d.stage or 1) and d.phase ~= "Demo"
		r[i] = { id = e.id, name = if locked then "Later" else e.name, desc = if locked then `Comes with: {Items.stages[e.stage].name}.` else e.desc, hidden = locked, icon = function(...) icon(e, ...) end,
			off = if locked then `Comes with: {Items.stages[e.stage].name}.` else missing(d, e.needs) }
	end
	return r
end
local function log(id) -- a sawn billet with its rings showing
	local col = Theme.hex(Draw.mat(id).color)
	return function(f, cx, cy, s)
		box(f, cx + s * 0.1, cy, s * 1.5, s * 0.52, { grad = { Theme.shade(col, 1.25), col, Theme.shade(col, 0.5) }, corner = 6, anchor = { 0.5, 0.5 }, z = 7, stroke = 2, strokeColor = Theme.shade(col, 0.35) })
		for i = 0, 2 do box(f, cx - s * 0.2 + i * s * 0.22, cy - s * 0.13 + i * s * 0.12, s * 0.5, 2, { color = Theme.shade(col, 0.5), trans = 0.3, z = 8 }) end
		for i = 1, 3 do box(f, cx - s * 0.62, cy, s * (0.38 - i * 0.09), s * (0.62 - i * 0.14), { color = Theme.shade(col, if i % 2 == 1 then 1.35 else 0.75), corner = 0.5, anchor = { 0.5, 0.5 }, z = 8 + i, stroke = if i == 1 then 2 else nil, strokeColor = Theme.shade(col, 0.35) }) end
	end
end
local function strand(id) -- a coil in the core's colour with a glow; "none" is an empty hole
	local col = Theme.hex(Draw.mat(id).color)
	return function(f, cx, cy, s)
		if id == "none" then
			box(f, cx, cy, s * 0.62, s * 0.62, { color = C.dark, trans = 0.25, corner = 0.5, anchor = { 0.5, 0.5 }, z = 7, stroke = 4, strokeColor = C.oak })
			return
		end
		box(f, cx, cy, s * 0.95, s * 0.95, { color = col, trans = 0.72, corner = 0.5, anchor = { 0.5, 0.5 }, z = 6 })
		if id == "feather" or id == "phoenix" then
			for i = 0, 5 do
				local y = cy + s * 0.32 - i * s * 0.12
				local w = s * (0.18 + 0.2 * math.sin((i + 1) / 7 * math.pi))
				Theme.line(f, cx, y, cx - w, y - s * 0.14, s * 0.1, Theme.shade(col, 0.85), { round = true, z = 7 })
				Theme.line(f, cx, y, cx + w, y - s * 0.14, s * 0.1, Theme.shade(col, 1.12), { round = true, z = 7 })
			end
			Theme.line(f, cx, cy + s * 0.5, cx, cy - s * 0.44, s * 0.05, Theme.shade(col, 0.4), { round = true, z = 8 })
		elseif id == "serpent" then
			for i = 0, 2 do for j = 0, 1 do box(f, cx + (i - 1) * s * 0.26 + j * s * 0.13 - s * 0.06, cy - s * 0.1 + j * s * 0.24, s * 0.3, s * 0.36, { grad = { Theme.shade(col, 1.6), Theme.shade(col, 0.6) }, corner = 0.5, anchor = { 0.5, 0.5 }, z = 7 + j, stroke = 2, strokeColor = Theme.shade(col, 0.4) }) end end
		else
			local thick, heart = s * 0.075, string.find(id, "dragon", 1, true) ~= nil
			local px, py
			for i = 0, 16 do
				local a = i / 16
				local x, y = cx - s * 0.46 + a * s * 0.92, cy + math.sin(a * (if heart then 15 else 8)) * s * (if heart then 0.26 else 0.2) * (1 - a * 0.3)
				if px then
					Theme.line(f, px, py, x, y, thick * 1.9, Theme.shade(col, 0.32), { round = true, z = 7 })
					Theme.line(f, px, py, x, y, thick, Theme.shade(col, 1.15), { round = true, z = 8 })
				end
				px, py = x, y
			end
		end
	end
end
local SLOTS = {
	{ id = "wood", title = "Wood", cols = 4, list = function(d)
		local r = {}
		for i, id in Items.woods do r[i] = material(d, id, log(id)) end
		return r
	end },
	{ id = "core", title = "Core", cols = 5, list = function(d)
		local r = {}
		for i, id in Items.cores do r[i] = material(d, id, strand(id)) end
		return r
	end },
	{ id = "rune", title = "Rune", cols = 3, list = function(d)
		return fitted(d, Items.runes, function(e, f, cx, cy, s)
			if e.id == "none" then Theme.line(f, cx - s * 0.3, cy, cx + s * 0.3, cy, 6, C.inkFaint, { round = true, z = 7 }) else Draw.poly(f, e.glyph, cx - s / 2, cy - s / 2, s, s * 0.1, C.inkRed, { z = 7 }) end
		end)
	end },
	{ id = "handle", title = "Handle", cols = 3, list = function(d)
		return fitted(d, Items.handles, function(e, f, cx, cy, s) Draw.wand(f, cx + s * 0.35, cy, s * 2.7, { wood = "ash", core = "none", handle = e.id, id = "h" }, { thick = s * 0.42, z = 7, slices = 18 }) end)
	end },
	{ id = "length", title = "Length", cols = 4, list = function()
		local r = {}
		for l = WandMath.minLength, WandMath.maxLength do
			table.insert(r, { id = l, name = `{l} inches`, desc = if l < 11 then "Short: neat, careful work." elseif l > 12 then "Long: more push, less aim." else "A sensible length. Nobody ever wrote a song about it.",
				icon = function(f, cx, cy, s) Draw.wand(f, cx, cy, s * (0.9 + (l - 8) * 0.2), { wood = "oak", core = "none", handle = "bare", id = "h" }, { thick = s * 0.22, z = 7, slices = 12 }) end })
		end
		return r
	end },
}

return function(ui)
	local data = ui.data
	local root = box(ui.canvas, 0, 0, 0, 0, { name = "Workbench" })
	root.Size = UDim2.fromScale(1, 1)
	local cs = ui.canvas.Size
	Theme.desk(root, 0, 0, math.max(1920, cs.X.Offset), math.max(1000, cs.Y.Offset), { planks = 5 })
	local stage = Theme.stage(root.Parent, SW, SH, { z = 3 })
	stage.Parent = root
	local p = { root = root, style = "rise", context = "ui", full = true, dim = 0.5 }
	local design = table.clone(last)
	local at, try = 1, nil -- open slot, the option under the pointer
	local chips, cells = {}, {}
	local optsOf = {}
	local function option(slot, id)
		for _, o in optsOf[slot] do if o.id == id then return o end end
		return nil
	end
	local function refresh() for _, s in SLOTS do optsOf[s.id] = s.list(data) end end
	refresh()
	-- begin with something that can really be made: the last wand, or the best on the shelf
	local function settle()
		for _, s in SLOTS do
			local o = option(s.id, design[s.id])
			if not o or o.off then
				design[s.id] = nil
				for _, q in optsOf[s.id] do if not q.off and (s.id == "wood" or s.id == "core" or design[s.id] == nil) then design[s.id] = q.id end end
				if s.id == "rune" then design.rune = "none" elseif s.id == "handle" then design.handle = "bare" elseif s.id == "length" then design.length = 11 elseif s.id == "wood" then design.wood = design.wood or "twig" end
			end
		end
	end
	settle()

	Theme.ribbon(stage, 60, 14, 470, 68, { text = "Make a wand", z = 6 })
	local bookButton = Theme.brassButton(stage, 560, 12, 340, 72, { text = "The pattern book", size = 34, name = "BookButton", on = function() if p.book then p.book() end end })
	Theme.closeButton(stage, SW - 44, 48, function() ui.close() end)
	-- left: the parts of a wand
	local rail = box(stage, 20, 112, 430, 740, { z = 4, name = "Rail" })
	-- middle: the tray for the open slot
	local tray = Theme.parchment(stage, 480, 100, 830, 756, { seed = 12, z = 4, mug = false })
	local trayTitle = text(tray, "", 40, 18, 520, 60, { font = F.head, size = 50, v = "m" })
	Theme.glyph(tray, "Prev", 640, 48, 50)
	Theme.glyph(tray, "Next", 770, 48, 50)
	text(tray, "Parts", 664, 20, 82, 56, { font = F.hand, size = 29, align = "c", v = "m", color = C.inkSoft, name = "PartsHint" })
	Theme.rule(tray, 40, 88, 750)
	local grid = box(tray, 34, 104, 762, 500, { z = 7, name = "Grid" })
	local note = box(tray, 40, 616, 750, 124, { z = 7, name = "Note" })
	local noteName = text(note, "", 0, 0, 750, 44, { font = F.head, size = 38, v = "m", scaled = true })
	local noteText = text(note, "", 0, 44, 750, 76, { font = F.hand, size = 31, color = C.inkSoft, scaled = true, min = 24 })
	-- right: what will come of it
	local sheet = Theme.parchment(stage, 1340, 100, 500, 756, { seed = 5, tone = "old", z = 4, rot = 0.5, mug = false })
	local out = box(sheet, 0, 0, 500, 756, { name = "Out" })
	local foot = box(stage, 20, 880, SW - 40, 130, { z = 5, name = "Foot" })

	local function drawOut()
		Theme.clear(out)
		local d = table.clone(design)
		if try and not try.o.off then d[try.slot] = try.o.id end
		local w = WandMath.preview(d)
		text(out, "What will come of it", 34, 18, 432, 48, { font = F.head, size = 38, scaled = true })
		Draw.wand(out, 250, 116, 300 + (d.length - 8) * 17, { wood = d.wood, core = d.core, rune = d.rune, handle = d.handle, pattern = d.pattern, id = "preview" }, { z = 4, thick = 34, slices = 30 })
		text(out, "It will be good at", 34, 164, 432, 38, { font = F.italic, size = 28, color = C.inkSoft, v = "m" })
		if #Draw.topAffs(w.aff, 3) == 0 then
			text(out, "Not very much, as it stands.", 34, 206, 432, 44, { font = F.hand, size = 32 })
		else Draw.traits(out, { aff = w.aff }, 34, 206, 432, { row = 48, size = 32 }) end
		text(out, `Temper: {Draw.temperWord(w.temper)}`, 34, 360, 432, 44, { font = F.hand, size = 33, v = "m" })
		text(out, "With perfect hands", 34, 410, 220, 54, { font = F.italic, size = 28, color = C.inkSoft, v = "m", scaled = true })
		local best = WandMath.tier(w.maxGrade)
		Theme.ribbon(out, 276, 412, 178, 50, { text = best, color = Draw.tierColor[best], z = 4, tails = false })
		Theme.rule(out, 34, 482, 432)
		local cust, order = data.customer, data.order
		local want = if cust and cust.want and cust.special ~= "ambrose" then cust.want elseif order then order.want else nil
		if type(want) == "table" then want = want.text end
		text(out, if want == nil then "Nobody is waiting" elseif cust and cust.want == want then `{cust.name} wants` else `Ordered by {order.from or "post"}`, 34, 494, 432, 40, { font = F.italic, size = 28, color = C.inkSoft, scaled = true, v = "m" })
		text(out, if want then `“{want}”` else "Make whatever you like. Somebody will want it.", 34, 534, 432, 80, { font = F.handBold, size = 33, color = if want then C.inkBlue else C.ink, scaled = true, min = 24 })
		text(out, "It uses up", 34, 622, 432, 36, { font = F.italic, size = 28, color = C.inkSoft, v = "m" })
		local parts, short = {}, false
		for id, n in Items.costOf(d) do
			local have = (data.materials or {})[id] or 0
			if have < n then short = true end
			table.insert(parts, (if n > 1 then n .. " " else "") .. string.lower(Items.materials[id].name))
		end
		table.sort(parts)
		text(out, table.concat(parts, ", "), 34, 658, 432, 76, { font = F.hand, size = 31, color = if short then C.inkRed else C.ink, scaled = true, min = 23 })
	end
	local function shortage() -- parts that share one supply (brass for the rune and the handle) are counted together
		for id, n in Items.costOf(design) do
			if ((data.materials or {})[id] or 0) < n then return Items.materials[id].name end
		end
		return nil
	end
	local function say(o)
		noteName.Text = o.name
		noteText.Text = if o.off and o.off ~= o.desc then `{o.off} {if o.hidden then "" else o.desc}` else o.desc
		noteText.TextColor3 = if o.off then C.inkRed else C.inkSoft
	end
	local drawFoot
	local function drawRail()
		Theme.clear(rail)
		for i, s in SLOTS do
			local o = option(s.id, design[s.id])
			local on = i == at
			local b, c = Theme.paperButton(rail, if on then 22 else 0, (i - 1) * 149, 420, 134, { name = "Slot_" .. s.id, tone = if on then "cream" else "old", seed = i * 3, rot = (i % 2 - 0.5) * 0.8, on = function() p.show(i, true) end })
			chips[i] = b
			if on then box(c, 8, 14, 10, 106, { color = C.velvet, corner = 4 }) end
			o.icon(c, 84, 67, if s.id == "handle" then 38 elseif s.id == "length" then 44 else 66)
			text(c, s.title, 156, 14, 250, 38, { font = F.italic, size = 28, color = C.inkSoft, v = "m" })
			text(c, o.name, 156, 50, 250, 72, { font = F.head, size = 37, scaled = true, min = 24, v = "m" })
		end
	end
	local function mark() -- which cell is chosen
		for _, q in cells do
			local on = design[q.slot] == q.o.id
			q.ring.Visible = on
		end
	end
	function p.show(i, focus)
		at = (i - 1) % #SLOTS + 1
		try = nil
		local s = SLOTS[at]
		trayTitle.Text = `Choose the {string.lower(s.title)}`
		Theme.clear(grid)
		cells = {}
		local list = optsOf[s.id]
		local rows = math.ceil(#list / s.cols)
		local cw, ch = 762 / s.cols, math.min(166, 500 / rows)
		local first
		for k, o in list do
			local x, y = (k - 1) % s.cols * cw, (k - 1) // s.cols * ch
			local b
			local function over(on)
				b.ZIndex = if on then 5 else 1
				if on then
					try = { slot = s.id, o = o }
					say(o)
				elseif try and try.o == o then
					try = nil
					say(option(s.id, design[s.id]))
				end
				drawOut()
			end
			b = Theme.button(grid, x + 5, y + 5, cw - 10, ch - 10, { name = `Pick_{o.id}`, lift = 1.05, hover = over, sound = false, on = function()
				if o.off then
					Theme.sound("bad", { vol = 0.6 })
					Theme.shake(note, 8, 0.25)
					say(o)
					return
				end
				Theme.sound(if s.id == "wood" then "wood" elseif s.id == "rune" then "quill" else "press")
				design[s.id] = o.id
				say(o)
				mark()
				drawRail()
				drawOut()
				drawFoot()
				Theme.pop(b, 1.1)
			end })
			box(b, 0, 0, cw - 10, ch - 10, { grad = if o.off then { Theme.hex("#d8c69b"), Theme.hex("#c4ad7c") } else { Theme.hex("#fbf1d6"), Theme.hex("#ecd6a6") }, corner = 7, stroke = 2, strokeColor = C.paperEdge, z = 1 })
			local ring = box(b, 3, 3, cw - 16, ch - 16, { corner = 6, stroke = 6, strokeColor = C.velvet, z = 9, name = "Chosen" })
			local art = box(b, 0, 0, cw - 10, ch - 58, { z = 3 })
			if o.hidden then text(art, "?", 0, 0, cw - 10, ch - 52, { font = F.title, size = 58, align = "c", v = "m", color = C.inkFaint }) else o.icon(art, (cw - 10) / 2, (ch - 54) / 2 + 2, math.min(ch - 66, 84) * (if s.id == "handle" or s.id == "length" then 0.72 else 0.9)) end
			text(b, o.name, 6, ch - 66, cw - 22, 54, { font = F.handBold, size = 29, align = "c", v = "m", scaled = true, min = 20, lh = 0.82, color = if o.off then C.inkSoft else C.ink, z = 8 })
			if o.n and not o.hidden then
				local e = Theme.brass(b, cw - 60, 6, 44, 36, { corner = 10, screws = false, dull = o.n == 0, z = 8 })
				text(e, tostring(o.n), 0, 0, 44, 36, { font = F.bold, size = 27, align = "c", v = "m", z = 5 })
			end
			table.insert(cells, { slot = s.id, o = o, b = b, ring = ring })
			if design[s.id] == o.id then first = b end
		end
		mark()
		say(option(s.id, design[s.id]))
		drawRail()
		drawOut()
		p.first = first or (cells[1] and cells[1].b)
		if focus and p.token then
			p.token.first = p.first
			Theme.focus(p.first)
		end
	end

	-- ── who does what ────────────────────────────────────────────────────────────────────────────────────────────
	local function crowd()
		local n = 0
		for _ in data.players or {} do n += 1 end
		return n
	end
	local function jobs() -- my own job, and a friend's that still wants hands
		local mine, open
		for id, j in data.crafting or {} do
			if (j.roles or {})[ui.me] then mine = { id = id, j = j } elseif j.lobby then open = open or { id = id, j = j } end
		end
		return mine, open
	end
	local function who(uid) return (data.players or {})[uid] or { name = "Somebody", coat = 1 } end
	local sigFoot
	function drawFoot()
		local mine, open = jobs()
		local lobby = mine or open
		local n = crowd()
		local short = shortage()
		local waiting = p.sent ~= nil
		local m = data.morning
		local split = nil -- the morning job that is still to do: first the log, then (from the second shop on) the furnace
		for _, job in { { "split", "Split a log", 1 }, { "brass", "Melt brass", 2 } } do
			if not split and (data.phase == "Dawn" or data.phase == "Demo") and (data.stage or 1) >= job[3] and not (m and m.day == data.day and m.did[tostring(ui.me) .. job[1]]) then split = job end
		end
		local k = { tostring(n), tostring(short), tostring(waiting), tostring(split and split[1]), tostring(mine and mine.id), tostring(mine and mine.j.lobby), tostring(open and open.id) }
		local crew = {}
		if lobby then
			for uid, r in lobby.j.roles or {} do table.insert(crew, { uid = uid, roles = r, lead = uid == lobby.j.maker }) end
			table.sort(crew, function(a, b) return if a.lead ~= b.lead then a.lead else a.uid < b.uid end)
			for _, c in crew do table.insert(k, c.uid .. table.concat(c.roles, "+")) end
		end
		local sig = table.concat(k, "|")
		if sig == sigFoot then return end
		sigFoot = sig
		local sel = GuiService.SelectedObject
		local was = sel and sel:IsDescendantOf(foot) and sel.Name
		Theme.clear(foot)
		-- the four jobs at the bench
		local board = Theme.wood(foot, 0, 0, 890, 126, { tone = "dark", seed = 8, z = 2 })
		for i, s in STEPS do
			local x = 18 + (i - 1) * 218
			local holder
			for ci, c in crew do
				if table.find(c.roles, s[1]) then holder = c.uid end
				if #c.roles == 0 and #crew <= 2 and #crew > 1 and (i % 2 == 1) == (ci == 1) then holder = c.uid end -- two pairs of hands: first and third step to the one who asked
			end
			if not lobby and n <= 1 then holder = ui.me end
			local q = holder and who(holder)
			if q then
				Theme.waxSeal(board, x + 38, 63, 70, { color = Theme.ink[((q.coat or 1) - 1) % 4 + 1], letter = string.upper(string.sub(q.name or "?", 1, 1)), seed = i, z = 5 })
			else
				box(board, x + 38, 63, 60, 60, { color = C.shadow, trans = 0.5, corner = 0.5, anchor = { 0.5, 0.5 }, z = 5, stroke = 3, strokeColor = C.brassDark })
				text(board, "?", x + 8, 33, 60, 60, { font = F.head, size = 38, color = C.honey, align = "c", v = "m", z = 6 })
			end
			text(board, s[2], x + 78, 24, 134, 42, { font = F.head, size = 35, color = C.paperLight, v = "m", scaled = true, z = 5 })
			text(board, if q then (if holder == ui.me then "you" else q.name) elseif lobby then "a free hand" else "anybody", x + 78, 64, 134, 36, { font = F.hand, size = 28, color = C.honey, v = "m", scaled = true, min = 23, z = 5 })
		end
		-- the morning job at the stump (server/Morning: one each, every morning). It takes the end of the board while it is there
		local RW = if split then 590 else 890
		local HW = (RW - 20) / 2
		if split then
			local b = Theme.brassButton(foot, 1520, 14, 280, 100, { text = split[2], size = 38, color = "green", name = "Split", on = function() ui.send("Morning", { job = split[1] }) end })
			if mine then Theme.enable(b, false) end
		end
		local go, first
		if mine and mine.j.lobby then
			go = Theme.brassButton(foot, 910, 14, RW, 100, { text = `{#crew} at the bench. Starting in a moment…`, size = 42, name = "Start" })
			Theme.enable(go, false)
		elseif open then
			go = Theme.brassButton(foot, 910, 14, HW, 100, { text = `Help {who(open.j.maker).name}`, color = "green", name = "Join", on = function() p.send({ join = open.id }) end })
			first = Theme.brassButton(foot, 930 + HW, 14, HW, 100, { text = "Make my own", name = "Start", on = function() p.start(false) end })
		elseif n > 1 then
			go = Theme.brassButton(foot, 910, 14, HW, 100, { text = "Ask for help", color = "green", name = "Together", on = function() p.start(true) end })
			first = Theme.brassButton(foot, 930 + HW, 14, HW, 100, { text = "Make it alone", name = "Start", on = function() p.start(false) end })
		else
			first = Theme.brassButton(foot, 910, 14, RW, 100, { text = "Make this wand", size = 54, name = "Start", on = function() p.start(false) end })
		end
		if short or (mine and not mine.j.lobby) then
			for _, b in { first or false, if go and go.Name == "Together" then go else false } do if b then
				Theme.label(b).Text = if short then `No {string.lower(short)}` else "Your hands are full"
				Theme.enable(b, false)
			end end
		elseif waiting then for _, b in { first or false, go or false } do if b then Theme.enable(b, false) end end end
		if was and Theme.device() == "gamepad" then GuiService.SelectedObject = foot:FindFirstChild(was) or first or go end
	end
	function p.send(msg)
		if p.sent then return end
		local t = {}
		p.sent = t
		ui.send("CraftStart", msg)
		drawFoot()
		ui.bin:add(task.delay(2.5, function() -- the server said no (it tells why itself): let them try again
			if p.sent == t then
				p.sent = nil
				drawFoot()
			end
		end))
	end
	function p.start(coop)
		if p.sent or shortage() then return end
		last = table.clone(design)
		Theme.sound("stamp")
		p.send({ pattern = design.pattern, wood = design.wood, core = design.core, rune = design.rune, handle = design.handle, length = design.length, coop = coop })
	end
	function p.action(a) if a == "Next" then p.show(at + 1, true) elseif a == "Prev" then p.show(at - 1, true) end end
	function p.update(patch, full)
		if patch.materials or patch.stage or patch.flags or full then
			refresh()
			settle()
			local sel = GuiService.SelectedObject
			local name = sel and sel:IsDescendantOf(grid) and sel.Name
			p.show(at, false)
			if name and Theme.device() == "gamepad" then GuiService.SelectedObject = grid:FindFirstChild(name) or p.first end
		elseif patch.customer or patch.order then drawOut() end
		if patch.materials or patch.crafting or patch.players or patch.morning or patch.phase or full then drawFoot() end
	end
	-- the pattern book (UI/Book): opens at what the customer asked for; a page sets pattern, wood and core, and everything can still be changed here
	function p.book()
		if p.bookUp then return end
		local okB, Book = pcall(function() return require("./Book") end)
		if not okB or type(Book) ~= "function" then return end
		local cust, order = data.customer, data.order
		local want = if cust and cust.want and cust.special ~= "ambrose" then cust.want elseif order then order.want else nil
		local wantText = if type(want) == "table" then want.text else want
		local entry = nil -- the client is told the wish in words only; the book knows every wish by heart
		local okW, Wants = pcall(function() return require(Shared.Story.Wants) end)
		if okW and wantText then for _, e in Wants.list do if e.text == wantText then entry = e end end end
		p.bookUp = Book(ui, stage, { want = entry, wantText = wantText, known = (data.flags or {}).patterns, stock = data.materials,
			Items = Items, WandMath = WandMath, onClose = function() p.bookUp = nil end,
			onPick = function(page)
				p.bookUp = nil
				design.pattern, design.wood, design.core = page.pattern, page.wood, page.core
				settle()
				p.show(at, false)
				drawFoot()
			end })
	end
	p.debug = function() return { design = design, at = at, slots = SLOTS } end
	p.show(1, false)
	drawFoot()
	return p
end
