--!nocheck
local Stub = require("./stub")
local S = {}
local L = {}
function L.medal(W) -- the card at the end of a night. Owner: nights
	W.require("src/client/Missions/_ui").medal({ grade = "silver", prize = { name = "Ghostwood", n = 1 }, best = "bronze", tip = "Raise your ward just before a fireball lands: it goes back", rows = {
		{ text = "Stopped its fire, or went through it", k = 1, n = "3" }, { text = "Fireballs sent back", k = 0.33, n = "1 of 3" }, { text = "In time with its heart", k = 0.62, n = "best run 8" }, { text = "Never thrown", k = 0.67, n = "thrown 1" } } })
	W.step(3)
end
function L.nightlean(W) -- how one leans, on the very first ride, with the cast hint under it. Owner: nights
	local Ui = W.require("src/client/Missions/_ui")
	Ui.lean().at(-0.7)
	Ui.hint({ action = "Cast", text = "Blast it!" })
	W.step(1.5)
end
function L.nighthaul(W) -- home from the first night: what came along
	local M = W.require("src/shared/Items").materials
	W.require("src/client/Missions/_ui").haul({ first = true, good = "New at the bench: troll whisker. 12% more luck in every wand from now on.", list = { { m = M.oak, n = 5 }, { m = M.resin, n = 2 }, { m = M.feather, n = 1 }, { m = M.ash, n = 1 } } })
	W.step(4)
end
function L.nighthint(W) -- the three discs a night points at
	local Ui = W.require("src/client/Missions/_ui")
	for i, q in { { "Jump", "Look behind you" }, { "Move", "Up on a stone!" }, { "Dodge", "Get out from under it!" } } do
		Ui.hint({ action = q[1], text = q[2] })
		local g = W.playerGui:FindFirstChild("MissionGui")
		for _, c in g:GetDescendants() do if c.Name == "Instrument" and not c:GetAttribute("Put") then c:SetAttribute("Put", true) c.Position -= W.env.UDim2.fromOffset(0, (i - 1) * 90) end end
	end
	W.step(1.5)
end
function L.medalgold(W)
	W.require("src/client/Missions/_ui").medal({ grade = "gold", prize = { name = "Yew", n = 2 }, red = true, rows = { { text = "Rings", k = 0.94, n = "17 of 18" }, { text = "Through the very middle", k = 0.9, n = "11" }, { text = "In a row", k = 1, n = "12" }, { text = "Ahead of the dark", k = 1, n = "never caught" } } })
	W.step(3)
end
function L.theme(W)
	local T = W.require("src/client/UI/Theme")
	local g = T.new("ScreenGui", { Name = "T", Parent = W.playerGui })
	local c = T.canvas(g)
	T.desk(c, 0, 0, 1920, 1080)
	local p = T.parchment(c, 80, 80, 560, 640, { seed = 4, rot = -1.5, z = 10 })
	T.text(p, "Leave to Carry a Wand", 40, 40, 480, 70, { font = T.F.head, size = 46, align = "c" })
	T.rule(p, 60, 120, 440)
	T.text(p, "The bearer may wave, flourish and point, but not at horses, bishops or the weather.", 50, 150, 460, 200, {})
	T.text(p, "It must light candles. It must not light curtains.", 50, 300, 460, 200, { font = T.F.hand, size = 36, color = T.ink[1] })
	T.waxSeal(p, 430, 540, 150, { letter = "V" })
	local q = T.parchment(c, 700, 90, 420, 300, { tone = "old", seed = 9, rot = 2, z = 10 })
	T.text(q, "Old & stained", 30, 30, 360, 60, { font = T.F.news, size = 50 })
	T.parchment(c, 1160, 60, 340, 220, { tone = "grey", seed = 2, z = 10 })
	T.parchment(c, 1540, 60, 300, 220, { tone = "blue", seed = 3, z = 10, lines = 34 })
	T.ribbon(c, 740, 440, 460, 76, { text = "Masterpiece", z = 12 })
	T.brassButton(c, 720, 580, 380, 84, { text = "Open the shop", action = "Confirm", z = 12 })
	T.brassButton(c, 1130, 580, 330, 84, { text = "Call the guards", color = "red", action = "Alt", z = 12 })
	T.brassButton(c, 1490, 580, 330, 84, { text = "Very well", color = "green", z = 12 })
	local b = T.paperButton(c, 720, 700, 560, 74, { text = "When does a baker start work?", z = 12, rot = -1 })
	T.paperButton(c, 720, 800, 560, 74, { text = "Come far?", z = 12, rot = 0.7, seed = 7 })
	local off = T.brassButton(c, 1320, 700, 330, 74, { text = "Not yet", z = 12 })
	T.enable(off, false)
	local set = T.meter(c, 1320, 820, 420, 40, { color = T.C.bottle, z = 12 })
	set(0.6, true)
	local inner = T.woodFrame(c, 1240, 310, 580, 230, { z = 11 })
	T.text(inner, "Lantern Lane", 0, 0, 512, 162, { font = T.F.title, size = 80, color = T.C.honey, align = "c", v = "m" })
	T.closeButton(c, 1840, 60)
	T.pushFocus(c, b)
	W.step(1)
end
-- the whole client UI, booted the way init.client does it
local function boot(W, state)
	local CS = W.require("src/client/ClientState")
	CS.init()
	local UI = W.require("src/client/UI")
	UI.init()
	UI.start()
	W.fire("State", state, true)
	W.UI = UI
	W.step(0.1)
	return UI
end
S.boot = boot
local two = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, down = false, where = "Shop" }, ["2"] = { name = "Marlow", coat = 2, ready = true, hp = 80, maxHp = 100, down = false, where = "Shop" } }
S.players = two
function L.title(W)
	boot(W, { phase = "Title", players = two, title = { host = "1", hostName = "Jo", ready = true, save = { day = 7, stage = 2, chapter = 2, coins = 143, shop = "Market cart" } } })
	W.step(3)
end
function L.titlenew(W)
	boot(W, { phase = "Title", players = { ["1"] = two["1"] }, title = { host = "1", ready = true } })
	W.step(3)
end
function L.title_away(W)
	boot(W, { phase = "Title", players = two, title = { host = "2", hostName = "Marlow", ready = true, idle = true } })
	W.step(3)
end
function L.dialogue(W)
	boot(W, { phase = "Day", players = two })
	W.fire("Dialogue", { speaker = "ambrose", text = "I'll take the worst one you have. Good ones get lonely; nobody ever buys them a drink.", key = "k1", scene = "ambrose_first", i = 2, n = 3, auto = 20, choices = { { id = "honest", text = "They're all the worst one." }, { id = "sell", text = "This one only bites a bit." } } })
	W.step(5)
end
function L.say(W)
	boot(W, { phase = "Night", players = two })
	W.fire("Dialogue", { speaker = "tansy", text = "Mind the roots. They mind you.", key = "k1", auto = 20 })
	W.step(4)
end
-- plays a bench step with a decent bot up to a point, then holds still for the photograph
local function bench(step, wood, core, rune, secs, opts)
	return function(W)
		opts = opts or {}
		local players = table.clone(two)
		local UI = boot(W, { phase = "Dawn", players = players, upgrades = {}, crafting = opts.coop and { j7 = { maker = "1", coop = true, roles = { ["1"] = { step }, ["2"] = { "flick" } }, done = {} } } or nil })
		W.fire("CraftBegin", { jobId = "j7", wood = wood, core = core, design = { rune = rune, handle = "cord", length = 11 }, steps = { step }, coop = opts.coop })
		W.step(opts.teach or 3.6)
		if not opts.teach then S.play(W, UI, secs, opts.bad) end
	end
end
function S.play(W, UI, secs, bad) -- drives whatever step is up, through the real input path
	local t = 0
	while t < secs do
		local d = UI.current == "Bench" and W.panel().debug()
		if d and d.running and d.V then
			local s = d.V.sim
			if d.V.name == "Carve" then W.move = W.v2(0, math.clamp((s:line(math.min(1, s.x + 0.02)) - s.edge) * 6 - (bad or 0), -1, 1))
			elseif d.V.name == "Core" then
				W.move = W.v2(math.clamp(-s.px * 2.4 - s.vx * 0.35, -1, 1), math.clamp(-s.py * 2.4 - s.vy * 0.35, -1, 1))
				if s.wind > 0.6 and not bad then W.press("Confirm") end
			elseif d.V.name == "Bind" then
				local q = s.pts[math.min(s.n, s.i + 5)]
				local dx, dy = q[1] - s.x, q[2] - s.y
				local l = math.max(1e-4, math.sqrt(dx * dx + dy * dy))
				W.move = W.v2(dx / l * 0.85, -dy / l * 0.85)
			else
				local b = s.beats[s.i]
				if b and s.t >= b.at - 0.02 then W.press("Confirm") end
			end
		else W.move = W.v2(0, 0) end
		W.step(1 / 60)
		t += 1 / 60
	end
