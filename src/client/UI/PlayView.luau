--!nonstrict
-- The hand games of the bench on the screen (Shared/CraftPlay has the rules and the picture, client/CraftStage shows them in the workroom). Owner: people chat.
-- Nothing is drawn over the room but one line that says what to do now. The game that comes depends on the bench: what goes into the wand decides it, so whatever the shop unlocks is something new to do (Play.pick, Shared/CraftTasks).
--   PlayView.make(id, stage, data) → function(area, p, kit) → the view UI/Bench wants, or nil when there is no such game
local Shared = game:GetService("ReplicatedStorage").Shared
local Play = require(Shared.CraftPlay)
local CraftFlow = require(Shared.CraftFlow)
local Theme = require("./Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local View = {}
local played = {} -- in this visit
local poor = {} -- [kind] = it went badly last time: the hand of light shows it once more
local soft = 0 -- 0..1: it has gone badly, and the next games are kinder for it. Nobody is told; when it goes well again it wears off (craft, 2 Jan)
-- with a mouse there is no stick and no finger: what is said for a finger, in the words of a mouse (it moves the hand just as a finger does)
local function mouse(t)
	t = string.gsub(t, "Slide your finger", "Move the mouse")
	t = string.gsub(t, "slide your finger", "move the mouse")
	t = string.gsub(t, "your finger", "the mouse")
	t = string.gsub(t, "%f[%a]Tap%f[%A]", "Click")
	t = string.gsub(t, "%f[%a]tap%f[%A]", "click")
	return t
end
-- where these games come from: the mark on this wand. Said the first time each of them comes, or a penny under a thimble seems to fall from the sky
local MARK = { mending = { "mend", "a mending rune" }, needle = { "stitch", "a needle" }, leaf = { "grow", "a leaf" }, clover = { "cups", "a clover" }, grin = { "birds", "a grin" }, moon = { "stars", "a quiet moon" }, crown = { "surge", "a crown" } }
local TEACH = {
	tug = { title = "Pull the whisker", icon = "updown", text = "It has taken root. Push the stick up and away to pull. When it goes red, ease off.", touch = "It has taken root. Hold and drag up and away to pull. When it goes red, ease off.", say = "It shivers before it heaves back." },
	weave = { title = "Weave the hair", icon = "updown", text = "Three strands. Flick the stick towards the one that shines, just as the ring closes on it.", touch = "Three strands. Tap the side that shines, just as the ring closes on it.", say = "Left over, right over. Mostly." },
	charm = { title = "Charm the serpent", icon = "circle", text = "The water remembers its owner. Keep your hand by its head and it will wind itself in.", touch = "The water remembers its owner. Keep your finger by its head and it will wind itself in.", say = "It goes pale just before it turns." },
	rebirth = { title = "Out of the ashes", icon = "updown", text = "The plume burns and scatters. Catch the bright embers in your hand. Leave the ash.", touch = "The plume burns and scatters. Drag your hand to catch the bright embers. Leave the ash.", say = "Every ember you catch goes back into it." },
	heart = { title = "The heartbeat", icon = "press", text = "It is still beating. Press with every beat as the ring closes. Once you beat together the light goes, and you have to listen.", touch = "It is still beating. Tap with every beat as the ring closes. Once you beat together the light goes, and you have to listen.", say = "Two and a rest. It holds its breath before the last one." },
	amber = { title = "The resin grip", icon = "updown", text = "It is still soft and it runs. Push up and down to roll the wand and keep the thick of it on top. Press as a spark dips, and it stays in the amber.", touch = "It is still soft and it runs. Drag up and down to roll the wand and keep the thick of it on top. Tap as a spark dips, and it stays in the amber.", say = "Slowly. It is honey, not water." },
	spiral = { title = "The carved spiral", icon = "updown", text = "The wood turns by itself. Move the knife left and right to stay on the chalk line.", touch = "The wood turns by itself. Drag the knife left and right to stay on the chalk line.", say = "Look at the chalk that is coming, not at the blade. The truer you cut, the faster it turns." },
	mend = { title = "Mending: a broken cup", icon = "press", text = "Point at a piece and press to take hold. Bring it gently to the cup.", touch = "Tap a piece to take hold, then drag it gently to the cup.", say = "Rush it and it slips." },
	stitch = { title = "Needle: a torn page", icon = "trace", text = "Sew the page together. Press on each shining hole, from the bottom up.", touch = "Sew the page together. Tap each shining hole, from the bottom up.", say = "Side to side, all the way up." },
	grow = { title = "Leaf: something grows", icon = "circle", text = "The vine follows your wand. Lead it from light to light.", touch = "The vine follows your finger. Lead it from light to light.", say = "It will not turn sharply. Neither would you, if you were a plant." },
	cups = { title = "Clover: find the penny", icon = "press", text = "Watch which thimble hides the penny. Then point at it and press.", touch = "Watch which thimble hides the penny. Then tap it.", say = "A lucky wand still needs somebody to look." },
	stars = { title = "Quiet moon: the stars", icon = "press", text = "It lights a few stars, one after another. Press on them in the same order.", touch = "It lights a few stars, one after another. Tap them in the same order.", say = "Say it under your breath." },
	catch = { title = "Catch the core", icon = "press", text = "It's alive. Move your hand to the {thing} and snatch it, then pull it down into the wand.", touch = "It's alive. Tap the {thing} to snatch it, then drag down to pull it into the wand.", say = "It runs fastest just before it flares. Pull on if you dare, and let go in time." },
	carve = { title = "Shape the wood", icon = "updown", text = "The wood turns by itself. Sweep the chisel along it, end to end. One long stroke, one long ribbon.", touch = "The wood turns by itself. Slide your finger along it, end to end. One long stroke, one long ribbon.", say = "You cannot spoil it. Do not hurry it either: let it peel. Every wood has a pace of its own, and something hidden in it that comes up under a warm cloth." },
	dip = { title = "Dip the handle", icon = "updown", mouse = "Hold the button to dip it, and let go at the shining ring. Then hold again and drag up: make it cling, but don't let it tear.", text = "Stick down to dip it, as far as the shining ring. Then push up and draw it out: hard enough that it clings, not so hard that it tears.", touch = "Hold to dip it, as far as the shining ring. Then slide your finger up to draw it out. Make it cling, but don't let it tear.", say = "Quick at first, softer at the end. That's how it dries like glass." },
	brand = { title = "Burn the rune", icon = "press", text = "Pump the bellows until the iron is golden. Line it up, press it down, and lift it in time.", touch = "Tap to pump the bellows. Drag the iron over the ring, tap to press it down, tap to lift.", say = "Pale if you lift too soon. Black if you are late." },
	collar = { title = "The silver collar", icon = "press", text = "Move the hammer over each bright swelling and strike. Keep the beat of the hammer and each blow stamps a star.", touch = "Tap each bright swelling to strike it. Keep the beat of the hammer and each blow stamps a star.", say = "Be quick, too: cold silver takes two blows." },
	silver = { title = "Pour the rune", icon = "trace", text = "Tip the plate with the stick. Run the silver right round the rune and brake for the corners.", touch = "Drag to tip the plate. Run the silver right round the rune and brake for the corners.", say = "Fast on the straights, slow into the corners." },
	candles = { title = "The first spell", icon = "press", text = "Point the wand at a candle. Cast when the tip is brightest.", touch = "Tap a candle to cast at it, when the tip of the wand is brightest.", say = "Cast too soon and it only coughs. When they all burn, cast once more." },
	birds = { title = "Paper birds", icon = "press", text = "They want to be off. Lead them a little, and cast when the tip is bright.", touch = "Tap a bird to cast at it, when the tip of the wand is bright. Aim a little ahead.", say = "Aim where it is going, not where it is." },
	surge = { title = "Hold on to it", icon = "updown", text = "The wand throws itself about. Push against it and keep the light on the orb. Then let go.", touch = "The wand throws itself about. Drag to keep the light on the orb. Then tap to let go.", say = "It leans one way, then jumps the other." },
}
View.TEACH = TEACH
-- what each thing sounds like: { sound, how many of them, loudness, pitch }
local SAY = {
	bark = { "chop_2", 0, 0.45, 1.3 }, knock = { "chop_1", 0, 0.9 }, shaped = { "forge_wood_set", 0, 0.8 }, lower = { "whoosh_1", 0, 0.2, 0.7 }, plop = { "forge_glug", 0, 0.7, 1.3 }, lift = { "drip_1", 0, 0.8 }, turn = { "drip_1", 0, 0.4, 0.8 }, perch = { "quill_1", 0, 0.6, 1.3 }, cling = { "teacup", 0, 0.16, 1.1 }, tear = { "forge_glug", 0, 0.6, 1.9 },
	pop = { "wand_pop", 0, 1 }, note = { "bell_silver", 0, 0.5 }, tangle = { "rope", 0, 0.7, 0.8 }, lost = { "wisp", 0, 0.4, 0.8 }, ashes = { "forge_cough", 0, 0.5 }, ember = { "sparkle", 0, 0.5 }, kindle = { "candle", 0, 0.5, 1.2 }, reborn = { "phoenix_rebirth", 0, 0.9 }, beat = { "slam", 0, 0.25, 0.6 }, match = { "ward_hit", 0, 0.35 },
	drip = { "drip_1", 0, 0.9 }, set = { "forge_clink", 0, 0.7 }, shave = { "carve_1", 0, 0.45 }, curl = { "carve_3", 0, 0.6 }, whole = { "bell_silver", 0, 0.4, 1.3 }, record = { "sparkle", 0, 0.7, 1.1 }, chatter = { "knock_wood_2", 0, 0.28, 1.7 }, spit = { "forge_iron_ring", 0, 0.08, 1.9 }, hook = { "charge", 0, 0.4, 1.3 }, join = { "teacup", 0, 0.8 }, stitch = { "quill_1", 0, 0.8 }, prick = { "ui_error", 0, 0.25 }, leaf = { "paper_2", 0, 0.12, 1.5 }, bloom = { "bell_silver", 0, 0.55 }, slide = { "knock_wood_1", 0, 0.35, 1.3 }, win = { "coins_1", 0, 0.9 }, empty = { "wand_fizzle", 0, 0.5 }, star = { "bell_silver", 0, 0.5 },
	caught = { "whoosh_1", 0, 0.7, 1.3 }, missed = { "whoosh_2", 0, 0.5, 1.1 }, bolt = { "wisp", 0, 0.5, 1.4 }, dash = { "wisp", 0, 0.35, 1.7 }, feed = { "bench_creak", 0, 0.4 }, warn = { "ui_ready", 0, 0.45, 0.8 }, flare = { "ward_hit", 0, 0.45, 0.8 }, kick = { "hit_magic", 0, 0.8, 0.8 }, ["in"] = { "forge_gulp", 0, 0.8 }, cap = { "bench_thump", 0, 1 }, escape = { "forge_bloom", 0, 0.6, 1.2 },
	coil = { "rope", 0, 0.5 }, knot = { "ui_ready", 0, 0.4 }, smooth = { "forge_clink", 0, 0.5, 1.2 }, lump = { "knock_wood_1", 0, 0.6 }, slip = { "rope_snap", 0, 0.7 }, tied = { "rope_heave", 0, 0.8 },
	puff = { "forge_bellows", 0, 0.8 }, spit = { "forge_tick", 0, 0.7 }, golden = { "forge_bloom", 0, 0.5 }, drawn = { "forge_iron_ring", 0, 0.7 }, down = { "forge_brand", 0, 1 }, up = { "forge_brand_off", 0, 0.8 },
	strike = { "bell_silver", 0, 0.45 }, dent = { "knock_wood_2", 0, 0.8, 0.8 }, round = { "forge_iron_ring", 0, 0.4 }, closed = { "forge_quench", 0, 0.8 },
	spill = { "forge_glug", 0, 0.9 }, corner = { "forge_clink", 0, 0.4 }, filled = { "sparkle", 0, 0.8 },
	cast = { "cast", 0, 0.7 }, fizzle = { "wand_fizzle", 0, 0.7 }, lit = { "candle", 0, 1 }, wide = { "bolt_wood_1", 0, 0.5 }, draught = { "wind_gust", 0, 0.6 }, snuffed = { "candle", 0, 0.6, 0.6 }, bird = { "paper_1", 0, 0.5 }, burst = { "paper_3", 0, 0.9, 1.3 }, escaped = { "paper_2", 0, 0.4, 0.7 },
	buck = { "whoosh_3", 0, 0.6 }, hold = { "charge", 0, 0.4 }, full = { "charge_full", 0, 0.9 }, release = { "cast_big", 0, 1 }, all = { "sparkle", 0, 0.9 },
}
-- sparks: { how many, colour ("core" = the colour of the wand's heart), smoke? }
-- a scale of their own: these ring one higher each time
local SCALE = { 0.75, 0.84, 0.94, 1.0, 1.12, 1.26, 1.41, 1.5 }
local TUNE = { note = { 1.0, 1.26, 1.5, 1.26, 1.68, 1.5, 1.26, 2.0 }, bloom = SCALE, star = SCALE, join = { 0.9, 1.0, 1.1, 1.2, 1.32, 1.5, 1.6, 1.7 }, ember = SCALE, stitch = SCALE }
local SPARK = { bark = { 12, "#5a4632" }, spit = { 5, "#cfe6ff" }, whole = { 26, "#ffd27a" }, record = { 34, "#ffe9b0" }, knock = { 26, "#3a2010" }, shaped = { 30, "#ffd27a" }, plop = { 14, "core" }, lift = { 10, "core" }, tear = { 16, "core" }, pop = { 24, "#86a24e" }, note = { 9, "#e8f0ff" }, tangle = { 3, "#8f9ac0" }, ashes = { 8, "#8a8480", true }, ember = { 12, "#ffb43c" }, kindle = { 12, "#ff8a2a" }, reborn = { 90, "#ffb43c" }, match = { 14, "core" }, drip = { 6, "#ffb940" }, set = { 16, "#ffd27a" }, curl = { 10, "#f0c78e" }, shave = { 3, "#f0c78e" }, hook = { 6, "core" }, join = { 20, "#ffc25a" }, stitch = { 8, "core" }, bloom = { 22, "#ffe9b0" }, win = { 40, "#ffc25a" }, empty = { 6, "#c8c4c0", true }, star = { 10, "#cfe0ff" }, dash = { 6, "core" }, caught = { 16, "core" }, missed = { 4, "core" }, kick = { 26, "core" }, cap = { 30, "core" }, escape = { 26, "core" }, down = { 24, "#ffa24a" }, up = { 10, "#ffa24a" }, spit = { 6, "#ffd27a" }, strike = { 12, "#ffd27a" }, dent = { 3, "#c9ced6" }, cast = { 10, "core" }, fizzle = { 6, "#c8c4c0", true }, puff_out = { 5, "#c8c4c0", true }, lit = { 14, "#ffc46a" }, wide = { 9, "core" }, burst = { 22, "#f3e8cf" }, snuffed = { 6, "#c8c4c0", true }, release = { 90, "core" }, buck = { 8, "core" } }
local SHAKE = { knock = 0.14, bark = 0.03, pop = 0.16, reborn = 0.3, join = 0.05, match = 0.05, kick = 0.22, cap = 0.12, down = 0.1, strike = 0.06, slip = 0.12, release = 0.5, buck = 0.1, spill = 0.08, escape = 0.12 }

function View.make(id, stage, data, coreColor)
	return function(area, p, kit)
		local walk = stage.walker()
		if not walk then return nil end
		local level = Play.level(data)
		local kind = Play.pick(id, level, { jobId = p.id, core = p.core, handle = p.handle, rune = p.rune }, played)
		if not kind then return nil end
		local fresh = not played[kind] and next(played) ~= nil -- the first few are all new: nothing to shout about
		local okG, glyph = pcall(function() return require("./Draw").runeGlyph(if p.rune and p.rune ~= "none" then p.rune else "leaf") end)
		local g = Play.new(kind, { walk = walk, level = level, core = p.core, rune = p.rune, handle = p.handle, assist = math.max(p.assist or 0, soft), skill = p.skill, seed = p.seed or 1, color = coreColor, wood = p.wood, shape = stage.shape and stage.shape() or nil, glyph = okG and glyph or nil, bright = p.lesson == true })
		if not stage.play(id, kind, g) then return nil end
		played[kind] = (played[kind] or 0) + 1
		local T = TEACH[kind]
		if kind == "catch" then -- by its name: nobody new knows the word core
			T = table.clone(T)
			local thing = require(game:GetService("ReplicatedStorage").Shared.CraftLesson).thing(p.core)
			T.text, T.touch = string.gsub(T.text, "{thing}", thing), string.gsub(T.touch, "{thing}", thing)
		end
		local mark = MARK[p.rune or "none"]
		local V = { key = kind, title = if kind == "catch" then "Catch the " .. require(game:GetService("ReplicatedStorage").Shared.CraftLesson).thing(p.core) else T.title, say = if mark and mark[1] == kind and played[kind] == 1 and not p.lesson then `There is {mark[2]} on this one. Let's see what that does.` else T.say, teach = { icon = T.icon, text = if Theme.device() == "keyboard" then T.mouse or mouse(T.touch) else T.text, touch = T.touch, title = T.title }, noTouchPress = true, game = g, brief = 7 }
		-- one line under the hands: what to do now
		local touch = Theme.device() == "touch"
		local line = box(area, p.w / 2, p.h - 38, 1200, 76, { anchor = { 0.5, 0.5 }, z = 20, name = "Prompt" })
		local words = text(line, "", 0, 0, 1200, 74, { font = F.head, size = 46, color = C.cream, align = "c", v = "m", scaled = true, z = 3 })
		box(line, -80, 0, 1360, 74, { color = C.glassLow, grad = { C.glassLow }, gradRot = 0, gradTrans = { 1, 0.25, 0.12, 0.25, 1 }, z = 1 })
		for _, yy in { 0, 72 } do box(line, 60, yy, 1080, 2, { color = C.gilt, grad = { C.gilt }, gradRot = 0, gradTrans = { 1, 0.3, 1 }, z = 2 }) end
		local pic = nil
		local shown = nil
		local lesson, lineAt = nil, nil
		local new = (played[kind] == 1 or poor[kind]) and require(game:GetService("ReplicatedStorage").Shared.CraftLesson).NEW[kind] -- the first time a game comes the light shows it, as on day one (craft)
		local function teach()
			local ok, l = pcall(function() return require("./Lesson").new(area, p, g) end)
			if ok then lesson = l else warn("[PlayView] lesson: " .. tostring(l)) end
			V.lesson = lesson
		end
		if p.lesson or new then teach() end
		local best, stuck = 0, 0 -- nine seconds and no further: he has forgotten how, and the light shows him (craft, 2 Jan). A game could run for a whole minute with nothing done and nothing said
		local function prompt()
			local str = if V.teaching or not stage.live() then "" else lesson and lesson.say() or g.prompt or ""
			if str == shown then return end
			shown = str
			if pic then pic:Destroy() pic = nil end
			local press = string.find(str, "{press}", 1, true) ~= nil
			str = string.gsub(str, "^{press}", if touch then "Tap" else "Press")
			str = string.gsub(str, "{press}", if touch then "tap" else "press")
			words.Text = str
			line.Visible = str ~= ""
			if press and not touch then pic = Theme.glyph(line, "Confirm", 600 - math.min(560, #str * 10.5) - 48, 37, 62) end
			if str ~= "" then Theme.pop(line, 0.8, 0.2) end
		end
		local queued, was, woke = false, false, 0
		function V.press() queued = true end
		function V.pointer(x, y, down, mouse)
			local cam = workspace.CurrentCamera
			local view = if cam then cam.ViewportSize else Vector2.new(16, 9)
			local gui = area:FindFirstAncestorOfClass("ScreenGui")
			local a, size = area.AbsolutePosition, area.AbsoluteSize
			local px = a.X + x / p.w * size.X
			local py = a.Y + y / p.h * size.Y + (if gui and not gui.IgnoreGuiInset then gui.AbsolutePosition.Y else 0)
			local u, v = g:screen(px / math.max(1, view.X), py / math.max(1, view.Y), view.X / math.max(1, view.Y))
			if kind == "silver" then u, v = (x - p.w / 2) / 330, (p.h / 2 - y) / 260 end
			local tap = down and not was
			was = down
			return { u = u, v = v, down = down or (mouse and (kind == "silver" or kind == "amber")) or false, tap = tap, mouse = mouse }
		end
		function V.axis(x, y)
			was = false
			return { sx = x, sy = y }
		end
		local extra = {}
		V.sim = setmetatable({ done = false }, { __index = g })
		V.sim.score = function() return g:score() end
		V.sim.jolt = function() end
		function V.stepWith(dt, inp)
			if g.done or not stage.live() then
				if (queued or inp.tap) and stage.hurry then stage.hurry() end
				queued = false
				return extra
			end
			inp.press = queued
			queued = false
			woke += dt
			local ev = g:step(dt * CraftFlow.wake(woke), inp)
			inp.tap = nil
			return ev
		end
		function V.progress() return math.clamp(g:progress(), 0, 1) end
		function V.event(e)
			local s = SAY[e.kind]
			if s and s[2] == 0 then stage.say(s[1], s[3] * (e.w and 0.55 + 0.45 * e.w or 1), (s[4] or 1) * (if e.pitch then e.pitch elseif e.kind == "strike" then 0.8 + 0.05 * math.min(e.run or 0, 12) elseif e.kind == "coil" then 0.9 + 0.03 * (e.n or 0) elseif TUNE[e.kind] then TUNE[e.kind][(((e.n or 1) - 1) % 8) + 1] else 1)) end
			if e.kind == "beat" then stage.say("bench_thump", 0.8, if e.n % 2 == 1 then 0.55 else 0.48) kit.rumble(0.45, 0.1, 0.09) end -- it has to be playable with the eyes shut
			local q = SPARK[e.kind]
			if q then stage.burst(e.p or g.plane.o, q[1], if q[2] == "core" then coreColor else q[2], q[3]) end
			if e.kind == "burst" then stage.burst(e.p, 10, "#ffb45a") end
			local a = SHAKE[e.kind]
			if a then
				stage.shake(a, 0.25)
				kit.rumble(math.min(1, a * 3), math.min(1, a * 2), 0.12)
			elseif e.kind == "shave" then kit.rumble(0.04, 0.05 + 0.13 * (e.w or 0.5), 0.13) -- the wood is felt all the way along
			elseif e.kind == "cling" then kit.rumble(0.02, 0.04 + 0.24 * e.w * e.w, 0.11) -- the pull is felt, more and more until it tears
			elseif e.kind == "tear" then kit.rumble(0.35, 0.2, 0.12)
			elseif e.kind == "chatter" then kit.rumble(0.3 * e.w, 0.5 * e.w, 0.06)
			elseif e.kind == "warn" then kit.rumble(0.1, 0.35, 0.15) elseif e.kind == "flare" then kit.rumble(0.45, 0.45, 0.3) elseif e.kind == "knot" or e.kind == "caught" then kit.rumble(0.2, 0.5, 0.1) end
			if e.kind == "release" then kit.flash(C.white, 0.5) end
			if e.praise then kit.praise(e.praise, nil, p.w / 2 - #e.praise * 15, 70, if e.grade and e.grade < 0.6 then C.parchment or C.white else C.brassLight) end
		end
		local ended, waited = false, 0
		function V.render(dt)
			if not lesson and stuck >= 0 and not g.done and stage.live() then
				local now = g:progress()
				if now > best + 0.02 then best, stuck = now, 0 else stuck += dt end
				if stuck > 9 then
					stuck = -1
					teach()
				end
			end
			if lesson then
				lesson.step(dt, stage.live() and not g.done)
				local spot, long = lesson.spot()
				local x, y = p.w / 2, p.h - 38
				if spot then -- with a finger: the words right over the place, so that the thumb hides neither
					x = math.clamp(spot.X, 520, p.w - 520)
					y = if long then spot.Y + 250 else spot.Y - 160 -- under the long wood, over everything else
					y = math.clamp(y, 310, p.h - 38)
				end
				lineAt = if lineAt then lineAt:Lerp(Vector2.new(x, y), 1 - math.exp(-dt * 8)) else Vector2.new(x, y)
				line.Position = UDim2.fromOffset(lineAt.X, lineAt.Y)
			end
			prompt()
			if g.done then
				if not ended then
					ended = true
					line.Visible = false
					local sc = g:score()
					poor[kind] = sc < 0.4 or nil
					soft = if sc < 0.4 then math.min(1, soft + 0.5) elseif sc > 0.75 then math.max(0, soft - 0.25) else soft
					stage.over()
				end
				waited += dt
				stage.work(id, 1)
				if stage.done(id) or waited > 9 then V.sim.done = true end
			end
		end
		function V.stop()
			if lesson then lesson.stop() lesson = nil end
			if not ended then
				ended = true
				stage.over()
			end
		end
		if fresh then task.delay(0.1, function() if line.Parent then kit.shout("Something new") end end) end
		return V
	end
end
return View
