--!nonstrict
-- The makers' notebook: what is known, and what has been noticed today. Seven ribbons. Left page the list, right page the entry with a doodle in ink. Owner: furnace chat.
-- Words: Shared/Story/Journal. Reads State (customer, wands, regulars in flags, materials, flags, chapter). Sends nothing. d = { tab = "today"|"faces"|"people"|"places"|"story"|"wands"|"woods" }?
-- LB and RB turn the ribbons. A dot on a ribbon means something new since it was last opened.
-- Now and then there is a line in the margin that neither of the makers wrote. It is never explained.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Mark = require(Shared.GuildMark)
local ClientState = require("../ClientState")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Closeup = require("./Closeup")
local Doodles = require("./JournalDoodles")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local INK, OTHER = Theme.hex("#231a2b"), Theme.hex("#4d5a3a")
local MARGIN = { "Who left this open?", "We never wrote this page.", "Count the stools again.", "It is not the cat on the stairs.", "Thank you for keeping the lamp lit.", "You were asleep. You looked cold." }
local seen = {} -- [tab] = how many entries it had when last looked at
local lastTab = "today"

local function words() local ok, J = pcall(function() return require(Shared.Story.Journal) end) return if ok then J else {} end
local function upTo(list, chapter) local r = {} for _, e in list or {} do if (e.chapter or 1) <= chapter then table.insert(r, e) end end return r end

-- ── what each ribbon holds: a list of { id, title, text, doodle?, head?, note?, wand?, mat? } ───────────────────────────────────
local LISTS = {}
function LISTS.today(D, J)
	local r = {}
	local c = D.customer
	local function now() -- what one opens the book for: what do I do, and what is it all for
		local okG, g = pcall(function() return require(Shared.DayGoal).next(D) end)
		local goal = if type(D.objective) == "string" and D.objective ~= "" then D.objective else nil
		if goal and not string.find(goal, "[%.%?!]$") then goal ..= "." end
		local save = if okG and g then (if not g.found then nil elseif (D.coins or 0) >= g.cost then `{g.name}: we have the {g.cost} coins for it!` else `Saving for: {g.name}. {D.coins or 0} of {g.cost} coins.`) else nil
		if goal or save then table.insert(r, { id = "now", title = "What to do now", text = goal or save, doodle = "papers", note = if goal then save else nil }) end
	end
	if not c then now() end
	if c then
		local want = c.want
		table.insert(r, { id = "who", title = c.name or "Somebody at the counter", text = if type(want) == "table" then want.text or "" else want or c.wantText or "They have not said what it is for. Ask.", doodle = "talk" })
		if c.wantLine and c.wantLine ~= "" then table.insert(r, { id = "line", title = "In their words", text = `“{c.wantLine}”`, doodle = "talk", short = true }) end
		for _, q in c.questions or {} do
			local a = (c.answers or {})[q.id]
			if a then table.insert(r, { id = "said_" .. q.id, title = q.text, text = a, doodle = "talk", short = true }) end
		end
	end
	local o = D.order
	if type(o) == "table" and o.text then
		table.insert(r, { id = "order", title = `An order: {o.from or "somebody"}`, text = o.text, doodle = "papers", note = `Due on day {o.due or "?"}.` .. (if o.reward then ` Pays {o.reward}.` else "") })
	end
	local last = D.records and D.records[1]
	if last then
		local how = { sold = "bought", refused = "was sent away with nothing", left = "got tired of waiting" }
		if c then now() end
		table.insert(r, { id = "last", title = "The last one", text = `{last.name or "Somebody"} {how[last.outcome] or "came in"}{if last.outcome == "sold" then ` {last.wand or "a wand"}` else ""}.`, doodle = "records" })
	end
	return r