end
-- the same games over the long bench (client/CraftStage): the picture behind comes from --bg, a frame of tools/walk_film
local function long(f) return function(W)
	W.mods["src/client/CraftStage"] = { open = function() return true end, work = function() end, done = function() return true end, beat = function() return false end, pixel = function() return nil end, close = function() end }
	f(W)
end end
L.carve = bench("carve", "oak", "whisker", "clover", 5)
L.walkcarve = long(bench("carve", "oak", "whisker", "clover", 5))
L.walkcore = long(bench("core", "willow", "phoenix", "leaf", 3.1))
L.walkbind = long(bench("bind", "birch", "dragon_tempest", "leaf", 5.2))
L.walkflick = long(bench("flick", "oak", "phoenix", "leaf", 3))
-- the hand games in the room (UI/PlayView). play_<step>_<cart or shop 1..8>, _new = with the card that teaches it. The picture behind comes from tools/play_film
local LESSON = 1
local function hands(step, level, teach) return function(W)
	local Play = W.require("src/shared/CraftPlay")
	W.mods["src/client/CraftStage"] = { open = function() return true end, work = function() end, done = function() return true end, beat = function() return false end, pixel = function() return nil end, close = function() end, over = function() end, burst = function() end, say = function() end, shake = function() end,
		walker = function()
			local id = function(cf) return cf end
			return { S = 4, M = id, g = {} }
		end, play = function() return true end, live = function() return true end }
	boot(W, { phase = "Dawn", players = table.clone(two), upgrades = { cart2 = level >= 2, cart3 = level >= 3 }, stage = if level > 3 then level - 2 else 1 })
	if teach == "second" then -- the second wand of the first day: the ring alone; second_<step>_15, and _70 = stuck for a while
		W.fire("State", { day = 1 }, false)
		W.fire("CraftBegin", { jobId = "j7", wood = "ash", core = "feather", design = { rune = "none", handle = "cord", length = 11 }, steps = { step } })
		return W.step(1.2 + LESSON)
	end
	if teach == "lesson" then
		W.fire("CraftBegin", { jobId = "j7", wood = "ash", core = "feather", design = { rune = "none", handle = "cord", length = 11 }, steps = { step }, tutorial = true })
		return W.step(1.2 + LESSON)
	end
	W.fire("CraftBegin", { jobId = "j7", wood = "oak", core = "phoenix", design = { rune = "leaf", handle = "resin", length = 11 }, steps = { step } })
	W.step(if teach then 1.9 else 4.2)
end end
-- the very first wand, with the hand of light (UI/Lesson): lesson_<step>_<tenths of a second>. The picture behind: PLACE=Workcart lune run tools/play_film "carve:1:none:1:finger@0.7" ...
for _, id in { "carve", "core", "bind", "flick" } do for _, at in { 15, 70 } do L["second_" .. id .. "_" .. at] = function(W) LESSON = at / 10 hands(id, 1, "second")(W) end end end
for _, id in { "carve", "core", "bind", "flick" } do for _, at in { 7, 15, 25 } do L["lesson_" .. id .. "_" .. at] = function(W)
	LESSON = at / 10
	hands(id, 1, "lesson")(W)
end end end
for _, id in { "core", "bind", "flick" } do for i = 1, 8 do L["play_" .. id .. "_" .. i] = hands(id, i) L["play_" .. id .. "_" .. i .. "_new"] = hands(id, i, true) end end
L.luck = function(W)
	local UI = boot(W, { phase = "Dawn", players = table.clone(two), upgrades = { cart2 = true }, stage = 1, materials = { ash = 6, feather = 3, oak = 2 }, flags = { wandsMade = 6 } })
	UI.open("Workbench")
	W.step(2)
end
L.carvebad = bench("carve", "yew", "whisker", "clover", 3.2, { bad = 0.55 })
L.carveteach = bench("carve", "ash", "feather", "spark", 0, { teach = 1.6 })
L.core = bench("core", "willow", "phoenix", "leaf", 3.1)
L.corewind = bench("core", "birch", "dragon_cinder", "leaf", 1.45, { bad = 1 })
L.corefeather = bench("core", "ash", "feather", "leaf", 2.6, { coop = true })
L.bind = bench("bind", "birch", "dragon_tempest", "crown", 5.2)
L.bind2 = bench("bind", "willow", "unicorn_given", "clover", 2.2)
L.flick = bench("flick", "ash", "phoenix", "spark", 3.55)
L.benchend = bench("carve", "twig", "none", "none", 8.6)
-- ── certificate … ending ─────────────────────────────────────────────────────────────────────────────────
S.wands = {
	w1 = { id = "w1", name = "The Unruly Fallen Oak", wood = "oak", core = "whisker", rune = "spark", handle = "brass", length = 12, grade = 81, tier = "Superb", temper = 0.5, aff = { care = 0.1, power = 0.9, precision = 0.15, luck = 0.2, nature = 0.3, mischief = 0.55 }, value = 96, power = 60, given = false, maker = "Marlow", history = "Made on day 6. It has already broken a cup." },
	w2 = { id = "w2", name = "The Patient Ash", wood = "ash", core = "feather", rune = "mending", handle = "cord", length = 10, grade = 55, tier = "Decent", temper = -0.3, aff = { care = 0.8, power = 0, precision = 0.5, luck = 0.25, nature = 0.1, mischief = 0 }, value = 31, power = 22, given = false, maker = "Jo", history = "" },
	w3 = { id = "w3", name = "A Sideways Twig", wood = "twig", core = "none", rune = "none", handle = "bare", length = 8, grade = 12, tier = "Dud", temper = 0.1, aff = { care = 0, power = 0, precision = 0, luck = 0, nature = 0.3, mischief = 0.3 }, value = 3, power = 4, given = false, maker = "Jo", history = "" },
	w4 = { id = "w4", name = "The Kindly Unicorn Birch", wood = "birch", core = "unicorn_given", rune = "clover", handle = "resin", length = 13, grade = 93, tier = "Masterpiece", temper = -0.7, aff = { care = 1, power = 0.1, precision = 0.6, luck = 0.7, nature = 0.5, mischief = 0 }, value = 240, power = 70, given = true, maker = "Jo & Marlow", history = "The hair was given, not taken." },
}
S.cert = { day = 6, date = "6 October 312", stage = 3, shop = "The Crooked Wand", takings = 187, costs = 46, pay = 38, bounty = 25, sold = 4, refused = 1, hushedCaught = 1, hushedMissed = 0, innocentsAccused = 0, bestWand = { name = "The Unruly Fallen Oak", tier = "Superb", grade = 81, maker = "Marlow" },
	happiest = { name = "Dorcas Nettleship", text = "It lit the stove before I had asked. I have not been that surprised since the wedding." }, grade = { id = "fine", title = "Commendable", line = "The Guild has seen worse. It has seen a good deal worse." }, score = 74,
	awards = { { player = "Jo", title = "Silver Tongue", text = "Jo sold 3, some of them on purpose." }, { player = "Marlow", title = "Most Wands Exploded", text = "Marlow: 2. The ceiling asks for a word." }, { player = "Marlow", title = "Sharpest Eye", text = "Marlow noticed five things and mentioned four." } },
	remark = "You hum while you carve. I noticed it from the corner. Do not stop on my account.", letterhead = "The Guild of Wandmakers  ·  The Guildhall, Tallow Street, Crookwick", signature = "Vesper Hollow", hand = "hook", players = { "Jo", "Marlow" }, recaps = {}, first = false }
local function closing(o)
	local s = { phase = "Closing", players = two, day = 6, stage = 3, chapter = 3, coins = 212, rep = 61, wands = S.wands, upgrades = { whetstone = true, teapot = true, sandwich_board = true, cushion = true }, flags = {}, countdown = { at = 1e6 + 118, label = "Locking up", ready = 1, need = 2 } }
	for k, v in o or {} do s[k] = v end
	return s
end
S.closing = closing
local function cert(o, secs)
	return function(W)
		boot(W, closing())
		local c = table.clone(S.cert)
		for k, v in o or {} do c[k] = v end
		W.fire("Certificate", c)
		W.step(secs or 11)
	end
