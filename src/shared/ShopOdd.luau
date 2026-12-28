--!nonstrict
-- THE SHOP GOES WRONG: which thing, when, and what it means. Pure (docs/drafts/ANOMALY.md 6); tested rule by rule in tools/tests/away_odd.luau. Owner: shop.
-- The shop is a witness, not an enemy: a true sign is always about somebody real (the next Hushed customer) or something real (trouble already on its way tonight). The rest have an ordinary cause.
--   Odd.list / Odd.byId        { id, stage, name, room, means = {marks} | night = kind, yes, no }      stage = when the thing stands in the shop (world/lib/shop_one.luau, Odd_ groups)
--   Odd.plan(rng, ctx) → events     ctx = { day, stage, cases = {{guilty, sign}}, tonight = {[kind] = true}, since = {[id] = day it was put there}, recent = {ids}, have = {[id] = true} }
--        event = { id, at = it changes before this customer comes in, mark? | night?, harmless? }
--   Odd.sees(eye, look, at) → bool       is that player looking that way? nothing changes in front of anybody
--   Odd.new(events) → game               { events, chalk = 3, rings = {} }
--   Odd.chalk(game, id) → "right" | "harmless" | "wrong" | "again" | "empty", event?
--   Odd.bold(e, served) → 1..3           bolder with every customer it is left alone
local Odd = {}
Odd.CHALK = 3
Odd.QUIET = 0.5 -- days on which nothing at all changes, so that an empty search is honest
Odd.TRUE = 0.65 -- of the days with a change, how often it means something when it could
Odd.colors = { cold = "#8fc7e8", quiet = "#b9b2d6", absent = "#f6f2e6", ash = "#8d8781", ["false"] = "#e0b53c", night = "#8a5bb0", harmless = "#cfc7b2" }
Odd.words = { cold = "Cold", quiet = "Quiet", absent = "Absent", ash = "Ash", ["false"] = "False" }
local ANY = { cold = true, quiet = true, absent = true, ash = true, ["false"] = true }
Odd.list = {
	{ id = "S1", stage = 1, name = "The stools", room = "front", means = { absent = true }, yes = "Four stools. There were five.", no = "Pip's name is under it. She lent you hers." },
	{ id = "S2", stage = 1, name = "The price board", room = "front", means = { ["false"] = true }, yes = "The word changes back while your hand is still on it.", no = "Rain has run the chalk." },
	{ id = "S3", stage = 1, name = "The lantern", room = "front", means = { cold = true }, yes = "The light comes back into it, all at once.", no = "Low on oil. It wanted filling." },
	{ id = "S4", stage = 3, name = "The portrait", room = "front", means = ANY, yes = "She turns round to face the room. She looks relieved.", no = "The door slammed. She hangs by one nail." },
	{ id = "S5", stage = 3, name = "The tall mirror", room = "hall", means = { absent = true }, yes = "It hurries, and is you again.", no = "Dirty glass. It wanted wiping." },
	{ id = "S6", stage = 3, name = "The wand boxes", room = "front", night = "robbery", yes = "It stops breathing. Something wanted what is in it.", no = "A mouse. It leaves by the skirting." },
	{ id = "S7", stage = 3, name = "The third floorboard", room = "front", night = "robbery", yes = "Whoever was under it has gone. There is a crowbar.", no = "It has always creaked." },
	{ id = "S8", stage = 3, name = "The cat's corner", room = "front", night = "any", yes = "He walks through the corner, tail up. Whatever sat there has left to tell the others.", no = "A spider. He would like it dealt with." },
	{ id = "S9", stage = 4, name = "The tall clock", room = "front", means = { quiet = true, absent = true }, yes = "It ticks forwards again.", no = "It wanted winding." },
	{ id = "S10", stage = 4, name = "The records book", room = "front", means = { ["false"] = true }, yes = "The last line fades as you ring it. Nobody here wrote that.", no = "One of you did write it. Ask who." },
	{ id = "S11", stage = 4, name = "The front window", room = "front", means = ANY, yes = "From the step you count one fewer. It has stopped waiting.", no = "The coat stand, in the glass." },
	{ id = "S12", stage = 5, name = "The stairs", room = "upstairs", night = "raid", yes = "Fifteen steps. There were sixteen this morning.", no = "You counted the landing." },
	{ id = "S13", stage = 5, name = "The blank wall", room = "upstairs", night = "curse", yes = "Plaster, and nothing but plaster. Your chalk mark is on it.", no = "The cupboard, with the lamp left on inside." },
	{ id = "S15", stage = 6, once = true, name = "The dead lamps", room = "hall", yes = "It will not rub off. Vesper Hollow has your names.", no = "" },
	{ id = "S14", stage = 6, name = "The dragon's skull", room = "crown", means = ANY, yes = "The skull swings back to where it hung.", no = "The draught from the big door." },
}
Odd.byId = {}
for _, q in Odd.list do Odd.byId[q.id] = q end
local function pick(rng, l) return l[math.min(#l, math.floor(rng() * #l) + 1)] end
function Odd.allowed(q, ctx): boolean
	if q.once or q.stage > ctx.stage or not (ctx.have and ctx.have[q.id]) then return false end
	local n = 0
	for _, x in Odd.list do if x.stage <= ctx.stage and ctx.have[x.id] then n += 1 end end
	local at = table.find(ctx.recent or {}, q.id)
	if at and at <= math.clamp(n - 2, 1, 3) then return false end -- not the same thing again soon (a small shop has little to choose from)
	return ctx.day - ((ctx.since or {})[q.id] or -99) >= 2 -- it has stood still for a whole day, and two days if it is new
end
function Odd.plan(rng, ctx)
	local n = #ctx.cases
	if ctx.finale and ctx.have and ctx.have.S15 then return { { id = "S15", at = 1, night = "finale" } } end -- once, on the day he comes: nothing else competes with it
	if ctx.day <= 2 or n < 2 then return {} end
	if rng() < Odd.QUIET then return {} end
	local out, rooms = {}, {}
	local most = if ctx.stage >= 5 then (if rng() < 0.45 then 2 else 1) else 1
	for _ = 1, most do
		local yes, no = {}, {}
		for _, q in Odd.list do
			if Odd.allowed(q, ctx) and not rooms[q.room] then
				for i = 2, n do -- never about the first customer: he is always honest
					local c = ctx.cases[i]
					if q.means and c.guilty and c.sign and q.means[c.sign] then table.insert(yes, { id = q.id, at = i, mark = c.sign }) end
				end
				if q.night and (if q.night == "any" then next(ctx.tonight or {}) else (ctx.tonight or {})[q.night]) then table.insert(yes, { id = q.id, at = 2 + math.floor(rng() * (n - 1)), night = if q.night == "any" then next(ctx.tonight) else q.night }) end
				table.insert(no, { id = q.id, at = 2 + math.floor(rng() * (n - 1)), harmless = true })
			end
		end
		local e = if #yes > 0 and rng() < Odd.TRUE then pick(rng, yes) elseif #no > 0 then pick(rng, no) else nil
		if not e then break end
		e.at = math.min(e.at, n)
		rooms[Odd.byId[e.id].room] = true
		table.insert(out, e)
	end
	return out
end
function Odd.sees(eye, look, at): boolean
	local d = at - eye
	local m = d.Magnitude
	if m > 70 then return false end
	return m < 3 or d.Unit:Dot(look) > 0.42 -- a wide screen and a little more
end
function Odd.new(events) return { events = events, chalk = Odd.CHALK, rings = {} } end
function Odd.bold(e, served: number): number return math.clamp(1 + served - (e.since or served), 1, 3) end
function Odd.chalk(g, id: string)
	if g.rings[id] then return "again" end
	if g.chalk <= 0 then return "empty" end
	g.chalk -= 1
	for _, e in g.events do
		if e.id == id and e.on then
			e.on, e.found = false, true
			g.rings[id] = if e.harmless then "harmless" elseif e.night then "night" else e.mark
			return if e.harmless then "harmless" else "right", e
		end
	end
	return "wrong"
end
return Odd
