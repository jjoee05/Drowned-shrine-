--!nonstrict
-- MOTHER TANSY'S NIGHT BOARD. Left, her own map of what is out there after dark, with a note pinned to every place that has work. Right, the note you are looking at, who is going, and Tansy. Owner: story screens.
-- Sends ChooseJob(id): a vote, may be changed until the lantern leaves. Pad and mouse: looking at a note reads it, pressing it says yes. Touch: the first tap reads, the second (or the button) says yes.
-- Reads State.jobs, votes, players, countdown, timer. Goes by itself when the phase changes or the job begins.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text, line, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line, Theme.hex
local INK, FAINT = hex("#3a2614"), hex("#7d5c37")
local MW, MH = 1130, 800 -- the map
local AN = { 0.5, 0.5 }
-- where the drawing is, and where its note is pinned
local PLACES = {
	Area_mountain = { 200, 250, 214, 92 }, Area_glade = { 590, 226, 590, 86 }, Area_cliffs = { 968, 232, 936, 84 },
	Area_wood = { 176, 512, 190, 392 }, Area_bridge = { 560, 470, 574, 350 }, Area_church = { 906, 548, 916, 418 }, Area_oak = { 352, 590, 0, 0 }, Street = { 650, 640, 0, 0 },
}
PLACES.Area_oak[3], PLACES.Area_oak[4] = 384, 494
local DANGER = { [0] = "None to speak of", "A twisted ankle", "Bruises", "Real", "Write to somebody", "Tansy won't watch" }
-- she talks while you look. Never about anything she could be held to
local HECKLE = {
	oak = { "Ninety years I've walked round that tree. You're going to walk INTO it, aren't you.", "Stand on the side it isn't falling. That's the whole of forestry." },
	wood = { "If a tree says good evening, say it back. If it says your name, don't.", "They only walk when you're not looking. Like cats. Like everyone." },
	bridge = { "Take jam. I'm not joking. I'm holding the jar up so you can see I'm not joking.", "He'll ask you a riddle. The answer's never 'troll'. He's sensitive." },
	glade = { "You'll want clean hands. I don't mean soap.", "Walk like you've nothing to sell. I know. Try." },
	church = { "Bring a towel. Bring somebody else's towel.", "There's singing down there. Compliment it." },
	cliffs = { "Hold on to your hat, then your friend, then the cliff. That's the wrong order. Work it out.", "The wind's not trying to kill you. It simply hasn't noticed you." },
	dragon = { "I've a jar for what's left of people who go up there. It's a small jar.", "It'll be asleep. That's the worst I can say for it: it wakes up." },
	forage = { "Nobody ever wrote a song about sticks. Nobody ever got eaten by one, either.", "Pick up what's lying down. Leave what's standing up." },
	commission = { "Somebody's paid you to be brave. I'd ask for more.", "They want it by the date on the card. They always do. Then they're out." },
	rest = { "Bed? At your age? At ANY age. Go on. I'll mind the dark.", "Shut the window. Not for the cold." },
	locked = { "Not tonight. The road's shut, and it wasn't me who shut it.", "That one's not ready for you. I'm being kind about which way round that is." },
	idle = { "It's a board, not a painting. Pick.", "I've soup on. Some of us have soup on.", "The night's only so long. I've measured it." },
	yes = { "Right. Lantern's by the gate. It's not a loan, it's a loan with feelings.", "Good. Wear the ugly socks.", "Is that your brave face? Keep the other one handy." },
	split = { "One says left and one says right. That's how I lost a husband.", "Argue quietly. Things listen." },
}
local function has(list, id) for _, j in list or {} do if j.id == id then return j end end return nil end

-- ── her pen ─────────────────────────────────────────────────────────────────────────────────────────────────
local function pen(f, pts, th, col, o) -- a crooked line through points, never quite straight
	o = o or {}
	for i = 2, #pts do line(f, pts[i - 1][1], pts[i - 1][2], pts[i][1], pts[i][2], th or 3, col or INK, { round = true, z = o.z or 2, trans = o.trans }) end