end
L.certificate = cert()
local function cata(o, act) return function(W) boot(W, closing(o)) W.fire("Open", "Catalogue", {}) W.step(1.2) if act then act(W) end end end
L.catalogue = cata({ stage = 3, coins = 812, flags = { missions = { glade = { n = 1, tries = 1 } } } })
L.cataloguehint = cata({ stage = 4, coins = 40, flags = { missions = {} } })
L.cataloguestreet = cata({ stage = 2, chapter = 2, coins = 300, upgrades = {}, flags = { missions = { wood = { n = 1, tries = 1 } } } })
L.certificatemid = cert(nil, 6.9)
L.certificatebrack = cert({ hand = "round", signature = "M. Brack, Constable", letterhead = "The Crookwick Watch", remark = "", awards = {}, bounty = 0, hushedMissed = 2, sold = 17, score = 20, grade = { title = "Troll-brained", line = "With apologies to trolls." } })
-- every wand pattern on one sheet, as Draw.wand draws it (furnace chat)
L.wandshapes = function(W)
	local T, D = W.require("src/client/UI/Theme"), W.require("src/client/UI/Draw")
	local pg = T.parchment(T.canvas(T.new("ScreenGui", { Name = "T", Parent = W.playerGui })), 60, 50, 1800, 980, { seed = 3 })
	local Items, n = D.items(), 0
	local woods, cores, runes = { "twig", "ash", "oak", "willow", "birch", "yew", "heartwood", "emberwood", "ghostwood", "stormpine" }, { "none", "feather", "whisker", "serpent", "phoenix", "unicorn_given" }, { "spark", "leaf", "moon", "none", "crown" }
	for _, p in Items.patterns do
		if p.art then
			n += 1
			local x, y = if n % 2 == 1 then 460 else 1340, 110 + (n - 1) // 2 * 185
			D.wand(pg, x, y, 760, { pattern = p.id, wood = woods[n], core = cores[n % 6 + 1], rune = runes[n % 5 + 1], id = p.id }, { thick = 74 })
			T.text(pg, p.name, x - 370, y + 46, 500, 40, { font = T.F.hand, size = 30 })
		end
	end
	W.step(0.3)
end
-- the notebook (furnace chat)
local function journal(tab, o) return function(W) boot(W, closing({ phase = "Day", day = 9, chapter = 4, stage = 4, materials = { oak = 3, ash = 1, feather = 2, whisker = 1, brass = 4 }, flags = { firstWand = true, seen_c2_dawn1 = true, seen_wand_back = true, seen_c3_dawn1 = true, list_found = true }, customer = { id = "c1", name = "Osric Pell", stage = "talking", want = { text = "Something for lighting the stove, that will not argue." }, clues = { { id = "k1", channel = "look", text = "His breath smokes, and he is standing by the stove." }, { id = "k2", channel = "talk", text = "Says the coach came in on Thursday." } } }, records = { { day = 8, name = "Mrs Pobjoy", wand = "The Patient Ash", outcome = "sold", truth = "honest" } } })) W.fire("Open", "Journal", { tab = tab }) W.step(1.4) end end
L.journal_patterns = function(W)
	boot(W, closing({ phase = "Day", day = 7, chapter = 3, stage = 3, wands = S.wands, flags = { firstWand = true, patterns = { twig = 1, butter = 1, chair = 1, penny = 3, twins = 4, left = 3, point = 2, fern = 6 } } }))
	W.fire("Open", "Journal", { tab = "wands" })
	W.step(1.4)
