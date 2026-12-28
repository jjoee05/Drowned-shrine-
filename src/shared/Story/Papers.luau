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
Papers.fields = { { id = "name", label = "Name" }, { id = "age", label = "Age" }, { id = "looks", label = "Described" }, { id = "town", label = "Of" }, { id = "trade", label = "Trade" }, { id = "purpose", label = "Wand wanted for" }, { id = "issued", label = "Issued" }, { id = "expires", label = "Good until" }, { id = "number", label = "Number" }, { id = "registrar", label = "Registrar" }, { id = "sign", label = "Signed" } }
Papers.seals = { town = { name = "Six-lantern seal", color = "#7c1526", desc = "Six lanterns round a crooked key." }, guild = { name = "Old Guild seal", color = "#3d6f5a", desc = "Eight lamps. Not pressed since 297." }, seven = { name = "Seven-lamp seal", color = "#7a4b9c", desc = "Seven lamps. There has never been a seven-lamp seal." } }
Papers.towns = {
	{ name = "Crookwick", prefix = "CW", known = "Lanterns, slopes, arguments." }, { name = "Saltmarrow", prefix = "SM", known = "The sea, and salt out of it." },
	{ name = "Oakhanger", prefix = "OH", known = "Trees, and the smoke of people cooking them." }, { name = "High Tarn", prefix = "HT", known = "Sheep, weather, more weather." },
}
Papers.registrars = { { name = "Odo Plumb", from = 280, to = 309 }, { name = "Hester Quill", from = 310, to = 399 } }
Papers.rules = {
	"Look at the person, then at what the paper says they look like.",
	"The town seal has six lanterns.",
	"Hester Quill has been registrar since 310. Before her, Odo Plumb, from 280.",
	"Nothing was issued in 297. The registry did not open.",
	"The Guild's eight-lamp seal has not been pressed since 297.",
	"Papers are numbered by town: CW Crookwick, SM Saltmarrow, OH Oakhanger, HT High Tarn.",
	"Every line is filled in, and good for two years from the day of issue.",
}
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
	local n: any = Names.make(rng, cover.kind)
	if cover.person then n = cover.person end -- somebody in particular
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
	for k, v in cover.papers or {} do (p :: any)[k] = v end
	local vars = { name = n.name, first = n.first, surname = n.surname, age = age, town = town, trade = cover.trade, otherTown = other, otherAge = age + (if age > 45 then -17 else 14), issued = p.issued, today = now.text, day = day }
	return { name = n.name, first = n.first, surname = n.surname, kind = n.kind, epithet = n.epithet, age = age, town = town, trade = cover.trade, papers = p, vars = vars, iy = iy, im = im, id = id }
end
Papers.forgeries = {
	face = { id = "face", chapter = 2, strength = 3, field = "looks", why = "The paper describes somebody else.", apply = function(p: any, ctx: any) p.looks = ctx.person.wrongLooks or p.looks end },
	seal_seven = { id = "seal_seven", chapter = 2, strength = 3, field = "seal", why = "Seven lamps on the seal. The town's has six lanterns.", apply = function(p: any) p.seal = "seven" end },
	hook = { id = "hook", chapter = 2, strength = 3, field = "sign", why = "The registrar's name, in someone else's hand: a V with a long hooked tail.", apply = function(p: any) p.hand = "hook" end },
	date_never = { id = "date_never", chapter = 2, strength = 2, field = "issued", why = "Issued on 30 February. There is no such day.", apply = function(p: any, ctx: any)
		p.issued = Papers.date(ctx.now.y, 2, 30)
		p.expires = Papers.date(ctx.now.y + 2, 2, 28)
	end },
	registrar_late = { id = "registrar_late", chapter = 3, strength = 2, field = "registrar", why = "Odo Plumb stopped being registrar in 309.", apply = function(p: any)
		p.registrar = Papers.registrars[1].name
		p.sign = Papers.registrars[1].name
	end },
	quiet_year = { id = "quiet_year", chapter = 3, strength = 2, field = "issued", why = "Issued in 297, the Quiet Year. The registry never opened.", apply = function(p: any, ctx: any)
		p.issued = Papers.date(Papers.quietYear, ctx.person.im or 3, ctx.person.id or 3)
		p.expires = Papers.date(Papers.quietYear + 2, ctx.person.im or 3, ctx.person.id or 3)
	end },
	no_age = { id = "no_age", chapter = 3, strength = 2, field = "age", why = "The age was never filled in.", apply = function(p: any) p.age = "" end },
	seal_guild = { id = "seal_guild", chapter = 4, strength = 2, field = "seal", why = "The old Guild's eight-lamp seal. Not pressed since 297.", apply = function(p: any) p.seal = "guild" end },
	number_town = { id = "number_town", chapter = 4, strength = 1, field = "number", why = "The number carries another town's letters.", apply = function(p: any)
		local mine = string.match(p.number, "^(%a+)") or ""
		for _, t in Papers.towns do
			if t.prefix ~= mine then
				p.number = t.prefix .. string.sub(p.number, #mine + 1)
				break
			end
		end
	end },
} :: { [string]: any }
function Papers.forge(rng: any, person: any, id: string, day: number)
	local p = table.clone(person.papers)
	local f = Papers.forgeries[id]
	if f then f.apply(p, { rng = rng, person = person, now = Papers.today(day) }) end
	return p
end
return Papers
