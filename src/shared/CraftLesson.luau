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
local abs, max = math.abs, math.max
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
	wake = { say = "Once more, for the whole room! {press}", touch = "Once more, for the whole room! Tap" },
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
	if g.state == "down" then return out(DIP, "ring", { how = "press", a = pot + V3(0, 0.1, 0), off = true, now = g.h < -0.3, learned = knows }) end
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
function L.of(g) local f = OF[g.kind] return if f and not g.done then f(g) else nil end
function L.project(g, p, aspect)
	local q = g.cam:PointToObjectSpace(p)
	local z = max(-q.Z, 1e-3)
	local h = math.tan(math.rad(g.fov) / 2)
	return (q.X / z / h / aspect + 1) / 2, (1 - q.Y / z / h) / 2, q.Z < 0
end
return L
