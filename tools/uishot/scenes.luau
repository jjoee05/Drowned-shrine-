--!nocheck
local Stub = require("./stub")
local S = {}
local L = {}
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
L.carve = bench("carve", "oak", "whisker", "clover", 5)
L.carvebad = bench("carve", "yew", "whisker", "clover", 3.2, { bad = 0.55 })
L.carveteach = bench("carve", "ash", "feather", "spark", 0, { teach = 1.6 })
L.core = bench("core", "willow", "phoenix", "leaf", 3.1)
L.corewind = bench("core", "birch", "dragon_cinder", "leaf", 1.45, { bad = 1 })
L.corefeather = bench("core", "ash", "feather", "leaf", 2.6, { coop = true })
L.bind = bench("bind", "birch", "dragon_tempest", "crown", 5.2)
L.bind2 = bench("bind", "willow", "unicorn_given", "clover", 2.2)
L.flick = bench("flick", "ash", "phoenix", "spark", 3.55)
L.benchend = bench("carve", "twig", "none", "none", 8.6)
-- the selling half ------------------------------------------------------------------------------------------------------------------
local mats = { twig = 4, ash = 3, oak = 2, birch = 1, willow = 1, feather = 2, whisker = 1, unicorn_given = 1, rope = 1, resin = 2, moonwater = 1, brass = 1 }
S.mats = mats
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
S.list = L
function S.run(name, w, h, device)
	local W = Stub.new({ w = w, h = h, device = device })
	local fn = L[name] or error("no scene " .. name)
	W.spawn(function() fn(W) end)
	return W
end
return S
