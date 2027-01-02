--!nonstrict
-- THE FIRST WAND, SHOWN BY HAND (the tutorial, 2 Jan 2027; Jamie: "Needs a proper tutorial aswell"). Pure. Owner: hands. Screen: client/UI/Lesson. Test: tools/tests/hands_lesson
-- The four games of a first wand (Shared/CraftPlay, CraftCarve). At every moment one thing to do, where, and how:
--   Lesson.of(g) → nil = nothing to do now, or { key, how, a, b?, now, learned, say, touch }
--     how = "slide" (a to b and back) | "drag" (from a to b) | "press" (at a) | "stop" (let go, at once)      a, b = places in the game's own units (g.cam sees them)
--     way = for slide: towards b (-1) or a (1), from where the hand is (at)
--     now = this very moment is the right one (for press: the ring closes)      learned = done once by the player himself: the hand of light leaves, and comes back only if he is stuck
--     say = the one line, touch = the same for a finger. {press} is the button's picture
--   Lesson.project(g, p, aspect) → u, v (0..1 across and down), in front
local V3 = Vector3.new
local L = {}
local abs, max, min = math.abs, math.max, math.min
local CARVE = {
	knot = { say = "A knot! {press} to knock it out", touch = "A knot! Tap it" },
	cut = { say = "Push the stick slowly along the wood, all the way", touch = "Slide your finger slowly along the wood, all the way" },
	oil = { say = "Now rub the oil in: to and fro, quick", touch = "Now rub the oil in: to and fro, quick" },
}
local CATCH = {
	go = { say = "Move your hand to it", touch = "Tap it to catch it" },
	grab = { say = "{press} Now! Catch it", touch = "Tap it to catch it" },
	pull = { say = "Pull it down into the wand", touch = "Drag it down into the wand" },
	stop = { say = "Stop! Let go", touch = "Stop! Let go" },
	cap = { say = "{press} when the glow comes up to the top", touch = "Tap when the glow comes up to the top" },
}
-- a newcomer does not know the word "core": what flies there is called by its name
L.THING = { feather = "feather", none = "string", whisker = "whisker", unicorn = "hair", serpent = "scale", phoenix = "plume", dragon = "heartstring" }
function L.thing(core) for k, v in L.THING do if string.sub(core or "none", 1, #k) == k then return v end end return "core" end
local DIP = {
	down = { say = "Hold the stick down to dip it", touch = "Hold your finger on the pot to dip it" },
	ring = { say = "Let go at the shining ring", touch = "Let go at the shining ring" },
	up = { say = "Now pull it up. Not too hard", touch = "Now slide up to pull it out. Not too hard" },
}
local CANDLES = {
	aim = { say = "Point the wand at a candle", touch = "Tap a candle when the tip is bright" },
	cast = { say = "{press} when the tip is bright", touch = "Tap a candle when the tip is bright" },
	wake = { say = "Once more, for all of them! {press}", touch = "Once more, for all of them! Tap" },
}
-- why, in the words of the man it is for: he stands at the cart and watches (the first wand is always Ambrose's)
L.WHY = { carve = "Not too thin. I've heavy hands.", catch = "There has to be something alive in it, or it's only a stick.", dip = "Dip the end, would you? I don't care for splinters.", candles = "Go on, then. See if it knows you." }
L.WORDS = { carve = CARVE, catch = CATCH, dip = DIP, candles = CANDLES }
local function out(words, key, q)
	q.key, q.say, q.touch = key, words[key].say, words[key].touch
	if q.thing then
		q.say = string.gsub(string.gsub(q.say, " to it$", " to the " .. q.thing), "Pull it", "Pull the " .. q.thing)
		q.touch = string.gsub(string.gsub(q.touch, "^Tap it", "Tap the " .. q.thing), "Drag it", "Drag the " .. q.thing)
		q.say = string.gsub(q.say, "Catch it", "Catch the " .. q.thing)
	end
	return q
end
local OF = {}
local function way(g) -- to which end of the wood now: on to the end, and only there back again. The light never turns him round half way
	local at = g.at.X
	if at > 1.4 then g.lessonWay = -1 elseif at < -1.4 then g.lessonWay = 1 end
	return g.lessonWay or -1
end
function OF.carve(g)
	local o, x = g.plane.o + g.plane.y * 0.2, g.plane.x
	if g.phase == "cut" then
		if (g.held or 0) > 0 then return out(CARVE, "knot", { how = "press", a = o + x * g.at.X, now = true }) end
		return out(CARVE, "cut", { how = "slide", a = o + x * 1.45, b = o - x * 1.45, way = way(g), at = o + x * g.at.X, learned = g.long > 1.9 or (g.wholes or 0) > 0 })
	elseif g.phase == "oil" then return out(CARVE, "oil", { how = "slide", a = o + x * 1.45, b = o - x * 1.45, quick = true, way = way(g), at = o + x * g.at.X, learned = g.oil > 0.55 }) end
	return nil
end
function OF.catch(g)
	if g.phase == "catch" then
		local near = ((g.Q - g.H) * V3(1, 1, 0.3)).Magnitude < g:reach()
		if near then return out(CATCH, "grab", { how = "press", a = g.Q, now = true, thing = L.thing(g.c.core) }) end
		return out(CATCH, "go", { how = "go", a = g.H, b = g.Q, thing = L.thing(g.c.core) })
	elseif g.phase == "feed" then
		if g.state == "flare" then return out(CATCH, "stop", { how = "stop", a = g.H }) end
		return out(CATCH, "pull", { how = "drag", a = g.H + V3(0, 0.1, 0), b = g.H - V3(0, 1.15, 0), thing = L.thing(g.c.core), learned = g.depth > 0.5 })
	elseif g.phase == "cap" and not g.capAt then
		return out(CATCH, "cap", { how = "press", a = g.H - V3(0, 0.02, 0), now = (g.glow or -9) > 0.05 and g.tp > 1 })
	end
	return nil
end
function OF.dip(g)
	if g.endAt then return nil end
	local pot = g.plane.o - V3(0, 0.8, 0) -- where the lacquer stands
	local knows = g.i > 1
	if g.state == "wait" then return out(DIP, "down", { how = "drag", a = pot + V3(0, 0.75, 0), b = pot + V3(0, 0.1, 0), hold = true, learned = knows }) end
	if g.state == "down" then return out(DIP, "ring", { how = "press", a = pot + V3(0, 0.1, 0), off = true, now = -g.h > (g.mark or 0.4) - 0.13, learned = knows }) end
	if g.state == "draw" then return out(DIP, "up", { how = "drag", a = pot + V3(0, 0.15, 0), b = pot + V3(0, 0.85, 0), learned = knows }) end
	return nil
end
function OF.candles(g)
	if g.endAt then return nil end
	local now = g:charge() > 0.62
	if g.phase == "wake" then return out(CANDLES, "wake", { how = "press", a = g.plane.o + V3(0, 0.3, 0), now = now }) end
	local best, bd, n = nil, 99, 0
	local wick = require("./CraftPlay").wick
	for _, i in g.set do
		if g.lit[i] then n += 1 else
			local d = g:off(wick(i))
			if d < bd then best, bd = wick(i), d end
		end
	end
	if not best then return nil end
	return out(CANDLES, if bd < 0.45 then "cast" else "aim", { how = if bd < 0.45 then "press" else "go", a = if bd < 0.45 then best else g:aimed(), b = best, now = now, learned = n >= 2 })
end
-- ── THE GAMES OF DAY TWO AND THREE (craft, 2 Jan): the light shows each of them the first time it comes, as on day one; no card to read while the hands already wait.
-- stick = on the pad: some of them are pushed there and tapped with a finger. Test: tools/tests/craft_lessons, somebody who does only what the light shows
L.NEW = { tug = true, weave = true, brand = true, amber = true, birds = true, grow = true, mend = true, stitch = true, collar = true, charm = true, stars = true, rebirth = true, heart = true, spiral = true, silver = true, surge = true }
L.WORDS.tug = {
	pull = { say = "Pull it up and away", touch = "Hold it, and pull it up and away" },
	ease = { say = "Too hard! Ease off", touch = "Too hard! Ease off" },
}
L.WORDS.weave = { side = { say = "Push to the strand that shines, as the ring closes", touch = "Tap the strand that shines, as the ring closes" } }
L.WORDS.brand = {
	pump = { say = "{press} to work the bellows, till it is golden", touch = "Tap to work the bellows, till it is golden" },
	wait = { say = "Golden. Let it soak", touch = "Golden. Let it soak" },
	aim = { say = "Bring the iron over the ring", touch = "Bring the iron over the ring" },
	down = { say = "{press} to press it down", touch = "Tap to press it down" },
	lift = { say = "{press} when the ring burns gold", touch = "Tap when the ring burns gold" },
}
L.WORDS.amber = {
	up = { say = "It runs. Roll it up", touch = "It runs. Hold, and slide up to roll it" },
	dn = { say = "It runs. Roll it down", touch = "It runs. Hold, and slide down to roll it" },
	spark = { say = "{press} as the spark dips", touch = "Tap the spark as it dips" },
}
L.WORDS.birds = { aim = { say = "Point the wand at a bird", touch = "Tap a bird when the tip is bright" }, cast = { say = "{press} when the tip is bright", touch = "Tap a bird when the tip is bright" } }
L.WORDS.grow = { go = { say = "Lead the vine to the light", touch = "Slide to the light. The vine follows" } }
L.WORDS.mend = {
	aim = { say = "Point at a piece", touch = "Tap a piece to take it" },
	take = { say = "{press} to take it", touch = "Tap a piece to take it" },
	bring = { say = "Bring it to the cup. Gently", touch = "Slide it to the cup. Gently" },
}
L.WORDS.stitch = { aim = { say = "Point at the shining hole", touch = "Tap the shining hole" }, press = { say = "{press} on the shining hole", touch = "Tap the shining hole" } }
function OF.tug(g)
	if g.phase or (g.numb or 0) > 0 then return nil end
	local a = V3(g.plane.o.X + 0.3, 2.0, g.plane.o.Z)
	if g.T > 0.93 + 0.05 * g.easy then return out(L.WORDS.tug, "ease", { how = "stop", a = a }) end
	return out(L.WORDS.tug, "pull", { how = "pull", a = a, b = a + V3(-0.72, 1.1, 0), learned = g.roots < 3 })
end
function OF.weave(g, stick)
	if g.phase then return nil end
	local side = g.turn[g.i]
	if not side then return nil end
	local o = g.plane.o
	local off = g.t - (g.at0 + (g.i - 1) * g.beat)
	local now = abs(off) < g:window() * 1.2
	local b = o + V3(side * 0.85, 0.1, 0)
	return out(L.WORDS.weave, "side", if stick then { how = "flick", a = o, b = b, now = now, learned = g.good > 3 } else { how = "press", a = b, now = now, learned = g.good > 3 })
end
function OF.brand(g)
	local W, o = L.WORDS.brand, g.plane.o
	if g.phase == "heat" then
		local eye = g.cam.Position + g.cam.LookVector * 3
		local lo = 0.76 - 0.06 * g.easy
		if g.heat > lo + 0.13 then return out(W, "wait", { how = "wait", a = eye, learned = g.soak > 0.6 }) end
		return out(W, "pump", { how = "press", a = eye, now = true, learned = g.soak > 0.6 })
	elseif g.phase == "aim" then
		local off = g.at + (g.wob or Vector2.new())
		local at = o + g.plane.x * off.X + g.plane.y * off.Y
		if off.Magnitude > 0.13 then return out(W, "aim", { how = "lead", a = at, b = o }) end
		return out(W, "down", { how = "press", a = o, now = true })
	elseif g.phase == "burn" then return out(W, "lift", { how = "press", a = o, now = g.burn > 0.9 and g.burn < 1.15 }) end
	return nil
end
function OF.amber(g, stick)
	if g.endAt then return nil end
	local W, o, sp = L.WORDS.amber, g.plane.o, g.spark
	if sp and sp.p and #(g.kept or {}) == 0 and sp.t > sp.life * 0.25 and abs(g.phi) < 1 then return out(W, "spark", { how = "press", a = sp.p, now = sp.near == true }) end
	local up = g.phi > 0
	local far = math.min(1, abs(g.phi) / 0.9)
	return out(W, if up then "up" else "dn", { how = "pull", a = o, b = o + g.plane.y * ((if up then 0.45 else -0.45) * far), learned = g.set > 0.35, hold = true })
end
L.WORDS.collar = { aim = { say = "Bring the hammer over a bright swelling", touch = "Tap the bright swelling to strike it" }, hit = { say = "{press} to strike it", touch = "Tap the bright swelling to strike it" } }
L.WORDS.charm = { by = { say = "Keep your hand by its head", touch = "Keep your finger by its head" } }
L.WORDS.stars = { aim = { say = "Now this one first. Then the rest, in order", touch = "Now this one first. Then the rest, in order" }, tap = { say = "{press} on it. Then the rest, in order", touch = "Now this one first. Then the rest, in order" } }
function OF.collar(g)
	if g.endAt then return nil end
	local w = g.lessonPiece
	if not w or w.k <= 0 or not table.find(g.bumps, w) then
		w = nil
		for _, b in g.bumps do if b.k > 0 and (w == nil or b.z < w.z) then w = b end end
		g.lessonPiece = w
	end
	if not w then return nil end
	local p = g.spot(w) -- on the plane
	local at = g.plane.o + g.plane.x * g.at.X + g.plane.y * g.at.Y
	local b = g.plane.o + g.plane.x * p.X + g.plane.y * p.Y
	local near = (p - g.at).Magnitude < 0.1
	if near then return out(L.WORDS.collar, "hit", { how = "press", a = b, now = (g.blow or 0) <= 0, learned = g.good >= 2 }) end
	return out(L.WORDS.collar, "aim", { how = "go", a = at, b = b, now = true, learned = g.good >= 2 })
end
function OF.charm(g, stick)
	if g.phase then return nil end
	local o = g.plane.o
	local head = V3(g.head.X, g.head.Y, o.Z)
	return out(L.WORDS.charm, "by", { how = "lead", a = if stick then o + g.plane.x * g.at.X + g.plane.y * g.at.Y else head, b = head, learned = g.calm > 0.45 })
end
local function onto(g, p) local _, q = g:off(p) return g.plane.o + g.plane.x * q.X + g.plane.y * q.Y end -- where one must point to point at it
local function aimed(g, words, list, r, held) -- something to point at, and then the button. words = { aim, press }
	local best, bd = nil, 99
	for _, p in list do local d = g:off(p) if d < bd then best, bd = p, d end end
	if not best then return nil end
	held.now = if held.now == nil then true else held.now
	if bd < r then held.how, held.a = "press", best return out(L.WORDS[g.kind], words[2], held) end
	held.how, held.a, held.b = "go", g:aimed(), onto(g, best)
	return out(L.WORDS[g.kind], words[1], held)
end
function OF.birds(g)
	if g.endAt then return nil end
	local list = {}
	for _, b in g.birds do if b.at and b.t > 0.5 then table.insert(list, b.at) end end
	return aimed(g, { "aim", "cast" }, list, 0.45, { now = g:charge() > 0.62, learned = g.got >= 2 })
end
function OF.grow(g, stick)
	if g.endAt or not g.want then return nil end
	return out(L.WORDS.grow, "go", { how = "lead", a = if stick then g:aimed() else g.tip, b = if stick then onto(g, g.want.p) else g.want.p, learned = g.got >= 2 })
end
function OF.mend(g, stick)
	if g.endAt then return nil end
	if g.hold then return out(L.WORDS.mend, "bring", { how = "lead", a = if stick then g:aimed() else g.hold.p, b = onto(g, g.cup), slow = true, learned = (g.got or 0) >= 2 }) end
	local w = g.lessonPiece -- one piece, and it stays that one: between two as far away as each other the light jumped to and fro
	if not w or w.home then
		local bd = 99
		w = nil
		for _, q in g.left do if not q.home then local d = g:off(q.p) if d < bd then w, bd = q, d end end end
		g.lessonPiece = w
	end
	local list = if w then { w.p } else {}
	return aimed(g, { "aim", "take" }, list, 0.45, { learned = (g.got or 0) >= 2 })
end
function OF.stitch(g)
	if g.endAt or g.i > g.n then return nil end
	return aimed(g, { "aim", "press" }, { g:hole(g.i) }, 0.2, { learned = g.i > 4 })
end
-- the great shops
L.WORDS.rebirth = { catch = { say = "Catch the bright ones. Leave the ash", touch = "Slide to the bright ones. Leave the ash" } }
L.WORDS.heart = { beat = { say = "{press} with every beat, as the ring closes", touch = "Tap with every beat, as the ring closes" } }
L.WORDS.spiral = { line = { say = "Keep the knife on the chalk line", touch = "Slide the knife along the chalk line" } }
L.WORDS.silver = { run = { say = "Tip the plate: the silver runs that way", touch = "Slide that way: the plate tips, and it runs" }, brake = { say = "Brake for the corner!", touch = "Brake for the corner!" } }
L.WORDS.surge = { hold = { say = "Keep the light on the orb. It pulls!", touch = "Keep your finger on the orb. It pulls!" }, go = { say = "{press} to let it go!", touch = "Tap to let it go!" } }
function OF.rebirth(g)
	if g.phase then return nil end
	local o, w = g.plane.o, g.lessonPiece
	if not w or not table.find(g.fall, w) or w.y < -1.25 then
		w = nil
		for _, q in g.fall do if not q.ash and q.y < 1.9 and q.y > -0.9 and (w == nil or q.y < w.y) then w = q end end -- the lowest first: it is the next to be lost
		g.lessonPiece = w
	end
	if not w then return nil end
	return out(L.WORDS.rebirth, "catch", { how = "lead", a = o + V3(g.at.X, g.at.Y, 0), b = V3(w.p.X, math.clamp(w.p.Y - 0.25, o.Y - 1.25, o.Y + 0.75), o.Z), learned = g.got >= 4 })
end
function OF.heart(g)
	if g.phase or not g.beats[g.i] then return nil end
	local off = g.t - g.beats[g.i]
	return out(L.WORDS.heart, "beat", { how = "press", a = V3(g.plane.o.X, 4.3, 0.4), now = abs(off) < 0.115 * (1 + 0.7 * g.easy), learned = g.trust > 0.6 })
end
function OF.spiral(g)
	if g.endAt then return nil end
	local o, x = g.plane.o, g.plane.x
	return out(L.WORDS.spiral, "line", { how = "lead", a = o + x * g.at.X, b = o + x * g:line(g.s + 0.12), learned = g.run > 1.2 })
end
function OF.silver(g)
	if g.endAt then return nil end
	local o = g.plane.o
	local i, q = g:where(g.s)
	local d, v, n = q.d, g.v, g.seg[i + 1]
	local words = "run"
	if n then -- how quick may it be here, so that it can still be slow at the corner
		local turn = 1 - q.d:Dot(n.d)
		local limit = (if turn < 0.15 then 9 elseif turn < 0.7 then 1.35 elseif turn < 1.3 then 0.95 else 0.7) * 0.8
		local left = max(0, q.s + q.l - g.s - max(0, v) * 0.3)
		if left < 0.25 and limit < 9 then d = d:Lerp(n.d, 0.5) end -- already leaning into the next
		if v > math.sqrt(limit * limit + 2 * 1.6 * left) then d, words = -q.d, "brake" end
	end
	if d.Magnitude < 0.05 then d = q.d end
	d = d.Unit
	return out(L.WORDS.silver, words, { how = "pull", a = o, b = o + g.plane.x * (d.X * 0.7) - g.plane.y * (d.Y * 0.7), hold = true, learned = words == "run" and g.far > 0.45 * g.total })
end
function OF.surge(g, stick)
	if g.endAt then return nil end
	if g.phase == "loose" then return out(L.WORDS.surge, "go", { how = "press", a = g:orb(), now = true }) end
	return out(L.WORDS.surge, "hold", { how = "lead", a = g:aimed(), b = onto(g, g:orb()), learned = g.fill > 0.5 })
end
function OF.stars(g) -- only the very first star: the order is for him to remember
	if g.phase ~= "draw" or g.round ~= 1 or g.k ~= 1 then return nil end
	return aimed(g, { "aim", "tap" }, { g:star(g.seq[1]) }, 0.3, {})
end
function L.of(g, stick) local f = OF[g.kind] return if f and not g.done then f(g, stick) else nil end
-- WHAT WOULD HAVE MADE IT BETTER: one short line after a game that did not go well, the thing that cost most. nil = it went well, or there is nothing to say. A mark alone teaches nobody anything
local function most(list) -- { { how much it cost, what to say } }
	local best, n = nil, 0.05
	for _, q in list do if q[1] > n then best, n = q[2], q[1] end end
	return best
end
local WHY = {
	carve = function(g)
		if g.cutting > 0.5 and g.sang / g.cutting < 0.6 then return if (g.harsh or 0) > 0.2 or g.v > g.grain.hi then "Slower. Let the knife sing" else "A little quicker. Let the knife sing" end
		return if (g.took or g.t) > 16 then "Long strokes, from end to end" else nil
	end,
	catch = function(g)
		if g.phase == "catch" then return "Close your hand right on it" end
		return most({ { 0.043 * g.miss, "Close your hand right on it" }, { 0.063 * g.kicks, "Stop pulling when it flares" }, { 0.25 * (1 - (g.cap or 0)), "Press as the glow reaches the top" }, { max(0, (g.caughtIn or 20) - 9) / 120, "Close your hand right on it" } })
	end,
	dip = function(g) return most({ { 0.1 * (g.soon or 0), "Hold on until the ring shines" }, { 0.1 * (g.late or 0), "Let go sooner, at the ring" }, { 0.06 * (g.tears or 0), "Pull it up more gently" } }) end,
	candles = function(g)
		local need = #g.set + g.out
		return most({ { 0.09 * max(0, g.shots - need), if g.early > 1 then "Wait until the tip is brightest" else "Point right at the flame, then cast" }, { max(0, (g.took or g.t) - 3 - need * 2.1) / 45, "Cast each time the tip is bright" } })
	end,
	brand = function(g)
		return most({ { 0.28 * min(0.8, 0.12 * g.over + max(0, (g.heatAt or g.t) - 8) / 26), if g.over > 1.5 then "Fewer puffs once it is golden" else "Pump quicker at the start" }, { 0.32 * max(0, (g.err or 1) * 1.9 - 0.08), "Put it right over the ring" }, { 0.4 * (1 - (g.lift or 0)), if (g.burn or 0) < 1 then "Hold it down a little longer" else "Lift it sooner" } })
	end,
	tug = function(g) return most({ { 0.13 * g.miss, "Ease off when it goes red" }, { max(0, g.t - 12) / 40, "Keep it tight all the time" } }) end,
	weave = function() return "Move as the ring closes" end,
	heart = function() return "Listen, and press with the beat" end,
	amber = function(g) return if g.drips > 0 then "Small moves. Keep the thick on top" else nil end,
	charm = function() return "Stay close to its head" end,
	mend = function(g) return most({ { 0.09 * g.drop, "Carry it gently" }, { max(0, g.t - g.par) / 40, "Any piece will do, take the nearest" } }) end,
	stars = function(g) return if g.wrong > 0 then "Say the order to yourself" else nil end,
	birds = function() return "Cast a little ahead of them" end,
	collar = function() return "Strike when the hammer is over it" end,
	silver = function(g) return if g.spill > 0 then "Slow down before the corner" else nil end,
	spiral = function() return "Keep the blade on the chalk" end,
	surge = function() return "Push back against it" end,
}
function L.why(g, score) -- score 0..1
	local f = WHY[g.kind]
	return if f and score < 0.84 then f(g) else nil
end
function L.project(g, p, aspect)
	local q = g.cam:PointToObjectSpace(p)
	local z = max(-q.Z, 1e-3)
	local h = math.tan(math.rad(g.fov) / 2)
	return (q.X / z / h / aspect + 1) / 2, (1 - q.Y / z / h) / 2, q.Z < 0
end
return L
