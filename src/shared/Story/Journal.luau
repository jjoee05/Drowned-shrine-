--!strict
-- THE JOURNAL (pure). Owner: writer.
-- Journal.signs / tools / people / towns / almanac = { {id, title, text, chapter?} }     almanac = common knowledge a liar gets wrong (Covers slip.against = "fact:<id>")
-- Journal.story = { {id, chapter, flag? (unlocked when State.flags[flag]), title, text} }    Journal.unlocked(chapter, flags) -> story entries
-- Journal.materials[materialId] = { note }  one-line maker's note per wood/core
local Journal = {}
Journal.signs = { { id = "cold", title = "The Cold", text = "Breath that smokes indoors. Coins like ice. A candle that burns blue." } }
Journal.tools = { { id = "papers", title = "Papers", text = "Six lanterns on the seal. Dates that exist. A signature that matches the name.", chapter = 2 } }
Journal.people = { { id = "ambrose", title = "Ambrose Wick", text = "Our first customer. Bought the worst wand we had and thanked us for it.", chapter = 1 } }
Journal.towns = {
	{ id = "Crookwick", title = "Crookwick", text = "Here. Built on a slope, so everything rolls down to Lantern Lane in the end. Market on Thursday." },
	{ id = "Saltmarrow", title = "Saltmarrow", text = "On the sea, a day east. Salt pans, gulls, widows' walks. No tree taller than a man: the wind sees to that." },
	{ id = "Oakhanger", title = "Oakhanger", text = "In the woods, half a day north. Charcoal burners and sawyers. No river, one well, and everybody knows whose turn it is." },
	{ id = "High Tarn", title = "High Tarn", text = "Up the cliff road, a day and a half. Sheep, slate, and snow on the tops before anybody is ready." },
}
Journal.almanac = {
	{ id = "market", title = "Market day", text = "Thursday. It has never been any other day." },
	{ id = "coach", title = "The coach", text = "From Saltmarrow on Tuesdays and Fridays. Nothing comes down from High Tarn on wheels: you walk, or you ride a sheep." },
	{ id = "tide", title = "The tide", text = "Saltmarrow harbour dries right out at low water. The boats go on the morning tide or not at all." },
	{ id = "lamps", title = "The lamps", text = "Lantern Lane has thirty-one, lit at dusk from the bridge end up. Never before dusk: oil costs money." },
	{ id = "guild", title = "The Guild", text = "The Wandmakers' Guild Hall has been shut since the Quiet Night in 297. No examinations, no licences, no dinners." },
	{ id = "frost", title = "First frost", text = "High Tarn by October. Crookwick by the end of November. Saltmarrow hardly at all." },
	{ id = "bells", title = "The bells", text = "St Bride's-under-Water flooded in 301. Nobody has rung its bells on purpose since." },
	{ id = "shearing", title = "Shearing", text = "June. A sheep shorn in winter is a dead sheep and a talked-about shepherd." },
	{ id = "registry", title = "The registry", text = "Open mornings. Shut Wednesdays. Hester Quill takes her dinner at twelve and nobody has ever seen her take it." },
}
Journal.story = { { id = "s1", chapter = 1, title = "The Stool", text = "One stool, one knife, one bag of twigs. It's a start. It's barely a start." } } :: { any }
Journal.materials = { twig = { note = "It was on the floor. Now it's stock." } } :: { [string]: any }
function Journal.unlocked(chapter: number, flags: { [string]: any }?): { any }
	local r = {}
	for _, e in Journal.story do if e.chapter <= chapter and (not e.flag or (flags and flags[e.flag])) then table.insert(r, e) end end
	return r
end
return Journal
