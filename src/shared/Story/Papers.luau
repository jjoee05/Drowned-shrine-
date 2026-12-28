--!strict
-- PAPERS (pure). Owner: writer. The document a customer hands over ("Leave to Carry a Wand").
-- Papers.fields = ordered { {id, label} } for the panel. A papers table is {[field]=string} with those ids, plus
--   seal (id in Papers.seals), hand = "round"|"cramped"|"looped"|"hook" (how `sign` is drawn; "hook" = a V with a long hooked tail).
-- Papers.today(day) -> {text="4 October 312", y,m,d}   day 1 = 1 October, year 312 of the Lane.   Papers.quietYear = 297
-- Papers.person(rng, cover, day) -> { name, first, surname, kind, age, town, trade, papers, vars }  honest person, correct papers, vars for Util.fill
-- Papers.forge(rng, person, forgeryId, day) -> papers copy with the fault put in
-- Papers.forgeries[id] = { id, chapter, strength, field, why, apply = function(p, ctx) }
-- Papers.rules = { player-readable rules shown beside the papers }   Papers.towns = {{name, prefix, known}}   Papers.registrars = {{name, from, to}}
local Util = require("./Util")
local Names = require("./Names")
local Papers = {}
Papers.quietYear = 297
Papers.fields = { { id = "name", label = "Name" }, { id = "age", label = "Age" }, { id = "town", label = "Of" }, { id = "trade", label = "Trade" }, { id = "purpose", label = "Wand wanted for" }, { id = "issued", label = "Issued" }, { id = "expires", label = "Good until" }, { id = "number", label = "Number" }, { id = "registrar", label = "Registrar" }, { id = "sign", label = "Signed" } }
Papers.seals = { town = { name = "Six-lantern seal", color = "#7c1526", desc = "Six lanterns round a crooked key." }, guild = { name = "Old Guild seal", color = "#3d6f5a", desc = "Eight lamps. Not pressed since 297." }, seven = { name = "Seven-lamp seal", color = "#7a4b9c", desc = "Seven lamps. There has never been a seven-lamp seal." } }
Papers.towns = { { name = "Crookwick", prefix = "CW", known = "Lanterns, slopes, arguments." }, { name = "Saltmarrow", prefix = "SM", known = "The sea, and salt out of it." } }
Papers.registrars = { { name = "Odo Plumb", from = 280, to = 309 }, { name = "Hester Quill", from = 310, to = 399 } }
Papers.rules = { "The town seal has six lanterns." }
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
local LEN = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
function Papers.date(y: number, m: number, d: number): string return d .. " " .. MONTHS[m] .. " " .. y end
function Papers.today(day: number)
	local y, m, d = 312, 10, math.max(1, day)
	while d > LEN[m] do
		d -= LEN[m]
		m += 1
		if m > 12 then m, y = 1, y + 1 end
	end
	return { y = y, m = m, d = d, text = Papers.date(y, m, d) }
end
function Papers.person(rng: any, cover: any, day: number)
	local n = Names.make(rng, cover.kind)
	local now = Papers.today(day)
	local town = cover.town or Util.pick(rng, Papers.towns).name
	local other = Papers.towns[1].name
	for _, t in Util.shuffle(rng, Papers.towns) do if t.name ~= town then other = t.name end end
	local prefix = "CW"
	for _, t in Papers.towns do if t.name == town then prefix = t.prefix end end
	local age = Util.int(rng, 22, 68)
	local back = Util.int(rng, 0, 1)
	local iy, im = now.y - back, if back == 0 then Util.int(rng, 1, now.m) else Util.int(rng, 1, 12)
	local id = if back == 0 and im == now.m then Util.int(rng, 1, now.d) else Util.int(rng, 1, 28)
	local reg = Papers.registrars[#Papers.registrars].name
	local p = { name = n.name, age = tostring(age), town = town, trade = cover.trade, purpose = cover.purpose, issued = Papers.date(iy, im, id), expires = Papers.date(iy + 2, im, id), number = prefix .. "-" .. Util.int(rng, 1000, 9899), registrar = reg, sign = reg, seal = "town", hand = "round" }
	local vars = { name = n.name, first = n.first, surname = n.surname, age = age, town = town, trade = cover.trade, otherTown = other, otherAge = age + (if age > 45 then -17 else 14), issued = p.issued, today = now.text, day = day }
	return { name = n.name, first = n.first, surname = n.surname, kind = n.kind, epithet = n.epithet, age = age, town = town, trade = cover.trade, papers = p, vars = vars, iy = iy, im = im, id = id }
end
Papers.forgeries = {
	seal_seven = { id = "seal_seven", chapter = 2, strength = 3, field = "seal", why = "Seven lamps on the seal. The town's has six lanterns.", apply = function(p: any) p.seal = "seven" end },
	hook = { id = "hook", chapter = 2, strength = 3, field = "sign", why = "The registrar's name, in someone else's hand: a V with a long hooked tail.", apply = function(p: any) p.hand = "hook" end },
} :: { [string]: any }
function Papers.forge(rng: any, person: any, id: string, day: number)
	local p = table.clone(person.papers)
	local f = Papers.forgeries[id]
	if f then f.apply(p, { rng = rng, person = person, now = Papers.today(day) }) end
	return p
end
return Papers
