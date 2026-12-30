--!nonstrict
-- The hand games of the bench on the screen (Shared/CraftPlay has the rules and the picture, client/CraftStage shows them in the workroom). Owner: people chat.
-- Nothing is drawn over the room but one line that says what to do now. The game that comes depends on the bench: every cart and every shop brings a new one (Play.UNLOCK).
--   PlayView.make(id, stage, data) → function(area, p, kit) → the view UI/Bench wants, or nil when there is no such game
local Shared = game:GetService("ReplicatedStorage").Shared
local Play = require(Shared.CraftPlay)
local Theme = require("./Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local View = {}
local played = {} -- in this visit
local TEACH = {
	catch = { title = "Catch the core", icon = "press", text = "It's alive. Move your hand to it and snatch it, then pull it down into the wand.", touch = "It's alive. Tap it to snatch it, then drag down to pull it into the wand.", say = "Pull while it is calm. Stop when it flares, or it kicks." },
	cord = { title = "Wind the grip", icon = "circle", text = "Roll the stick round and round, steadily. Press when a knot reaches the wood.", touch = "Go round and round with your finger, steadily. Tap the button when a knot reaches the wood.", say = "Too slow and it hangs loose. Too fast and it slips." },
	brand = { title = "Burn the rune", icon = "press", text = "Pump the bellows until the iron is golden. Line it up, press it down, and lift it in time.", touch = "Tap to pump the bellows. Drag the iron over the ring, tap to press it down, tap to lift.", say = "Pale if you lift too soon. Black if you are late." },
	collar = { title = "The silver collar", icon = "press", text = "Move the hammer over each bright swelling and strike. Be quick: it is cooling.", touch = "Tap each bright swelling to strike it. Be quick: it is cooling.", say = "Cold silver takes two blows." },
	silver = { title = "Pour the rune", icon = "trace", text = "Tip the plate with the stick. Run the silver right round the rune and brake for the corners.", touch = "Drag to tip the plate. Run the silver right round the rune and brake for the corners.", say = "Fast on the straights, slow into the corners." },
	candles = { title = "The first spell", icon = "press", text = "Point the wand at a candle. Cast when the tip is brightest.", touch = "Tap a candle to cast at it, when the tip of the wand is brightest.", say = "Cast too soon and it only coughs." },
	birds = { title = "Paper birds", icon = "press", text = "They want to get out. Lead them a little, and cast when the tip is bright.", touch = "Tap a bird to cast at it, when the tip of the wand is bright. Aim a little ahead.", say = "Aim where it is going, not where it is." },
	surge = { title = "Hold on to it", icon = "updown", text = "The wand throws itself about. Push against it and keep the light on the orb. Then let go.", touch = "The wand throws itself about. Drag to keep the light on the orb. Then tap to let go.", say = "It leans one way, then jumps the other." },
}
View.TEACH = TEACH
-- what each thing sounds like: { sound, how many of them, loudness, pitch }
local SAY = {
	caught = { "whoosh_1", 0, 0.7, 1.3 }, missed = { "whoosh_2", 0, 0.5, 1.1 }, bolt = { "wisp", 0, 0.5, 1.4 }, dash = { "wisp", 0, 0.35, 1.7 }, feed = { "bench_creak", 0, 0.4 }, warn = { "ui_ready", 0, 0.45, 0.8 }, flare = { "ward_hit", 0, 0.45, 0.8 }, kick = { "hit_magic", 0, 0.8, 0.8 }, ["in"] = { "forge_gulp", 0, 0.8 }, cap = { "bench_thump", 0, 1 }, escape = { "forge_bloom", 0, 0.6, 1.2 },
	coil = { "rope", 0, 0.5 }, knot = { "ui_ready", 0, 0.4 }, smooth = { "forge_clink", 0, 0.5, 1.2 }, lump = { "knock_wood_1", 0, 0.6 }, slip = { "rope_snap", 0, 0.7 }, tied = { "rope_heave", 0, 0.8 },
	puff = { "forge_bellows", 0, 0.8 }, spit = { "forge_tick", 0, 0.7 }, golden = { "forge_bloom", 0, 0.5 }, drawn = { "forge_iron_ring", 0, 0.7 }, down = { "forge_brand", 0, 1 }, up = { "forge_brand_off", 0, 0.8 },
	strike = { "bell_silver", 0, 0.45 }, dent = { "knock_wood_2", 0, 0.8, 0.8 }, round = { "forge_iron_ring", 0, 0.4 }, closed = { "forge_quench", 0, 0.8 },
	spill = { "forge_glug", 0, 0.9 }, corner = { "forge_clink", 0, 0.4 }, filled = { "sparkle", 0, 0.8 },
	cast = { "cast", 0, 0.7 }, fizzle = { "wand_fizzle", 0, 0.7 }, lit = { "candle", 0, 1 }, wide = { "bolt_wood_1", 0, 0.5 }, draught = { "wind_gust", 0, 0.6 }, snuffed = { "candle", 0, 0.6, 0.6 }, bird = { "paper_1", 0, 0.5 }, burst = { "paper_3", 0, 0.9, 1.3 }, escaped = { "paper_2", 0, 0.4, 0.7 },
	buck = { "whoosh_3", 0, 0.6 }, hold = { "charge", 0, 0.4 }, full = { "charge_full", 0, 0.9 }, release = { "cast_big", 0, 1 }, all = { "sparkle", 0, 0.9 },
}
-- sparks: { how many, colour ("core" = the colour of the wand's heart), smoke? }
local SPARK = { caught = { 16, "core" }, missed = { 4, "core" }, kick = { 26, "core" }, cap = { 30, "core" }, escape = { 26, "core" }, down = { 24, "#ffa24a" }, up = { 10, "#ffa24a" }, spit = { 6, "#ffd27a" }, strike = { 12, "#ffd27a" }, dent = { 3, "#c9ced6" }, cast = { 10, "core" }, fizzle = { 6, "#c8c4c0", true }, puff_out = { 5, "#c8c4c0", true }, lit = { 14, "#ffc46a" }, wide = { 9, "core" }, burst = { 22, "#f3e8cf" }, snuffed = { 6, "#c8c4c0", true }, release = { 90, "core" }, buck = { 8, "core" } }
local SHAKE = { kick = 0.22, cap = 0.12, down = 0.1, strike = 0.06, slip = 0.12, release = 0.5, buck = 0.1, spill = 0.08, escape = 0.12 }

function View.make(id, stage, data, coreColor)
	return function(area, p, kit)
		local walk = stage.walker()
		if not walk then return nil end
		local level = Play.level(data)
		local kind = Play.pick(id, level, { jobId = p.id, handle = p.handle }, played)
		if not kind then return nil end
		local fresh = Play.UNLOCK[level].kind == kind and level > 1 and not played[kind]
		local okG, glyph = pcall(function() return require("./Draw").runeGlyph(if p.rune and p.rune ~= "none" then p.rune else "leaf") end)
		local g = Play.new(kind, { walk = walk, level = level, core = p.core, rune = p.rune, handle = p.handle, assist = p.assist, skill = p.skill, seed = p.seed or 1, color = coreColor, glyph = okG and glyph or nil })
		if not stage.play(id, kind, g) then return nil end
		played[kind] = true
		local T = TEACH[kind]
		local V = { key = kind, title = T.title, say = T.say, teach = { icon = T.icon, text = T.text, touch = T.touch, title = if fresh then "New: " .. string.lower(T.title) else T.title }, noTouchPress = true, game = g, brief = 7 }
		-- one line under the hands: what to do now
		local touch = Theme.device() == "touch"
		local line = box(area, p.w / 2, p.h - 38, 1200, 76, { anchor = { 0.5, 0.5 }, z = 20, name = "Prompt" })
		local words = text(line, "", 0, 0, 1200, 74, { font = F.head, size = 46, color = C.honey, align = "c", v = "m", stroke = 4, strokeColor = C.shadow, strokeTrans = 0.1, scaled = true })
		local pic = nil
		local shown = nil
		local function prompt()
			local str = if not stage.live() then "" else g.prompt or ""
			if str == shown then return end
			shown = str
			if pic then pic:Destroy() pic = nil end
			local press = string.find(str, "{press}", 1, true) ~= nil
			str = string.gsub(str, "^{press}", if touch then "Tap" else "Press")
			str = string.gsub(str, "{press}", if touch then "tap" else "press")
			words.Text = str
			if press and not touch then pic = Theme.glyph(line, "Confirm", 600 - math.min(560, #str * 10.5) - 48, 37, 62) end
			if str ~= "" then Theme.pop(line, 0.8, 0.2) end
		end
		local thumb = nil
		local queued, was = false, false
		if touch and kind == "cord" then thumb = kit.actionButton("Knot", p.w - 300, p.h - 210, 260, 150, function() queued = true end) end
		function V.press() queued = true end
		function V.pointer(x, y, down, mouse)
			local cam = workspace.CurrentCamera
			local view = if cam then cam.ViewportSize else Vector2.new(16, 9)
			local gui = area:FindFirstAncestorOfClass("ScreenGui")
			local a, size = area.AbsolutePosition, area.AbsoluteSize
			local px = a.X + x / p.w * size.X
			local py = a.Y + y / p.h * size.Y + (if gui and not gui.IgnoreGuiInset then gui.AbsolutePosition.Y else 0)
			local u, v = g:screen(px / math.max(1, view.X), py / math.max(1, view.Y), view.X / math.max(1, view.Y))
			if kind == "silver" then u, v = (x - p.w / 2) / 330, (p.h / 2 - y) / 260 elseif kind == "cord" then u, v = (x - p.w / 2) / 300, (p.h / 2 - y) / 300 end
			local tap = down and not was
			was = down
			return { u = u, v = v, down = down or (mouse and (kind == "silver" or kind == "cord")) or false, tap = tap, mouse = mouse }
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
			if g.done or not stage.live() then queued = false return extra end
			inp.press = queued
			queued = false
			local ev = g:step(dt, inp)
			inp.tap = nil
			return ev
		end
		function V.progress() return math.clamp(g:progress(), 0, 1) end
		function V.event(e)
			local s = SAY[e.kind]
			if s and s[2] == 0 then stage.say(s[1], s[3], (s[4] or 1) * (if e.kind == "strike" then 0.8 + 0.05 * math.min(e.run or 0, 12) elseif e.kind == "coil" then 0.9 + 0.03 * (e.n or 0) else 1)) end
			local q = SPARK[e.kind]
			if q then stage.burst(e.p or g.plane.o, q[1], if q[2] == "core" then coreColor else q[2], q[3]) end
			if e.kind == "burst" then stage.burst(e.p, 10, "#ffb45a") end
			local a = SHAKE[e.kind]
			if a then
				stage.shake(a, 0.25)
				kit.rumble(math.min(1, a * 3), math.min(1, a * 2), 0.12)
			elseif e.kind == "warn" then kit.rumble(0.1, 0.35, 0.15) elseif e.kind == "flare" then kit.rumble(0.45, 0.45, 0.3) elseif e.kind == "knot" or e.kind == "caught" then kit.rumble(0.2, 0.5, 0.1) end
			if e.kind == "release" then kit.flash(C.white, 0.5) end
			if e.praise then kit.praise(e.praise, nil, p.w / 2 - #e.praise * 15, 70, if e.grade and e.grade < 0.6 then C.parchment or C.white else C.brassLight) end
		end
		local ended, waited = false, 0
		function V.render(dt)
			prompt()
			if g.done then
				if not ended then
					ended = true
					line.Visible = false
					if thumb then thumb.Visible = false end
					stage.over()
				end
				waited += dt
				stage.work(id, 1)
				if stage.done(id) or waited > 9 then V.sim.done = true end
			end
		end
		function V.stop()
			if not ended then
				ended = true
				stage.over()
			end
		end
		if fresh then task.delay(0.1, function() if line.Parent then kit.shout(Play.UNLOCK[level].title) end end) end
		return V
	end
end
function View.known(data) return Play.UNLOCK[Play.level(data)] end
return View
