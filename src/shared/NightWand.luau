--!nonstrict
-- What the wand you made does at night. Owner: night. Pure; loads in Lune. The oak has its own sums (OakCut); every other job reads its wand here, on the server and on the player's own screen.
--   NightWand.of(w, combat) → p.  Grade: how much it does (force 0..1, bite, rate). Wood: the way it does it (wide, neat, stray, steady). Core: its trick.
--   NightWand.words(job, w, p) → one line for the player who holds it, about THIS job
local OakCut = require("./OakCut")
local NightWand = {}
function NightWand.of(w, combat)
	local p: any = OakCut.wand(w, combat)
	p.force = math.max(0, math.min(1, (p.bite - 9) / 24)) -- street twig about 0, chapter six about 1
	p.reach = 1 + 0.35 * p.force + (if p.neat then 0.15 else 0)
	return p
end
NightWand.dice = OakCut.dice
-- what each trick looks like in each job. Every line is something you can SEE happen
local TRICK = {
	wood = { light = "It lifts a whole tree and puts it down further off.", shake = "It thumps. Every tree near you jumps back.", deep = "What it roots stays rooted twice as long.", burn = "It leaves sparks a tree won't cross.", jump = "It jumps to the next tree." },
	bridge = { light = "Rocks weigh nothing: it carries two.", shake = "What it throws lands twice.", deep = "What it throws lands hard.", burn = "What it throws arrives on fire.", jump = "What it throws bounces, and hits again." },
	glade = { light = "Its light floats on ahead by itself.", shake = "Its light lands with a thump. Not too near!", deep = "Its light shows up every wire near it.", burn = "Its light lasts and lasts.", jump = "Its light hops." },
	church = { light = "Two scales come at a time.", shake = "The bell it rings goes on swinging.", deep = "It pulls hard, even under water.", burn = "The bell it rings glows, and hums for longer.", jump = "It rings the next bell too." },
	cliffs = { light = "The ember rides easy: the wind takes less.", shake = "It breaks a gust with one knock.", deep = "It holds the fire deep, where the wind can't reach.", burn = "It feeds the ember by itself.", jump = "Fire jumps from it, further than you'd think." },
	dragon = { light = "It finds the gaps between the scales.", shake = "It rattles the plate: the light stays longer.", deep = "It goes in deep.", burn = "It burns. A fire dragon finds that funny.", jump = "Now and then it jumps, and bites twice." },
}
local WAY = {
	wood = { wide = "A wide flash: it roots the neighbours too", neat = "A clean flash: it holds a tree longer", stray = "It roots the tree it likes", plain = "A plain, honest flash" },
	bridge = { wide = "Big hands: it catches what's only near", neat = "A sure catch and a straight throw", stray = "It throws where it likes", plain = "Plain, honest hands" },
	glade = { wide = "A big, loud light. Not too near!", neat = "The light goes just where you point", stray = "The light wanders about", plain = "A plain, honest light" },
	church = { wide = "It rings a bell hard", neat = "It rings a bell from right across the church", stray = "It rings the bell it likes", plain = "A plain, honest knock" },
	cliffs = { wide = "It breaks a gust for everybody", neat = "Quick against the wind", stray = "It flaps a bit in the wind", plain = "It'll do against a breeze" },
	dragon = { wide = "Slow, heavy blows", neat = "Quick, exact blows", stray = "It hits what it likes", plain = "Plain, honest blows" },
}
function NightWand.words(job, w, p)
	local q, t = WAY[job] or WAY.wood, TRICK[job] or TRICK.wood
	local how = if p.wide > 0 then q.wide elseif p.neat then q.neat elseif p.stray > 0.08 then q.stray else q.plain
	return how .. ". " .. (t[p.trick or ""] or "No core, no tricks.")
end
return NightWand
