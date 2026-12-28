--!strict
-- THE CALENDAR, THE TOWNS AND WHO SOMEBODY IS (pure). Owner: cast.
-- Papers.today(day) -> {text="4 October 312", y,m,d}   day 1 = 1 October, year 312 of the Lane.
-- Papers.person(rng, cover, day) -> { name, first, surname, kind, age, town, trade, vars }   vars for Util.fill. cover.person = somebody in particular
-- Papers.towns = {{name, prefix, known}}   Papers.seals = wax seals for UI/Draw (letters, certificates)
local Util = require("./Util")
local Names = require("./Names")
local Papers = {}
Papers.seals = { town = { name = "Six-lantern seal", color = "#7c1526", desc = "Six lanterns round a crooked key." }, guild = { name = "Old Guild seal", color = "#3d6f5a", desc = "Eight lamps. Not pressed since 297." }, seven = { name = "Seven-lamp seal", color = "#7a4b9c", desc = "Seven lamps. There has never been a seven-lamp seal." } }
Papers.towns = {
	{ name = "Crookwick", prefix = "CW", known = "Lanterns, slopes, arguments." }, { name = "Saltmarrow", prefix = "SM", known = "The sea, and salt out of it." },
	{ name = "Oakhanger", prefix = "OH", known = "Trees, and the smoke of people cooking them." }, { name = "High Tarn", prefix = "HT", known = "Sheep, weather, more weather." },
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
function Papers.person(rng: any, cover: any, _day: number?)
	local n: any = cover.person or Names.make(rng, cover.kind)
	local town = n.town or cover.town or Util.pick(rng, Papers.towns).name
	local age = n.age or Util.int(rng, 22, 68)
	local vars = { name = n.name, first = n.first, surname = n.surname, age = age, town = town, trade = n.trade or cover.trade }
	return { name = n.name, first = n.first, surname = n.surname, kind = n.kind, age = age, town = town, trade = vars.trade, vars = vars }
end
return Papers