end
for _, t in { "today", "signs", "people", "places", "story", "wands", "woods" } do L["journal_" .. t] = journal(t) end
for k, q in { { 1, 1, {}, {} }, { 4, 3, { seen_wand_back = true, seen_c3_dawn1 = true, list_found = true }, { "oak", "wood", "bridge", "glade" } }, { 6, 6, { seen_wand_back = true, seen_c3_dawn1 = true, list_found = true, confessed = true, dragonDone = true }, { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon" } } } do
	L["journal_known" .. k] = function(W)
		local flags = table.clone(q[3]) flags.seen_hollow_first, flags.missions, flags.seven, flags.firstWand = true, {}, {}, true
		for i, id in q[4] do flags.missions[id] = { n = 1 } if i < #q[4] or k == 3 then flags.seven[id] = true end end
		boot(W, closing({ phase = "Day", day = 3 + k * 5, chapter = q[1], stage = q[2], flags = flags })) W.fire("Open", "Journal", { tab = "story" }) W.step(1.4)
	end
end
-- a saved shop is loaded: from the title into the day, and the notebook opens by itself
L.sofar = function(W)
	boot(W, { phase = "Title", players = two, title = { saved = true } })
	W.fire("State", closing({ phase = "Dawn", day = 12, chapter = 3, stage = 3, flags = { firstWand = true, seen_hollow_first = true, seen_wand_back = true, seen_c3_dawn1 = true, seven = { oak = true, wood = true }, missions = { oak = { n = 1 }, wood = { n = 1 }, bridge = { n = 1 } } } }), true)
	W.step(6)
end
L.sofar_new = function(W) -- a new shop: nothing to look back on
	boot(W, { phase = "Title", players = two })
	W.fire("State", closing({ phase = "Dawn", day = 1, chapter = 1, stage = 1, flags = {} }), true)
	W.step(8)
end
L.journal_troll = function(W) L.journal_people(W) W.ev(W.playerGui:FindFirstChild("Row_grumbold", true), "Activated"):Fire() W.step(1) end
-- the reveal (old PM chat): a marked wand, a clean one, and one that burst
local function reveal(o) return function(W) boot(W, closing({ phase = "Day" })) local r = { wand = table.clone(S.wands.w1), by = "Marlow", exploded = false, coop = false } for k, v in o or {} do r[k] = v end W.fire("CraftReveal", r) W.step(1.5) end end
L.reveal = function(W) local w = table.clone(S.wands.w1) w.marks = { { step = "carve", kind = "gouge", text = "A gouge where the knife went in too far.", at = 0.3 }, { step = "core", kind = "short", text = "The core sits short of the tip." }, { step = "bind", kind = "hasty", text = "The rune was burnt in a hurry: pale at one end." } } reveal({ wand = w })(W) end
L.revealclean = reveal({ coop = true, by = "Jo & Marlow" })
L.reveallate = function(W) L.revealclean(W) W.step(12) end
L.revealburst = reveal({ exploded = true })
-- the real Hud over an empty room (hands and interface): hud (a day), hudnight (a job, hurt, a note, a line said)
local function hud(state, act) return function(W)
	local device = W.controls.device
	local R3 = require("@lune/roblox")
	W.mods["src/client/Hud"] = nil
	local sig = function() return { Connect = function() return { Disconnect = function() end } end } end
	local press = {} -- W.press2("Triggered", prompt): as if a button were pressed on something
	local function on(n) return { Connect = function(_, fn) press[n] = fn return { Disconnect = function() end } end } end
	W.press2 = function(n, ...) press[n](...) end
	W.services.ProximityPromptService = { PromptShown = on("Shown"), PromptHidden = on("Hidden"), PromptTriggered = on("Triggered"), PromptButtonHoldBegan = on("Began"), PromptButtonHoldEnded = on("Ended") }
	W.services.Lighting = W.services.Lighting or W.inst("Folder")
	W.services.Players.PlayerRemoving = W.services.Players.PlayerRemoving or sig()
	W.get = W.get or {}
	W.get.IsTenFootInterface = function() return function() return device ~= "touch" end end
	local nop = function() end
	W.mods["src/client/Camera"] = { mode = "play", cframe = R3.CFrame.new(0, 5, 0), body = { speed = 0, down = 0 }, setUIMode = nop, shake = nop, kick = nop, punchFov = nop }
	W.played = {}
	W.mods["src/client/Viewmodel"] = { play = function(n) table.insert(W.played, n) end, stop = function(n) table.insert(W.played, "-" .. n) end, canPlay = function() return false end, event = { Connect = nop } }
	W.mods["src/client/DayWonder"] = { start = nop, init = nop }
	W.mods["src/client/DayGuide"] = { start = nop, init = nop }
	for _, n in { "DayCase", "DayJar", "DaySheet", "DaySeven", "DayMakers", "DayKeen", "DayLetter", "DayDark", "DayFog", "DayPetals", "DayStorm" } do W.mods["src/client/" .. n] = { start = nop } end -- things in the room, not on the screen
	W.mods["src/client/Feel/Haptics"] = { pulse = nop }
	local CS = W.require("src/client/ClientState")
	CS.init()
	local H = W.require("src/client/Hud")
	H.init()
	H.start()
	W.fire("State", state, true)
	W.step(2.5)
	if act then act(W, H) end
end end
L.hud = hud(closing({ phase = "Day", day = 9, clock = 0.4, objective = "Somebody is at the counter." }))
L.dayletter = function(W) -- the sheet alone, as large as it is held up (client/DayLetter)
	local T, P = W.require("src/client/UI/Theme"), W.require("src/shared/DayLetter")
	local g = T.new("ScreenGui", { Name = "T", Parent = W.playerGui })
	local f = T.box(T.canvas(g), 610, 68, P.CANVAS[1], P.CANVAS[2], { color = T.hex("#e4d5ae") })
	W.mods["src/client/DayLetter"] = nil
	W.require("src/client/DayLetter").write(f)
	W.step(0.5)
end
-- the very first seconds (client/FirstSteps) and the empty screen of the first day (Shared/FirstDay)
for _, k in { "look", "walk" } do L["first_" .. k] = function(W)
	W.controls.context = "play"
	if k == "walk" then W.require("src/shared/FirstDay").TURN = -1 end
	hud({ phase = "Dawn", day = 1, stage = 1, tut = "come", coins = 0, objective = "Walk to the light. It's your cart", players = {} }, function() W.step(1.3) end)(W)
end end
-- minute fifteen to sixty as somebody new meets it (shots/day/first_hour_sheet.jpg)
for k, s in { d2dawn = { "Dawn", 2, 1, 8, "Make wands: 0 of 2. Then ring the bell", { cart2 = true } }, d2day = { "Day", 2, 1, 8, "Show Wat your wands. Watch the eyes", { cart2 = true } }, d3dawn = { "Dawn", 3, 1, 42, "Make wands: 0 of 3. Then ring the bell", { cart2 = true, cart3 = true } }, d3day = { "Day", 3, 1, 60, "Rush! Serve them all", { cart2 = true, cart3 = true } }, lane = { "Closing", 3, 2, 107, "Close for the night", {} }, laneday = { "Day", 5, 2, 211, "Show Wat your wands. Watch the eyes", {} }, sign = { "Dawn", 4, 2, 107, "Look at the Bent Twig sign, across the lane", {} }, shop = { "Closing", 5, 3, 144, "Close for the night", {} }, shopdawn = { "Dawn", 6, 3, 144, "Make wands: 0 of 6. Then ring the bell", {} }, shopday = { "Day", 7, 3, 300, "Which wand for Hester?", {} } } do
	L["hour_" .. k] = hud({ phase = s[1], day = s[2], stage = s[3], chapter = math.min(s[3], 3), coins = s[4], objective = s[5], upgrades = s[6], flags = { movedDay = if k == "lane" or k == "sign" or k == "laneday" then 3 elseif k == "shop" or k == "shopdawn" then 5 else nil, missions = { oak = { n = 1, tries = 1 }, bridge = { n = 1, tries = 1 }, wood = { n = 1, tries = 1 } } }, players = {} })
end
for k, t in { give = "Let Wat try your wand: [Give]. Another wand in your hand: [Next].", bell = "Nothing on the shelf yet! Make a wand first. Or ring again, and we open with nothing.", buy = "The wagon can be ours tonight, for 30 coins. Close again if you'd rather save." } do
	L["newcomer_" .. k] = hud({ phase = if k == "give" then "Day" elseif k == "buy" then "Closing" else "Dawn", day = 2, stage = 1, chapter = 1, coins = if k == "buy" then 71 else 8, objective = if k == "give" then "Show Wat your wands. Watch the eyes" elseif k == "buy" then "Buy the wagon: 30 coins" else "Make wands: 0 of 2. Then ring the bell", upgrades = { cart2 = true }, flags = { missions = { oak = { n = 1, tries = 1 } } }, players = {} }, function(W) W.fire("Toast", { text = t, tone = "info", icon = if k == "give" then "wand" else "bell" }) W.step(1.6) end)
end
L.first_sold = hud({ phase = "Day", day = 1, stage = 1, tut = "sold", coins = 14, objective = "Somebody else has seen your light", players = {} })
L.hudchapter = hud(closing({ phase = "Closing", day = 5, stage = 2, chapter = 2, flags = { seven = { oak = true, bridge = true } } }), function(W) local C = W.require("src/client/DayChapter.luau") C.ask(2) W.step(4) end) -- the card of a chapter (day)
-- the three moments of the first night, over pictures of it (--bg): what is on the screen with them. Owner: nights
local function nightOne(action, words, lean, ring, goal) return function(W)
	hud({ phase = "Night", day = 1, stage = 1, chapter = 1, coins = 2, players = {}, objective = "", mission = { id = "oak", title = "The Falling Oak" } }, function(_, H)
		H.objective(if goal then goal elseif lean then "Ride it down the mountain" else "Cut down the oak")
		local Ui = W.require("src/client/Missions/_ui")
		if lean then Ui.lean().at(-0.6) end
		if action then Ui.hint({ action = action, text = words }) end
		if ring then
			local T = W.require("src/client/UI/Theme")
			local f = T.box(Ui.stage(), 0, 0, ring[3], ring[3], { anchor = { 0.5, 0.5 }, corner = 0.5, name = "Ring" })
			f.BackgroundTransparency = 1
			f.Position = W.env.UDim2.fromScale(ring[1], ring[2])
			T.stroke(f, 6, T.hex("#ffe2a8"), 0.15)
		end
		W.step(1.5)
	end)(W)
end end
L.nightforage = nightOne(nil, nil, nil, nil, "Gather what glints")
L.night5ring = nightOne("Cast", "Point at a bell. Ring it", nil, nil, "Ring a bell, then pull out a scale: 3 left")
L.night5pull = nightOne("Cast", "While it listens: pull a green light out of the water", nil, nil, "Ring a bell, then pull out a scale: 3 left")
L.night7near = nightOne(nil, nil, nil, nil, "Walk up to the sleeping dragon")
L.night7fire = nightOne("Cast", "Its chest! Or behind a rock", nil, nil, "Stop its fire, or hide from it")
L.walkwood = nightOne(nil, nil, nil, nil, "Look about. The signpost takes you home")
L.night8bow = nightOne("Ward", "He bows: raise your ward", nil, nil, "Mind your manners")
L.night8real = nightOne("Cast", "Every false one fails somewhere. Cast at the true one", nil, nil, "Find the real one")
L.night4call = nightOne("Cast", "Hold: call her with light", nil, nil, "Call the unicorn")
L.night4ring = nightOne("Move", "Steer her through the ring", nil, nil, "Ride through the rings")
L.night6ember = nightOne("Cast", "Point at the ember. Pick it up", nil, nil, "Pick up the ember")
L.night6wind = nightOne("Cast", "Turn into the wind. Press", nil, nil, "On to the next beacon")
L.night2take = nightOne("Move", "Walk up to the burning heart", nil, nil, "Take its heart")
L.night2home = nightOne("Look", "They only walk when you look away", nil, nil, "Get the heart home")
L.night3catch = nightOne("Cast", "Hold: catch it", nil, nil, "Throw back what he throws")
L.night3throw = nightOne("Cast", "Let go: throw it back", nil, nil, "Throw back what he throws")
L.night1walk = nightOne("Move", "Walk up to the oak", nil, { 0.512, 0.42, 44 })
L.night1cut = nightOne("Cast", "Hold: aim at the light", nil, { 0.503, 0.47, 76 })
L.night1ride = nightOne(nil, nil, true)
L.hudlegend = hud({ phase = "Dawn", day = 2, stage = 1, chapter = 1, coins = 10, objective = "Make wands: 0 of 2. Then ring the bell", flags = { missions = { oak = { n = 1, tries = 1 } } } }, function(W) local C = W.require("src/client/DayChapter.luau") C.ask("oak") W.step(4.6) end) -- home from a legend (day)
L.hudnight = hud(closing({ phase = "Night", day = 9, objective = "Take the wedge to the oak", mission = { id = "oak", title = "The Falling Oak", bars = { { label = "The oak", value = 0.62 } } } }), function(W, H)
	H.toast({ text = "A new core for the shelf: oak heart-grain.", tone = "good", icon = "wand" })
	H.subtitle("Mother Tansy", "Stand on the side it isn't falling. That's the whole of forestry.", 6)
	W.step(1)
end)
L.hudwalk = hud(closing({ phase = "Day", day = 2, stage = 1, objective = "Serve the next customer" }), function(W) W.require("src/client/Hud.luau").errand({ text = "You are out for a walk, at the Falling Oak.", button = "Back to the cart", on = function() end }) W.step(3) end)
L.hudhurt = hud(closing({ phase = "Night", day = 9, objective = "Get to the bell", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 24, maxHp = 100, down = false, where = "Area_church" }, ["2"] = { name = "Marlow", coat = 2, ready = false, hp = 60, maxHp = 100, down = false, where = "Area_church" } } }), function(W, H)
	H.hurt(26)
	W.step(0.15)
end)
L.hudpress = hud(closing({ phase = "Day", day = 9 }), function(W) -- which movement each press starts; prints and fails when wrong
	local me = W.services.Players.LocalPlayer
	local function prompt(text, hold, hand) return { ActionText = text, ObjectText = "", HoldDuration = hold, GetAttribute = function() return hand end } end
	local function said(f) table.clear(W.played) f() local r = {} for _, n in W.played do if string.sub(n, 1, 1) ~= "-" then table.insert(r, n) end end return table.concat(r, " ") end
	for _, q in { { "Pick up", 0, "take" }, { "Open the shop", 0, "open" }, { "Speak to them", 0, "greet" }, { "Give the wand", 0, "" }, { "Make a wand", 0, "reach" }, { "Knock twice", 0, "stroke", "stroke" }, { "Look closer", 0.4, "" }, { "Take it", 0.4, "take" } } do
		local got = said(function() W.press2("Triggered", prompt(q[1], q[2], q[4]), me) end)
		print(`press {q[1]}: {got}`)
		if got ~= q[3] then error(`{q[1]} plays {got}, not {q[3]}`) end
	end
end)
-- the finished label, by rarity (hands and interface): revealdone1 .. revealdone7
for r, q in { { 1, 1 }, { 1, 3 }, { 1.2, 12 }, { 2, 60 }, { 2, 500 }, { 3, 5000 }, { 4, 60000 } } do L["revealdone" .. r] = function(W) reveal({ roll = { r = r, luck = q[1], oneIn = q[2], new = r == 5 } })(W) for _, z in W.UI.UI and { 1 } or { 1 } do W.click(W.find("Skip")) W.step(4) end end end
-- the pause board (front): each tab
for _, t in { "Controls", "Picture", "Sound", "Buttons" } do L["pause" .. string.lower(t)] = function(W) boot(W, closing({ phase = "Day" })).open("Pause", { tab = t }) W.step(1) end end
-- the selling half ------------------------------------------------------------------------------------------------------------------
local mats = { twig = 4, ash = 3, oak = 2, birch = 1, willow = 1, feather = 2, whisker = 1, unicorn_given = 1, rope = 1, resin = 2, moonwater = 1, brass = 1 }
S.mats = mats
-- the pattern book over the workbench (old PM chat)
local function book(want, flags, m) return function(W) boot(W, { phase = "Day", players = { ["1"] = two["1"] }, stage = 3, materials = m or mats, flags = { patterns = flags or { twig = 1, butter = 1, chair = 2, acorn = 3 } }, customer = want and { name = "Dorcas Nettleship", want = want } or nil }) W.fire("Open", "Craft", {}) W.step(1.2) W.panel().book() W.step(0.6) end end
L.book = book("Something gentle, for healing")
L.bookfree = book(nil, { twig = 1 }, { twig = 3 })
L.split = function(W) boot(W, { phase = "Dawn", players = { ["1"] = two["1"] }, stage = 3, materials = mats }) W.fire("Open", "Split", { id = 1, seed = 2, mat = "ash" }) W.step(1.2) end
L.melt = function(W) boot(W, { phase = "Dawn", players = { ["1"] = two["1"] }, stage = 3, materials = mats }) W.fire("Open", "Melt", { id = 1, seed = 2, mat = "brass" }) W.step(1.2) end
L.workbench = function(W) boot(W, { phase = "Dawn", players = { ["1"] = two["1"] }, stage = 3, materials = mats }) W.fire("Open", "Craft", {}) W.step(1.2) end
L.workcore = function(W)
	boot(W, { phase = "Day", players = two, stage = 5, materials = mats, customer = { id = "c", name = "Sorrel Dankworth", want = "Keeps the rain off" }, crafting = { j3 = { maker = "2", coop = true, lobby = true, roles = { ["2"] = {} }, done = {}, wood = "oak", core = "none", at = 0 } } })
	W.fire("Open", "Craft", {})
	W.step(0.6)
	W.press("Next")
	W.step(0.8)
end
L.workrune = function(W) boot(W, { phase = "Day", players = two, stage = 2, materials = { twig = 2, rope = 1 } }) W.fire("Open", "Craft", {}) W.step(0.6) W.press("Next") W.press("Next") W.step(0.8) end
L.workhandle = function(W) L.workbench(W) for _ = 1, 3 do W.press("Next") end W.step(0.8) end
local papers = { name = "Sorrel Dankworth", age = "26", town = "Saltmarrow", trade = "Fishwife", purpose = "Keeping the catch fresh", issued = "11 June 311", expires = "11 June 313", number = "SM-1323", registrar = "Hester Quill", sign = "Hester Quill", hand = "round", seal = "town" }
S.papers = papers
function S.customer(o)
	local c = { id = "c7", name = "Sorrel Dankworth", look = "", want = "Keeps the rain off", wantLine = "For washing day. Just the one day. I'm not greedy.", greeting = "Morning.", budget = 40, story = false, stage = "talking", tools = { "papers", "lens", "candle", "records", "bell" }, used = {}, clues = {}, tested = {}, patience = 0.8, answers = {},
		questions = { { id = "home", text = "What's Saltmarrow like?" }, { id = "from", text = "Come far?" }, { id = "coach", text = "How did you get here?" }, { id = "tide", text = "When do the boats go out?" } } }
	for k, v in o or {} do c[k] = v end
	return c
end
local function wand(id, name, wood, core, rune, handle, tier, grade, temper, aff) return { id = id, name = name, wood = wood, core = core, rune = rune, handle = handle, length = 11, grade = grade, tier = tier, temper = temper, aff = aff, value = 30, power = 9, given = false, history = "", maker = "Jo" } end
S.wands = { w1 = wand("w1", "The Mossy Ash", "ash", "feather", "leaf", "cord", "Decent", 52, -0.2, { care = 0.7, nature = 0.9, precision = 0.5 }), w2 = wand("w2", "The Stout Oak", "oak", "whisker", "spark", "brass", "Fine", 66, 0.5, { power = 1.6, mischief = 0.6 }), w3 = wand("w3", "The Kindly Willow", "willow", "unicorn_given", "mending", "resin", "Superb", 81, -0.9, { care = 1.8, nature = 0.6 }), w4 = wand("w4", "The Sideways Twig", "twig", "none", "none", "bare", "Dud", 14, 0.1, { mischief = 0.3, nature = 0.3 }) }
local function counter(o, more)
	return function(W)
		local st = { phase = "Day", day = 9, stage = 5, players = two, customersLeft = 3, wands = S.wands, customer = S.customer(o), records = { { day = 8, name = "Odo Fenn", wand = "The Drowsy Willow", outcome = "sold" }, { day = 8, name = "Hetty Crake", outcome = "refused" }, { day = 7, name = "Silas Marl", outcome = "arrested" }, { day = 6, name = "Sorrel Dankworth", wand = "The Rain-fed Birch", outcome = "sold" } } }
		boot(W, st)
		W.fire("Open", "Customer", {})
		W.step(1.2)
		if more then more(W) end
	end
end
S.counter = counter
local said = { home = "Grey, loud and honest. I miss it already.", tide = "Morning tide, or not at all. The harbour's mud by noon." }
local function press(name, secs) return function(W) W.click(W.find(name)) W.step(secs or 1.2) end end
L.counter = counter({ answers = said }, function(W)
	W.step(3)
end)
L.counterfirst = counter({ tools = {} })
L.countersay = counter({ answers = said }, function(W) W.fire("Dialogue", { speaker = "Sorrel Dankworth", text = "Morning tide, or not at all. The harbour's mud by noon.", key = "z", auto = 9 }) W.step(3) end)
L.haggle = counter({ stage = "haggling", wandId = "w1", haggle = { offer = 48, ask = 62, patience = 0.62, beat = 2, max = 3, mood = "hold" } })
L.lean = counter({}, function(W) W.press("Next") W.step(1.2) end)
L.leanfeet = counter({}, function(W) W.press("Prev") W.step(1.2) end)
L.wandbox = counter({ tested = { w4 = true } }, press("Offer"))
L.refuse = counter({}, press("Refuse", 1.6))
-- story screens (home): the night board, the Candle, the end
S.jobs = {
	{ id = "oak", kind = "legend", title = "The Falling Oak", blurb = "It's been about to fall for ninety years. Help it make up its mind.", area = "Area_oak", danger = 1, reward = "Oak heart-grain", unlocked = true, times = 2 },
	{ id = "wood", kind = "legend", title = "The Walking Wood", blurb = "One of them has a light in it. Don't blink all at once.", area = "Area_wood", danger = 2, reward = "Walking heartwood", unlocked = true, times = 0 },
	{ id = "bridge", kind = "legend", title = "The Bridge Troll", blurb = "His name is Grumbold. He's not angry, he's lonely. It looks the same from underneath.", area = "Area_bridge", danger = 2, reward = "A troll's whisker", unlocked = true, times = 1 },
	{ id = "glade", kind = "legend", title = "The Unicorn's Trial", blurb = "It does what you do. So be somebody worth copying.", area = "Area_glade", danger = 2, reward = "A unicorn's hair", unlocked = true, times = 0 },
	{ id = "church", kind = "legend", title = "The Drowned Bell", blurb = "Ring it and the serpent comes. Ring it wrong and the serpent comes to you.", area = "Area_church", danger = 3, reward = "A drowned serpent's scale", unlocked = true, times = 0 },
	{ id = "cliffs", kind = "legend", title = "The Last Ember", blurb = "Something is dying at the bottom of the cliff that ought to be at the top. Mind the wind.", area = "Area_cliffs", danger = 4, reward = "A phoenix's plume", unlocked = true, times = 0 },
	{ id = "dragon", kind = "legend", title = "The Dragon", blurb = "I've no advice. I've a very good view from here, and I'm keeping it.", area = "Area_mountain", danger = 5, reward = "A dragon's heartstring", unlocked = false, times = 0 },
	{ id = "forage", kind = "forage", title = "A Quiet Forage", blurb = "Sticks, feathers, resin. Nothing with a name. Take a basket and don't be clever.", area = "Area_church", danger = 0, reward = "Woods, feathers, odds and ends", unlocked = true, times = 4 },
	{ id = "commission", kind = "commission", title = "The Attic Door", blurb = "It's been locked since I was a girl. Last night somebody tried the handle. From the inside.", area = "Area_wood", danger = 1, reward = "Walking heartwood", unlocked = true, times = 0 },
	{ id = "rest", kind = "rest", title = "Go To Bed", blurb = "Sleep's free. Shut the window. If somebody outside says your name, they can say it in the morning.", area = "Street", danger = 0, reward = "A night's sleep, most of it", unlocked = true, times = 0 },
}
local function night(o, act) return function(W) local s = { phase = "Night", players = two, day = 6, stage = 5, chapter = 5, jobs = S.jobs, votes = { ["2"] = "wood" }, timer = 1e6 + 300 } for k, v in o or {} do s[k] = v end boot(W, s) W.fire("Open", "Jobs", {}) W.step(3.2) if act then act(W) end end end
L.jobs = night(nil, function(W) W.panel().vote("wood") W.fire("State", { votes = { ["1"] = "wood", ["2"] = "wood" }, countdown = { at = 1e6 + 118, label = "Setting off", ready = 2, need = 2 } }, false) W.step(1.4) end)
local alone = { ["1"] = two["1"] }
L.jobsday2 = night({ players = alone, votes = {}, day = 2, stage = 1, chapter = 1, jobs = { S.jobs[1], (function() local j = table.clone(S.jobs[2]) j.unlocked = false return j end)(), S.jobs[8], S.jobs[10] } })
L.jobsday5 = night({ players = alone, votes = {}, day = 5, stage = 2, chapter = 2, jobs = { S.jobs[1], S.jobs[2], (function() local j = table.clone(S.jobs[3]) j.unlocked = false return j end)(), S.jobs[8], S.jobs[10] } })
L.jobswait = night({ players = { ["1"] = two["1"] }, votes = {}, day = 2 }, function(W) W.panel().vote("wood") W.fire("State", { votes = { ["1"] = "wood" }, countdown = { at = 1e6 + 119, label = "Setting off", ready = 1, need = 1 } }, false) W.step(1) end) -- alone and signed: five seconds, and "Wait, not yet"
L.jobsearly = night({ stage = 1, votes = {}, jobs = { S.jobs[1], (function() local j = table.clone(S.jobs[2]) j.unlocked = false return j end)(), S.jobs[8], S.jobs[10] } })
local function candle(day, o, act) return function(W)
	local s = { phase = "Dawn", players = two, day = day, stage = 3, chapter = 3, paper = W.require("src/shared/Story/Newspaper").issue(day, 3) }
	for k, v in o or {} do s[k] = v end
	boot(W, s) W.fire("Open", "Newspaper", {}) W.step(2.4) if act then act(W) end
end end
L.newspaper = candle(13, nil, function(W) W.click(W.find("RingIt")) W.step(1.2) end)
L.newspaperfall = candle(2, nil) -- (long texts)
L.newspapertorn = function(W) boot(W, { phase = "Day", players = two, day = 41, stage = 3, chapter = 3 }) W.fire("Open", "Newspaper", {}) W.step(0.78) end
local function fin(secs, act) return function(W)
	boot(W, { phase = "Ending", players = two, day = 41, stage = 6, chapter = 6, countdown = nil, flags = { sold = 118 } })
	W.UI.open("Ending", { day = 41, sold = 118, caught = 23, accused = 3, creatures = { unicorn = "kind", troll = "kind", phoenix = "wronged", dragon = "kind" }, wand = { id = "w0", name = "The Reluctant Twig", wood = "twig", core = "none", rune = "none", handle = "bare" } })
	W.step(secs) if act then act(W) end
end end
L.ending, L.endingroles, L.endingaccount = fin(33), fin(11), fin(3, function(W) W.press("Back") W.step(7) end)
local function trade(x, act) return function(W)
	boot(W, { phase = "Day", day = 5, players = two })
	local function w(id, name, pat, wood, core, tier, g) return { id = id, name = name, pattern = pat, wood = wood, core = core, rune = "none", handle = "cord", tier = tier, grade = g, maker = "Jo" } end
	local a, b = w("w1", "Second Thoughts", "fern", "willow", "feather", "Fine", 61), w("w9", "The Long Apology", "cat", "yew", "whisker", "Masterly", 84)
	local v = { id = "t", rev = 4, state = "open", name = "Jo", other = "Marlow", outLeft = 400, left = nil, bag = { coins = 640, mats = { oak = 9, willow = 4, feather = 3, whisker = 1, yew = 2 }, wands = { w1 = a, w2 = w("w2", "Good Enough", "twig", "oak", "feather", "Plain", 30), w3 = w("w3", "Gran's Elbow", "chair", "ash", "none", "Decent", 44) } },
		mine = { uid = "1", coins = 120, sealed = false, things = { { kind = "wand", id = "w1", wand = a }, { kind = "mat", id = "oak", n = 4 } } }, theirs = { uid = "2", coins = 0, sealed = false, things = { { kind = "wand", id = "w9", wand = b }, { kind = "mat", id = "whisker", n = 2 } } } }
	for k, q in x or {} do v[k] = q end
	if x and x.sealed then for i, k in { "mine", "theirs" } do v[k].sealed = x.sealed[i] end end
	W.fire("Trade", v)
	W.step(1.2)
	if act then act(W, v) end
end end
L.trade, L.tradewait = trade(), trade({ state = "waiting", mine = false, theirs = false })
L.tradelook = trade(nil, function(W) W.ev(W.panel().root:FindFirstChild("See_w9", true), "Activated"):Fire() W.step(0.6) end)
L.tradeseal = trade({ state = "cooling", left = 2.4, sealed = { true, true } })
local function case(mine, x) return function(W)
	boot(W, { phase = "Day", day = 5, players = two })
	local WM, k, own = W.require("src/shared/WandMath"), 0, {}
	local function w(name, pat, wood, core, sk, by, no) k += 1 local q = WM.make({ id = "w" .. k, pattern = pat, wood = wood, core = core, rune = "none", scores = { carve = sk, core = sk, bind = sk, flick = sk }, maker = by, roll = k * 0.21 % 1 }) q.name, q.no = name or q.name, no table.insert(own, q) return q end
	local a = w(nil, "fern", "willow", "feather", 0.95, "Jimponio", 14)
	w(nil, "cat", "yew", "whisker", 0.8, "Jimponio", 9) w(nil, "twig", "oak", "feather", 0.5, "Marlow", 3) w(nil, "chair", "ash", "none", 0.3, "the assistant", nil) w(nil, "twig", "oak", "none", 0.2, "Jimponio", 1)
	W.UI.open("Case", { i = "3", mine = mine, own = if mine then own else nil, e = { uid = "1", name = "Jimponio", rank = "Journeyman", wand = if x == "empty" then nil else a, best = if x == "best" then 1 else nil } })
	W.step(1.2)
end end
L.case, L.casemine, L.casebest, L.caseempty = case(false), case(true), case(false, "best"), case(false, "empty")
local function board(k) return function(W)
	boot(W, { phase = "Hall", day = 0, players = two })
	local shops = { { uid = "2", name = "Marlow", stage = 5, day = 31, n = 2, max = 4, folk = { "Ann" }, friend = true, asked = false }, { uid = "3", name = "Sorrel_the_Unready", stage = 2, day = 4, n = 1, max = 4, folk = {}, friend = false, asked = true }, { uid = "4", name = "Hob", stage = 6, day = 77, n = 4, max = 4, folk = { "Kit", "Bess", "Wren" }, friend = false }, { uid = "5", name = "Dora", stage = 3, day = 12, n = 3, max = 4, folk = { "Ezra", "Hugh" }, friend = false } }
	local mine = nil
	if k == "lead" then mine = { uid = "1", name = "Jo", lead = true, may = false, wait = 14, folk = { { uid = "1", name = "Jo", lead = true, ready = true }, { uid = "6", name = "Bo", ready = true, rank = "Maker" }, { uid = "7", name = "Fenella", ready = false, rank = "Apprentice" } }, asks = { { uid = "8", name = "Ambrose", rank = "Journeyman" } } } end
	if k == "ride" then mine = { uid = "6", name = "Bo", lead = false, may = false, wait = 9, ready = false, folk = { { uid = "6", name = "Bo", lead = true, ready = true }, { uid = "1", name = "Jo", ready = false } }, asks = {} } end
	W.fire("Board", { seats = 4, orders = true, shops = if k == "empty" then {} else shops, mine = mine })
	W.step(1.2)
end end
L.board, L.boardlead, L.boardride, L.boardempty = board(), board("lead"), board("ride"), board("empty")
local function orders(day) return function(W)
	boot(W, { phase = "Hall", day = 0, players = two })
	local C, WM = W.require("src/shared/Commissions"), W.require("src/shared/WandMath")
	local wands = {}
	for i, q in { { "willow", "feather", 0.9 }, { "oak", "whisker", 0.7 }, { "yew", "none", 0.8 }, { "ash", "phoenix", 0.95 }, { "birch", "feather", 0.5 } } do pcall(function() local w = WM.make({ id = "w" .. i, pattern = "fern", wood = q[1], core = q[2], rune = "none", scores = { carve = q[3], core = q[3], bind = q[3], flick = q[3] }, maker = "Jo", roll = i * 0.2 }) wands[w.id] = w end) end
	local cv = C.view(C.board(day), { coins = 200, stage = 4, day = 12, wands = wands, guild = { rank = 20, orders = {} } }, day * 86400 + 40000, function() return "Marlow" end)
	cv.open = true
	W.fire("Commission", cv)
	W.step(1.4)
end end
L.orders, L.orders2 = orders(20820), orders(20823)
local function rank(n) return function(W) boot(W, { phase = "Day", day = 9, players = two }) W.UI.open("RankUp", { n = n, from = n - 1 }) W.step(2.4) end end
local hr = hud(closing({ phase = "Day", day = 9, clock = 0.4, objective = "Somebody is at the counter." }))
L.hudrank = function(W) W.player.GetAttribute = function(_, k) return if k == "Rank" then 3 else nil end return hr(W) end
L.rank2, L.rank3, L.rank5 = rank(2), rank(3), rank(5)
local function duel(v) return function(W)
	boot(W, { phase = "Hall", day = 0, players = two })
	W.step(3)
	local D = W.require("src/client/DuelView.luau")
	v = table.clone(v)
	v.t = W.now + 1e6 + (v.left or 0)
	D.show(v)
	W.step(0.3)
end end
local A, B = { uid = "1", name = "Jimponio", hp = 64, wins = 1 }, { uid = "2", name = "Sorrel_the_Unready", hp = 27, wins = 1 }
L.duelfight = duel({ state = "fight", a = B, b = A, round = 3, left = 41 })
L.duelcount = duel({ state = "count", a = A, b = B, round = 2, left = 2.6 })
L.duelover = duel({ state = "over", a = { uid = "1", name = "Jimponio", hp = 12, wins = 2 }, b = B, round = 3, last = 1, left = 5 })
L.duelask = function(W) boot(W, { phase = "Hall", day = 0, players = two }) W.UI.open("Ask", { title = "Marlow asks you for a duel", text = "A friendly one, best of three. Nobody loses anything.", yes = "Step into the ring", no = "Not now", seconds = 19 }) W.step(3) end
L.letter = function(W) boot(W, { phase = "Dawn", day = 6, players = two }) W.step(3) W.UI.close() W.step(0.5) W.UI.open("GuildLetter") W.step(1.2) end
local function person(k) return function(W)
	boot(W, { phase = "Hall", day = 0, players = two })
	W.step(3)
	local w = W.require("src/shared/WandMath").make({ id = "w1", pattern = "cat", wood = "yew", core = "whisker", rune = "none", scores = { carve = 0.9, core = 0.9, bind = 0.9, flick = 0.9 }, maker = "Marlow", roll = 0.3 })
	w.no = 31
	W.UI.open("Person", if k == "new" then { uid = "2", name = "Sorrel_the_Unready", can = { duel = false }, join = "invite" } else { uid = "2", name = "Marlow", rank = 4, rankName = "Master", shop = { stage = 5, day = 31, n = 88 }, wand = w, can = { trade = true, duel = true, join = true, teach = true }, join = "ask", teach = if k == "teach" then "learns" else nil })
	W.step(1.2)
end end
L.person, L.personnew, L.personteach = person(), person("new"), person("teach")
L.greet = function(W) boot(W, { phase = "Hall", day = 0, players = two }) W.step(3) W.UI.open("Greet", {}) W.step(1) end
for nm, on in { hallcard = true, hallcardshut = false } do L[nm] = function(W) -- the owner's test hall
	boot(W, { phase = "Hall", players = two, flags = {} })
	W.env.workspace.GetAttribute = function(_, k) return if k == "HallTest" then true else nil end
	W.player.GetAttribute = function(_, k) return if k == "TourOK" then true else nil end
	W.player.GetAttributeChangedSignal = function() return { Connect = function() end } end
	local Card = W.require("src/client/HallCard")
	Card.start()
	W.step(0.3)
	if on then W.ev(Card.gui:FindFirstChild("Tab", true), "Activated"):Fire() end
	W.step(1)
end end
L.titlehall = function(W) W.require("src/shared/HallWay").TITLE = true L.title(W) end
local crowd = {}
for i, nm in { "Jo", "Marlow", "Sorrel_the_Unready", "Ann", "Hob", "Dora", "Kit", "Bess", "Wren", "Ezra", "Hugh", "Fenella" } do crowd[tostring(i)] = { name = nm, coat = (i - 1) % 4 + 1, ready = false, hp = 100, maxHp = 100, down = false, where = "Area_hall" } end
L.hallhud = function(W)
	local list = { W.player }
	for i = 2, 12 do table.insert(list, { Name = crowd[tostring(i)].name, DisplayName = crowd[tostring(i)].name, UserId = i, Character = nil, GetAttribute = function(_, k) return if k == "Rank" then i % 5 + 1 else nil end, GetAttributeChangedSignal = function() return { Connect = function() return { Disconnect = function() end } end } end }) end
	W.services.Players.GetPlayers = function() return list end
	hud({ phase = "Hall", stage = 1, day = 0, parties = { { leader = "2", name = "Marlow", members = { "1", "2", "3" } } }, players = crowd, coins = 0 }, function() W.fire("HallMe", { coins = 412 }) W.step(3) end)(W)
end
L.casestory = function(W)
	L.casebest(W)
	local p = W.panel()
	p.case({ uid = "1", name = "Jimponio", rank = "Journeyman", best = 1, wand = { id = "w1", name = "The Patient Fern Crook", wood = "willow", core = "feather", grade = 58, tier = "Decent", maker = "Jimponio", no = 14, day = 12, passed = 7, won = 3, owned = { { n = "Jimponio" }, { n = "Marlow", t = 1798900000 }, { n = "Sorrel_the_Unready", t = 1799000000 }, { n = "Ann", t = 1799300000 } } } })
	W.ev(p.root:FindFirstChild("Story", true), "Activated"):Fire() W.step(0.6)
end
L.tradegift = trade({ theirs = { uid = "2", coins = 0, sealed = false, things = {} } })
S.list = L
local function demo(nights) return function(W) -- the graphics demo's buttons (client/Demo)
	W.env.workspace.GetAttribute = function() return "look" end
	W.env.workspace.CurrentCamera.GetPropertyChangedSignal = function() return { Connect = function() end } end
	W.services.ContextActionService = { BindActionAtPriority = function() end }
	W.services.Lighting = W.services.Lighting or W.inst("Folder")
	local lp = W.services.Players.LocalPlayer
	lp.GetAttribute = lp.GetAttribute or function() return nil end
	lp.GetAttributeChangedSignal = lp.GetAttributeChangedSignal or function() return { Connect = function() end } end
	W.require("src/client/ClientState").data.demo = { i = 4, last = 8, mode = "shop", name = "Shop Three", sub = "The first real shop", busy = false }
	local D = W.require("src/client/Demo")
	D.start()
	W.step(0.2)
	if nights then D.nights(true) end
end end
local function load_(k, name, tip) return function(W)
	local Screen = W.require("src/first/LoadScreen")
	Screen.show(name, tip, true)
	Screen.progress(k)
	W.step(2.5)
end end
L.loading = load_(0.62, nil, "If all the lamps go out at once, it isn't the wind.")
L.loadingnight = load_(0.3, "The Drowned Bell", "A lantern on the ground can be lit from thirty feet, with a good wand and a bad temper.")
local function fight(set) return function(W) -- client/FightView on its own
	local ARTS_ = W.require("src/shared/WandArts").of({ core = "phoenix", rune = "none", wood = "ash", grade = 70, temper = 0, aff = { care = 0.5, precision = 0.5, power = 0.5, mischief = 0, luck = 0, nature = 0 } })
	local st = ARTS_.stats
	local R = { show = true, charge = 0, hot = 0, guard = 1, warding = false, broken = false, hitT = -9, critT = -9, killT = -9, beat = 0, beatT = -9, readyAt = 0 }
	W.mods["src/client/Combat"] = { reticle = R, stats = function() return st end, arts = function() return ARTS_ end, fired = { Connect = function() end }, parried = { Connect = function() end }, stepped = { Connect = function() end } }
	local V = W.require("src/client/FightView")
	V.start()
	W.step(1, 1 / 60)
	set(R, W.env.os.clock(), st)
	W.step(0.05, 1 / 60)
end end
L.fight_rhythm = fight(function(R, t, st) R.hot, R.guard, R.beat, R.beatT, R.readyAt, R.hitT = 1, 0.94, 2, t - 0.1, t + 0.17, t end)
L.fight_charge = fight(function(R, t, st) R.hot, R.guard, R.charge = 0.6, 0.7, 0.6 end)
L.fight_flash = fight(function(R, t, st) R.hot, R.guard, R.charge, R.fullAt = 1, 0.66, 1, t end)
L.fight_low = fight(function(R, t, st) R.guard, R.killT, R.hitT = 0.12, t, t end)
L.demo_bar, L.demo_nights = demo(false), demo(true)
-- the map (nights): somewhere in the third chapter, and on the first evening. Somebody stands on the Lane
local function map(d, at) return function(W)
	local V = W.env.Vector3
	local root = { Position = V.new(20, 3, -14) }
	W.player.Character = { FindFirstChild = function(_, n) return if n == "HumanoidRootPart" then root else nil end }
	boot(W, d)
	W.fire("Open", "Map", { at = at, go = true })
	W.step(2)
end end
L.map = map({ phase = "Closing", day = 12, stage = 3, chapter = 3, players = { ["1"] = two["1"] }, flags = { missions = { oak = { n = 3, tries = 3 }, wood = { n = 1, tries = 2 }, bridge = { n = 0, tries = 1 } }, makers = { m6 = 1, m1 = 2, m5 = 4, m9 = 6, m13 = 8 } } }, "oak")
L.maphall = function(W) L.map(W) W.ev(W.panel().root:FindFirstChild("Place_hall", true), "Activated"):Fire() W.step(0.4) end
L.mapfirst = map({ phase = "Day", day = 1, stage = 1, chapter = 1, players = { ["1"] = two["1"] }, flags = {} })
-- day two of a new game, with the market cart: what the book, the map and the catalogue say to somebody who knows nothing yet
local DAY2 = { phase = "Dawn", day = 2, stage = 1, chapter = 1, coins = 8, objective = "Make wands: 0 of 2. Then ring the bell", materials = { ash = 2, oak = 1, feather = 1 }, upgrades = { cart2 = true }, players = { ["1"] = two["1"] }, wands = {}, flags = { firstMade = true, firstWand = true, missions = { oak = { n = 1, tries = 1 } }, patterns = { twig = 1 } } }
for _, t in { "today", "signs", "people", "places", "story", "wands", "woods" } do L["new_" .. t] = function(W) boot(W, table.clone(DAY2)) W.fire("Open", "Journal", { tab = t }) W.step(1.6) end end
L.new_map = map(table.clone(DAY2))
for k, v in { shop1 = { upgrades = {} }, shop3 = { upgrades = { cart2 = true, cart3 = true } }, shop4 = { upgrades = { cart2 = true, cart3 = true }, stage = 2, chapter = 2, coins = 90 }, shop5 = { upgrades = { cart2 = true, cart3 = true }, stage = 5, chapter = 5, coins = 900 } } do L["new_" .. k] = function(W) local d = table.clone(DAY2) for a, b in v do d[a] = b end boot(W, d) W.fire("Open", "Catalogue", {}) W.step(1.8) end end
L.new_shop = function(W) boot(W, table.clone(DAY2)) W.fire("Open", "Catalogue", {}) W.step(1.8) end
L.mapday2 = map({ phase = "Dawn", day = 2, stage = 1, chapter = 1, players = { ["1"] = two["1"] }, flags = { missions = { oak = { n = 1, tries = 1 } }, moot = { ["1"] = 1 } } }) -- the morning after the first night, when the map is first given
L.mapday2wood = function(W) L.mapday2(W) local q = W.panel().root:FindFirstChild("Place_wood", true) W.ev(q, "Activated"):Fire() W.step(0.4) end
L.mapday5 = map({ phase = "Dawn", day = 5, stage = 2, chapter = 2, players = { ["1"] = two["1"] }, flags = { missions = { oak = { n = 2, tries = 2 }, wood = { n = 1, tries = 1 } }, moot = { ["1"] = 1 } } }) -- the second shop, two nights behind one
L.mapowner = function(W) local old = W.player.GetAttribute W.player.GetAttribute = function(q, k) if k == "TourOK" then return true end return old(q, k) end L.mapday2(W) end
L.mapend = map({ phase = "Dawn", day = 60, stage = 6, chapter = 6, players = { ["1"] = two["1"] }, flags = { missions = { oak = { n = 3 }, wood = { n = 1 }, bridge = { n = 2 }, glade = { n = 1 }, church = { n = 1 }, cliffs = { n = 1 }, dragon = { n = 1 } }, makers = { m1 = 1, m2 = 1, m3 = 1, m4 = 1, m5 = 1, m6 = 1, m7 = 1, m8 = 1, m9 = 1, m10 = 1, m11 = 1, m12 = 1, m13 = 1 } } }, "lane")
L.maproad = map({ phase = "Dawn", day = 60, stage = 6, chapter = 6, players = { ["1"] = two["1"] }, flags = { road = { woods = { "willow", "stormpine" }, cores = { "feather", "dragon_tempest" } }, missions = { oak = { n = 3 }, wood = { n = 1 }, bridge = { n = 2 }, glade = { n = 1 }, church = { n = 1 }, cliffs = { n = 1 }, dragon = { n = 1 } }, makers = { m1 = 1, m2 = 1, m3 = 1, m4 = 1, m5 = 1, m6 = 1, m7 = 1, m8 = 1, m9 = 1, m10 = 1, m11 = 1, m12 = 1, m13 = 1 } } }, "road")
function S.run(name, w, h, device)
	local W = Stub.new({ w = w, h = h, device = device })
	local fn = L[name] or error("no scene " .. name)
	W.spawn(function() fn(W) end)
	return W
end
return S