end
local function tree(f, x, y, s, round)
	line(f, x, y, x, y - s * 0.4, s * 0.09, INK, { round = true, z = 2 })
	if round then
		for _, q in { { 0, -0.72, 0.62 }, { -0.24, -0.56, 0.44 }, { 0.24, -0.54, 0.46 } } do box(f, x + q[1] * s, y + q[2] * s, q[3] * s, q[3] * s, { color = hex("#c3b06f"), corner = 0.5, anchor = AN, stroke = 2.5, strokeColor = INK, z = 2 }) end
		pen(f, { { x - s * 0.1, y - s * 0.62 }, { x + s * 0.02, y - s * 0.55 }, { x + s * 0.14, y - s * 0.66 } }, 2, FAINT)
	else
		for i = 0, 2 do
			local w, yy = s * (0.62 - i * 0.15), y - s * (0.28 + i * 0.24)
			pen(f, { { x - w / 2, yy }, { x, yy - s * 0.32 }, { x + w / 2, yy }, { x - w / 2, yy } }, 2.6, INK)
			pen(f, { { x + w * 0.08, yy - s * 0.07 }, { x + w * 0.26, yy - s * 0.05 } }, 2, FAINT)
		end
	end
end
local function peak(f, x, y, w, h, snow)
	pen(f, { { x - w / 2, y }, { x - w * 0.27, y - h * 0.52 }, { x - w * 0.17, y - h * 0.5 }, { x, y - h }, { x + w * 0.13, y - h * 0.66 }, { x + w * 0.22, y - h * 0.6 }, { x + w / 2, y } }, 3.6, INK)
	for i = 0, 4 do line(f, x + w * (0.05 + i * 0.075), y - h * (0.78 - i * 0.15), x + w * (0.0 + i * 0.085), y - h * (0.5 - i * 0.11), 2, FAINT, { round = true, z = 2 }) end
	if snow then pen(f, { { x - w * 0.12, y - h * 0.7 }, { x - w * 0.04, y - h * 0.62 }, { x + w * 0.02, y - h * 0.72 }, { x + w * 0.1, y - h * 0.64 } }, 2.4, INK) end
end
local function house(f, x, y, s, lit)
	box(f, x - s / 2, y - s * 0.62, s, s * 0.62, { color = hex("#e8cf96"), stroke = 2.6, strokeColor = INK, z = 2 })
	pen(f, { { x - s * 0.62, y - s * 0.6 }, { x, y - s * 1.2 }, { x + s * 0.62, y - s * 0.6 } }, 3, INK, { z = 3 })
	box(f, x - s * 0.13, y - s * 0.46, s * 0.26, s * 0.28, { color = if lit then C.lantern else INK, z = 3 })
end
local function wave(f, x, y, w, col)
	local p = {}
	for i = 0, 6 do p[i + 1] = { x + i / 6 * w, y + (if i % 2 == 0 then 0 else -w * 0.09) } end
	pen(f, p, 2.4, col or hex("#5c7480"))