end
-- the people who keep coming back: how often, what became of the last wand, how far their story has got, and what we have found out that they like
function LISTS.faces(D)
	local r = {}
	local ok, R = pcall(function() return require(Shared.Story.Regulars) end)
	if not ok then return r end
	local Items = Draw.items()
	for _, e in R.list do
		local m = D.flags and D.flags.regulars and D.flags.regulars[e.id]
		if m then
			local how = if m.n == 1 then "Been here once." elseif m.n < 5 then `Been here {m.n} times.` else `Been here {m.n} times. We put the kettle on when we see the hat.`
			if m.wand then how ..= ` Has {m.wand}.` elseif m.how == "refused" then how ..= " Went home with nothing." end
			local tale = if (m.told or 0) > 0 then `\n“{e.tale[math.min(m.told, #e.tale)]}”` else `\nWe have never asked: {string.lower(string.sub(e.ask, 1, 1))}{string.sub(e.ask, 2)}`
			local likes = {}
			for k in m.liked or {} do table.insert(likes, string.lower((Items.materials[k] or Items.rune[k] or Items.handle[k] or { name = k }).name)) end
			table.sort(likes)
			table.insert(r, { id = e.id, title = e.name, text = how .. tale, doodle = "talk", head = `{e.town}`, note = if #likes > 0 then "Has a soft spot for " .. table.concat(likes, " and ") .. "." else nil, day = m.day or 0 })
		end
	end
	table.sort(r, function(a, b) return if a.head == b.head then a.title < b.title else a.head < b.head end)
	return r
end
function LISTS.people(D, J)
	local r = {}
	for _, e in upTo(J.people, D.chapter or 1) do if e.flag and not (D.flags or {})[e.flag] and (D.stage or 1) < 2 then continue end table.insert(r, { id = e.id, title = e.title, text = e.text, doodle = "p_" .. e.id }) end
	return r
end
function LISTS.places(D, J)
	local r = {}
	for _, e in J.towns or {} do table.insert(r, { id = e.id, title = e.title, text = e.text, doodle = e.id, head = "Four towns" }) end
	for _, e in upTo(J.almanac or {}, D.chapter or D.stage or 1) do table.insert(r, { id = e.id, title = e.title, text = e.text, doodle = "almanac", head = "Things everybody knows" }) end
	return r
end
function LISTS.story(D, J)
	local r = {}
	local function known() return if J.knows then { id = "known", title = "What we know", text = "", known = J.knows(D.flags), doodle = "story", head = "So far" } else nil end
	for _, e in if J.unlocked then J.unlocked(D.chapter or 1, D.flags) else {} do table.insert(r, 1, { id = e.id, title = e.title, text = e.text, doodle = "story", head = `Chapter {e.chapter}` }) end
	local k = known()
	if k then table.insert(r, 1, k) end
	return r
end
function LISTS.wands(D)
	local r = {}
	for _, w in D.wands or {} do table.insert(r, { id = w.id, title = w.name or "A wand", wand = w, text = "" }) end
	table.sort(r, function(a, b) if (a.wand.grade or 0) ~= (b.wand.grade or 0) then return (a.wand.grade or 0) > (b.wand.grade or 0) end return tostring(a.id) < tostring(b.id) end)
	for _, e in r do e.head = "In the shop" end
	-- on top, always: every pattern there is, the ones still to be learned as a dark shape and what they cost
	-- by how rare the shape is (talk/12_WANDS.md): one leaf of the book for each of the five, for fifty do not go on one page (wands, 2 Jan)
	local know = table.clone((D.flags or {}).patterns or {})
	local RANK = { "Common", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Legendary" }
	local leaf, order = {}, { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
	for _, q in Draw.items().patterns do
		if q.art then
			if next(q.learn) == nil then know[q.id] = know[q.id] or 1 end
			local k = RANK[q.step or 1]
			local l = leaf[k] or { all = {}, n = 0 }
			leaf[k] = l
			table.insert(l.all, q)
			if know[q.id] then l.n += 1 end
		end
	end
	local at = 1
	for i, k in order do
		local l = leaf[k]
		if l then
			table.insert(r, at, { id = if i == 1 then "patterns" else "patterns_" .. k, title = `{k}: {l.n} of {#l.all}`, text = "", patterns = l.all, know = know, head = "What we can make" })
			at += 1
		end
	end
	return r
end
function LISTS.woods(D, J)
	local r = {}
	local Items = Draw.items()
	for id, n in D.materials or {} do
		local m = Items.materials[id]
		if m and n > 0 then table.insert(r, { id = id, title = m.name, text = J.materials and J.materials[id] and J.materials[id].note or m.desc or "", mat = m, n = n, head = if m.kind == "wood" then "Woods" elseif m.kind == "core" then "Cores" else "Odds and ends" }) end
	end
	local rank = { wood = 1, core = 2 }
	table.sort(r, function(a, b)
		local x, y = rank[a.mat.kind] or 3, rank[b.mat.kind] or 3
		if x ~= y then return x < y end
		if (a.mat.tier or 1) ~= (b.mat.tier or 1) then return (a.mat.tier or 1) < (b.mat.tier or 1) end
		return a.id < b.id
	end)
	return r
end
-- SEVEN CORES FOR THE INSPECTOR (Shared/DaySeven): seven hollows, those he has are full of the colour of what lies in them, one we have won and not given yet is only half lit. nil before he has asked for them
local HUE = { oak = "#a8703a", wood = "#7f9a4a", bridge = "#b8c48a", glade = "#e9edff", church = "#4fd6b0", cliffs = "#ff8a3c", dragon = "#e8482a" }
local function hollows(parent, D, x, y, d, gap)
	local ok, Seven = pcall(function() return require(Shared.DaySeven) end)
	local flags = D.flags or {}
	if not ok or flags.endless or not (flags.seven or flags.seen_hollow_first or (D.stage or 1) >= 2) then return nil end
	local f = box(parent, x, y, 7 * d + 6 * gap, d, { name = "Seven", z = 5 })
	for i, id in Seven.ORDER do
		local laid = flags.seven and flags.seven[id]
		local won = flags.missions and flags.missions[id] and (flags.missions[id].n or 0) > 0
		local c = Theme.hex(HUE[id])
		local q = box(f, (i - 1) * (d + gap), 0, d, d, { corner = 0.5, grad = { Theme.hex("#8f7a58"), Theme.hex("#4a3a26") }, gradRot = 60, stroke = math.max(1.5, d * 0.05), strokeColor = C.brassDark, name = id })
		box(q, d * 0.14, d * 0.14, d * 0.72, d * 0.72, { corner = 0.5, grad = { Theme.hex("#1c130d"), Theme.hex("#3a2a1c") }, gradRot = 60 })
		if laid or won then -- a cut stone: three faces of one colour
			local g = box(q, d / 2, d / 2, d * 0.44, d * 0.44, { anchor = { 0.5, 0.5 }, rot = 45, corner = 2, grad = { c:Lerp(C.white, 0.55), c, Theme.shade(c, 0.45) }, gradRot = 20, trans = if laid then 0 else 0.55, z = 3, name = "Core" })
			if laid then box(g, d * 0.07, d * 0.07, d * 0.14, d * 0.14, { color = C.white, trans = 0.35, corner = 0.5, z = 4 }) end
		end
	end
	return f, Seven.line(flags)
end
local PATWOOD = { "ash", "oak", "willow", "yew", "heartwood", "emberwood" } -- drawn in the wood one has by then
local TABS = {
	{ "today", "Today", "#6b1c24", "Nobody at the counter, and nothing on the books." }, { "faces", "Faces", "#2b3648", "Nobody has come back yet. They will." }, { "people", "People", "#37493c", "" }, { "places", "Places", "#6b4d24", "" },
	{ "story", "Our story", "#4f2c20", "It has not started yet." }, { "wands", "Wands", "#4a3547", "" }, { "woods", "Woods", "#4d5330", "The shelf is bare. The woods are open at night." },
}

return function(ui, d)
	d = d or {}
	local J = words()
	local root = Theme.stage(ui.canvas, 1800, 980, { name = "Journal", pad = 14 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.6, openSound = "page" }
	local D = function() return ui.data end
	-- the book: a cover, the edges of many pages, two open ones and the gutter between them
	box(root, 14, 12, 1654, 956, { grad = { Theme.hex("#7a3a26"), Theme.hex("#4a1f14"), Theme.hex("#2e120c") }, gradRot = 65, corner = 22, stroke = 4, strokeColor = Theme.hex("#1c0a06"), z = 1, name = "Cover" })
	for _, q in { { 30, 28 }, { 1606, 28 }, { 30, 906 }, { 1606, 906 } } do box(root, q[1], q[2], 46, 46, { grad = { C.brassLight, C.brass, C.brassDark }, gradRot = 50, corner = 8, stroke = 2, strokeColor = C.brassDark, z = 2 }) end
	for i = 1, 4 do box(root, 44 - i * 2, 36 + i, 1594 + i * 4, 908, { color = Theme.shade(C.paperOld, 1 - i * 0.05), corner = 6, z = 2, name = "Edge" }) end
	local left = Theme.parchment(root, 48, 34, 798, 910, { seed = 31, tone = "cream", rot = 0, z = 3, lift = 5, mug = true, shadow = false })
	local right = Theme.parchment(root, 836, 34, 798, 910, { seed = 58, tone = "cream", rot = 0, z = 3, lift = 5, mug = false, shadow = false })
	for i, q in { { 802, 40, 0.9 }, { 822, 26, 0.78 }, { 834, 14, 0.62 } } do box(root, q[1], 40, q[2], 898, { color = C.shadow, trans = q[3], z = 6, name = "Gutter" .. i }) end
	for i = 0, 4 do line(root, 841, 120 + i * 180, 841, 164 + i * 180, 4, Theme.hex("#e9dcb8"), { round = true, z = 7 }) end -- the stitching
	local title = text(left, "", 64, 26, 390, 84, { font = F.title, size = 66, color = INK, v = "m", scaled = true, min = 30 })
	Theme.rule(left, 64, 112, 670, C.inkFaint)
	hollows(left, D(), 474, 52, 32, 7) -- always there: what all of it is for
	local listBox = box(left, 44, 126, 716, 756, { name = "ListBox" })
	local pageBox = box(right, 0, 0, 798, 910, { name = "PageBox" })

	local tab = if LISTS[d.tab or ""] then d.tab else lastTab
	local picked, list, rows, ribbons, look = {}, {}, {}, {}, nil
	if d.sofar then picked.story = "known" end

	-- ── the entry ──────────────────────────────────────────────────────────────────
	local function drawEntry()
		Theme.clear(pageBox)
		look = nil
		local e
		for _, x in list do if x.id == picked[tab] then e = x end end
		if not e then
			for _, t in TABS do if t[1] == tab then text(pageBox, t[4], 120, 330, 560, 200, { font = F.hand, size = 40, color = C.inkSoft, align = "c", v = "m" }) end end
			return
		end
		text(pageBox, if e.known and d.sofar then "So far" else e.title, 70, 40, 660, 96, { font = F.head, size = 58, color = INK, scaled = true, min = 30, v = "m" })
		if e.patterns then
			local next_ = nil -- the first one we have not got: that is the one to go for
			for _, q in e.patterns do if not e.know[q.id] and (not next_ or q.ch < next_.ch) then next_ = q end end
			for i, q in e.patterns do
				local x, y = 66 + (i - 1) % 2 * 346, 150 + (i - 1) // 2 * (if #e.patterns > 18 then 74 else 81)
				local how = if q.learn.stage and Draw.items().stages[q.learn.stage] then "Buy: " .. Draw.items().stages[q.learn.stage].name else string.gsub(q.how, "^Night job", "At night", 1)
				local mine = e.know[q.id] ~= nil
				local w = Draw.wand(pageBox, x + 160, y + 20, 290, { pattern = q.id, id = q.id, wood = PATWOOD[q.row] or "oak", core = "none", rune = "none", handle = q.grip }, { thick = 30, rot = 0, z = 4, shadow = mine, glow = false })
				if not mine and w then
					for _, f in w:GetDescendants() do
						if f:IsA("ImageLabel") then f.ImageColor3, f.ImageTransparency = INK, 0.45 elseif f:IsA("Frame") then f.BackgroundColor3 = INK f.BackgroundTransparency = math.max(f.BackgroundTransparency, 0.45) elseif f:IsA("UIGradient") then f:Destroy() end
					end
				end
				text(pageBox, if mine then q.name elseif q == next_ then "Next: " .. how else how, x, y + 34, 326, 36, { font = if mine then F.head else F.hand, size = if mine then 27 else 25, color = if mine then INK elseif q == next_ then C.inkRed else C.inkSoft, align = "c", v = "m", scaled = true, min = 19, name = "Pattern_" .. q.id })
			end
			return
		end
		if e.known then
			local row, says = hollows(pageBox, D(), 72, 146, 66, 14)
			local y, step = 172, 118
			if row then
				text(pageBox, says, 72, 218, 660, 44, { font = F.italic, size = 32, color = C.inkSoft, v = "m", scaled = true, min = 24 })
				y, step = 278, 101
			end
			local newest = 0
			for i, k in e.known do if k.text then newest = i end end
			for i, k in e.known do
				local at = y + (i - 1) * step
				if i > 1 then line(pageBox, 76, at - 2, 724, at - 2, 1.5, C.inkFaint, { trans = 0.55, z = 2 }) end
				if k.text then
					Doodles.engrave(pageBox, Doodles.faces[k.thing], 76, at + 4, step - 10, if i == newest then INK else INK:Lerp(C.paperOld, 0.25), true, if Theme.device() == "touch" then 3 else nil)
					text(pageBox, k.text, 76 + step + 6, at, 646 - step, step - 4, { font = F.hand, size = 35, color = if i == newest then C.inkRed else INK, v = "m", wrap = true, scaled = true, min = 25, z = 3, name = "Known" .. i })
				else -- there is something here still to be found out
					box(pageBox, 76 + step / 2 - 5, at + step / 2 - 1, step * 0.62, step * 0.62, { anchor = { 0.5, 0.5 }, corner = 0.5, trans = 1, stroke = 2, strokeColor = C.inkFaint, strokeTrans = 0.45, z = 3 })
					text(pageBox, "?", 76, at, step - 10, step - 4, { font = F.hand, size = 44, color = C.inkFaint, align = "c", v = "m", z = 3 })
					line(pageBox, 76 + step + 10, at + step * 0.62, 690 - 40 * (i % 3), at + step * 0.62, 2, C.inkFaint, { trans = 0.6, z = 2 })
				end
			end
			return
		end
		if e.wand then
			local w = e.wand
			Draw.wand(pageBox, 400, 220, 610, w, { thick = 64, rot = -3, z = 4 })
			local wood, core = Draw.mat(w.wood), Draw.mat(w.core)
			text(pageBox, `{w.tier or "A wand"}, {wood.name}{if w.core and w.core ~= "none" then ` and {string.lower(core.name)}` else ""}`, 70, 290, 660, 46, { font = F.italic, size = 30, color = C.inkSoft, scaled = true, min = 20 })
			Draw.traits(pageBox, w, 76, 350, 420, { n = 3, row = 46 })
			local y = 504
			text(pageBox, `Worth about {w.value or "?"}. {string.upper(string.sub(Mark.of(w), 1, 1))}{string.sub(Mark.of(w), 2)}.`, 70, y, 660, 44, { font = F.hand, size = 32, color = INK, scaled = true, min = 22 })
			-- how it fights (Shared/WandArts): the core decides, the rune adds a twist
			local ok, art = pcall(function() return require(Shared.WandArts).of(w) end)
			y += 54
			if ok then
				line(pageBox, 72, y, 724, y, 1.5, C.inkFaint, { trans = 0.5, z = 2 })
				for i, q in { { "Cast", art.light, "Tap" }, { "Cast", art.heavy, "Hold" } } do
					local at = y + 8 + (i - 1) * 78
					text(pageBox, q[3], 72, at + 4, 78, 40, { font = F.italic, size = 27, color = C.inkSoft, v = "m" })
					text(pageBox, q[2].name, 152, at, 570, 42, { font = F.head, size = 38, color = C.inkRed, v = "m", scaled = true, min = 26, name = if i == 1 then "Light" else "Heavy" })
					text(pageBox, q[2].text, 152, at + 38, 570, 38, { font = F.hand, size = 29, color = INK, scaled = true, min = 21, v = "m" })
				end
				if art.rune then text(pageBox, "Its rune: " .. art.rune.text, 72, y + 164, 650, 34, { font = F.italic, size = 25, color = C.inkSoft, scaled = true, min = 19, v = "m" }) end
				y += 202
			end
			local marks = w.marks or {}
			local last = marks[#marks]
			text(pageBox, if last then "·  " .. (last.text or "") else w.history or "Not a mark on it.", 70, y, 660, 44, { font = F.hand, size = 27, color = if last then C.inkRed else C.inkSoft, scaled = true, min = 19, v = "m" })
			if Closeup.can(ui) then
				look = Theme.brassButton(pageBox, 250, 806, 300, 76, { text = "Look closer", size = 36, name = "Look", on = function() Closeup.open(ui, p, w) end })
			end
			return
		end
		if e.mat then
			local m = e.mat
			box(pageBox, 92, 172, 150, 150, { grad = { Theme.shade(Theme.hex(m.color or "#8a6a48"), 1.25), Theme.hex(m.color or "#8a6a48"), Theme.shade(Theme.hex(m.color or "#8a6a48"), 0.6) }, gradRot = 55, corner = if m.kind == "wood" then 14 else 0.5, stroke = 5, strokeColor = INK, z = 3 })
			if m.kind == "wood" then for i = 1, 3 do line(pageBox, 104, 172 + i * 36, 230, 166 + i * 38, 3, Theme.shade(Theme.hex(m.color or "#8a6a48"), 0.55), { round = true, z = 4, trans = 0.35 }) end end
			text(pageBox, `{e.n} left`, 270, 176, 420, 56, { font = F.bold, size = 44, color = INK, v = "m" })
			text(pageBox, m.desc or "", 270, 234, 450, 96, { font = F.italic, size = 27, color = C.inkSoft, scaled = true, min = 19 })
			text(pageBox, e.text, 70, 372, 660, 240, { font = F.hand, size = 40, color = INK, lh = 1.1, scaled = true, min = 26 })
			local t, best = m.aff or {}, Draw.topAffs(m.aff or {}, 3)
			if #best > 0 and (t[best[1].id or best[1][1] or ""] or 1) ~= 0 then Draw.traits(pageBox, { aff = t }, 76, 640, 420, { n = 3, row = 46 }) end
			return
		end
		local big = Doodles.big(e.doodle) -- an engraving is worth the room
		Doodles.draw(pageBox, e.doodle, if big then 196 else 262, if big then 132 else 146, if big then 408 else 276, INK)
		text(pageBox, e.text, 70, if big then 556 else 432, 660, if big then 226 else 330, { font = F.hand, size = 41, color = INK, lh = 1.1, scaled = true, min = 26 })
		if e.note then text(pageBox, e.note, 70, 776, 660, 50, { font = F.handBold, size = 31, color = C.inkRed, scaled = true, min = 22 }) end
	end
	-- a line that nobody wrote: from the second chapter on, on one day in three, always the same line all that day
	local function drawMargin()
		local day, ch = D().day or 1, D().chapter or 1
		if tab ~= "today" or ch < 2 or day % 3 ~= 0 then return end
		local s = MARGIN[(day // 3 - 1) % #MARGIN + 1]
		text(pageBox, s, 380, 846, 380, 44, { font = F.child, size = 30, color = OTHER, align = "r", rot = -3, scaled = true, min = 20, z = 5, name = "Margin" })
	end

	-- ── the list ───────────────────────────────────────────────────────────────────
	local function pick(id, quiet)
		picked[tab] = id
		for k, b in rows do b.on.Visible = k == id end
		drawEntry()
		drawMargin()
		if not quiet then Theme.sound("quill", { vol = 0.35 }) end
	end
	local function drawList()
		Theme.clear(listBox)
		rows = {}
		list = LISTS[tab](D(), J)
		seen[tab] = #list
		local thumb = Theme.device() == "touch" -- fewer lines, each one easy to hit
		local s = Theme.scroll(listBox, 0, 0, 716, 756, { gap = 6, z = 4 })
		local head, n = nil, 0
		for i, e in list do
			if e.head and e.head ~= head then
				head = e.head
				n += 1
				local h = text(s, head, 0, 0, 660, 46, { font = F.italic, size = 27, color = C.inkFaint, v = "b" })
				h.LayoutOrder = n
			end
			n += 1
			local tall = if e.short then (if thumb then 104 else 92) elseif thumb then 98 else 66
			local b = Theme.button(s, 0, 0, 672, tall, { name = "Row_" .. tostring(e.id), on = function() pick(e.id) end })
			b.LayoutOrder = n
			local on = box(b, 0, 0, 672, tall, { color = Theme.hex("#e8c987"), trans = 0.35, corner = 8, z = 1, name = "On" })
			on.Visible = false
			if e.mat then box(b, 14, 16, 34, 34, { color = Theme.hex(e.mat.color or "#8a6a48"), corner = if e.mat.kind == "wood" then 6 else 0.5, stroke = 2, strokeColor = INK, z = 3 })
			elseif e.wand then box(b, 14, 28, 36, 10, { color = Theme.hex(Draw.mat(e.wand.wood).color or "#8a6a48"), corner = 0.5, stroke = 2, strokeColor = INK, z = 3, rot = -14 })
			else line(b, 20, tall / 2, 38, tall / 2, 4, C.inkRed, { round = true, z = 3 }) end
			text(b, e.title, 64, 0, if e.wand or e.mat then 480 else 596, if e.short then 40 else tall, { font = if e.short then F.italic else F.head, size = if e.short then 25 elseif thumb then 43 else 37, color = if e.short then C.inkFaint else INK, v = "m", scaled = true, min = 20, z = 3 })
			if e.short then text(b, e.text, 64, 36, 596, 54, { font = F.hand, size = 29, color = INK, v = "m", scaled = true, min = 18, z = 3 }) end
			if e.wand then text(b, tostring(e.wand.grade or ""), 556, 0, 100, tall, { font = F.bold, size = 38, color = C.inkRed, align = "r", v = "m", z = 3 }) end
			if e.mat then text(b, `x{e.n}`, 556, 0, 100, tall, { font = F.bold, size = 32, color = C.inkSoft, align = "r", v = "m", z = 3 }) end
			rows[e.id] = { b = b, on = on }
		end
		if not rows[picked[tab] or ""] then picked[tab] = list[1] and list[1].id or nil end
		pick(picked[tab], true)
	end

	-- ── the ribbons ─────────────────────────────────────────────────────────────────
	local function count(id) return #LISTS[id](D(), J) end
	local function markRibbons()
		for id, r in ribbons do
			r.b.Position = UDim2.fromOffset(if id == tab then 1626 else 1604, r.y)
			r.b.ZIndex = if id == tab then 9 else 0
			r.dot.Visible = id ~= tab and count(id) > (seen[id] or 0) and seen[id] ~= nil
		end
	end
	local function turn(id, quiet)
		if not LISTS[id] then return end
		tab, lastTab = id, id
		for _, t in TABS do if t[1] == id then title.Text = if id == "today" then `Day {D().day or 1}` else t[2] end end
		drawList()
		markRibbons()
		if not quiet then
			Theme.sound("page")
			Theme.pop(pageBox, 0.985)
		end
	end
	for i, t in TABS do
		local y = 74 + (i - 1) * 118
		local b = Theme.button(root, 1604, y, 172, 96, { name = "Ribbon_" .. t[1], z = 0, on = function() turn(t[1]) end })
		local col = Theme.hex(t[3])
		-- a strip of old leather: worn pale along its edges, stitched, its end cut to a point
		box(b, 0, 0, 148, 96, { grad = { Theme.shade(col, 0.55), Theme.shade(col, 1.05), Theme.shade(col, 0.92) }, gradRot = 0, corner = 3, stroke = 1.5, strokeColor = Theme.shade(col, 0.4), z = 1 })
		box(b, 148, 48, 67, 67, { color = Theme.shade(col, 0.92), rot = 45, anchor = { 0.5, 0.5 }, z = 0 })
		box(b, 0, 0, 148, 5, { color = Theme.shade(col, 1.75), trans = 0.55, z = 2 })
		box(b, 0, 91, 148, 5, { color = C.shadow, trans = 0.6, z = 2 })
		for _, o in { 11, 84 } do Theme.dashes(b, 34, o, 148, o, 2, Theme.hex("#c9a76a"), { z = 2, trans = 0.3, dash = 9, gap = 7 }) end
		text(b, t[2], 70, 0, 98, 96, { font = F.head, size = 31, color = C.waxCandle, v = "m", align = "c", scaled = true, min = 16, z = 3 })
		local dot = box(b, 142, 6, 24, 24, { color = C.lantern, corner = 0.5, stroke = 3, strokeColor = C.wax, z = 5 })
		dot.Visible = false
		ribbons[t[1]] = { b = b, dot = dot, y = y }
	end
	for _, t in TABS do if seen[t[1]] == nil then seen[t[1]] = count(t[1]) end end
	Theme.closeButton(root, 1744, 32, function() ui.close() end)
	turn(tab, true)
	p.first = if rows[picked[tab] or ""] then rows[picked[tab]].b else ribbons[tab].b

	local function selected() local s = game:GetService("GuiService").SelectedObject return s and s:IsDescendantOf(root) and s or nil end
	local function reselect(b) if b and selected() then game:GetService("GuiService").SelectedObject = b end end
	function p.action(a)
		if p.closeup then return end
		if a ~= "Next" and a ~= "Prev" then return end
		local at = 1
		for i, t in TABS do if t[1] == tab then at = i end end
		local had = selected()
		turn(TABS[(at - 1 + (if a == "Next" then 1 else -1)) % #TABS + 1][1])
		if had then game:GetService("GuiService").SelectedObject = if rows[picked[tab] or ""] then rows[picked[tab]].b else ribbons[tab].b end
	end
	function p.back() return Closeup.back(p) end
	function p.reopen(q) if q and LISTS[q.tab or ""] then turn(q.tab) end end
	function p.update(patch)
		if p.closeup or not patch then return end
		local mineToo = tab == "today" and (patch.customer ~= nil or patch.order ~= nil or patch.records ~= nil or patch.day ~= nil)
		if mineToo or (tab == "wands" and patch.wands) or (tab == "woods" and patch.materials) or patch.chapter ~= nil or (tab == "story" and patch.flags) then
			local s = selected()
			local name = s and s.Name
			turn(tab, true)
			if name then reselect(root:FindFirstChild(name, true) or ribbons[tab].b) end
		else markRibbons() end
	end
	return p
end
