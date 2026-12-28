--!nonstrict
-- THE CROOKWICK CANDLE, today's front page. It lands folded, falls open, and can be read from the sofa. Owner: story screens.
-- Data: State.paper as Story/Newspaper.issue gives it (or the server's plain fallback {title, date, lead={head,text}, items, hint}). The bottom strip is the useful one: one sign of the Hushed that today's favour.
-- RING IT IN INK: marks the hint in your own coat's colour for the rest of the day, and leaves it for others at ui.UI.candle = { day, hint, ringed }. Nothing is ever said about which customer it is for.
-- If there is no paper (joined at a bad moment) the page is made from the day's number and the bottom is torn off: a wrong hint would be worse than none.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Ready = require("./Ready")
local C, F, box, text, line, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line, Theme.hex
local INK, GREY = hex("#231d18"), hex("#5a5046")
local AN = { 0.5, 0.5 }
local PW, PH, FOLD = 1240, 984, 470

-- ── what the editor sends ───────────────────────────────────────────────────────────────────────────────────
local function str(v, other) return if type(v) == "string" and v ~= "" then v else other end
local function issue(data)
	local q, torn = data.paper, false
	if type(q) ~= "table" then
		torn = true
		local ok, r = pcall(function() return require(Shared.Story.Newspaper).issue(math.max(1, data.day or 1), math.max(1, data.chapter or 1)) end)
		q = ok and r or {}
	end
	local lead = q.lead
	local list = {}
	for _, a in (type(q.articles) == "table" and q.articles or type(q.items) == "table" and q.items or {}) do
		if type(a) == "table" then table.insert(list, { title = str(a.title, str(a.head, "Also")), text = str(a.text, "") }) end
	end
	while #list < 2 do table.insert(list, #list == 0 and { title = "Correction", text = "There was going to be an article here. We are as disappointed as you." } or { title = "Ducks", text = "Ducks." }) end
	return {
		headline = str(q.headline, type(lead) == "table" and str(lead.head) or "NOTHING HAPPENED"), lead = if type(lead) == "table" then str(lead.text, "") else str(lead, "It was seen not happening by several people."),
		articles = list, ad = str(q.ad, "THIS SPACE TO LET. Quiet neighbours."), weather = str(q.weather, "Changeable, like everyone."), date = str(q.date, `Day {data.day or 1}`), price = str(q.price, "One penny"),
		number = if type(q.number) == "number" then q.number else 5470 + (data.day or 1), hint = not torn and str(q.hint) or nil,
	}
end

-- ── woodcuts: one small bad drawing a day, chosen by what is in the news ─────────────────────────────────────────
local function pen(f, pts, th, col) for i = 2, #pts do line(f, pts[i - 1][1], pts[i - 1][2], pts[i][1], pts[i][2], th or 4, col or INK, { round = true, z = 3 }) end end
local function blob(f, x, y, w, h, o) return box(f, x, y, w, h, { color = (o and o.color) or INK, corner = (o and o.corner) or 0.5, anchor = AN, rot = o and o.rot, z = (o and o.z) or 3 }) end
local PAPER = hex("#e6dfcd")
local CUT = {}
function CUT.cat(f) -- in office
	blob(f, 165, 170, 116, 130) blob(f, 165, 92, 92, 80, { z = 4 })
	for s = -1, 1, 2 do
		pen(f, { { 165 + s * 40, 84 }, { 165 + s * 40, 42 }, { 165 + s * 14, 60 } }, 12)
		blob(f, 165 + s * 19, 90, 17, 13, { color = PAPER, z = 5 }) blob(f, 165 + s * 19, 90, 4, 13, { z = 6 })
		for i = -1, 1 do line(f, 165 + s * 26, 108 + i * 3, 165 + s * 72, 106 + i * 11, 2, INK, { z = 5 }) end
	end
	pen(f, { { 215, 220 }, { 262, 206 }, { 268, 160 }, { 248, 146 } }, 13)
	pen(f, { { 126, 132 }, { 165, 158 }, { 204, 132 } }, 7, PAPER) blob(f, 165, 166, 24, 24, { color = PAPER, z = 5 }) blob(f, 165, 166, 14, 14, { z = 6 })
end
function CUT.duck(f)
	blob(f, 172, 166, 168, 84) blob(f, 96, 108, 62, 58, { z = 4 }) pen(f, { { 104, 120 }, { 122, 150 } }, 30) pen(f, { { 246, 156 }, { 276, 130 } }, 18)
	pen(f, { { 70, 110 }, { 40, 116 }, { 68, 120 } }, 9) blob(f, 90, 100, 11, 11, { color = PAPER, z = 5 })
	pen(f, { { 146, 150 }, { 190, 142 }, { 226, 164 }, { 180, 178 }, { 150, 164 } }, 4, PAPER)
	for i = 0, 2 do pen(f, { { 50 + i * 30, 218 + i * 10 }, { 110 + i * 30, 212 + i * 10 }, { 170 + i * 30, 220 + i * 10 }, { 240 + i * 14, 213 + i * 10 } }, 3) end
end
function CUT.tree(f)
	pen(f, { { 166, 236 }, { 160, 170 }, { 170, 120 } }, 26) pen(f, { { 164, 150 }, { 112, 108 }, { 96, 66 } }, 11) pen(f, { { 168, 136 }, { 224, 96 }, { 244, 54 } }, 11) pen(f, { { 170, 124 }, { 172, 60 }, { 150, 34 } }, 9)
	for _, q in { { 112, 108, 66, 96 }, { 224, 96, 262, 104 }, { 96, 66, 72, 40 }, { 244, 54, 268, 34 }, { 172, 66, 200, 34 } } do line(f, q[1], q[2], q[3], q[4], 6, INK, { round = true, z = 3 }) end
	for s = -1, 1, 2 do blob(f, 164 + s * 6, 160, 6, 9, { color = PAPER, z = 5 }) end
	pen(f, { { 160, 232 }, { 122, 246 } }, 12) pen(f, { { 172, 232 }, { 214, 240 } }, 12)
end
function CUT.bridge(f)
	for i = 0, 11 do
		local a, b = math.pi * (1 - i / 12), math.pi * (1 - (i + 1) / 12)
		for _, r in { 92, 128 } do line(f, 165 + math.cos(a) * r, 206 - math.sin(a) * r * 0.86, 165 + math.cos(b) * r, 206 - math.sin(b) * r * 0.86, 6, INK, { round = true, z = 3 }) end
		line(f, 165 + math.cos(a) * 92, 206 - math.sin(a) * 79, 165 + math.cos(a) * 128, 206 - math.sin(a) * 110, 4, INK, { z = 3 })
	end
	for s = -1, 1, 2 do blob(f, 165 + s * 22, 172, 22, 15) blob(f, 165 + s * 22, 173, 7, 7, { color = PAPER, z = 5 }) end
	for i = 0, 2 do pen(f, { { 34, 216 + i * 11 }, { 120, 210 + i * 11 }, { 205, 217 + i * 11 }, { 296, 211 + i * 11 } }, 3) end
end
function CUT.hat(f)
	blob(f, 165, 206, 236, 34) pen(f, { { 118, 198 }, { 144, 112 }, { 192, 48 } }, 24) pen(f, { { 212, 198 }, { 190, 124 }, { 192, 48 } }, 24) blob(f, 164, 166, 92, 74, { corner = 14 }) blob(f, 170, 112, 48, 70, { corner = 12, rot = 14 })
	pen(f, { { 112, 184 }, { 164, 192 }, { 220, 182 } }, 8, PAPER) box(f, 152, 178, 28, 22, { stroke = 4, strokeColor = PAPER, z = 5 })
end
function CUT.bird(f) -- crows, pigeons, and on one occasion the sun
	for i, q in { { 92, 96, 1 }, { 210, 74, 0.8 }, { 164, 160, 1.25 }, { 262, 150, 0.6 } } do
		local x, y, s = q[1], q[2], q[3]
		pen(f, { { x - 56 * s, y - 14 * s }, { x - 24 * s, y - 24 * s }, { x, y }, { x + 26 * s, y - 28 * s }, { x + 58 * s, y - 16 * s } }, 10 * s) blob(f, x, y + 5 * s, 34 * s, 17 * s) pen(f, { { x + 14 * s, y + 4 * s }, { x + 30 * s, y + 7 * s } }, 5 * s)
	end
	pen(f, { { 34, 232 }, { 130, 222 }, { 300, 234 } }, 5)
end
function CUT.bell(f) -- also clocks: the block was cut for one and is used for both
	blob(f, 165, 134, 176, 176) blob(f, 165, 134, 148, 148, { color = PAPER, z = 4 })
	for i = 0, 12 do local a = i / 13 * 6.283 - 1.57 blob(f, 165 + math.cos(a) * 62, 134 + math.sin(a) * 62, 8, 8, { z = 5 }) end
	line(f, 165, 134, 165, 84, 8, INK, { round = true, z = 6 }) line(f, 165, 134, 200, 150, 9, INK, { round = true, z = 6 }) blob(f, 165, 134, 15, 15, { z = 7 })
	for s = -1, 1, 2 do line(f, 165 + s * 54, 210, 165 + s * 74, 238, 13, INK, { round = true, z = 2 }) end
end
function CUT.bucket(f)
	pen(f, { { 96, 104 }, { 118, 222 }, { 212, 222 }, { 234, 104 } }, 9)
	for i = 0, 7 do line(f, 106 + i * 17, 112, 122 + i * 12.4, 218, 5, INK, { z = 3 }) end
	blob(f, 165, 104, 144, 32) blob(f, 165, 104, 124, 20, { color = PAPER, z = 5 }) pen(f, { { 96, 100 }, { 120, 44 }, { 165, 28 }, { 210, 44 }, { 234, 100 } }, 6)
	pen(f, { { 252, 176 }, { 268, 204 }, { 252, 214 }, { 240, 202 }, { 252, 176 } }, 5)
end
function CUT.hole(f)
	blob(f, 165, 176, 230, 74) for i = 0, 5 do blob(f, 165, 176 + i * 2, 214 - i * 30, 62 - i * 10, { color = hex(({ "#231d18", "#3a322b", "#1b1613", "#3a322b", "#1b1613", "#0e0b09" })[i + 1]), z = 4 + i }) end
	blob(f, 226, 76, 40, 44) blob(f, 226, 54, 62, 9) blob(f, 226, 40, 36, 30, { corner = 4 }) pen(f, { { 226, 96 }, { 236, 138 } }, 34) pen(f, { { 222, 104 }, { 188, 128 } }, 8) for i = 0, 6 do line(f, 40 + i * 9, 214 + i * 2, 24 + i * 13, 236, 3, INK, { z = 2 }) end
end
function CUT.candle(f) -- the paper's own block, for days with no picture
	blob(f, 165, 172, 46, 118, { corner = 5 }) blob(f, 165, 234, 128, 16) pen(f, { { 224, 232 }, { 250, 216 }, { 236, 200 }, { 222, 218 } }, 7) line(f, 165, 112, 165, 98, 5, INK, { z = 3 })
	blob(f, 165, 76, 24, 48) blob(f, 165, 84, 10, 24, { color = PAPER, z = 5 }) pen(f, { { 152, 122 }, { 152, 160 } }, 6, PAPER)
	for i = 0, 11 do local a = i / 12 * 6.283 line(f, 165 + math.cos(a) * 46, 78 + math.sin(a) * 46, 165 + math.cos(a) * (if i % 2 == 0 then 76 else 62), 78 + math.sin(a) * (if i % 2 == 0 then 76 else 62), 4, INK, { round = true, z = 2 }) end
end
local WORDS = { { "cat", { "CAT", "DEPUTY MAYOR", "KITTEN" } }, { "tree", { "TREE", "MARROW" } }, { "bridge", { "BRIDGE" } }, { "hat", { "HAT", "GHOST", "SCARECROW" } }, { "duck", { "DUCK", "SWIMMING", "UNDER WATER", "GOOSE" } }, { "bird", { "CROW", "SUNS", "PIGEON", "OWL" } }, { "bell", { "CLOCK", "BELL", "COACH" } }, { "bucket", { "BUCKET", "FIRE", "JAR" } }, { "hole", { "HOLE", "SAFE", "MAYOR" } } }
local function cutFor(headline)
	for _, w in WORDS do for _, k in w[2] do if string.find(headline, "%f[%a]" .. k) then return w[1] end end end
	return "candle"
end
local CAPTION = { cat = "The Deputy Mayor. No comment.", tree = "The tree, or one very like it.", bridge = "The bridge. It asked us to use this one.", hat = "A hat. The rest was unavailable.", duck = "A duck, for scale.", bird = "Birds. Not to scale.", bell = "The time, at the time.", bucket = "An artist's impression of a bucket.", hole = "The Mayor (top) and the hole.", candle = "No picture today. Here is a candle." }

return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1010, { name = "Newspaper", pad = 14 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.6, openSound = "paper" }
	local q = issue(ui.data)
	local day = ui.data.day or 1
	local seen = ui.UI.candle
	if type(seen) ~= "table" or seen.day ~= day or seen.hint ~= q.hint then
		seen = { day = day, hint = q.hint, ringed = false }
		ui.UI.candle = seen
	end
	local hold = box(root, 60, 10, PW, PH, { name = "Page", rot = -0.6 })
	local shade = Theme.shadow(hold, 6, 6, PW - 12, PH - 12, 14, 1)
	local shadows = {}
	if shade then for _, s in hold:GetChildren() do if s.Name == "Shadow" then table.insert(shadows, { s, s.Size }) end end end
	-- newsprint in two halves that share one sheet; the lower one is behind the fold until it falls open
	local function half(y, h, name)
		local w = box(hold, 0, y, PW, h, { clip = true, name = name, z = 4 })
		local s = Theme.parchment(w, 0, -y, PW, PH, { tone = "grey", seed = 41, z = 1, shadow = false, mug = false, foldTrans = 0.35 })
		return w, s
	end
	local _, A = half(0, FOLD, "Upper")
	local lower, B = half(FOLD, PH - FOLD, "Lower")
	-- ── above the fold ──────────────────────────────────────────────────────────────────────────────────────
	text(A, "“Lights the way. Drips a bit.”", 44, 26, 190, 84, { font = F.italic, size = 25, color = GREY, align = "c", v = "m" })
	text(A, "The Crookwick Candle", 236, 8, 768, 126, { font = F.news, size = 100, color = INK, align = "c", v = "m", scaled = true, wrap = false })
	text(A, `{q.price}\nor a good excuse`, 1008, 26, 190, 84, { font = F.italic, size = 25, color = GREY, align = "c", v = "m" })
	for _, y in { 134, 178 } do
		box(A, 36, y, PW - 72, 3, { color = INK })
		box(A, 36, y + 6, PW - 72, 1.5, { color = INK })
	end
	text(A, `No. {q.number}`, 48, 142, 260, 36, { font = F.print, size = 28, color = INK, v = "m" })
	text(A, q.date, 320, 142, 600, 36, { font = F.print, size = 29, color = INK, align = "c", v = "m" })
	text(A, "Lantern Lane edition", 900, 142, 292, 36, { font = F.print, size = 28, color = INK, align = "r", v = "m" })
	text(A, q.headline, 44, 190, PW - 88, 152, { font = F.bold, size = 74, color = INK, align = "c", v = "m", scaled = true, min = 40, lh = 0.94, name = "Headline" })
	box(A, 470, 348, 300, 2, { color = INK })
	text(A, q.lead, 90, 356, PW - 180, 104, { font = F.body, size = 33, color = INK, align = "c", v = "m", scaled = true, min = 25, name = "Lead" })
	-- ── below it ────────────────────────────────────────────────────────────────────────────────────────────
	local y0 = FOLD + 14
	box(B, 36, y0, PW - 72, 2, { color = INK })
	local function column(x, a)
		text(B, a.title, x, y0 + 12, 364, 46, { font = F.bold, size = 33, color = INK, align = "c", v = "m", scaled = true, min = 25 })
		box(B, x + 132, y0 + 62, 100, 2, { color = GREY })
		text(B, a.text, x, y0 + 72, 364, 220, { font = F.print, size = 32, color = INK, scaled = true, min = 25, align = "l", lh = 0.98 })
	end
	column(46, q.articles[1])
	column(830, q.articles[2])
	for _, x in { 428, 811 } do box(B, x, y0 + 14, 1.5, 282, { color = GREY }) end
	local kind = cutFor(q.headline)
	local art = box(B, 455, y0 + 16, 330, 250, { color = PAPER, stroke = 5, strokeColor = INK, z = 3, clip = true, name = "Woodcut" })
	for i = 0, 12 do line(art, 0, 12 + i * 20, 330, 8 + i * 20 + (i % 3) * 3, if i % 2 == 0 then 1.4 else 2.2, INK, { trans = 0.72, z = 1 }) end -- the grain of the block
	CUT[kind](art)
	text(B, CAPTION[kind], 436, y0 + 268, 368, 34, { font = F.italic, size = 25, color = GREY, align = "c", v = "m", scaled = true, min = 23 })
	local y1 = y0 + 308
	box(B, 36, y1, PW - 72, 2, { color = INK })
	text(B, "Weather", 46, y1 + 6, 130, 34, { font = F.bold, size = 26, color = INK, v = "m" })
	text(B, q.weather, 176, y1 + 6, 392, 34, { font = F.italic, size = 27, color = INK, v = "m", scaled = true, min = 23 })
	box(B, 584, y1 + 6, 1.5, 34, { color = GREY })
	text(B, q.ad, 600, y1 + 6, 594, 34, { font = F.type, size = 26, color = INK, v = "m", scaled = true, min = 22, align = "c" })
	-- the useful end
	local hy = y1 + 48
	local hb = box(B, 40, hy, PW - 80, 128, { name = "Hint", z = 3 })
	if q.hint then
		box(hb, 0, 0, PW - 80, 128, { color = hex("#d8d0bb"), trans = 0.35, stroke = 3, strokeColor = INK, z = 1 })
		text(hb, "☞", 14, 0, 90, 122, { font = F.body, size = 74, color = INK, align = "c", v = "m", z = 3, wrap = false })
		text(hb, "SHOPKEEPERS, TAKE NOTE", 112, 6, 700, 32, { font = F.bold, size = 26, color = C.inkRed, v = "m", z = 3 })
		text(hb, q.hint, 112, 38, PW - 80 - 140, 84, { font = F.body, size = 31, color = INK, v = "m", scaled = true, min = 25, z = 3, name = "HintText" })
	else -- somebody had fish in it
		local r = Theme.rng(day + 3)
		local x = -40
		while x < PW - 40 do
			local w = r(50, 120)
			box(hb, x, r(4, 26), w, 170, { color = hex("#1b120c"), rot = r(-7, 7), z = 2, corner = 6 })
			x += w * 0.86
		end
		text(hb, "The bottom of this copy went round somebody's chips.", 60, 44, PW - 200, 60, { font = F.hand, size = 34, color = C.waxCandle, align = "c", v = "m", z = 4, scaled = true })
	end
	-- the ring: one unsteady stroke in the colour of your coat
	local me = (ui.data.players or {})[ui.me] or {}
	local pencil = Theme.ink[((me.coat or 1) - 1) % 4 + 1]
	local rings = box(B, 40, hy, PW - 80, 128, { name = "Ring", z = 9 })
	local function ring(slow)
		Theme.clear(rings)
		local r = Theme.rng(day * 3 + 1)
		local n, w, h = 44, (PW - 80) / 2 - 2, 61
		local pts = {}
		for i = 0, n + 3 do
			local a = i / n * math.pi * 2 - 2.2
			local k = 1 + r(-0.012, 0.012) + (if i > n then 0.02 else 0)
			local ca, sa = math.cos(a), math.sin(a)
			local e = 0.42 -- squarer than an ellipse, so that it goes round the words and not through them
			pts[i + 1] = { (PW - 80) / 2 + (if ca < 0 then -1 else 1) * math.abs(ca) ^ e * w * k, 64 + (if sa < 0 then -1 else 1) * math.abs(sa) ^ e * h * k }
		end
		local function seg(i) line(rings, pts[i - 1][1], pts[i - 1][2], pts[i][1], pts[i][2], 6, pencil, { round = true, trans = 0.12, z = 2 }) end
		if not slow then for i = 2, #pts do seg(i) end return end
		Theme.sound("quill")
		ui.bin:add(task.spawn(function()
			for i = 2, #pts do
				if not rings.Parent then return end
				seg(i)
				if i % 3 == 0 then task.wait() end
			end
		end))
	end
	-- ── the margin: what a reader can do ─────────────────────────────────────────────────────────────────────
	local mx = PW + 104
	local slip = Theme.parchment(root, mx, 96, 450, 262, { tone = "cream", seed = 8, rot = 1, z = 6, mug = false })
	text(slip, "The bottom is the useful end.", 28, 20, 394, 92, { font = F.head, size = 38, color = C.ink, align = "c", v = "m", scaled = true })
	text(slip, if q.hint then "One thing to look for, all day long. It might be in the next person. It might only be weather." else "Somebody else will have read it. Ask them. Out loud.", 30, 114, 390, 126, { font = F.hand, size = 31, color = C.inkSoft, align = "c", v = "m", scaled = true })
	local mark
	if q.hint then
		mark = Theme.brassButton(root, mx, 384, 450, 90, { name = "RingIt", text = if seen.ringed then "Rub it out" else "Ring it in ink", size = 40, sound = "press", z = 6, on = function()
			seen.ringed = not seen.ringed
			if seen.ringed then ring(true) else
				Theme.clear(rings)
				Theme.sound("paper", { vol = 0.5 })
			end
			Theme.label(mark).Text = if seen.ringed then "Rub it out" else "Ring it in ink"
		end })
	end
	local fold = Theme.brassButton(root, mx, 504, 450, 84, { name = "FoldUp", text = "Fold it up", action = "Back", color = "dark", size = 38, z = 6, on = function() ui.close() end })
	local ready = Ready(ui, root, mx, 800, 450, { text = "Ring the bell", waiting = "Wait, not yet" })
	ready.root.Visible = ui.data.phase == "Dawn"
	Theme.closeButton(root, 1800, 40, function() ui.close() end)
	if seen.ringed and q.hint then ring(false) end
	p.first = mark or fold
	-- ── it falls open ────────────────────────────────────────────────────────────────────────────────────────
	local H = PH - FOLD
	local back = box(hold, 0, FOLD, PW, H, { color = hex("#c9c4b4"), grad = { hex("#8f8a7c"), hex("#d6d1c2"), hex("#bdb7a6") }, z = 7, name = "Flap", clip = true }) -- the outside of the lower half, coming down
	for i = 0, 8 do box(back, 60 + (i % 3) * 390, 40 + (i // 3) * 140, 330, 90, { color = INK, trans = 0.92, z = 2 }) end
	local crease = box(hold, 0, FOLD - 10, PW, 22, { color = C.shadow, grad = { C.shadow }, gradTrans = { 1, 0.72, 1 }, z = 8, name = "Crease" })
	local function open(k) -- 0 folded, 1 flat
		lower.Size = UDim2.fromOffset(PW, math.max(1, H * k))
		back.Visible = k < 0.999
		back.Size = UDim2.fromOffset(PW, H * math.min(k, 1) * 0.98 + 2)
		back.BackgroundTransparency = math.clamp((k - 0.55) / 0.4, 0, 1)
		for _, c in back:GetChildren() do if c:IsA("Frame") then c.BackgroundTransparency = 0.92 + 0.08 * math.clamp(k * 1.6, 0, 1) end end
		for _, s in shadows do s[1].Size = s[2] - UDim2.fromOffset(0, H * (1 - k)) end
	end
	local RS = game:GetService("RunService")
	if Theme.calm then open(1) else
		open(0)
		local t, rustled = -0.42, false
		local con
		con = RS.RenderStepped:Connect(function(dt)
			t += dt
			if t < 0 then return end
			if not rustled then
				rustled = true
				Theme.sound("page")
			end
			local u = math.clamp(t / 0.55, 0, 1)
			local k = 1 - math.cos(u * math.pi / 2) -- it falls: slowly, and then all at once
			open(k)
			if u >= 1 then
				con:Disconnect()
				hold.Rotation = -0.2
				Theme.tween(hold, 0.5, { Rotation = -0.6 }, Enum.EasingStyle.Elastic)
				Theme.sound("paper", { vol = 0.7, pitch = 0.85 })
			end
		end)
		ui.bin:add(con)
	end
	function p.update(patch, full)
		ready.update(patch)
		if patch.phase then ready.root.Visible = ui.data.phase == "Dawn" end
		if (full or patch.paper ~= nil or patch.day ~= nil) and (ui.data.day or 1) ~= day then ui.close() end -- yesterday's
	end
	return p
end