end
local function drawMap(f)
	-- the sea, washed in with cold tea
	local coast = { { 1050, -6 }, { 1030, 60 }, { 1056, 130 }, { 1024, 190 }, { 1038, 262 }, { 1012, 330 }, { 1040, 420 }, { 1078, 500 }, { 1062, 600 }, { 1092, 700 }, { 1080, 806 } }
	for i = 2, #coast do
		local a, b = coast[i - 1], coast[i]
		local n = 6
		for k = 0, n - 1 do
			local u = (k + 0.5) / n
			local x, y = a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u
			local top, h = math.max(4, y - (b[2] - a[2]) / n / 2), (b[2] - a[2]) / n + 1
			if top + h < MH - 6 then box(f, x, top, MW - 8 - x, h, { color = hex("#8fa3a0"), grad = { hex("#8fa3a0") }, gradRot = 0, gradTrans = { 0.35, 0.78 }, z = 1 }) end
		end
	end
	pen(f, coast, 4, INK)
	for i = 2, #coast - 1 do line(f, coast[i][1] + 14, coast[i][2] - 10, coast[i][1] + 16, coast[i][2] + 34, 2, hex("#5c7480"), { round = true, z = 2 }) end
	for _, q in { { 1072, 300 }, { 1084, 566 }, { 1078, 90 } } do wave(f, q[1], q[2], 40) end
	-- the river, out of the mountain, under the bridge, over the church
	local river = { { 306, 250 }, { 372, 296 }, { 402, 356 }, { 470, 410 }, { 560, 452 }, { 664, 470 }, { 760, 520 }, { 832, 560 }, { 960, 610 }, { 1070, 640 } }
	for _, dy in { -7, 8 } do
		local p = {}
		for i, q in river do p[i] = { q[1] + (if i > 6 then dy * 0.4 else 0), q[2] + dy * (0.6 + i * 0.13) } end
		pen(f, p, 2.8, hex("#4c6672"))
	end
	-- the mountain: three peaks, smoke, and one eye nobody will discuss
	peak(f, 98, 330, 170, 128, true)
	peak(f, 300, 322, 150, 104, true)
	peak(f, 196, 344, 236, 196, true)
	for i = 0, 5 do box(f, 206 + i * 11 + math.sin(i * 1.7) * 9, 140 - i * 6, 15 + i * 5, 13 + i * 4, { corner = 0.5, anchor = AN, stroke = 2, strokeColor = FAINT, strokeTrans = 0.12 * i, z = 1 }) end
	box(f, 178, 292, 22, 11, { corner = 0.5, stroke = 2.4, strokeColor = INK, color = hex("#d98b2b"), anchor = AN, z = 3 })
	box(f, 178, 292, 3, 11, { color = INK, anchor = AN, z = 4 })
	-- the walking wood: some of the trees have footprints
	for _, q in { { 66, 520, 74 }, { 128, 496, 66 }, { 104, 566, 86 }, { 236, 510, 72 }, { 292, 486, 60 }, { 250, 570, 82 }, { 42, 600, 70 } } do tree(f, q[1], q[2], q[3]) end
	tree(f, 178, 556, 100)
	box(f, 178, 522, 7, 24, { color = C.lantern, corner = 0.5, anchor = AN, z = 4 })
	for i = 0, 4 do for s = 0, 1 do box(f, 196 + i * 20 + s * 8, 588 + i * 7 + s * 9, 5, 9, { color = INK, corner = 0.5, rot = 60, z = 2 }) end end
	-- the oak, leaning, as it has for ninety years
	line(f, 352, 640, 372, 578, 11, INK, { round = true, z = 2 })
	for _, q in { { 384, 552, 62 }, { 352, 566, 44 }, { 414, 570, 46 }, { 396, 584, 40 } } do box(f, q[1], q[2], q[3], q[3] * 0.86, { color = hex("#c3b06f"), corner = 0.5, anchor = AN, stroke = 3, strokeColor = INK, z = 2 }) end
	-- the bridge. It would like to be drawn larger
	for i = 0, 8 do
		local a = math.pi * (1 - i / 8)
		local b = math.pi * (1 - (i + 1) / 8)
		if i < 8 then for _, r in { 62, 44 } do line(f, 566 + math.cos(a) * r, 486 - math.sin(a) * r * 0.62, 566 + math.cos(b) * r, 486 - math.sin(b) * r * 0.62, 3.4, INK, { round = true, z = 4 }) end end
		line(f, 566 + math.cos(a) * 44, 486 - math.sin(a) * 27, 566 + math.cos(a) * 62, 486 - math.sin(a) * 38, 2.4, INK, { z = 4 })
	end
	for _, dx in { -10, 10 } do box(f, 566 + dx, 482, 8, 6, { color = hex("#d98b2b"), corner = 0.5, anchor = AN, z = 5 }) end
	-- the glade: a ring of round trees, a pool, one horn
	for i = 0, 6 do tree(f, 590 + math.cos(i / 7 * 6.28 + 0.4) * 92, 268 + math.sin(i / 7 * 6.28 + 0.4) * 34, 54, true) end
	box(f, 590, 262, 70, 22, { corner = 0.5, color = hex("#c3d0d6"), stroke = 2.4, strokeColor = INK, anchor = AN, z = 4 })
	pen(f, { { 582, 238 }, { 596, 206 }, { 600, 240 } }, 2.6, INK, { z = 5 })
	-- the cliffs, and what lies at the bottom that ought to be at the top
	for i = 0, 6 do pen(f, { { 900 + i * 19, 216 - i * 4 }, { 904 + i * 19, 252 }, { 896 + i * 21, 292 + (i % 3) * 8 } }, 2.8, INK) end
	pen(f, { { 884, 222 }, { 930, 204 }, { 980, 206 }, { 1024, 192 } }, 4, INK)
	for i = -2, 2 do line(f, 1000 + i * 7, 316, 1000 + i * 11, 300 - (2 - math.abs(i)) * 8, 4, hex("#c0561c"), { round = true, z = 3 }) end
	-- St Bride's, to the shoulders in the lake
	box(f, 906, 590, 226, 64, { corner = 0.5, color = hex("#a9bcbc"), trans = 0.15, stroke = 2.6, strokeColor = hex("#4c6672"), anchor = AN, z = 2 })
	box(f, 880, 512, 36, 74, { color = hex("#e8cf96"), stroke = 3, strokeColor = INK, z = 3 })
	pen(f, { { 876, 514 }, { 898, 466 }, { 920, 514 } }, 3.4, INK, { z = 4 })
	pen(f, { { 922, 584 }, { 922, 552 }, { 962, 540 }, { 990, 556 }, { 990, 584 } }, 3.4, INK, { z = 4 })
	box(f, 898, 536, 14, 18, { color = INK, corner = 5, anchor = AN, z = 4 })
	for _, q in { { 846, 588 }, { 902, 602 }, { 960, 592 } } do wave(f, q[1], q[2], 46, hex("#4c6672")) end
	-- Crookwick, on its slope; one window lit
	for i, q in { { 566, 668, 34 }, { 610, 654, 40 }, { 656, 664, 36 }, { 700, 648, 44 }, { 744, 666, 34 }, { 634, 690, 34 }, { 684, 696, 38 } } do house(f, q[1], q[2], q[3], i == 6) end
	line(f, 724, 652, 724, 588, 14, INK, { z = 2 })
	pen(f, { { 712, 590 }, { 724, 562 }, { 736, 590 } }, 4, INK)
	-- the roads, trodden
	local gate = { 650, 640 }
	for _, r in { { gate, { 566, 610 }, { 470, 636 }, { 392, 640 } }, { { 470, 636 }, { 340, 668 }, { 210, 600 } }, { gate, { 616, 566 }, { 582, 500 } }, { { 572, 446 }, { 520, 372 }, { 566, 300 } }, { { 520, 372 }, { 420, 310 }, { 306, 344 } }, { { 566, 450 }, { 740, 400 }, { 826, 300 }, { 890, 240 } }, { gate, { 770, 616 }, { 838, 578 } } } do
		for i = 2, #r do Theme.dashes(f, r[i - 1][1], r[i - 1][2], r[i][1], r[i][2], 3, hex("#8e1d1d"), { dash = 11, gap = 9, z = 1, trans = 0.25 }) end
	end
	-- her remarks
	local function note(str, x, y, w, rot, size) text(f, str, x, y, w, 40, { font = F.hand, size = size or 25, color = FAINT, rot = rot or 0, scaled = true, min = 20, z = 3 }) end
	note("sea (cold)", 1036, 404, 92, 78, 24)
	note("mind the edge", 838, 318, 170, -6)
	note("he's not in", 430, 512, 120, -12)
	note("home", 778, 650, 80, 5)
	-- a rose with too many norths
	local cx, cy = 1010, 716
	box(f, cx, cy, 78, 78, { corner = 0.5, stroke = 2.4, strokeColor = INK, anchor = AN, z = 2 })
	for i = 0, 7 do
		local a = i * math.pi / 4 - 0.12
		local R = if i % 2 == 0 then 52 else 30
		pen(f, { { cx + math.cos(a - 0.4) * 11, cy + math.sin(a - 0.4) * 11 }, { cx + math.cos(a) * R, cy + math.sin(a) * R }, { cx + math.cos(a + 0.4) * 11, cy + math.sin(a + 0.4) * 11 } }, 2.6, INK, { z = 3 })
	end
	text(f, "N", cx - 24, cy - 92, 36, 40, { font = F.head, size = 32, color = INK, align = "c", v = "m", z = 3 })
