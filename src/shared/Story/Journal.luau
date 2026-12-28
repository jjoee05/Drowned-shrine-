--!strict
-- THE JOURNAL (pure). Owner: writer.
-- Journal.signs / tools / people / towns / almanac = { {id, title, text, chapter?} }     almanac = common knowledge a liar gets wrong (Covers slip.against = "fact:<id>")
-- Journal.story = { {id, chapter, flag? (unlocked when State.flags[flag]), title, text} }    Journal.unlocked(chapter, flags) -> story entries
-- Journal.materials[materialId] = { note }  one-line maker's note per wood/core
local Journal = {}
Journal.signs = { { id = "cold", title = "The Cold", text = "Breath that smokes indoors. Coins like ice. A candle that burns blue." } }
Journal.tools = { { id = "papers", title = "Papers", text = "Six lanterns on the seal. Dates that exist. A signature that matches the name.", chapter = 2 } }
Journal.people = { { id = "ambrose", title = "Ambrose Wick", text = "Our first customer. Bought the worst wand we had and thanked us for it.", chapter = 1 } }
Journal.towns = { { id = "Saltmarrow", title = "Saltmarrow", text = "On the sea. Salt, gulls, widows' walks." } }
Journal.almanac = { { id = "market", title = "Market day", text = "Thursday. It has never been any other day." } }
Journal.story = { { id = "s1", chapter = 1, title = "The Stool", text = "One stool, one knife, one bag of twigs. It's a start. It's barely a start." } } :: { any }
Journal.materials = { twig = { note = "It was on the floor. Now it's stock." } } :: { [string]: any }
function Journal.unlocked(chapter: number, flags: { [string]: any }?): { any }
	local r = {}
	for _, e in Journal.story do if e.chapter <= chapter and (not e.flag or (flags and flags[e.flag])) then table.insert(r, e) end end
	return r
end
return Journal
