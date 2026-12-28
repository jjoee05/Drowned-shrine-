--!strict
-- NAMES (pure). Owner: writer.
-- Names.first.f / .m / .n = {string}   Names.surname = {string}   Names.epithet = {string} ("the Damp")
-- Names.make(rng, kind?="f"|"m"|"n") -> { name="Ada Thimblewick", first, surname, kind, epithet? }   (1 in 6 gets an epithet; it is NOT part of name)
-- Names.vanished = { {name, shop, note} }  the wandmakers of the Quiet Night (ending sign, newspaper, credits)
-- Names.speakers[key] = { name, color }  who is talking: Dialogue lines carry speaker = one of these keys, or a customer's own name
local Util = require("./Util")
local Names = {}
Names.first = { f = { "Ada", "Dorcas" }, m = { "Barnaby", "Osbert" }, n = { "Wren", "Tansel" } }
Names.surname = { "Thimblewick", "Pobjoy" }
Names.epithet = { "the Damp", "the Lesser" }
Names.vanished = { { name = "Perpetua Glim", shop = "Glim & Daughter", note = "Sang to the lathe." }, { name = "Corbin Ashlar", shop = "Ashlar's", note = "Never once gave change." } }
Names.speakers = {
	ambrose = { name = "Ambrose Wick", color = "#6fae7c" }, hollow = { name = "Inspector Hollow", color = "#9aa3ad" },
	brack = { name = "Constable Brack", color = "#d9a648" }, pip = { name = "Pip Sorrel", color = "#e08a4a" },
	tansy = { name = "Mother Tansy", color = "#8fa35a" }, grumbold = { name = "Grumbold", color = "#8a9a86" },
	hushed = { name = "The Hushed", color = "#7a4b9c" }, narrator = { name = "", color = "#dcb884" }, you = { name = "You", color = "#f3e1b8" },
}
function Names.make(rng: any, kind: string?)
	local k = kind or Util.pick(rng, { "f", "m", "f", "m", "n" })
	local first = Util.pick(rng, (Names.first :: any)[k])
	local surname = Util.pick(rng, Names.surname)
	return { name = first .. " " .. surname, first = first, surname = surname, kind = k, epithet = if Util.num(rng) < 1 / 6 then Util.pick(rng, Names.epithet) else nil }
end
return Names