end
-- three scratches: how badly this could go
local function claws(f, x, y, n, s)
	for i = 1, 5 do
		for k = -1, 1 do
			local cx = x + (i - 1) * s * 1.18 + s / 2 + k * s * 0.24
			line(f, cx + s * 0.13, y - s * (0.42 - math.abs(k) * 0.08), cx - s * 0.13, y + s * (0.42 - math.abs(k) * 0.08), if i <= n then s * 0.13 else s * 0.07, if i <= n then C.inkRed else C.paperEdge, { round = true, z = 3, trans = if i <= n then 0 else 0.45 })
		end
	end
end

return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1000, { name = "Jobs", pad = 14 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.6, openSound = "page" }
	local D = function() return ui.data end
	local frame = Theme.woodFrame(root, 0, 34, 1214, 958, { thick = 34, tone = "dark", z = 1 })
	box(frame, 0, 0, 1146, 890, { grad = { hex("#5e4229"), hex("#3f2a18") }, gradRot = 70, z = 0 })
	Theme.ribbon(root, 262, 6, 690, 72, { text = "Work, After Dark", color = C.night, z = 20 })
	local map = Theme.parchment(frame, 8, 30, MW, MH, { tone = "old", seed = 23, rot = -0.3, z = 2, mug = false, foldTrans = 0.2 })
	drawMap(map)
	local shelf = box(root, 34, 846, 1146, 130, { name = "Shelf", z = 6 }) -- the quiet notes, along the bottom rail
	local pins = box(map, 0, 0, MW, MH, { name = "Pins", z = 10 })
	local side = Theme.parchment(root, 1240, 20, 592, 640, { seed = 31, tone = "cream", rot = 0.5, z = 3, lift = 14, mug = false })
	Theme.nail(side, 296, 22, 26, 8)
	local face = box(side, 0, 0, 592, 640, { name = "Read" })
	local go = Theme.brassButton(root, 1262, 676, 548, 92, { name = "Go", text = "I'll go", action = nil, color = "green", size = 46, sound = "seal", z = 6, on = function() p.vote() end })
	-- Tansy, under her lantern
	local talk = Theme.parchment(root, 1240, 800, 592, 188, { seed = 12, tone = "green", rot = -0.5, z = 4, mug = false, stain = false })
	Theme.waxSeal(talk, 70, 92, 108, { color = hex("#5a6b30"), letter = "T", seed = 9 })
	text(talk, "Mother Tansy", 138, 12, 420, 38, { font = F.head, size = 32, color = hex("#4c5a24"), v = "m" })
	local said = text(talk, "", 138, 52, 430, 124, { font = F.hand, size = 31, color = C.ink, scaled = true, min = 23 })
	local clock = text(root, "", 34, 0, 226, 44, { font = F.hand, size = 29, color = C.waxCandle, v = "m", z = 8, stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.4, scaled = true })
	local typing, lastLine, count, spoke = nil, nil, {}, 0
	local function tansy(kind)
		local l = HECKLE[kind]
		if not l then return end
		count[kind] = (count[kind] or math.random(0, #l - 1)) + 1
		local s = l[(count[kind] - 1) % #l + 1]
		if s == lastLine then return end
		lastLine, spoke = s, os.clock()
		if typing and not typing.done then typing.skip() end
		said.Text = s
		typing = Theme.typeOn(said, 48)
		if p.voice then pcall(p.voice.stop, p.voice, 0.1) end
		local A = Theme.audio()
		if A and A.voice then
			local ok, v = pcall(A.voice, "tansy", math.min(#s, 60))
			p.voice = ok and v or nil
		end
	end
	local sel, tapped = nil, nil
	local notes = {}
	local function votesFor(id)
		local l = {}
		for uid, v in D().votes or {} do
			if v == id then
				local q = (D().players or {})[uid] or {}
				table.insert(l, { uid = uid, name = q.name or "?", coat = q.coat or 1 })
			end
		end
		table.sort(l, function(a, b) return if a.coat == b.coat then a.uid < b.uid else a.coat < b.coat end)
		return l
	end
	local function mine() return (D().votes or {})[ui.me] end
	local function seals(parent, l, x, y, size, step)
		for i, q in l do Theme.waxSeal(parent, x + (i - 1) * step, y, size, { color = Theme.ink[(q.coat - 1) % 4 + 1], letter = string.upper(string.sub(q.name, 1, 1)), seed = i + 2, z = 12, name = "Seal_" .. q.uid }) end
	end
	-- ── the note being read ────────────────────────────────────────────────────────────────────────────────
	local function read()
		Theme.clear(face)
		local j = has(D().jobs, sel)
		if not j then
			text(face, "No work tonight.", 40, 200, 512, 70, { font = F.head, size = 52, align = "c", v = "m" })
			text(face, "The board is bare. Enjoy it. Something will turn up, and it won't knock.", 50, 280, 492, 130, { font = F.hand, size = 33, align = "c", color = C.inkSoft })
			go.Visible = false
			return
		end
		go.Visible = true
		local open = j.unlocked ~= false
		text(face, j.title or j.id, 38, 40, 516, 72, { font = F.title, size = 56, color = C.ink, align = "c", v = "m", scaled = true, min = 30 })
		Theme.rule(face, 96, 118, 400)
		text(face, if j.blurb and j.blurb ~= "" then "“" .. j.blurb .. "”" else "She has written nothing here, and underlined it.", 44, 134, 504, 164, { font = F.hand, size = 34, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 24 })
		local dn = math.clamp(math.floor(j.danger or 0), 0, 5)
		text(face, "Danger", 44, 312, 140, 40, { font = F.head, size = 33, v = "m" })
		claws(face, 178, 332, dn, 34)
		text(face, DANGER[dn], 384, 312, 178, 40, { font = F.hand, size = 27, color = if dn >= 3 then C.inkRed else C.inkSoft, v = "m", scaled = true, min = 20 })
		text(face, "Brings", 44, 372, 140, 40, { font = F.head, size = 33, v = "m" })
		text(face, if j.reward and j.reward ~= "" then j.reward else "What you can carry", 178, 364, 374, 56, { font = F.body, size = 30, color = C.inkGreen, v = "m", scaled = true, min = 22 })
		local n = j.times or 0
		if n > 0 then text(face, if n == 1 then "Done once. You came back." elseif n == 2 then "Done twice. It knows you now." else `Done {n} times. Show-off.`, 44, 424, 504, 40, { font = F.hand, size = 28, color = C.inkBlue, v = "m", scaled = true, min = 22 }) end
		Theme.rule(face, 146, 476, 300, C.inkFaint)
		local l = votesFor(j.id)
		if not open then
			text(face, "Not tonight. The road is shut.", 44, 496, 504, 100, { font = F.hand, size = 36, color = C.inkRed, align = "c", v = "m", scaled = true })
		elseif #l == 0 then
			text(face, "Nobody has signed for this.", 44, 496, 504, 100, { font = F.hand, size = 33, color = C.inkFaint, align = "c", v = "m", scaled = true })
		else
			text(face, "Going:", 44, 512, 110, 70, { font = F.head, size = 33, v = "m" })
			seals(face, l, 196, 548, 78, 90)
		end
		Theme.enable(go, open)
		Theme.label(go).Text = if not open then "Not tonight" elseif mine() == j.id then (if j.id == "rest" then "You're off to bed" else "You're going") elseif j.id == "rest" then "To bed" else "I'll go"
	end
	local function select(id, quiet)
		if sel == id then return end
		sel = id
		for k, n in notes do
			Theme.tween(n.lift, 0.18, { Scale = if k == id then 1.12 else 1 }, Enum.EasingStyle.Back)
			n.b.ZIndex = if k == id then 20 else 10
			if n.glow then n.glow.Transparency = if k == id then 0.1 else 1 end
		end
		read()
		if not quiet then
			local j = has(D().jobs, id)
			if os.clock() - spoke > 1.1 then tansy(if j and j.unlocked == false then "locked" else id) end
		end
	end
	function p.vote(id)
		local j = has(D().jobs, id or sel)
		if not j then return end
		if j.unlocked == false then
			Theme.sound("bad", { vol = 0.6 })
			if notes[j.id] then Theme.shake(notes[j.id].b, 8, 0.3) end
			return tansy("locked")
		end
		if mine() == j.id then return end
		ui.send("ChooseJob", j.id)
		Theme.sound("seal")
		local others = false
		for uid, v in D().votes or {} do if uid ~= ui.me and v ~= j.id then others = true end end
		tansy(if others then "split" elseif j.id == "rest" then "rest" else "yes")
	end
	-- ── the notes on the map ────────────────────────────────────────────────────────────────────────────────
	local function drawNotes()
		local gs = game:GetService("GuiService")
		local kept = gs.SelectedObject
		kept = kept and kept:IsDescendantOf(root) and kept.Name or nil
		Theme.clear(pins)
		Theme.clear(shelf)
		notes = {}
		local quiet = {}
		local function pin(j, parent, cx, cy, w, h, place)
			local open = j.unlocked ~= false
			local r = Theme.rng(Draw.hash(j.id))
			local id = j.id
			local b = Theme.button(parent, cx, cy, w, h, { anchor = AN, z = 10, name = "Job_" .. id, rot = r(-2.6, 2.6), sound = "paper", hover = function(on) if on then select(id) end end, on = function()
				if Theme.device() == "touch" and tapped ~= id then
					tapped = id
					return select(id)
				end
				select(id, true)
				p.vote(id)
			end })
			local lift = Theme.new("UIScale", { Name = "Lift", Parent = b })
			local c = Theme.parchment(b, 0, 0, w, h, { tone = if not open then "grey" elseif id == "rest" then "blue" elseif id == "commission" then "rose" else "white", seed = Draw.hash(id) % 40, z = 2, stain = false, mug = false, lift = 7 })
			local rim = box(b, -3, -3, w + 6, h + 6, { corner = 4, z = 3 })
			local glow = Theme.stroke(rim, 4, C.brassLight, 1)
			text(c, j.title or id, 12, 15, w - 24, 46, { font = F.handBold, size = 30, color = if open then C.ink else C.inkFaint, align = "c", v = "m", scaled = true, min = 20 })
			if open then
				if (j.danger or 0) > 0 then claws(c, w / 2 - 5 * 24 * 1.18 / 2, 74, j.danger, 24) else text(c, if id == "rest" then "z z z" else "quiet", 12, 58, w - 24, 34, { font = F.hand, size = 25, color = C.inkFaint, align = "c", v = "m" }) end
			else text(c, "not tonight", 12, 58, w - 24, 34, { font = F.hand, size = 25, color = C.inkRed, align = "c", v = "m" }) end
			Theme.nail(b, w / 2, 8, 20, 9)
			if (j.times or 0) > 0 and open then text(c, "✓", w - 38, h - 40, 30, 34, { font = F.bold, size = 26, color = C.inkGreen, align = "c", v = "m" }) end
			notes[id] = { b = b, lift = lift, glow = glow, w = w, h = h, seals = box(b, 0, 0, w, h, { z = 14, name = "Votes" }), sig = "" }
			return b
		end
		for _, j in D().jobs or {} do
			local at = PLACES[j.area or ""]
			if j.kind == "legend" and at then pin(j, pins, at[3], at[4], 236, 102) else table.insert(quiet, j) end
		end
		for i, j in quiet do
			local w = math.min(330, 1100 / #quiet - 24)
			local cx = 573 + (i - (#quiet + 1) / 2) * (w + 26)
			pin(j, shelf, cx, 66, w, 102)
			local at = PLACES[j.area or ""]
			if at and #quiet <= 4 then -- red thread from the rail to the place
				local x1, y1, x2, y2 = cx - 8, 804, at[1], at[2] + 20
				line(pins, x1, y1 + 2, x2, y2 + 2, 2.4, C.shadow, { trans = 0.6, z = 1 })
				line(pins, x1, y1, x2, y2, 2.4, hex("#a3202c"), { trans = 0.1, z = 1 })
				Theme.nail(pins, x2, y2, 14, 2)
			end
		end
		if not has(D().jobs, sel) then sel = nil end
		local want = sel or mine() or (D().jobs and D().jobs[1] and D().jobs[1].id)
		for _, j in D().jobs or {} do if not sel and not mine() and j.unlocked ~= false and j.kind == "legend" then want = j.id break end end
		sel = nil
		if want and has(D().jobs, want) then select(want, true) else read() end
		p.first = sel and notes[sel] and notes[sel].b or go
		if p.token then
			p.token.first = p.first
			if kept then Theme.focus(root:FindFirstChild(kept, true) or p.first) end
		end
	end
	local function drawVotes()
		for id, n in notes do
			local l = votesFor(id)
			local k = ""
			for _, q in l do k ..= q.uid .. "|" end
			if k ~= n.sig then
				local more = #k > #n.sig
				n.sig = k
				Theme.clear(n.seals)
				seals(n.seals, l, n.w - 16 - (#l - 1) * 40, n.h - 4, 50, 40)
				if more then
					Theme.pop(n.seals, 1.25, 0.35)
					Theme.sound("seal", { vol = 0.5 })
				end
			end
		end
		read()
	end
	local sig
	local function board()
		local k = ""
		for _, j in D().jobs or {} do k ..= `{j.id}{j.unlocked}{j.times}{j.title}|` end
		if k ~= sig then
			sig = k
			drawNotes()
		end
		drawVotes()
	end
	Theme.closeButton(root, 1806, 30, function() ui.close() end)
	board()
	tansy(if #(D().jobs or {}) == 0 then "rest" else "idle")
	ui.bin:add(task.spawn(function() -- the lantern oil, and her patience
		while root.Parent do
			local now = workspace:GetServerTimeNow()
			local c, t = D().countdown, D().timer
			local str = ""
			if c and c.at then
				local s = math.max(0, math.ceil(c.at - now))
				str = if s < 100 then `Leaving in {s}` .. (if (c.need or 1) > 1 then `  ·  {c.ready or 0} of {c.need}` else "") else `{c.ready or 0} of {c.need or 1} signed`
				if s <= 3 and s > 0 and clock.Text ~= str then Theme.sound("tick") end
			elseif type(t) == "number" and t > now then
				local s = math.floor(t - now)
				str = string.format("Board shuts in %d:%02d", s // 60, s % 60)
			end
			if clock.Text ~= str then clock.Text = str end
			if os.clock() - spoke > 22 and not mine() then tansy("idle") end
			task.wait(0.25)
		end
	end))
	function p.update(patch, full)
		if full or patch.jobs then board() elseif patch.votes ~= nil or patch.players then drawVotes() end
		if patch.mission ~= nil and type(patch.mission) == "table" then ui.close() end -- the lantern has left
	end
	function p.destroy() if p.voice then pcall(p.voice.stop, p.voice, 0.1) end end
	return p
end
