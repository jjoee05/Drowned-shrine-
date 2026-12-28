--!strict
-- NAMES (pure). Owner: writer.
-- Names.first.f / .m / .n = {string}   Names.surname = {string}   Names.epithet = {string} ("the Damp")
-- Names.make(rng, kind?="f"|"m"|"n") -> { name="Ada Thimblewick", first, surname, kind, epithet? }   (1 in 6 gets an epithet; it is NOT part of name)
-- Names.vanished = { {name, shop, note} }  the wandmakers of the Quiet Night (ending sign, newspaper, credits)
-- Names.speakers[key] = { name, color }  who is talking: Dialogue lines carry speaker = one of these keys, or a customer's own name
local Util = require("./Util")
local Names = {}
Names.first = {
	f = { "Ada", "Dorcas", "Hepzibah", "Mabel", "Winifred", "Agnes", "Clemency", "Prudence", "Thirza", "Edith", "Bettony", "Griselda", "Maud", "Sibyl", "Dulcie", "Hester", "Lettice", "Tabitha", "Verity", "Philippa", "Rhoda", "Ottilie", "Marigold", "Enid", "Gertie", "Susannah", "Petronella", "Nell", "Florrie", "Avis" },
	m = { "Barnaby", "Osbert", "Silas", "Ezekiel", "Cuthbert", "Gideon", "Jabez", "Horace", "Lemuel", "Wilfred", "Amos", "Bartholomew", "Enoch", "Fergus", "Hector", "Ignatius", "Josiah", "Lancelot", "Mortimer", "Ned", "Obadiah", "Percival", "Reuben", "Septimus", "Tobias", "Uriah", "Walter", "Zachary", "Alfred", "Crispin" },
	n = { "Wren", "Tansel", "Sorrel", "Ash", "Briar", "Linnet", "Rowan", "Quill", "Marlow", "Teasel", "Ember", "Finch" },
}
Names.surname = { "Thimblewick", "Pobjoy", "Grubb", "Mossop", "Nettleship", "Quarmby", "Sidebottom", "Tredgold", "Uttley", "Wagstaff", "Bickerdike", "Crumpsall", "Dimmock", "Entwhistle", "Fazackerley", "Gathercole", "Hogsflesh", "Inkpen", "Jellicoe", "Kettlewell",
	"Larkin", "Mumby", "Oddie", "Pennyfeather", "Rumbold", "Stoat", "Twelvetrees", "Varley", "Winterbottom", "Yapp", "Applegarth", "Blenkinsop", "Clutterbuck", "Dankworth", "Eccles", "Fothergill", "Gotobed", "Hardcastle", "Onions", "Pardoe", "Rainbird", "Shufflebottom", "Tickle", "Wigglesworth" }
Names.epithet = { "the Damp", "the Lesser", "the Late", "of the Long Stair", "the Unpersuaded", "who Owes", "the Second", "Two-Hats", "the Brief", "of No Fixed Opinion", "the Loud", "Mind-the-Step", "the Thorough", "who Was There" }
Names.vanished = {
	{ name = "Perpetua Glim", shop = "Glim & Daughter", note = "Sang to the lathe. The lathe kept better time." },
	{ name = "Corbin Ashlar", shop = "Ashlar's", note = "Never once gave change." },
	{ name = "Theodora Marrow", shop = "Marrow's Fine Points", note = "Balanced every wand on one finger before she would sell it." },
	{ name = "Jethro Sallow", shop = "Sallow & Sallow", note = "There was only ever one Sallow. He liked the sign." },
	{ name = "Old Mother Pell", shop = "The Bent Twig", note = "Sold wands by weight and was right to." },
	{ name = "Lucius Ffoulkes", shop = "Ffoulkes, Late of the Guild", note = "Signed his work inside, where nobody would look." },
	{ name = "Annis Greenhalgh", shop = "Greenhalgh's Yard", note = "Seasoned her wood for nine years and her apprentices for ten." },
	{ name = "Dob Carraway", shop = "Carraway's Barrow", note = "No shop. A barrow, a bell and the best willow in the county." },
	{ name = "Septima Vane", shop = "Vane's", note = "Would not sell to anyone who asked the price first." },
	{ name = "Hobart Quince", shop = "Quince & Nephew", note = "The nephew was a cat." },
	{ name = "Isolde Farthing", shop = "The Penny Wand", note = "A penny each. She said a good wand should cost what a loaf does." },
	{ name = "Marcus Thole", shop = "Thole's Under the Bridge", note = "Made left-handed wands for a left-handed town." },
	{ name = "Wilhelmina Wick", shop = "A. Wick, Wands", note = "Ambrose's sister. She did the carving. He has never said so." },
}
Names.speakers = {
	ambrose = { name = "Ambrose Wick", color = "#6fae7c" }, hollow = { name = "Inspector Hollow", color = "#9aa3ad" },
	brack = { name = "Constable Brack", color = "#d9a648" }, pip = { name = "Pip Sorrel", color = "#e08a4a" },
	tansy = { name = "Mother Tansy", color = "#8fa35a" }, grumbold = { name = "Grumbold", color = "#8a9a86" },
	hushed = { name = "The Hushed", color = "#7a4b9c" }, them = { name = "An Innocent Person", color = "#c98a5a" }, narrator = { name = "", color = "#dcb884" }, you = { name = "You", color = "#f3e1b8" },
}
function Names.make(rng: any, kind: string?)
	local k = kind or Util.pick(rng, { "f", "m", "f", "m", "n" })
	local first = Util.pick(rng, (Names.first :: any)[k])
	local surname = Util.pick(rng, Names.surname)
	return { name = first .. " " .. surname, first = first, surname = surname, kind = k, epithet = if Util.num(rng) < 1 / 6 then Util.pick(rng, Names.epithet) else nil }
end
return Names
